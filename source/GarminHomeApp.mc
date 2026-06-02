import Toybox.Application;
import Toybox.Application.Storage;
import Toybox.Background;
import Toybox.Lang;
import Toybox.System;
import Toybox.Time;
import Toybox.WatchUi;

(:background)
class GarminHomeApp extends Application.AppBase {

    function initialize() {
        AppBase.initialize();
    }

    function onStart(state as Dictionary?) as Void {
        if (Background has :registerForTemporalEvent) {
            Background.registerForTemporalEvent(new Time.Duration(300));
        }
    }

    function onStop(state as Dictionary?) as Void {
    }

    function getInitialView() as [Views] or [Views, InputDelegates] {
        return [new $.RoomListView(), new $.RoomListDelegate()];
    }

    (:glance)
    function getGlanceView() as [GlanceView] or [GlanceView, GlanceViewDelegate] or Null {
        return [new $.GarminHomeGlanceView()];
    }

    function getServiceDelegate() as [ServiceDelegate] {
        return [new $.GarminHomeBackgroundService()];
    }

    function onBackgroundData(data as PersistableType) as Void {
        if (data instanceof Dictionary) {
            Storage.setValue("status", data as Dictionary);
        }
        WatchUi.requestUpdate();
    }

    function getSettingsView() as [Views] or [Views, InputDelegates] or Null {
        return null;
    }
}
