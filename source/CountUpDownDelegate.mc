import Toybox.Lang;
import Toybox.WatchUi;
import Toybox.Timer;
import Toybox.Graphics;
using Toybox.Application.Properties;
using Toybox.Attention;
using Toybox.System;
// using Toybox.Application.Storage;

var isCountingUp;
var isMirrored;
var isRepeated;

class CountUpDownDelegate extends WatchUi.BehaviorDelegate {
    private const HOLD_ALERT_PERIOD = 2;   // seconds between alerts during a hold
    private const POWER_SAVER_PERIOD = 5;  // seconds between redraws in power saver

    private var timerValue = 0;
    private var isCounting = false;
    private var pendingReset = false;
    private var isHolding = false;     // alerting at an endpoint until a button press
    private var holdElapsed = 0;       // seconds spent in the current hold
    private var resetCount = 0;        // endpoints reached since launch or an interval change
    private var redrawNow = true;      // power saver: draw this tick regardless of the schedule
    private var ticksSinceRedraw = 0;
    private var settingsIntervalAtOpen = 0;
    private var oneSecTimer;
    // private var appView = $.getView();
    private var appView as CountUpDownView;
    private var _dialogHeaderString as String;

    var vibrateData1 = [
            new Attention.VibeProfile(100, 200),
            new Attention.VibeProfile(0, 350),
            new Attention.VibeProfile(100, 200),
            new Attention.VibeProfile(0, 350),
            new Attention.VibeProfile(100, 200)
            ];

    var vibrateData2 = [
            new Attention.VibeProfile(100, 150),
            new Attention.VibeProfile(0, 150),
            new Attention.VibeProfile(100, 150),
            new Attention.VibeProfile(0, 150),
            new Attention.VibeProfile(100, 150),
            new Attention.VibeProfile(0, 150),
            new Attention.VibeProfile(100, 150),
            ];

    function initialize(view as CountUpDownView) {
        Utils.log("CountUpDownDelegate: initialize()");
        appView = view;
        isCountingUp = Settings.getCountingUp();
        isMirrored = Settings.getMirrored();
        isRepeated = Settings.getRepeated();
        timerValue = isCountingUp ? 0 : Settings.getInterval();
        Utils.log("Initial Settings: isCountingUp = " + isCountingUp + ", isMirrored = " + isMirrored + ", isRepeated = " + isRepeated);
        Utils.log("Initial timerValue = " + timerValue);
        oneSecTimer = new Timer.Timer();
        oneSecTimer.start(method(:oneSecondCyclicFunction), 1000, true);
        BehaviorDelegate.initialize();
        _dialogHeaderString = WatchUi.loadResource($.Rez.Strings.DialogHeader) as String;
    }

    function onSelect() as Boolean {
        Utils.log("onSelect()");
        if (acknowledgeHold()) {
            return true;
        }
        if(isCounting == false) {
            // If the counter is parked at its endpoint (0 while counting down, or
            // the target while counting up), restart from the configured starting
            // value instead of resuming at the endpoint. Resuming at the endpoint
            // would just re-trigger the endpoint on the next tick and stay paused.
            var interval = Settings.getInterval();
            if (!isCountingUp && timerValue <= 0) {
                timerValue = interval; // restart the countdown from the target
            } else if (isCountingUp && timerValue >= interval) {
                timerValue = 0;        // restart the count-up from zero
            }
            startCounting();
            pendingReset = false;
        }
        else {
            stopCounting();
        }
        refreshTimerView();
        requestRedraw();
        return true;
    }

    function startCounting() as Void {
        Utils.log("startCounting()");
        isCounting = true;
    }

    function stopCounting() as Void {
        Utils.log("stopCounting()");
        isCounting = false;
    }

    //! Show what the counter is doing now: Hold, Paused, Count Up or Count Down.
    private function updateStatusLabel() as Void {
        var status;
        if (isHolding) {
            // Checked first: a One Time counter has already stopped while it holds.
            status = CountDirectionType.Holding;
        } else if (!isCounting) {
            status = CountDirectionType.Paused;
        } else {
            status = isCountingUp ? CountDirectionType.CountUp : CountDirectionType.CountDown;
        }
        appView.updateCurrentDirectionDescription(status);
    }

