# CountUpDown Field

CountUpDown as a data field: it counts and alerts inside a Garmin activity, such as Strength, while the watch records as usual. Garmin fixes the app type in the manifest, so this is a separate app with its own id, built from this folder.

## Using it

1. Install the field, then open the activity's settings on the watch and add it to a data screen, under Connect IQ fields. A screen with a single field gives the largest numbers.
2. Start the activity. The field counts while the activity timer runs, pauses with it and starts again with a new activity.

By default it counts up for 60 seconds, then down for 60 seconds, and so on: one minute of work, one minute of rest. It alerts at each end, twice at the target and once at zero.

## Settings

Change them on the watch or in the Connect IQ phone app: interval, starting direction, type, repetition, Restart on Lap, Beep and Vibrate.

On the watch, open the activity's menu and choose the Connect IQ fields item. Garmin supports this from API 3.2, which covers every watch in the manifest, but decides per model where the item appears. Garmin has said that Venu 2 hides it during an activity, so set the field up before starting on Venu models.

 Changing the interval, direction, type or repetition starts the counter again.

**Restart on Lap** is off by default. In Strength, Lap also ends or starts a set.

## Differences from the watch app

- The activity owns the buttons and touch, so the field has no start, pause or direction control of its own.
- There is no hold at reset, because no button press can end it.
- The watch decides when to redraw, so there is no power saver.
- In Repeated without Mirrored, the end value shows for one second before the reload, as in the watch app. A 60-second interval therefore repeats every 61 seconds. Mirrored repeats exactly.

## Build and test

Build `datafield/monkey.jungle` with the Connect IQ SDK. The counting rules have unit tests in `source/IntervalCounterTest.mc`.

A field copied to a watch over USB uses the defaults, until you change the settings on the watch. Phone settings need a store install (a beta upload is enough).
