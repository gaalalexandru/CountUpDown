import Toybox.Attention;
import Toybox.Graphics;
import Toybox.WatchUi;
import Toybox.System;

class CountUpDownView extends WatchUi.View {
    private var timeOfTheDayElement_hm;
    private var timeOfTheDayElement_sec;
    private var currentTimerElement;
    private var countFromToElement;
    private var currentDirectionDescriptionElement;
    private var upArrowBitmap;
    private var downArrowBitmap;
    private var repeatOnceBitmap;
    private var repeatForeverBitmap;
    private var countUpResetBitmap;
    private var countDownResetBitmap;
    private var countMirroredBitmap;
    private var supportsTones = (Attention has :playTone);
    private var speakerBitmap;
    private var vibrationBitmap;
    private var screenWidth;
    private var screenHeight;
    private var iconXLeft;
    private var iconXRight;
    private var iconXCenter;
    private var iconYTop;
    private var iconYBottom;
    private var speakerX;
    private var vibrationX;
    private var arrowDX = 0;      // extra horizontal offset for the direction arrow
    private var arrowDY = 0;      // extra vertical offset for the direction arrow
    private var repeatDX = 0;     // extra horizontal offset for the repeat icon
    private var speakerDX = 0;    // extra horizontal offset for the speaker icon
    private var vibrationDX = 0;  // extra horizontal offset for the vibration icon
    private var resetCount = 0;
    private var resetCountX = 0;
    private var resetCountY = 0;
    private var resetCountCentered = true;
    private var isCountingUpView = false;
    private var isRepeatedView = false;
    private var isMirroredView = false;

    function initialize() {
        Utils.log("4: App View initialized");
        View.initialize();
        isCountingUpView = Settings.getCountingUp();
        isRepeatedView = Settings.getRepeated();
        isMirroredView = Settings.getMirrored();
    }

