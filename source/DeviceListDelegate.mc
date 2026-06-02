import Toybox.Attention;
import Toybox.Communications;
import Toybox.Lang;
import Toybox.WatchUi;

class DeviceListDelegate extends WatchUi.Menu2InputDelegate {

    function initialize() {
        Menu2InputDelegate.initialize();
    }

    function onSelect(item as MenuItem) as Void {
        var rawId = item.getId();
        if (rawId == null || !(rawId instanceof String)) {
            return;
        }

        var colonIdx = rawId.find(":");
        if (colonIdx == null) {
            return;
        }

        var deviceId = rawId.substring(0, colonIdx);
        var deviceType = rawId.substring(colonIdx + 1, rawId.length());

        if (item instanceof ToggleMenuItem) {
            var toggleItem = item as ToggleMenuItem;
            var isEnabled = toggleItem.isEnabled();
            var command = isEnabled ? "on" : "off";

            ApiClient.post(
                "/api/devices/" + deviceId + "/command",
                {"command" => command},
                method(:onCommandResult)
            );
            vibrate(true);
        } else {
            if (deviceType.equals("thermostat")) {
                WatchUi.pushView(
                    new $.ThermostatControlView(deviceId, item.getLabel()),
                    new $.ThermostatControlDelegate(deviceId),
                    WatchUi.SLIDE_LEFT
                );
            } else if (deviceType.equals("light")) {
                WatchUi.pushView(
                    new $.LightControlView(deviceId, item.getLabel()),
                    new $.LightControlDelegate(deviceId),
                    WatchUi.SLIDE_LEFT
                );
            }
        }
    }

    function onBack() as Void {
        WatchUi.popView(WatchUi.SLIDE_RIGHT);
    }

    function onCommandResult(responseCode as Number, data as Dictionary or String or Null) as Void {
        if (responseCode != 200) {
            vibrate(false);
        }
    }

    protected function vibrate(success as Boolean) as Void {
        if (Attention has :vibrate) {
            if (success) {
                Attention.vibrate([new Attention.VibeProfile(50, 100)] as Array<VibeProfile>);
            } else {
                Attention.vibrate([
                    new Attention.VibeProfile(50, 100),
                    new Attention.VibeProfile(0, 50),
                    new Attention.VibeProfile(50, 100)
                ] as Array<VibeProfile>);
            }
        }
    }
}
