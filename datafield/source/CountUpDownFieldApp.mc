import Toybox.Application;
import Toybox.Lang;
import Toybox.WatchUi;

//! CountUpDown as a data field, so that it runs inside a Garmin activity.
class CountUpDownFieldApp extends Application.AppBase {
    private var field as CountUpDownField?;

    function initialize() {
        AppBase.initialize();
    }

    function getInitialView() as [Views] or [Views, InputDelegates] {
        var view = new CountUpDownField();
        field = view;
        return [view];
    }

    //! Settings on the watch. The watch opens them outside the running field.
    function getSettingsView() as [Views] or [Views, InputDelegates] or Null {
        return [new FieldSettingsMenu(), new FieldSettingsDelegate()];
    }

    //! The user changed a setting in the phone app.
    function onSettingsChanged() as Void {
        if (field != null) {
            field.loadSettings();
        }
        WatchUi.requestUpdate();
    }
}
