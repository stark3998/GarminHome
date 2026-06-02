import json
import logging
import os
import azure.functions as func
from config import API_KEY, get_custom_groups
from google_home_client import (
    GoogleHomeClient,
    normalize_device,
    map_command_to_sdm,
)
from auth_setup import get_setup_page, handle_oauth_callback

app = func.FunctionApp()
logger = logging.getLogger(__name__)


def validate_api_key(req: func.HttpRequest) -> bool:
    key = req.headers.get("X-API-Key", "")
    return key == API_KEY and API_KEY != ""


def error_response(status_code: int, message: str) -> func.HttpResponse:
    return func.HttpResponse(
        json.dumps({"error": message}),
        status_code=status_code,
        mimetype="application/json",
    )


def json_response(data, status_code: int = 200) -> func.HttpResponse:
    return func.HttpResponse(
        json.dumps(data),
        status_code=status_code,
        mimetype="application/json",
    )


# --- Status endpoint (for glance view, kept lightweight) ---

@app.route(route="status", methods=["GET"], auth_level=func.AuthLevel.ANONYMOUS)
def get_status(req: func.HttpRequest) -> func.HttpResponse:
    if not validate_api_key(req):
        return error_response(401, "Invalid API key")

    try:
        client = GoogleHomeClient()
        devices = client.list_devices()

        lights_on = 0
        lights_total = 0
        plugs_on = 0
        thermostat_temp = None
        thermostat_mode = None

        for raw in devices:
            d = normalize_device(raw)
            dtype = d.get("type", "")

            if dtype == "light":
                lights_total += 1
                if d.get("on", False):
                    lights_on += 1
            elif dtype == "plug":
                if d.get("on", False):
                    plugs_on += 1
            elif dtype == "thermostat":
                thermostat_temp = d.get("temp")
                thermostat_mode = d.get("mode")

        result = {
            "lights_on": lights_on,
            "lights_total": lights_total,
            "plugs_on": plugs_on,
        }
        if thermostat_temp is not None:
            result["thermostat_temp"] = thermostat_temp
            result["thermostat_mode"] = thermostat_mode

        return json_response(result)

    except Exception as e:
        logger.exception("Error fetching status")
        return error_response(500, str(e))


# --- Rooms endpoint ---

@app.route(route="rooms", methods=["GET"], auth_level=func.AuthLevel.ANONYMOUS)
def get_rooms(req: func.HttpRequest) -> func.HttpResponse:
    if not validate_api_key(req):
        return error_response(401, "Invalid API key")

    try:
        client = GoogleHomeClient()
        devices = client.list_devices()
        normalized = [normalize_device(d) for d in devices]

        structures = client.list_structures()
        rooms_list = []

        for structure in structures:
            struct_id = structure.get("name", "")
            rooms = client.list_rooms(struct_id)
            for room in rooms:
                room_id = room.get("name", "")
                room_name = room.get("traits", {}).get(
                    "sdm.structures.traits.RoomInfo", {}
                ).get("customName", "Room")

                room_devices = [
                    d for d in normalized
                    if d["id"].startswith(room_id.rsplit("/", 1)[0])
                ]

                rooms_list.append({
                    "id": room_id,
                    "name": room_name,
                    "device_count": len(room_devices),
                    "on_count": sum(1 for d in room_devices if d.get("on", False)),
                })

        if not rooms_list:
            rooms_list = _build_default_room(normalized)

        custom_groups = get_custom_groups()
        groups_list = _build_groups(custom_groups, normalized)

        return json_response({"rooms": rooms_list, "groups": groups_list})

    except Exception as e:
        logger.exception("Error fetching rooms")
        return error_response(500, str(e))


def _build_default_room(devices):
    return [{
        "id": "all",
        "name": "All Devices",
        "device_count": len(devices),
        "on_count": sum(1 for d in devices if d.get("on", False)),
    }]


