import Toybox.Attention;
import Toybox.Communications;
import Toybox.Lang;
import Toybox.WatchUi;

class RoomListDelegate extends WatchUi.Menu2InputDelegate {

    function initialize() {
        Menu2InputDelegate.initialize();
    }

    function onSelect(item as MenuItem) as Void {
        var id = item.getId() as String;
        if (id == null || id.equals(":divider")) {
            return;
        }

        if (item instanceof ToggleMenuItem) {
            handleToggle(item as ToggleMenuItem, id);
        } else {
            drillInto(id);
        }
    }

    function onBack() as Void {
        WatchUi.popView(WatchUi.SLIDE_RIGHT);
    }

    private function handleToggle(item as ToggleMenuItem, id as String) as Void {
        var isEnabled = item.isEnabled();
        var state = isEnabled ? "on" : "off";

        var parts = splitId(id);
        var type = parts[0] as String;
        var entityId = parts[1] as String;

        var path = "";
        if (type.equals("room")) {
            path = "/api/rooms/" + entityId + "/toggle";
        } else if (type.equals("group")) {
            path = "/api/groups/" + entityId + "/toggle";
        }

        if (!path.equals("")) {
            ApiClient.post(path, {"state" => state}, method(:onToggleResult));
            vibrate(true);
        }
    }

    private function drillInto(id as String) as Void {
        var parts = splitId(id);
        var type = parts[0] as String;
        var entityId = parts[1] as String;

        if (type.equals("room") || type.equals("group")) {
            WatchUi.pushView(
                new $.DeviceListView(entityId, type),
                new $.DeviceListDelegate(),
                WatchUi.SLIDE_LEFT
            );
        }
    }

    function onToggleResult(responseCode as Number, data as Dictionary or String or Null) as Void {
        if (responseCode != 200) {
            vibrate(false);
        }
    }

    private function splitId(id as String) as Array<String> {
        var colonIdx = id.find(":");
        if (colonIdx == null) {
            return [id, ""] as Array<String>;
        }
        var type = id.substring(0, colonIdx);
        var entityId = id.substring(colonIdx + 1, id.length());
        return [type, entityId] as Array<String>;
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
