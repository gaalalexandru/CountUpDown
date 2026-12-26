import Toybox.Activity;
import Toybox.Application;
using Toybox.Application.Properties;
import Toybox.Attention;
import Toybox.Graphics;
import Toybox.Lang;
import Toybox.System;
import Toybox.WatchUi;

//! Follows the activity timer: counts while it runs, pauses and resets with it.
class CountUpDownField extends WatchUi.DataField {
    private const BEZEL_MARGIN = 2; // pixels kept free at the edge of a round screen

    private var counter as IntervalCounter;
    private var timingKey as String = "";       // settings that define the counter
    private var restartOnLap as Boolean = false;
    private var beepEnabled as Boolean = true;
    private var vibrateEnabled as Boolean = true;

    private var activitySeconds as Number = 0;
    private var startSeconds as Number = 0;     // activity time at which the counter started
    private var earlierEndpoints as Number = 0; // reached before the last restart on Lap
    private var alertedEndpoints as Number = 0;
    private var isRunning as Boolean = false;

    // Where the field is drawn; see locate().
    private var centerX as Number = 0;
    private var centerY as Number = 0;
    private var fieldX as Number = 0;
    private var fieldY as Number = 0;
    private var radius as Number = 0;           // 0 on screens that are not round

    function initialize() {
        DataField.initialize();
        counter = new IntervalCounter(60, true, true, true);
        loadSettings();

        // Joining an activity that is already running must not alert for the past.
        var info = Activity.getActivityInfo();
        if (info != null) {
            startSeconds = 0;
            readActivity(info);
            alertedEndpoints = counter.endpoints;
        }
    }

    //! Read the settings. A changed interval, direction, type or repetition starts
    //! the counter again; the other settings leave it alone.
    function loadSettings() as Void {
        var interval = readInterval();
        var startsUp = Properties.getValue("countDirectionUp") as Boolean;
        var mirrored = Properties.getValue("countTypeMirrored") as Boolean;
        var repeated = Properties.getValue("countRepetitionMode") as Boolean;
        restartOnLap = Properties.getValue("restartOnLap") as Boolean;
        beepEnabled = Properties.getValue("beepEnabled") as Boolean;
        vibrateEnabled = Properties.getValue("vibrateEnabled") as Boolean;

        var key = interval + "/" + startsUp + "/" + mirrored + "/" + repeated;
        if (!key.equals(timingKey)) {
            timingKey = key;
            counter = new IntervalCounter(interval, startsUp, mirrored, repeated);
            startSeconds = activitySeconds;
            earlierEndpoints = 0;
            alertedEndpoints = 0;
        }
    }

    //! Pick up settings changed on the watch since the field was last visible.
    function onShow() as Void {
        loadSettings();
    }

    private function readActivity(info as Activity.Info) as Void {
        var milliseconds = info.timerTime;
        activitySeconds = (milliseconds != null) ? milliseconds / 1000 : 0;
        isRunning = (info.timerState == Activity.TIMER_STATE_ON);
        if (activitySeconds < startSeconds) {
            startSeconds = 0; // a new activity began
        }
        counter.update(activitySeconds - startSeconds);
    }

    //! Called by the watch about once a second.
    function compute(info as Activity.Info) as Void {
        readActivity(info);
        if (counter.endpoints > alertedEndpoints) {
            alertAtEndpoint();
        }
        alertedEndpoints = counter.endpoints;
    }

    function onTimerLap() as Void {
        if (restartOnLap) {
            earlierEndpoints += counter.endpoints;
            startSeconds = activitySeconds;
            alertedEndpoints = 0;
            counter.update(0);
        }
    }

    function onTimerReset() as Void {
        activitySeconds = 0;
        startSeconds = 0;
        earlierEndpoints = 0;
        alertedEndpoints = 0;
        isRunning = false;
        counter.update(0);
    }

    //! The same alerts as the watch app: two pulses at the target, one at zero.
    private function alertAtEndpoint() as Void {
        var atTarget = counter.lastEndpointWasTarget;
        if (beepEnabled && (Attention has :playTone)) {
            Attention.playTone(atTarget ? Attention.TONE_TIME_ALERT : Attention.TONE_INTERVAL_ALERT);
        }
        if (vibrateEnabled && (Attention has :vibrate)) {
            Attention.vibrate(atTarget
                ? [new Attention.VibeProfile(75, 200),
                   new Attention.VibeProfile(0, 400),
                   new Attention.VibeProfile(75, 200)]
                : [new Attention.VibeProfile(75, 500)]);
        }
    }