def _build_groups(custom_groups, devices):
    groups = []
    for group_id, group_def in custom_groups.items():
        device_ids = set(group_def.get("device_ids", []))
        matching = [d for d in devices if d["id"] in device_ids]
        groups.append({
            "id": group_id,
            "name": group_def.get("name", group_id),
            "device_count": len(matching),
            "on_count": sum(1 for d in matching if d.get("on", False)),
        })
    return groups


# --- Room devices endpoint ---

@app.route(
    route="rooms/{room_id}",
    methods=["GET"],
    auth_level=func.AuthLevel.ANONYMOUS,
)
def get_room_devices(req: func.HttpRequest) -> func.HttpResponse:
    if not validate_api_key(req):
        return error_response(401, "Invalid API key")

    room_id = req.route_params.get("room_id")

    try:
        client = GoogleHomeClient()
        devices = client.list_devices()
        normalized = [normalize_device(d) for d in devices]

        if room_id == "all":
            room_devices = normalized
            room_name = "All Devices"
        else:
            room_devices = [d for d in normalized if room_id in d["id"]]
            room_name = room_id.split("/")[-1] if "/" in room_id else room_id

        return json_response({
            "room_name": room_name,
            "devices": room_devices,
        })

    except Exception as e:
        logger.exception("Error fetching room devices")
        return error_response(500, str(e))


# --- Groups endpoint ---

@app.route(route="groups", methods=["GET"], auth_level=func.AuthLevel.ANONYMOUS)
def get_groups(req: func.HttpRequest) -> func.HttpResponse:
    if not validate_api_key(req):
        return error_response(401, "Invalid API key")

    try:
        client = GoogleHomeClient()
        devices = client.list_devices()
        normalized = [normalize_device(d) for d in devices]
        custom_groups = get_custom_groups()
        groups = _build_groups(custom_groups, normalized)
        return json_response({"groups": groups})

    except Exception as e:
        logger.exception("Error fetching groups")
        return error_response(500, str(e))


# --- Groups device list endpoint ---

@app.route(
    route="groups/{group_id}",
    methods=["GET"],
    auth_level=func.AuthLevel.ANONYMOUS,
)
def get_group_devices(req: func.HttpRequest) -> func.HttpResponse:
    if not validate_api_key(req):
        return error_response(401, "Invalid API key")

    group_id = req.route_params.get("group_id")

    try:
        client = GoogleHomeClient()
        devices = client.list_devices()
        normalized = [normalize_device(d) for d in devices]

        custom_groups = get_custom_groups()
        group_def = custom_groups.get(group_id, {})
        device_ids = set(group_def.get("device_ids", []))
        group_devices = [d for d in normalized if d["id"] in device_ids]

        return json_response({
            "group_name": group_def.get("name", group_id),
            "devices": group_devices,
        })

    except Exception as e:
        logger.exception("Error fetching group devices")
        return error_response(500, str(e))


# --- Device detail endpoint ---

@app.route(
    route="devices/{device_id}",
    methods=["GET"],
    auth_level=func.AuthLevel.ANONYMOUS,
)
def get_device(req: func.HttpRequest) -> func.HttpResponse:
    if not validate_api_key(req):
        return error_response(401, "Invalid API key")

    device_id = req.route_params.get("device_id")

    try:
        client = GoogleHomeClient()
        raw = client.get_device(device_id)
        return json_response(normalize_device(raw))

    except Exception as e:
        logger.exception("Error fetching device")
        return error_response(500, str(e))


# --- Device command endpoint ---