    // Load your resources here
    function onLayout(dc as Dc) as Void {
        Utils.log("6: App View on Layout called");
        setLayout(Rez.Layouts.MainLayout(dc));
        timeOfTheDayElement_hm = findDrawableById("timeHM") as Text;
        timeOfTheDayElement_sec = findDrawableById("timeSec") as Text;
        // Some watches map both clock fonts to the same face; others use smaller seconds.
        var clockBaseline = timeOfTheDayElement_hm.locY + Graphics.getFontAscent(Graphics.FONT_MEDIUM);
        timeOfTheDayElement_sec.setLocation(timeOfTheDayElement_sec.locX,
                                            clockBaseline - Graphics.getFontAscent(Graphics.FONT_TINY));

        currentTimerElement = findDrawableById("currentTimerLabel") as Text;
        countFromToElement = findDrawableById("countFromToLabel") as Text;
        currentDirectionDescriptionElement = findDrawableById("currentDirectionDescription") as Text;
        upArrowBitmap = WatchUi.loadResource(Rez.Drawables.UpIcon);
        downArrowBitmap = WatchUi.loadResource(Rez.Drawables.DownIcon);
        repeatForeverBitmap = WatchUi.loadResource(Rez.Drawables.RepeatForeverIcon);
        repeatOnceBitmap = WatchUi.loadResource(Rez.Drawables.RepeatOnceIcon);
        countUpResetBitmap = WatchUi.loadResource(Rez.Drawables.CountUpResetIcon);
        countDownResetBitmap = WatchUi.loadResource(Rez.Drawables.CountDownResetIcon);
        countMirroredBitmap = WatchUi.loadResource(Rez.Drawables.CountMirroredIcon);
        screenWidth  = dc.getWidth();
        screenHeight = dc.getHeight();
        arrowDX = 0;
        arrowDY = 0;
        repeatDX = 0;
        speakerDX = 0;
        vibrationDX = 0;

        var modeWidth = countMirroredBitmap.getWidth();
        var smallWidth = repeatOnceBitmap.getWidth(); // Repeat and alert icons are all 20 px.
        var gap = 4;
        var labelBottom = currentDirectionDescriptionElement.locY + dc.getFontHeight(Graphics.FONT_SMALL);
        if (System.getDeviceSettings().screenShape == System.SCREEN_SHAPE_RECTANGLE) {
            // Center the mode icons and alert indicators together below the status label.
            // Square/rectangular displays: add 10% more space between the bottom-row icons.
            var iconGap = gap * 1.2;
            iconYBottom = (labelBottom + screenHeight - countMirroredBitmap.getHeight()) / 2;
            iconYTop = iconYBottom;
            var alertWidth = supportsTones ? 2 * smallWidth + iconGap : smallWidth;
            var rowWidth = upArrowBitmap.getWidth() + modeWidth + smallWidth + alertWidth + 4 * iconGap;
            // Room for the reset counter at the end of the row, up to two digits.
            var counterFont = Graphics.FONT_XTINY;
            var counterWidth = dc.getFontHeight(counterFont) * 6 / 10 + gap + dc.getTextWidthInPixels("99", counterFont);
            rowWidth += 2 * iconGap + counterWidth;
            iconXLeft = (screenWidth - rowWidth) / 2;
            iconXCenter = iconXLeft + upArrowBitmap.getWidth() + iconGap;
            iconXRight = iconXCenter + modeWidth + iconGap;
            var alertLeft = iconXRight + smallWidth + 2 * iconGap;
            speakerX = alertLeft;
            vibrationX = supportsTones ? alertLeft + smallWidth + iconGap : alertLeft;
            resetCountCentered = false;
            resetCountX = alertLeft + alertWidth + 2 * iconGap;
            resetCountY = iconYBottom + countMirroredBitmap.getHeight() / 2;
        } else {
            iconXLeft = ((screenWidth / 10) * 1.5) + (upArrowBitmap.getWidth() / 2);
            iconXRight = ((screenWidth / 10) * 8) - (upArrowBitmap.getWidth() / 2);
            iconYTop = ((screenHeight / 10) * 6.8) + (upArrowBitmap.getHeight() / 2);
            // Keep the whole bottom row inside the round bezel, including on the 7S.
            iconYBottom = labelBottom + gap;
            iconXCenter = (screenWidth - modeWidth) / 2;
            speakerX = iconXCenter - gap - smallWidth;
            vibrationX = iconXCenter + modeWidth + gap;
            // Reset counter: centered just below the icon row, where the screen is widest.
            resetCountCentered = true;
            resetCountX = screenWidth / 2;
            resetCountY = iconYBottom + countMirroredBitmap.getHeight() + dc.getFontHeight(Graphics.FONT_XTINY) / 2;

            // The AMOLED fēnix 8 targets ship larger in-app icons, so the up arrow is
            // wider than the 16 px base. Nudge the icons into place around the larger text.
            if (upArrowBitmap.getWidth() > 16) {
                var textHeight = dc.getFontHeight(Graphics.FONT_SMALL);
                arrowDY = (textHeight / 8) - 2;  // arrow ~2 px higher than 1/8 line height
                arrowDX = -8;                    // arrow 8 px left of the base position
                repeatDX = smallWidth / 2;       // repeat right ~50% of its own width
                speakerDX = -(smallWidth / 5);   // speaker left ~20% of the icon width
                vibrationDX = smallWidth / 2;    // vibration right ~50% of the icon width
            } else if (screenWidth == 218) {
                // Forerunner 255S (218x218): nudge the repeat icon a few pixels right.
                repeatDX = 3;
            }
        }
    }

    function updataCountFromToElement(from, to) as Void {
        countFromToElement.setText(Lang.format("$1$ $2$ $3$ $4$", ["From: ", from, " to: ", to]));
    }

    // Called when this View is brought to the foreground. Restore
    // the state of this View and prepare it to be shown. This includes
    // loading resources into memory.
    function onShow() as Void {
        Utils.log("7: App View on Show called");
        if (supportsTones) {
            speakerBitmap = WatchUi.loadResource(Settings.getBeepEnabled() ? Rez.Drawables.SpeakerOnIcon : Rez.Drawables.SpeakerOffIcon);
        }
        vibrationBitmap = WatchUi.loadResource(Settings.getVibrateEnabled() ? Rez.Drawables.VibrationOnIcon : Rez.Drawables.VibrationOffIcon);
    }

