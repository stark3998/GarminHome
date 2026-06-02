import Toybox.Communications;
import Toybox.Graphics;
import Toybox.Lang;
import Toybox.WatchUi;

class DeviceListView extends WatchUi.View {

    private var _entityId as String;
    private var _entityType as String;
    private var _loading as Boolean = true;
    private var _error as String? = null;
    private var _devices as Array? = null;
    private var _roomName as String = "";

    function initialize(entityId as String, entityType as String) {
        View.initialize();
        _entityId = entityId;
        _entityType = entityType;
    }

    function onShow() as Void {
        _loading = true;
        WatchUi.requestUpdate();

        var path = "/api/" + _entityType + "s/" + _entityId;
        ApiClient.get(path, method(:onDevicesReceived));
    }

    function onDevicesReceived(responseCode as Number, data as Dictionary or String or Null) as Void {
        _loading = false;

        if (responseCode != 200 || !(data instanceof Dictionary)) {
            _error = "Failed to load\nError: " + responseCode.toString();
            WatchUi.requestUpdate();
            return;
        }

        var dict = data as Dictionary;
        var roomName = dict.get("room_name");
        if (roomName == null || !(roomName instanceof String)) {
            roomName = dict.get("group_name");
        }
        if (roomName == null || !(roomName instanceof String)) {
            _roomName = "Devices";
        } else {
            _roomName = roomName as String;
        }
        _devices = dict.get("devices") as Array;

        showMenu();
    }

    private function showMenu() as Void {
        var menu = new WatchUi.Menu2({:title => _roomName});

        if (_devices != null) {
            var devices = _devices as Array;
            for (var i = 0; i < devices.size(); i++) {
                var device = devices[i] as Dictionary;
                var name = device.get("name") as String;
                var id = device.get("id") as String;
                var type = device.get("type") as String;
                var isOn = device.get("on") as Boolean;

                if (type.equals("thermostat")) {
                    var temp = device.get("temp");
                    var mode = device.get("mode");
                    var sublabel = "";
                    if (temp != null) {
                        sublabel = temp.toString() + "°F";
                    }
                    if (mode != null) {
                        sublabel += " " + mode.toString();
                    }
                    menu.addItem(new WatchUi.MenuItem(
                        name,
                        sublabel,
                        id + ":thermostat",
                        null
                    ));
                } else {
                    var sublabel = "";
                    if (type.equals("light")) {
                        var brightness = device.get("brightness");
                        if (brightness != null && isOn) {
                            sublabel = brightness.toString() + "%";
                        }
                    }
                    menu.addItem(new WatchUi.ToggleMenuItem(
                        name,
                        {:enabled => sublabel.equals("") ? "On" : sublabel, :disabled => "Off"},
                        id + ":" + type,
                        isOn != null ? isOn : false,
                        null
                    ));
                }
            }
        }

        WatchUi.pushView(menu, new $.DeviceListDelegate(), WatchUi.SLIDE_LEFT);
    }

    function onUpdate(dc as Dc) as Void {
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_BLACK);
        dc.clear();

        var cx = dc.getWidth() / 2;
        var cy = dc.getHeight() / 2;

        if (_loading) {
            dc.drawText(cx, cy, Graphics.FONT_MEDIUM, "Loading...", Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
        } else if (_error != null) {
            dc.setColor(Graphics.COLOR_RED, Graphics.COLOR_BLACK);
            dc.drawText(cx, cy, Graphics.FONT_SMALL, _error as String, Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
        }
    }
}
