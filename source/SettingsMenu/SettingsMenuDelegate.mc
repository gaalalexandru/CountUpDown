import Toybox.Lang;
import Toybox.System;
import Toybox.WatchUi;
import Toybox.Graphics;

class SettingsMenuDelegate extends WatchUi.Menu2InputDelegate {

    private var appDelegate = $.getDelegate();
    private var intervalItem;
    private var holdMaxItem;

    function initialize() {
        Utils.log("Menu Input Delegate initialized");
        Menu2InputDelegate.initialize();
    }

    function onSelect(item as MenuItem) as Void {
        var id = item.getId().toString();
        if (id.equals("count_interval")) {
            Utils.log("onSelect item called => " + id + " with value: " + item.getLabel());
            intervalItem = item;
            WatchUi.pushView(new $.TimePicker($.Rez.Strings.timePickerTitle, Settings.getInterval()),
                             new $.TimePickerDelegate(method(:onIntervalPicked)), WatchUi.SLIDE_IMMEDIATE);
        }
        if (id.equals("hold_max")) {
            holdMaxItem = item;
            WatchUi.pushView(new $.TimePicker($.Rez.Strings.holdPickerTitle, Settings.getHoldMaxSeconds()),
                             new $.TimePickerDelegate(method(:onHoldMaxPicked)), WatchUi.SLIDE_IMMEDIATE);
        }
        if (item instanceof ToggleMenuItem) {
            Utils.log("onSelect item called => " + id + " with value: " + item.isEnabled());

            if (id.equals("direction_toggle")) {
                appDelegate.chooseDirection(item.isEnabled());
            }
            if (id.equals("type_toggle")) {
                Settings.setMirrored(item.isEnabled());
            }
            if (id.equals("repeat_toggle")) {
                Settings.setRepeated(item.isEnabled());
            }
            if (id.equals("beep_toggle")) {
                Settings.setBeepEnabled(item.isEnabled());
            }
            if (id.equals("vibrate_toggle")) {
                Settings.setVibrateEnabled(item.isEnabled());
            }
            if (id.equals("hold_toggle")) {
                Settings.setHoldAtReset(item.isEnabled());
            }
            if (id.equals("power_saver_toggle")) {
                Settings.setPowerSaver(item.isEnabled());
            }
        }
    }

    function onIntervalPicked(seconds as Number) as Void {
        Settings.setInterval(seconds);
        intervalItem.setSubLabel(Utils.formatTime(Settings.getInterval()));
    }

    function onHoldMaxPicked(seconds as Number) as Void {
        Settings.setHoldMaxSeconds(seconds);
        holdMaxItem.setSubLabel(Utils.formatTime(Settings.getHoldMaxSeconds()));
    }

    function onBack() as Void {
        Menu2InputDelegate.onBack();
        appDelegate.restartFromSettings();
    }
}
