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

    //! The user changed a setting in the phone app.
    function onSettingsChanged() as Void {
        if (field != null) {
            field.loadSettings();
        }
        WatchUi.requestUpdate();
    }
}
