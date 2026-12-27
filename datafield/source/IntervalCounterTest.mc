import Toybox.Lang;
import Toybox.Test;

//! Values shown for the first seconds, then the endpoints reached by the last one.
(:debug)
function counterCheck(logger as Logger, counter as IntervalCounter, expected as Array<Number>, endpoints as Number) as Boolean {
    for (var i = 0; i < expected.size(); i++) {
        counter.update(i);
        if (counter.value != expected[i]) {
            logger.error("At " + i + " s: " + counter.value + ", expected " + expected[i]);
            return false;
        }
    }
    return counter.endpoints == endpoints;
}

(:test)
function counterOneTimeStopsAtZero(logger as Logger) as Boolean {
    return counterCheck(logger, new IntervalCounter(3, false, false, false), [3, 2, 1, 0, 0, 0] as Array<Number>, 1);
}

(:test)
function counterResetShowsEndpointOnce(logger as Logger) as Boolean {
    return counterCheck(logger, new IntervalCounter(3, false, false, true), [3, 2, 1, 0, 3, 2, 1, 0] as Array<Number>, 2);
}

(:test)
function counterMirroredReverses(logger as Logger) as Boolean {
    return counterCheck(logger, new IntervalCounter(3, false, true, true), [3, 2, 1, 0, 1, 2, 3, 2] as Array<Number>, 2);
}

(:test)
function counterUpReloadsZero(logger as Logger) as Boolean {
    return counterCheck(logger, new IntervalCounter(2, true, false, true), [0, 1, 2, 0, 1, 2] as Array<Number>, 2);
}

(:test)
function counterReportsWhichEndpoint(logger as Logger) as Boolean {
    var counter = new IntervalCounter(60, true, true, true);
    counter.update(60);
    var first = counter.lastEndpointWasTarget;
    counter.update(121); // the update at 120 s was missed
    return first && !counter.lastEndpointWasTarget && counter.endpoints == 2;
}