    private function alertAtEndpoint() as Void {
        if (Settings.getBeepEnabled() && (Attention has :playTone)) {
            Attention.playTone(Attention.TONE_ALARM);
        }
        if (Settings.getVibrateEnabled() && (Attention has :vibrate)) {
            Attention.vibrate(isCountingUp ? vibrateData1 : vibrateData2);
        }
    }

    //! Move the counter by one second and handle the endpoint when it gets there.
    private function advanceCounter() as Void {
        var interval = Settings.getInterval();
        if (pendingReset) {
            // Reset mode: the endpoint was shown; now reload the starting value.
            reloadStart();
            redrawNow = true;
            return;
        }
        timerValue += isCountingUp ? 1 : -1;
        if (timerValue > interval) {
            timerValue = interval;
        } else if (timerValue < 0) {
            timerValue = 0;
        }
        if (timerValue == (isCountingUp ? interval : 0)) {
            reachEndpoint();
        }
    }

    private function reloadStart() as Void {
        timerValue = isCountingUp ? 0 : Settings.getInterval();
        pendingReset = false;
    }

    private function reachEndpoint() as Void {
        resetCount += 1;
        redrawNow = true;
        alertAtEndpoint();
        if (!isRepeated) {
            // One-time counting ends here, also while the alert is being held.
            stopCounting();
        }
        if (Settings.getHoldAtReset()) {
            isHolding = true;
            holdElapsed = 0;
        } else {
            leaveEndpoint();
        }
    }

    //! Decide what follows the endpoint, right away or once the hold is over.
    private function leaveEndpoint() as Void {
        if (!isRepeated) {
            return;
        }
        if (isMirrored) {
            // The reversal is not saved: the next launch uses the direction the user chose.
            isCountingUp = !isCountingUp;
        } else {
            pendingReset = true; // the endpoint stays visible until the next tick
        }
    }

    //! One second of holding: alert again, or give up after the maximum hold time.
    private function continueHold() as Void {
        holdElapsed += 1;
        if (holdElapsed >= Settings.getHoldMaxSeconds()) {
            isHolding = false;
            redrawNow = true;
            leaveEndpoint();
        } else if (holdElapsed % HOLD_ALERT_PERIOD == 0) {
            alertAtEndpoint();
        }
    }

    //! Any button or touch ends a hold and does nothing else.
    //! @return true if there was a hold to end
    private function acknowledgeHold() as Boolean {
        if (!isHolding) {
            return false;
        }
        Utils.log("Hold acknowledged");
        isHolding = false;
        leaveEndpoint();
        if (pendingReset) {
            reloadStart();
        }
        if (isCounting) {
            // Give the first value after the hold a full second.
            startTicking();
        }
        refreshTimerView();
        requestRedraw();
        return true;
    }

    private function startTicking() as Void {
        oneSecTimer.stop();
        oneSecTimer.start(method(:oneSecondCyclicFunction), 1000, true);
    }

    function oneSecondCyclicFunction() as Void {
        if (isHolding) {
            continueHold();
        }
        // When a hold has just timed out, counting resumes on this same tick.
        if (isCounting && !isHolding) {
            advanceCounter();
        }

        ticksSinceRedraw += 1;
        refreshTimerView();
        if (isRedrawDue()) {
            requestRedraw();
        }
    }

    //! Power saver draws multiples of five seconds, plus every endpoint and reload.
    private function isRedrawDue() as Boolean {
        if (!Settings.getPowerSaver() || redrawNow || ticksSinceRedraw >= POWER_SAVER_PERIOD) {
            return true;
        }
        var seconds = (isCounting && !isHolding) ? timerValue : System.getClockTime().sec;
        return seconds % POWER_SAVER_PERIOD == 0;
    }

    private function requestRedraw() as Void {
        redrawNow = false;
        ticksSinceRedraw = 0;
        WatchUi.requestUpdate();
    }

    private function refreshTimerView() as Void {
        var interval = Settings.getInterval();
        appView.updataCountFromToElement(isCountingUp ? 0 : interval, isCountingUp ? interval : 0);
        appView.setCountingParameters(isCountingUp, isMirrored, isRepeated);
        appView.updateTimerValue(timerValue);
        appView.updateResetCount(resetCount);
        updateStatusLabel();
    }

    //! Change direction. The value stays put, and a paused counter stays paused.
    private function changeDirection(up as Boolean) as Void {
        if (acknowledgeHold() || isCountingUp == up) {
            return;
        }
        isCountingUp = up;
        Settings.setCountingUp(up);
        pendingReset = false;
        refreshTimerView();
        requestRedraw();
    }

