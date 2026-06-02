import Toybox.Attention;
import Toybox.Communications;
import Toybox.Lang;
import Toybox.WatchUi;

class ThermostatControlDelegate extends WatchUi.BehaviorDelegate {

    private var _deviceId as String;

    function initialize(deviceId as String) {
        BehaviorDelegate.initialize();
        _deviceId = deviceId;
    }

    function onTap(evt as ClickEvent) as Boolean {
        var coords = evt.getCoordinates();
        var y = coords[1];
        var screenHeight = 454;
        var midpoint = screenHeight / 2;

        var view = getView();
        if (view == null) {
            return false;
        }

        var target = view.getTargetTemp();
        if (y < midpoint) {
            target += 1;
        } else {
            target -= 1;
        }
        view.setTargetTemp(target);
        WatchUi.requestUpdate();

        sendTempCommand(view.getTargetTemp());
        return true;
    }

    function onHold(evt as ClickEvent) as Boolean {
        showModeMenu();
        return true;
    }

    function onMenu() as Boolean {
        showModeMenu();
        return true;
    }

    function onBack() as Boolean {
        WatchUi.popView(WatchUi.SLIDE_RIGHT);
        return true;
    }

    private function showModeMenu() as Void {
        var menu = new WatchUi.Menu2({:title => "Thermostat Mode"});
        menu.addItem(new WatchUi.MenuItem("Heat", null, "heat", null));
        menu.addItem(new WatchUi.MenuItem("Cool", null, "cool", null));
        menu.addItem(new WatchUi.MenuItem("Auto", null, "auto", null));
        menu.addItem(new WatchUi.MenuItem("Off", null, "off", null));
        WatchUi.pushView(menu, new $.ThermostatModeDelegate(_deviceId), WatchUi.SLIDE_UP);
    }

    private function sendTempCommand(temp as Number) as Void {
        ApiClient.post(
            "/api/devices/" + _deviceId + "/command",
            {"command" => "set_temp", "value" => temp},
            method(:onCommandResult)
        );
    }

    function onCommandResult(responseCode as Number, data as Dictionary or String or Null) as Void {
        if (responseCode != 200) {
            vibrate();
        }
    }

    private function getView() as ThermostatControlView? {
        return WatchUi.getCurrentView()[0] as ThermostatControlView?;
    }

    protected function vibrate() as Void {
        if (Attention has :vibrate) {
            Attention.vibrate([
                new Attention.VibeProfile(50, 100),
                new Attention.VibeProfile(0, 50),
                new Attention.VibeProfile(50, 100)
            ] as Array<VibeProfile>);
        }
    }
}

class ThermostatModeDelegate extends WatchUi.Menu2InputDelegate {

    private var _deviceId as String;

    function initialize(deviceId as String) {
        Menu2InputDelegate.initialize();
        _deviceId = deviceId;
    }

    function onSelect(item as MenuItem) as Void {
        var mode = item.getId() as String;

        ApiClient.post(
            "/api/devices/" + _deviceId + "/command",
            {"command" => "set_mode", "value" => mode},
            method(:onModeResult)
        );

        WatchUi.popView(WatchUi.SLIDE_DOWN);

        var views = WatchUi.getCurrentView();
        if (views[0] instanceof ThermostatControlView) {
            (views[0] as ThermostatControlView).setMode(mode);
            WatchUi.requestUpdate();
        }
    }

    function onBack() as Void {
        WatchUi.popView(WatchUi.SLIDE_DOWN);
    }

    function onModeResult(responseCode as Number, data as Dictionary or String or Null) as Void {
        if (Attention has :vibrate) {
            if (responseCode == 200) {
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
