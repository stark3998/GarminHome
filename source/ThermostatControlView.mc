import Toybox.Communications;
import Toybox.Graphics;
import Toybox.Lang;
import Toybox.WatchUi;

class ThermostatControlView extends WatchUi.View {

    private var _deviceId as String;
    private var _name as String;
    private var _currentTemp as Number = 0;
    private var _targetTemp as Number = 72;
    private var _mode as String = "off";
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
            var temp = dict.get("temp");
            if (temp != null) {
                _currentTemp = temp as Number;
            }
            var target = dict.get("target");
            if (target != null) {
                _targetTemp = target as Number;
            }
            var mode = dict.get("mode");
            if (mode != null) {
                _mode = mode as String;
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

        // Device name
        dc.drawText(cx, 55, Graphics.FONT_SMALL, _name, Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);

        // Up arrow
        dc.setColor(Graphics.COLOR_DK_GRAY, Graphics.COLOR_TRANSPARENT);
        drawUpArrow(dc, cx, 95);

        // Target temperature (large)
        var modeColor = getModeColor();
        dc.setColor(modeColor, Graphics.COLOR_TRANSPARENT);
        dc.drawText(cx, h / 2 - 20, Graphics.FONT_NUMBER_HOT, _targetTemp.toString() + "°", Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);

        // "Target" label
        dc.setColor(Graphics.COLOR_LT_GRAY, Graphics.COLOR_TRANSPARENT);
        dc.drawText(cx, h / 2 + 30, Graphics.FONT_XTINY, "Target", Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);

        // Down arrow
        dc.setColor(Graphics.COLOR_DK_GRAY, Graphics.COLOR_TRANSPARENT);
        drawDownArrow(dc, cx, h - 95);

        // Current temp and mode
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
        dc.drawText(cx, h - 70, Graphics.FONT_SMALL,
            "Now: " + _currentTemp.toString() + "°F",
            Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);

        dc.setColor(modeColor, Graphics.COLOR_TRANSPARENT);
        dc.drawText(cx, h - 45, Graphics.FONT_SMALL,
            _mode.toUpper(),
            Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);

        // Hint
        dc.setColor(Graphics.COLOR_LT_GRAY, Graphics.COLOR_TRANSPARENT);
        dc.drawText(cx, h - 22, Graphics.FONT_XTINY, "Tap to adjust · Hold for mode", Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
    }

    function getDeviceId() as String {
        return _deviceId;
    }

    function getTargetTemp() as Number {
        return _targetTemp;
    }

    function setTargetTemp(temp as Number) as Void {
        if (temp < 50) { temp = 50; }
        if (temp > 90) { temp = 90; }
        _targetTemp = temp;
    }

    function getMode() as String {
        return _mode;
    }

    function setMode(mode as String) as Void {
        _mode = mode;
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

    private function getModeColor() as Number {
        if (_mode.equals("heat")) {
            return Graphics.COLOR_ORANGE;
        } else if (_mode.equals("cool")) {
            return Graphics.COLOR_BLUE;
        } else if (_mode.equals("auto")) {
            return Graphics.COLOR_GREEN;
        }
        return Graphics.COLOR_DK_GRAY;
    }
}