    function onIncrease() {
        Utils.log("onIncrease()");
        changeDirection(true);
    }

    function onDecrease() {
        Utils.log("onDecrease()");
        changeDirection(false);
    }

    function onExit() {
        // Clean up timer
        Utils.log("onExit called");
        oneSecTimer.stop();
    }

    public function onKey(evt as KeyEvent) as Boolean {
        var key = evt.getKey();
        Utils.log("Key Event received: " + key);
        if (key == WatchUi.KEY_UP) {
            onIncrease();
            return true;
        }

        if (key == WatchUi.KEY_DOWN) {
            onDecrease();
            return true;
        }

        if (key == WatchUi.KEY_ENTER) {
            Utils.log("KEY_ENTER pressed");
            onSelect();
            return true;
        }

        if (key == WatchUi.KEY_ESC) {
            Utils.log("KEY_ESC pressed");
            return handleBack();
        }
        // Any other button still ends a hold.
        return acknowledgeHold();
    }

    //! Back button, or a swipe right on touch watches.
    function onBack() as Boolean {
        return handleBack();
    }

    function onSwipe(evt) {
        var direction = evt.getDirection();

        Utils.log("Swipe Event received: " + direction);


        if (direction == WatchUi.SWIPE_UP) {
            onIncrease();
            return true;
        }

        if (direction == WatchUi.SWIPE_DOWN) {
            onDecrease();
            return true;
        }

        return acknowledgeHold();
    }

    function onTap(evt) {
        onSelect();
        return true;
    }

    function handleBack() as Boolean {
        Utils.log("handleBack(), isCounting = " + isCounting);
        if (acknowledgeHold()) {
            return true;
        }
        if (isCounting) {
            confirmExit(); // counting continues behind the dialog
        } else {
            onExitCust();
        }
        return true;
    }

    function confirmExit() {
        WatchUi.pushView(new WatchUi.Confirmation(_dialogHeaderString),
                         new $.ConfirmationDialogDelegate(self, method(:onConfirmed)),
                         WatchUi.SLIDE_IMMEDIATE);
    }

    function onConfirmed(confirmed) {
        Utils.log("onConfirmed(): confirmed = " + confirmed);
        if (confirmed == WatchUi.CONFIRM_YES) {
            onExitCust();
        } else {
            Utils.log("User chose not to exit");
            // An endpoint may have been reached behind the dialog.
            acknowledgeHold();
        }
    }

    function onExitCust() {
        Utils.log("Exiting application");
        System.exit();
    }
    
