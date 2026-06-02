import Toybox.Attention;
import Toybox.Communications;
import Toybox.Lang;
import Toybox.WatchUi;

class LightControlDelegate extends WatchUi.BehaviorDelegate {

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

        if (!view.isOn()) {
            return false;
        }

        var brightness = view.getBrightness();
        if (y < midpoint) {
            brightness += 10;
        } else {
            brightness -= 10;
        }
        view.setBrightness(brightness);
        WatchUi.requestUpdate();

        sendBrightnessCommand(brightness);
        return true;
    }

    function onSelect() as Boolean {
        var view = getView();
        if (view == null) {
            return false;
        }

        var newState = !view.isOn();
        view.setOn(newState);
        WatchUi.requestUpdate();

        var command = newState ? "on" : "off";
        ApiClient.post(
            "/api/devices/" + _deviceId + "/command",
            {"command" => command},
            method(:onCommandResult)
        );
        vibrate();
        return true;
    }

    function onBack() as Boolean {
        WatchUi.popView(WatchUi.SLIDE_RIGHT);
        return true;
    }

    private function sendBrightnessCommand(brightness as Number) as Void {
        ApiClient.post(
            "/api/devices/" + _deviceId + "/command",
            {"command" => "brightness", "value" => brightness},
            method(:onCommandResult)
        );
    }

    function onCommandResult(responseCode as Number, data as Dictionary or String or Null) as Void {
        if (responseCode != 200) {
            vibrate();
        }
    }

    private function getView() as LightControlView? {
        return WatchUi.getCurrentView()[0] as LightControlView?;
    }

    protected function vibrate() as Void {
        if (Attention has :vibrate) {
            Attention.vibrate([new Attention.VibeProfile(50, 100)] as Array<VibeProfile>);
        }
    }
}