    // Update the view
    function onUpdate(dc as Dc) as Void {
        // Utils.log("8: App View on Update called");
        updateTimeOfTheDay();

        // var clockTime = System.getClockTime();
        // var timeString = Lang.format("$1$:$2$:$3$", [clockTime.hour, clockTime.min.format("%02d"), clockTime.sec.format("%02d")]);
        // timeOfTheDayElement.setText(timeString);
        // currentTimerElement.setText(Lang.format("$1$:$2$", [ (timerValue / 60).format("%02d"), (timerValue % 60).format("%02d") ]));
        // Call the parent onUpdate function to redraw the layout
        
        View.onUpdate(dc);
        if (supportsTones) {
            dc.drawBitmap(speakerX + speakerDX, iconYBottom, speakerBitmap);
        }
        dc.drawBitmap(vibrationX + vibrationDX, iconYBottom, vibrationBitmap);
        if (isCountingUpView == true) {
            dc.drawBitmap(iconXLeft + arrowDX, iconYTop + arrowDY, upArrowBitmap);
        } else {
            dc.drawBitmap(iconXLeft + arrowDX, iconYTop + arrowDY, downArrowBitmap);
        }
        
        if (isRepeatedView == true) {
            dc.drawBitmap(iconXRight + repeatDX,  iconYTop, repeatForeverBitmap);
        } else {
            dc.drawBitmap(iconXRight + repeatDX,  iconYTop, repeatOnceBitmap);
        }

        if (isMirroredView == true) {
            dc.drawBitmap(iconXCenter,  iconYBottom, countMirroredBitmap);
        } else {
            if(isCountingUpView == true) {
                dc.drawBitmap(iconXCenter,  iconYBottom, countUpResetBitmap);
            } else {
                dc.drawBitmap(iconXCenter,  iconYBottom, countDownResetBitmap);
            }
        }
        drawResetCount(dc);
    }

    // Called when this View is removed from the screen. Save the
    // state of this View here. This includes freeing resources from
    // memory.
    function onHide() as Void {
        Utils.log("9: App View on Hide called");
    }

    function updateTimeOfTheDay() as Void {
        var clockTime = System.getClockTime();
        var timeHM = Lang.format("$1$:$2$",[clockTime.hour, clockTime.min.format("%02d")]);
        var timeSec = clockTime.sec.format("%02d");
        timeOfTheDayElement_hm.setText(timeHM);
        timeOfTheDayElement_sec.setText(":" + timeSec);
    }

    // function updateCurrentDirectionDescription(countDirection as CountDirectionType) as Void {
    function updateCurrentDirectionDescription(countDirection) as Void {
        var label = "Paused";
        var color = Graphics.COLOR_YELLOW;

        switch (countDirection) {
            case CountDirectionType.CountUp:
                label = "Count Up";
                color = Graphics.COLOR_GREEN;
                break;
            case CountDirectionType.CountDown:
                label = "Count Down";
                color = Graphics.COLOR_GREEN;
                break;
            case CountDirectionType.Holding:
                label = "Hold";
                color = Graphics.COLOR_ORANGE;
                break;
            case CountDirectionType.Paused:
                label = "Paused";
                color = Graphics.COLOR_YELLOW;
                break;
        }
        
        currentDirectionDescriptionElement.setText(label);
        currentDirectionDescriptionElement.setColor(color);
        // WatchUi.requestUpdate();
    }

    function updateTimerValue(value) as Void {
        currentTimerElement.setText(Utils.formatTime(value));
        // WatchUi.requestUpdate();
    }

    function updateResetCount(count) as Void {
        resetCount = count;
    }

    //! A finish flag followed by how many times the counter reached 0 or the target.
    //! Drawn in code, so it scales with the font and needs no bitmap per resolution.
    private function drawResetCount(dc as Dc) as Void {
        var font = Graphics.FONT_XTINY;
        var text = resetCount.toString();
        var gap = 4;
        var size = dc.getFontHeight(font) * 6 / 10;
        var left = resetCountX;
        if (resetCountCentered) {
            left -= (size + gap + dc.getTextWidthInPixels(text, font)) / 2;
        }
        var top = resetCountY - size / 2;
        var pole = (size < 16) ? 2 : 3;
        dc.setColor(Graphics.COLOR_GREEN, Graphics.COLOR_TRANSPARENT);
        dc.fillRectangle(left, top, pole, size);
        dc.fillPolygon([[left + pole, top], [left + size, top + size * 3 / 10], [left + pole, top + size * 6 / 10]]);
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
        dc.drawText(left + size + gap, resetCountY, font, text,
                    Graphics.TEXT_JUSTIFY_LEFT | Graphics.TEXT_JUSTIFY_VCENTER);
    }

    function setCountingParameters(isUp, isMir, isRep) as Void {
        var requestUpd = false;
        if (isCountingUpView != isUp) {
            isCountingUpView = isUp;
        }

        if (isMirroredView != isMir) {
            isMirroredView = isMir;
            requestUpd = true;
        }

        if (isRepeatedView != isRep) {
            isRepeatedView   = isRep;
            requestUpd = true;
        }

        if (requestUpd == true) {
            WatchUi.requestUpdate(); // redraw ONLY when changed
        }
    }

}