    private function openSettingsMenu() as Void {
        // Remember the interval so leaving Settings only resets the counter when
        // the interval actually changes; a direction change keeps the value.
        settingsIntervalAtOpen = Settings.getInterval();
        oneSecTimer.stop();
        stopCounting();
        // Generate a new Menu with a drawable Title
        var menu = new WatchUi.Menu2({:title=>new $.DrawableMenuTitle()});

        menu.addItem(new WatchUi.MenuItem("Count Interval",
                                          Utils.formatTime(settingsIntervalAtOpen),
                                          "count_interval",
                                          {:alignment=>WatchUi.MenuItem.MENU_ITEM_LABEL_ALIGN_LEFT}));

        menu.addItem(new WatchUi.ToggleMenuItem("Count Direction",
                                                {:enabled=>"Count Up", :disabled=>"Count Down"},
                                                "direction_toggle",
                                                isCountingUp,
                                                {:alignment=>WatchUi.MenuItem.MENU_ITEM_LABEL_ALIGN_LEFT}));

        menu.addItem(new WatchUi.ToggleMenuItem("Count Type",
                                                {:enabled=>"Mirrored", :disabled=>"Reset"},
                                                "type_toggle",
                                                Settings.getMirrored(),
                                                {:alignment=>WatchUi.MenuItem.MENU_ITEM_LABEL_ALIGN_LEFT}));

        menu.addItem(new WatchUi.ToggleMenuItem("Repetition",
                                                {:enabled=>"Repeated",
                                                :disabled=>"One Time"},
                                                "repeat_toggle",
                                                Settings.getRepeated(),
                                                {:alignment=>WatchUi.MenuItem.MENU_ITEM_LABEL_ALIGN_LEFT}));

        if (Attention has :playTone) {
            menu.addItem(new WatchUi.ToggleMenuItem("Beep",
                                                    {:enabled=>"On", :disabled=>"Off"},
                                                    "beep_toggle", Settings.getBeepEnabled(),
                                                    {:alignment=>WatchUi.MenuItem.MENU_ITEM_LABEL_ALIGN_LEFT}));
        }

        menu.addItem(new WatchUi.ToggleMenuItem("Vibrate",
                                                {:enabled=>"On", :disabled=>"Off"},
                                                "vibrate_toggle", Settings.getVibrateEnabled(),
                                                {:alignment=>WatchUi.MenuItem.MENU_ITEM_LABEL_ALIGN_LEFT}));

        menu.addItem(new WatchUi.ToggleMenuItem("Hold at Reset",
                                                {:enabled=>"On", :disabled=>"Off"},
                                                "hold_toggle", Settings.getHoldAtReset(),
                                                {:alignment=>WatchUi.MenuItem.MENU_ITEM_LABEL_ALIGN_LEFT}));

        menu.addItem(new WatchUi.MenuItem("Max Hold Time",
                                          Utils.formatTime(Settings.getHoldMaxSeconds()),
                                          "hold_max",
                                          {:alignment=>WatchUi.MenuItem.MENU_ITEM_LABEL_ALIGN_LEFT}));

        menu.addItem(new WatchUi.ToggleMenuItem("Power Saver",
                                                {:enabled=>"On", :disabled=>"Off"},
                                                "power_saver_toggle", Settings.getPowerSaver(),
                                                {:alignment=>WatchUi.MenuItem.MENU_ITEM_LABEL_ALIGN_LEFT}));

        // Information only. The string is generated from manifest.xml by tools/sync_version.py.
        menu.addItem(new WatchUi.MenuItem("Version",
                                          WatchUi.loadResource($.Rez.Strings.AppVersion) as String,
                                          "version",
                                          {:alignment=>WatchUi.MenuItem.MENU_ITEM_LABEL_ALIGN_LEFT}));

        WatchUi.pushView(menu, new $.SettingsMenuDelegate(), WatchUi.SLIDE_UP);
    }

    function onMenu() as Boolean {
        if (!acknowledgeHold()) {
            openSettingsMenu();
        }
        return true;
    }

    //! Touch devices without a physical Menu button (venu441mm, venu445mm, venux1,
    //! vivoactive6) open Settings with a long press on the screen.
    function onHold(evt) {
        if (!acknowledgeHold()) {
            openSettingsMenu();
        }
        return true;
    }

    //! Called when the user flips Count Direction in Settings.
    function chooseDirection(up as Boolean) as Void {
        isCountingUp = up;
        Settings.setCountingUp(up);
    }

    function restartFromSettings() as Void {
        isMirrored = Settings.getMirrored();
        isRepeated = Settings.getRepeated();
        var interval = Settings.getInterval();
        // Only an interval change resets the counter; a direction change keeps the
        // current value (same as Up/Down outside Settings).
        if (interval != settingsIntervalAtOpen) {
            timerValue = isCountingUp ? 0 : interval;
            resetCount = 0;
        }
        pendingReset = false;
        stopCounting();
        refreshTimerView();
        requestRedraw();
        startTicking();
    }
}

//! This is the custom drawable we will use for our main menu title
class DrawableMenuTitle extends WatchUi.Drawable {

    //! Constructor
    public function initialize() {
        Drawable.initialize({});
    }

    //! Draw the settings screen icon and main menu title
    //! @param dc Device Context
    public function draw(dc as Dc) as Void {
        var spacing = 2;
        var settingsIcon = WatchUi.loadResource($.Rez.Drawables.GearIcon) as BitmapResource;
        var bitmapWidth = settingsIcon.getWidth();
        var labelWidth = dc.getTextWidthInPixels("Settings", Graphics.FONT_SMALL);

        var bitmapX = (dc.getWidth() - (bitmapWidth + spacing + labelWidth)) / 2;
        var bitmapY = (dc.getHeight() - settingsIcon.getHeight()) / 2;
        var labelX = bitmapX + bitmapWidth + spacing;
        var labelY = dc.getHeight() / 2;

        dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_BLACK);
        dc.clear();

        dc.drawBitmap(bitmapX, bitmapY, settingsIcon);
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
        dc.drawText(labelX, labelY, Graphics.FONT_SMALL, "Settings", Graphics.TEXT_JUSTIFY_LEFT | Graphics.TEXT_JUSTIFY_VCENTER);
    }
}