@app.route(
    route="devices/{device_id}/command",
    methods=["POST"],
    auth_level=func.AuthLevel.ANONYMOUS,
)
def device_command(req: func.HttpRequest) -> func.HttpResponse:
    if not validate_api_key(req):
        return error_response(401, "Invalid API key")

    device_id = req.route_params.get("device_id")

    try:
        body = req.get_json()
    except ValueError:
        return error_response(400, "Invalid JSON body")

    command = body.get("command")
    value = body.get("value")

    if not command:
        return error_response(400, "Missing 'command' field")

    try:
        client = GoogleHomeClient()

        raw = client.get_device(device_id)
        device_type = normalize_device(raw).get("type", "switch")

        sdm_command, sdm_params = map_command_to_sdm(device_type, command, value)
        if sdm_command is None:
            return error_response(400, f"Unknown command: {command}")

        client.execute_command(device_id, sdm_command, sdm_params)
        return json_response({"success": True})

    except Exception as e:
        logger.exception("Error executing command")
        return error_response(500, str(e))


# --- Room toggle endpoint ---

@app.route(
    route="rooms/{room_id}/toggle",
    methods=["POST"],
    auth_level=func.AuthLevel.ANONYMOUS,
)
def room_toggle(req: func.HttpRequest) -> func.HttpResponse:
    if not validate_api_key(req):
        return error_response(401, "Invalid API key")

    room_id = req.route_params.get("room_id")

    try:
        body = req.get_json()
    except ValueError:
        return error_response(400, "Invalid JSON body")

    state = body.get("state", "on")

    try:
        client = GoogleHomeClient()
        devices = client.list_devices()
        normalized = [normalize_device(d) for d in devices]

        if room_id == "all":
            targets = normalized
        else:
            targets = [d for d in normalized if room_id in d["id"]]

        toggled = 0
        sdm_command = "sdm.devices.commands.OnOff.SetOnOff"
        sdm_params = {"on": state == "on"}

        for device in targets:
            if device.get("type") == "thermostat":
                continue
            try:
                client.execute_command(device["id"], sdm_command, sdm_params)
                toggled += 1
            except Exception:
                logger.warning(f"Failed to toggle device {device['id']}")

        return json_response({"success": True, "toggled": toggled})

    except Exception as e:
        logger.exception("Error toggling room")
        return error_response(500, str(e))


# --- Group toggle endpoint ---

@app.route(
    route="groups/{group_id}/toggle",
    methods=["POST"],
    auth_level=func.AuthLevel.ANONYMOUS,
)
def group_toggle(req: func.HttpRequest) -> func.HttpResponse:
    if not validate_api_key(req):
        return error_response(401, "Invalid API key")

    group_id = req.route_params.get("group_id")

    try:
        body = req.get_json()
    except ValueError:
        return error_response(400, "Invalid JSON body")

    state = body.get("state", "on")

    try:
        client = GoogleHomeClient()
        devices = client.list_devices()
        normalized = [normalize_device(d) for d in devices]

        custom_groups = get_custom_groups()
        group_def = custom_groups.get(group_id, {})
        device_ids = set(group_def.get("device_ids", []))
        targets = [d for d in normalized if d["id"] in device_ids]

        toggled = 0
        sdm_command = "sdm.devices.commands.OnOff.SetOnOff"
        sdm_params = {"on": state == "on"}

        for device in targets:
            if device.get("type") == "thermostat":
                continue
            try:
                client.execute_command(device["id"], sdm_command, sdm_params)
                toggled += 1
            except Exception:
                logger.warning(f"Failed to toggle device {device['id']}")

        return json_response({"success": True, "toggled": toggled})

    except Exception as e:
        logger.exception("Error toggling group")
        return error_response(500, str(e))


# --- Auth setup endpoints (browser only, no API key) ---

@app.route(route="auth/setup", methods=["GET"], auth_level=func.AuthLevel.ANONYMOUS)
def auth_setup(req: func.HttpRequest) -> func.HttpResponse:
    return get_setup_page(req)


@app.route(route="auth/callback", methods=["GET"], auth_level=func.AuthLevel.ANONYMOUS)
def auth_callback(req: func.HttpRequest) -> func.HttpResponse:
    return handle_oauth_callback(req)
