import Toybox.Application.Storage;
import Toybox.Communications;
import Toybox.Graphics;
import Toybox.Lang;
import Toybox.WatchUi;

class RoomListView extends WatchUi.View {

    private var _loading as Boolean = true;
    private var _error as String? = null;
    private var _roomData as Array? = null;
    private var _groupData as Array? = null;

    function initialize() {
        View.initialize();
    }

    function onShow() as Void {
        if (!ApiClient.isConfigured()) {
            _loading = false;
            _error = "Configure API URL\nand Key in\nGarmin Connect";
            WatchUi.requestUpdate();
            return;
        }
        fetchRooms();
    }

    function fetchRooms() as Void {
        _loading = true;
        _error = null;
        WatchUi.requestUpdate();
        ApiClient.get("/api/rooms", method(:onRoomsReceived));
    }

    function onRoomsReceived(responseCode as Number, data as Dictionary or String or Null) as Void {
        _loading = false;

        if (responseCode != 200 || !(data instanceof Dictionary)) {
            _error = "Failed to load\nError: " + responseCode.toString();

            var cached = Storage.getValue("rooms") as Dictionary?;
            if (cached != null) {
                _roomData = cached.get("rooms") as Array?;
                _groupData = cached.get("groups") as Array?;
                _error = null;
            }

            WatchUi.requestUpdate();
            if (_error != null) {
                return;
            }
        } else {
            var dict = data as Dictionary;
            _roomData = dict.get("rooms") as Array?;
            _groupData = dict.get("groups") as Array?;
            Storage.setValue("rooms", data as Dictionary);
        }

        showMenu();
    }

    private function showMenu() as Void {
        var menu = new WatchUi.Menu2({:title => "GarminHome"});

        if (_roomData != null) {
            var rooms = _roomData as Array;
            for (var i = 0; i < rooms.size(); i++) {
                var room = rooms[i] as Dictionary;
                var name = room.get("name") as String;
                var id = room.get("id") as String;
                var onCount = room.get("on_count") as Number;
                var deviceCount = room.get("device_count") as Number;
                var sublabel = onCount.toString() + "/" + deviceCount.toString() + " on";

                menu.addItem(new WatchUi.ToggleMenuItem(
                    name,
                    {:enabled => sublabel, :disabled => "All off"},
                    "room:" + id,
                    onCount > 0,
                    null
                ));
            }
        }

        if (_groupData != null) {
            var groups = _groupData as Array;
            if (groups.size() > 0 && _roomData != null && (_roomData as Array).size() > 0) {
                menu.addItem(new WatchUi.MenuItem("--- Groups ---", null, :divider, null));
            }
            for (var i = 0; i < groups.size(); i++) {
                var group = groups[i] as Dictionary;
                var name = group.get("name") as String;
                var id = group.get("id") as String;
                var onCount = group.get("on_count") as Number;
                var deviceCount = group.get("device_count") as Number;
                var sublabel = onCount.toString() + "/" + deviceCount.toString() + " on";

                menu.addItem(new WatchUi.ToggleMenuItem(
                    name,
                    {:enabled => sublabel, :disabled => "All off"},
                    "group:" + id,
                    onCount > 0,
                    null
                ));
            }
        }

        WatchUi.pushView(menu, new $.RoomListDelegate(), WatchUi.SLIDE_UP);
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
