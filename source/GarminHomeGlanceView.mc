import Toybox.Application.Storage;
import Toybox.Graphics;
import Toybox.Lang;
import Toybox.WatchUi;

(:glance)
class GarminHomeGlanceView extends WatchUi.GlanceView {

    function initialize() {
        GlanceView.initialize();
    }

    function onUpdate(dc as Dc) as Void {
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);

        var status = Storage.getValue("status") as Dictionary?;
        if (status == null) {
            dc.drawText(0, dc.getHeight() / 2, Graphics.FONT_GLANCE, "GarminHome", Graphics.TEXT_JUSTIFY_LEFT | Graphics.TEXT_JUSTIFY_VCENTER);
            return;
        }

        var y = 5;
        var lineHeight = dc.getFontHeight(Graphics.FONT_GLANCE) + 4;

        var lightsOn = status.get("lights_on");
        if (lightsOn != null) {
            var lightsTotal = status.get("lights_total");
            var lightsText = lightsOn.toString() + " light" + (lightsOn != 1 ? "s" : "") + " on";
            if (lightsTotal != null) {
                lightsText = lightsOn.toString() + "/" + lightsTotal.toString() + " lights on";
            }
            dc.drawText(0, y, Graphics.FONT_GLANCE, lightsText, Graphics.TEXT_JUSTIFY_LEFT);
            y += lineHeight;
        }

        var temp = status.get("thermostat_temp");
        var mode = status.get("thermostat_mode");
        if (temp != null) {
            var thermoText = temp.toString() + "°F";
            if (mode != null) {
                thermoText += " " + capitalize(mode.toString());
            }
            dc.drawText(0, y, Graphics.FONT_GLANCE, thermoText, Graphics.TEXT_JUSTIFY_LEFT);
            y += lineHeight;
        }

        var plugsOn = status.get("plugs_on");
        if (plugsOn != null) {
            dc.drawText(0, y, Graphics.FONT_GLANCE, plugsOn.toString() + " plug" + (plugsOn != 1 ? "s" : "") + " on", Graphics.TEXT_JUSTIFY_LEFT);
        }
    }

    private function capitalize(s as String) as String {
        if (s.length() == 0) {
            return s;
        }
        return s.substring(0, 1).toUpper() + s.substring(1, s.length());
    }
}
