import Toybox.Lang;

//! Works out the counter from the seconds elapsed since it started.
//!
//! Nothing is accumulated per tick, so the counter stays right when the watch
//! skips updates, for example while another activity screen is showing.
class IntervalCounter {
    private var interval as Number;
    private var startsUp as Boolean;
    private var mirrored as Boolean;
    private var repeated as Boolean;

    var value as Number = 0;            // seconds to display
    var countingUp as Boolean = true;   // current direction
    var endpoints as Number = 0;        // times 0 or the target was reached
    var lastEndpointWasTarget as Boolean = true;

    function initialize(interval as Number, startsUp as Boolean, mirrored as Boolean, repeated as Boolean) {
        self.interval = interval;
        self.startsUp = startsUp;
        self.mirrored = mirrored;
        self.repeated = repeated;
        update(0);
    }

    function update(elapsed as Number) as Void {
        var phase;
        countingUp = startsUp;
        lastEndpointWasTarget = startsUp;
        if (!repeated) {
            phase = (elapsed < interval) ? elapsed : interval;
            endpoints = (elapsed < interval) ? 0 : 1;
        } else if (mirrored) {
            phase = elapsed % interval;
            endpoints = elapsed / interval;
            if (endpoints % 2 == 1) {
                countingUp = !startsUp;
            }
            lastEndpointWasTarget = !countingUp;
        } else {
            // The endpoint is shown for one second before the start is reloaded,
            // the same as in the watch app.
            phase = elapsed % (interval + 1);
            endpoints = elapsed / (interval + 1) + ((phase == interval) ? 1 : 0);
        }
        value = countingUp ? phase : interval - phase;
    }
}
