import Toybox.Attention;
import Toybox.Graphics;
import Toybox.Lang;
import Toybox.WatchUi;
using Toybox.Application.Properties;

//! Settings on the watch, opened from the activity's Connect IQ Fields menu.
//! They change the same properties as the settings in the phone app.
class FieldSettingsMenu extends WatchUi.Menu2 {
    function initialize() {
        Menu2.initialize({:title => WatchUi.loadResource(Rez.Strings.SettingsTitle) as String});
        addItem(new WatchUi.MenuItem("Count Interval", formatSeconds(readInterval()), "countInterval", {}));
        addToggle("Count Direction", "countDirectionUp", "Count Up", "Count Down");
        addToggle("Count Type", "countTypeMirrored", "Mirrored", "Reset");
        addToggle("Repetition", "countRepetitionMode", "Repeated", "One Time");
        addToggle("Restart on Lap", "restartOnLap", "On", "Off");
        if (Attention has :playTone) {
            addToggle("Beep", "beepEnabled", "On", "Off");
        }
        addToggle("Vibrate", "vibrateEnabled", "On", "Off");
    }

    private function addToggle(label as String, key as String, on as String, off as String) as Void {
        addItem(new WatchUi.ToggleMenuItem(label, {:enabled => on, :disabled => off}, key,
                                           Properties.getValue(key) as Boolean, {}));
    }
}

//! Every change is saved at once. The menu item ids are the property names.
class FieldSettingsDelegate extends WatchUi.Menu2InputDelegate {
    function initialize() {
        Menu2InputDelegate.initialize();
    }

    function onSelect(item as MenuItem) as Void {
        if (item instanceof WatchUi.ToggleMenuItem) {
            Properties.setValue(item.getId() as String, item.isEnabled());
        } else {
            WatchUi.pushView(new IntervalPicker(readInterval()), new IntervalPickerDelegate(item), WatchUi.SLIDE_IMMEDIATE);
        }
    }
}

//! Picks minutes and seconds, 00:01 to 59:59.
class IntervalPicker extends WatchUi.Picker {
    function initialize(seconds as Number) {
        var title = new WatchUi.Text({:text => Rez.Strings.TimePickerTitle, :color => Graphics.COLOR_GREEN,
                                      :font => Graphics.FONT_MEDIUM,
                                      :locX => WatchUi.LAYOUT_HALIGN_CENTER, :locY => WatchUi.LAYOUT_VALIGN_BOTTOM});
        var separator = new WatchUi.Text({:text => ":", :font => Graphics.FONT_MEDIUM,
                                          :locX => WatchUi.LAYOUT_HALIGN_CENTER, :locY => WatchUi.LAYOUT_VALIGN_CENTER});
        Picker.initialize({:title => title,
                           :pattern => [new SixtyFactory(), separator, new SixtyFactory()],
                           :defaults => [seconds / 60, 0, seconds % 60]});
    }

    function onUpdate(dc as Graphics.Dc) as Void {
        dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_BLACK);
        dc.clear();
        Picker.onUpdate(dc);
    }
}

class IntervalPickerDelegate extends WatchUi.PickerDelegate {
    private var item as MenuItem;

    function initialize(item as MenuItem) {
        PickerDelegate.initialize();
        self.item = item;
    }

    function onAccept(values as Array) as Boolean {
        var seconds = (values[0] as Number) * 60 + (values[2] as Number);
        Properties.setValue("countInterval", (seconds < 1) ? 1 : seconds);
        item.setSubLabel(formatSeconds(readInterval()));
        WatchUi.popView(WatchUi.SLIDE_IMMEDIATE);
        return true;
    }

    function onCancel() as Boolean {
        WatchUi.popView(WatchUi.SLIDE_IMMEDIATE);
        return true;
    }
}

//! The numbers 00 to 59.
class SixtyFactory extends WatchUi.PickerFactory {
    function initialize() {
        PickerFactory.initialize();
    }

    function getSize() as Number {
        return 60;
    }

    function getValue(index as Number) as Object? {
        return index;
    }

    function getDrawable(index as Number, selected as Boolean) as Drawable? {
        return new WatchUi.Text({:text => index.format("%02d"), :color => Graphics.COLOR_RED, :font => Graphics.FONT_MEDIUM,
                                 :locX => WatchUi.LAYOUT_HALIGN_CENTER, :locY => WatchUi.LAYOUT_VALIGN_CENTER});
    }
}

//! The interval in seconds, at least one.
function readInterval() as Number {
    var seconds = Properties.getValue("countInterval") as Number;
    return (seconds < 1) ? 1 : seconds;
}

function formatSeconds(seconds as Number) as String {
    return Lang.format("$1$:$2$", [(seconds / 60).format("%02d"), (seconds % 60).format("%02d")]);
}
