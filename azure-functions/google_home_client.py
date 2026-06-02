import logging
import requests
from config import (
    GOOGLE_CLIENT_ID,
    GOOGLE_CLIENT_SECRET,
    GOOGLE_REFRESH_TOKEN,
    GOOGLE_PROJECT_ID,
    SDM_API_BASE,
    OAUTH_TOKEN_URL,
)

logger = logging.getLogger(__name__)


class GoogleHomeClient:

    def __init__(self):
        self._access_token = None

    def _get_access_token(self):
        if self._access_token:
            return self._access_token

        resp = requests.post(OAUTH_TOKEN_URL, data={
            "client_id": GOOGLE_CLIENT_ID,
            "client_secret": GOOGLE_CLIENT_SECRET,
            "refresh_token": GOOGLE_REFRESH_TOKEN,
            "grant_type": "refresh_token",
        })
        resp.raise_for_status()
        self._access_token = resp.json()["access_token"]
        return self._access_token

    def _headers(self):
        return {"Authorization": f"Bearer {self._get_access_token()}"}

    def _api_url(self, path):
        return f"{SDM_API_BASE}/enterprises/{GOOGLE_PROJECT_ID}/{path}"

    def list_devices(self):
        resp = requests.get(self._api_url("devices"), headers=self._headers())
        if resp.status_code == 401:
            self._access_token = None
            resp = requests.get(self._api_url("devices"), headers=self._headers())
        resp.raise_for_status()
        return resp.json().get("devices", [])

    def get_device(self, device_id):
        resp = requests.get(
            f"{SDM_API_BASE}/{device_id}",
            headers=self._headers(),
        )
        if resp.status_code == 401:
            self._access_token = None
            resp = requests.get(
                f"{SDM_API_BASE}/{device_id}",
                headers=self._headers(),
            )
        resp.raise_for_status()
        return resp.json()

    def execute_command(self, device_id, command, params=None):
        url = f"{SDM_API_BASE}/{device_id}:executeCommand"
        body = {"command": command, "params": params or {}}
        resp = requests.post(url, headers=self._headers(), json=body)
        if resp.status_code == 401:
            self._access_token = None
            resp = requests.post(url, headers=self._headers(), json=body)
        resp.raise_for_status()
        return resp.json() if resp.content else {}

    def list_structures(self):
        resp = requests.get(self._api_url("structures"), headers=self._headers())
        resp.raise_for_status()
        return resp.json().get("structures", [])

    def list_rooms(self, structure_id):
        resp = requests.get(
            f"{SDM_API_BASE}/{structure_id}/rooms",
            headers=self._headers(),
        )
        resp.raise_for_status()
        return resp.json().get("rooms", [])


def normalize_device(raw_device):
    traits = raw_device.get("traits", {})
    device_type = raw_device.get("type", "")
    name_info = traits.get("sdm.devices.traits.Info", {})
    name = name_info.get("customName", "Unknown Device")

    result = {
        "id": raw_device.get("name", ""),
        "name": name,
    }

    if "sdm.devices.traits.OnOff" in traits:
        on_off = traits["sdm.devices.traits.OnOff"]
        result["on"] = on_off.get("on", False)

    if "THERMOSTAT" in device_type.upper():
        result["type"] = "thermostat"
        temp_trait = traits.get("sdm.devices.traits.Temperature", {})
        result["temp"] = _celsius_to_f(temp_trait.get("ambientTemperatureCelsius", 0))

        setpoint = traits.get("sdm.devices.traits.ThermostatTemperatureSetpoint", {})
        if "heatCelsius" in setpoint:
            result["target"] = _celsius_to_f(setpoint["heatCelsius"])
        elif "coolCelsius" in setpoint:
            result["target"] = _celsius_to_f(setpoint["coolCelsius"])
        else:
            result["target"] = result["temp"]

        mode_trait = traits.get("sdm.devices.traits.ThermostatMode", {})
        result["mode"] = mode_trait.get("mode", "OFF").lower()

    elif "LIGHT" in device_type.upper():
        result["type"] = "light"
        brightness_trait = traits.get("sdm.devices.traits.Brightness", {})
        result["brightness"] = int(brightness_trait.get("brightness", 100))

    elif "OUTLET" in device_type.upper() or "PLUG" in device_type.upper():
        result["type"] = "plug"

    else:
        result["type"] = "switch"
        result["on"] = result.get("on", False)

    return result


def _celsius_to_f(celsius):
    if celsius is None:
        return 0
    return round(celsius * 9 / 5 + 32)


def map_command_to_sdm(device_type, command, value=None):
    if command == "on":
        return "sdm.devices.commands.OnOff.SetOnOff", {"on": True}
    elif command == "off":
        return "sdm.devices.commands.OnOff.SetOnOff", {"on": False}
    elif command == "brightness" and value is not None:
        return "sdm.devices.commands.Brightness.SetBrightness", {"brightness": value}
    elif command == "set_temp" and value is not None:
        celsius = round((value - 32) * 5 / 9, 1)
        return "sdm.devices.commands.ThermostatTemperatureSetpoint.SetHeat", {
            "heatCelsius": celsius
        }
    elif command == "set_mode" and value is not None:
        mode_map = {"heat": "HEAT", "cool": "COOL", "auto": "HEATCOOL", "off": "OFF"}
        return "sdm.devices.commands.ThermostatMode.SetMode", {
            "mode": mode_map.get(value, "OFF")
        }
    return None, None