    //! The field can be a full screen or a small part of one, so everything is
    //! measured. The status and the reset count are left out where they don't fit.
    function onUpdate(dc as Graphics.Dc) as Void {
        var background = getBackgroundColor();
        var foreground = (background == Graphics.COLOR_BLACK) ? Graphics.COLOR_WHITE : Graphics.COLOR_BLACK;
        dc.setColor(foreground, background);
        dc.clear();
        locate(dc);

        var time = formatSeconds(counter.value);
        var status = !isRunning ? "Paused" : (counter.countingUp ? "Count Up" : "Count Down");
        var resets = "Resets: " + (earlierEndpoints + counter.endpoints);

        // Measure with the widest texts, so the layout doesn't change while counting.
        var labelHeight = dc.getFontHeight(Graphics.FONT_XTINY);
        var labelWidth = dc.getTextWidthInPixels("Count Down", Graphics.FONT_XTINY);
        var resetsWidth = dc.getTextWidthInPixels("Resets: 000", Graphics.FONT_XTINY);
        if (resetsWidth > labelWidth) {
            labelWidth = resetsWidth;
        }

        var numberFonts = [Graphics.FONT_NUMBER_THAI_HOT, Graphics.FONT_NUMBER_HOT, Graphics.FONT_NUMBER_MEDIUM,
                           Graphics.FONT_NUMBER_MILD] as Array<Graphics.FontDefinition>;

        // The labels must leave room for a number font; a readable time comes first.
        var font = largestFont(dc, numberFonts, dc.getHeight() - 2 * labelHeight);
        if (font != null) {
            var offset = (dc.getFontHeight(font) + labelHeight) / 2;
            if (fits(dc, labelWidth, labelHeight, -offset) && fits(dc, labelWidth, labelHeight, offset)) {
                drawCentered(dc, font, time, 0);
                drawCentered(dc, Graphics.FONT_XTINY, status, -offset);
                drawCentered(dc, Graphics.FONT_XTINY, resets, offset);
                return;
            }
        }
        font = largestFont(dc, numberFonts, dc.getHeight());
        if (font == null) {
            font = largestFont(dc, [Graphics.FONT_MEDIUM, Graphics.FONT_SMALL] as Array<Graphics.FontDefinition>, dc.getHeight());
        }
        drawCentered(dc, (font != null) ? font : Graphics.FONT_XTINY, time, 0);
    }

    //! Find where the field sits on a round screen, and the point to center text on.
    //! A side that the bezel cuts lies against the edge of the screen.
    private function locate(dc as Graphics.Dc) as Void {
        var settings = System.getDeviceSettings();
        centerX = dc.getWidth() / 2;
        centerY = dc.getHeight() / 2;
        radius = 0;
        if (settings.screenShape != System.SCREEN_SHAPE_ROUND) {
            return;
        }
        radius = settings.screenWidth / 2;
        var flags = getObscurityFlags();
        var left = (flags & OBSCURE_LEFT) != 0;
        var right = (flags & OBSCURE_RIGHT) != 0;
        var top = (flags & OBSCURE_TOP) != 0;
        var bottom = (flags & OBSCURE_BOTTOM) != 0;
        fieldX = fieldStart(left, right, dc.getWidth());
        fieldY = fieldStart(top, bottom, dc.getHeight());
        if (left != right && top != bottom) {
            // A corner: move the text away from the bezel.
            centerX += (left ? 1 : -1) * dc.getWidth() / 10;
            centerY += (top ? 1 : -1) * dc.getHeight() / 10;
        }
    }

    private function fieldStart(cutAtStart as Boolean, cutAtEnd as Boolean, size as Number) as Number {
        if (cutAtStart == cutAtEnd) {
            return radius - size / 2; // full width or height, or in the middle
        }
        return cutAtStart ? 0 : 2 * radius - size;
    }

    //! Whether text of this size, offset vertically from the center, is fully visible.
    private function fits(dc as Graphics.Dc, width as Number, height as Number, offset as Number) as Boolean {
        var left = centerX - width / 2;
        var top = centerY + offset - height / 2;
        if (left < 0 || top < 0 || left + width > dc.getWidth() || top + height > dc.getHeight()) {
            return false;
        }
        if (radius == 0) {
            return true;
        }
        // Distance from the middle of the screen to the farthest corner of the text.
        var dx = farthest(fieldX + left - radius, width);
        var dy = farthest(fieldY + top - radius, height);
        return dx * dx + dy * dy <= (radius - BEZEL_MARGIN) * (radius - BEZEL_MARGIN);
    }

    private function farthest(start as Number, size as Number) as Number {
        var end = start + size;
        return (-start > end) ? -start : end;
    }

    private function drawCentered(dc as Graphics.Dc, font as Graphics.FontDefinition, text as String, offset as Number) as Void {
        dc.drawText(centerX, centerY + offset, font, text, Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
    }

    //! The first of these fonts, largest first, in which the time is fully visible, or null.
    private function largestFont(dc as Graphics.Dc, fonts as Array<Graphics.FontDefinition>, height as Number) as Graphics.FontDefinition? {
        for (var i = 0; i < fonts.size(); i++) {
            var fontHeight = dc.getFontHeight(fonts[i]);
            if (fontHeight <= height && fits(dc, dc.getTextWidthInPixels("00:00", fonts[i]), fontHeight, 0)) {
                return fonts[i];
            }
        }
        return null;
    }
}
