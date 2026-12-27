import Toybox.Application;
import Toybox.Lang;
import Toybox.WatchUi;

//! CountUpDown as a data field, so that it runs inside a Garmin activity.
class CountUpDownFieldApp extends Application.AppBase {
    function initialize() {
        AppBase.initialize();
    }

    function getInitialView() as [Views] or [Views, InputDelegates] {
        return [new CountUpDownField()];
    }

    //! Settings on the watch. The watch opens them outside the running field.
    function getSettingsView() as [Views] or [Views, InputDelegates] or Null {
        return [new FieldSettingsMenu(), new FieldSettingsDelegate()];
    }
}
