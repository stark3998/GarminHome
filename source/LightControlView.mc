import Toybox.Communications;
import Toybox.Graphics;
import Toybox.Lang;
import Toybox.WatchUi;

class LightControlView extends WatchUi.View {

    private var _deviceId as String;
    private var _name as String;
    private var _isOn as Boolean = true;
    private var _brightness as Number = 100;
    private var _loading as Boolean = true;

    function initialize(deviceId as String, name as String) {
        View.initialize();
        _deviceId = deviceId;
        _name = name;
    }

    function onShow() as Void {
        _loading = true;
        WatchUi.requestUpdate();
        ApiClient.get("/api/devices/" + _deviceId, method(:onDeviceReceived));
    }

    function onDeviceReceived(responseCode as Number, data as Dictionary or String or Null) as Void {
        _loading = false;
        if (responseCode == 200 && data instanceof Dictionary) {
            var dict = data as Dictionary;
            var isOn = dict.get("on");
            if (isOn != null) {
                _isOn = isOn as Boolean;
            }
            var brightness = dict.get("brightness");
            if (brightness != null) {
                _brightness = brightness as Number;
            }
        }
        WatchUi.requestUpdate();
    }

    function onUpdate(dc as Dc) as Void {
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_BLACK);
        dc.clear();

        var w = dc.getWidth();
        var h = dc.getHeight();
        var cx = w / 2;

        if (_loading) {
            dc.drawText(cx, h / 2, Graphics.FONT_MEDIUM, "Loading...", Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
            return;
        }

        dc.drawText(cx, 60, Graphics.FONT_SMALL, _name, Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);

        // Up arrow indicator
        dc.setColor(Graphics.COLOR_DK_GRAY, Graphics.COLOR_TRANSPARENT);
        drawUpArrow(dc, cx, 100);

        // Brightness display
        if (_isOn) {
            var brightnessColor = brightnessToColor(_brightness);
            dc.setColor(brightnessColor, Graphics.COLOR_TRANSPARENT);
            dc.drawText(cx, h / 2 - 10, Graphics.FONT_NUMBER_HOT, _brightness.toString() + "%", Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
        } else {
            dc.setColor(Graphics.COLOR_DK_GRAY, Graphics.COLOR_TRANSPARENT);
            dc.drawText(cx, h / 2 - 10, Graphics.FONT_NUMBER_HOT, "OFF", Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
        }

        // Down arrow indicator
        dc.setColor(Graphics.COLOR_DK_GRAY, Graphics.COLOR_TRANSPARENT);
        drawDownArrow(dc, cx, h - 100);

        // On/Off status
        dc.setColor(_isOn ? Graphics.COLOR_GREEN : Graphics.COLOR_DK_GRAY, Graphics.COLOR_TRANSPARENT);
        dc.drawText(cx, h - 65, Graphics.FONT_SMALL, _isOn ? "ON" : "OFF", Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);

        // Hint text
        dc.setColor(Graphics.COLOR_LT_GRAY, Graphics.COLOR_TRANSPARENT);
        dc.drawText(cx, h - 40, Graphics.FONT_XTINY, "Tap to adjust · Press to toggle", Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
    }

    function getDeviceId() as String {
        return _deviceId;
    }

    function isOn() as Boolean {
        return _isOn;
    }

    function setOn(on as Boolean) as Void {
        _isOn = on;
    }

    function getBrightness() as Number {
        return _brightness;
    }

    function setBrightness(brightness as Number) as Void {
        if (brightness < 0) {
            brightness = 0;
        }
        if (brightness > 100) {
            brightness = 100;
        }
        _brightness = brightness;
    }

    private function drawUpArrow(dc as Dc, cx as Number, cy as Number) as Void {
        dc.setPenWidth(3);
        dc.drawLine(cx, cy - 10, cx - 15, cy + 10);
        dc.drawLine(cx, cy - 10, cx + 15, cy + 10);
        dc.setPenWidth(1);
    }

    private function drawDownArrow(dc as Dc, cx as Number, cy as Number) as Void {
        dc.setPenWidth(3);
        dc.drawLine(cx, cy + 10, cx - 15, cy - 10);
        dc.drawLine(cx, cy + 10, cx + 15, cy - 10);
        dc.setPenWidth(1);
    }

    private function brightnessToColor(brightness as Number) as Number {
        if (brightness >= 75) {
            return Graphics.COLOR_WHITE;
        } else if (brightness >= 50) {
            return Graphics.COLOR_LT_GRAY;
        } else if (brightness >= 25) {
            return Graphics.COLOR_YELLOW;
        }
        return Graphics.COLOR_ORANGE;
    }
}
