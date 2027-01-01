# CountUpDown

CountUpDown is a Garmin Connect IQ watch app for timing an interval in either direction. Use it for a single countdown, a repeating interval that resets, or a timer that counts down and then back up. The watch can vibrate at each endpoint and, on models with tone support, beep as well.

[Using the watch](#using-the-watch) · [Timer behavior](#timer-behavior) · [Application design](#application-design) · [Build-and-test guide](#build-and-test-guide)

## Using the watch

### Try a 30-second countdown

1. Open **CountUpDown** from the watch's apps. It launches paused.
2. Open the app's **Settings** using the watch's Menu action. Choose **Count Interval**, set **Target Time** to `00:30`, and confirm the picker.
3. Set **Count Direction** to **Count Down** and **Repetition** to **One Time**. Turn **Vibrate** on if you want a tactile alert. **Beep** appears on watches that support tones.
4. Press **Back** from Settings. The timer shows `00:30` paused, ready to start. Confirming or canceling the interval picker first returns you to Settings, where you can finish choosing the other options.
5. Tap the main screen or press **Select/Enter** to start counting; tap or press again to pause or resume at the current value. At `00:00`, the enabled alerts fire and the counter stops.

### Controls on the main screen

| Action | Button or gesture | What happens |
| --- | --- | --- |
| Start, pause, or resume | Select/Enter or tap | Toggles counting and keeps the current value. |
| Switch to counting up | Up button or swipe up | Changes the direction to Up. It never starts counting: while paused it stays paused, while counting it continues in the new direction. Use Select or tap to start. |
| Switch to counting down | Down button or swipe down | Changes the direction to Down. It never starts counting: while paused it stays paused, while counting it continues in the new direction. Use Select or tap to start. |
| Configure the timer | Device Menu action, or long-press the screen on touch-only models | Pauses counting while Settings is open, keeping the current value. Leaving Settings keeps that value unless you changed the interval, which reloads it to the new start; a direction change keeps the value. It stays paused until Select/tap. |
| Exit while paused | Back/Esc | Closes the app right away. |
| Exit while counting | Back/Esc, then **Yes** | **No** keeps the session open. The timer keeps counting behind the dialog. |
| End a hold | Any button, tap or swipe | Stops the repeating alert and does nothing else. See [Hold at reset](#hold-at-reset). |

Selecting a direction that is already active leaves the running/paused state alone. To start or resume a paused timer in the same direction, use Select or tap. In the Garmin simulator's device profiles, the Menu action is a hold on **Up/Menu** on fēnix 7 Pro, the **lower right button** on Venu Sq, and the **upper right button** on Venu Sq 2. On touch devices that expose no Menu button (**vivoactive 6**, **Venu 4 41 mm / 45 mm**, **Venu X1**), a **long press on the screen** opens Settings.

Counting only ever starts or restarts with **Select/Enter** or a tap. **Up/Down** and swipes only change the direction - they never start counting, whether the timer is currently paused or running.

### Reading the display

```text
              14:08:52           watch clock
            From: 30 to: 0       range in seconds
                00:17            current counter in minutes:seconds
              Count Down         direction or Paused
        [↓] [reset] [1]  [vibrate]
```

This sketch shows the rectangular Venu Sq layout. The clock and range are blue, and the large timer is yellow. Below the direction text, read the icons from left to right: direction, reset/mirrored mode, repetition, then alert settings. On the round fēnix targets, direction and repetition flank the status text; the lower row shows the speaker, reset/mirror symbol, and vibration indicator.

A red slash means that alert is switched off in the app. The speaker appears only on devices that support tones; the Venu Sq and Sq 2 show just the vibration indicator for alerts.

### Settings

| Menu label | Choices | Effect |
| --- | --- | --- |
| **Count Interval** | `00:01`–`59:59` | Pick minutes and seconds. The row shows the current value. The minimum is one second; values below that clamp to `00:01`. Confirm to store the target, or cancel to keep the previous value. |
| **Count Direction** | Count Up / Count Down | Changes the direction and keeps the current value. The timer stays paused until you start counting. |
| **Count Type** | Reset / Mirrored | In repeated mode, either jump back to the starting endpoint or reverse direction at the endpoint just reached. |
| **Repetition** | One Time / Repeated | Stop after one endpoint or keep running. In One Time mode, Count Type has no effect. |
| **Beep** | On / Off | Enables an endpoint tone. The menu shows this toggle only when `Attention has :playTone`. Both Venu Sq targets omit it. |
| **Vibrate** | On / Off | Enables the endpoint vibration pattern on watches that support vibration. Independent of Beep. |
| **Hold at Reset** | On / Off | At zero or the target, keeps alerting until you press a button or the maximum hold time ends. |
| **Max Hold Time** | `00:01`–`59:59` | The longest a hold can last. |
| **Power Saver** | On / Off | Redraws the screen every five seconds instead of every second. |
| **Version** | None | Shows the app version. Selecting it does nothing. |

Beep and Vibrate default to **On**. Hold at Reset and Power Saver default to **Off**, with a maximum hold of 10 seconds. For a silent timer on a tone-capable watch, turn both off. On a Venu Sq or Venu Sq 2, turning Vibrate off silences the endpoint alert.

## Timer behavior

Up counts toward the configured interval. Down counts toward zero. Each running tick advances the counter by one second and checks the endpoint **on that same tick**. Pausing freezes the counter while the watch clock continues to update.

| At the endpoint | One Time | Repeated + Reset | Repeated + Mirrored |
| --- | --- | --- | --- |
| Up reaches the target | Alert and pause at target | Alert, show target for one tick, then reset to zero | Alert and start counting down from target |
| Down reaches zero | Alert and pause at zero | Alert, show zero for one tick, then reload the target | Alert and start counting up from zero |

Here is the **displayed counter in seconds** for three timers that all start counting down from three. In Reset mode the counter reaches zero, alerts, and holds zero for one full tick before reloading, so the endpoint value is visible on screen.

| Seconds since start | 0 | 1 | 2 | 3 | 4 | 5 | 6 |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| One Time | 3 | 2 | 1 | **0** | 0 | 0 | 0 |
| Repeated + Reset | 3 | 2 | 1 | **0** | 3 | 2 | 1 |
| Repeated + Mirrored | 3 | 2 | 1 | **0** | 1 | 2 | **3** |

**Bold** marks an endpoint event. At the upper endpoint the app requests `TONE_TIME_ALERT` and two 200 ms vibration pulses separated by 400 ms. At zero it requests `TONE_INTERVAL_ALERT` and one 500 ms pulse. Each output is gated by its own preference and device capability.

### Hold at reset

With **Hold at Reset** on, the counter stays at the endpoint, the status reads **Hold**, and the alert repeats every two seconds. The hold ends on any button, tap or swipe, or after **Max Hold Time**. That press only ends the hold. Repeated timers then carry on by themselves; One Time timers stay paused at the endpoint.

### Reset counter

The flag and number at the bottom of the round layout, or at the end of the icon row on rectangular watches, show how many times the counter has reached zero or the target. Mirrored mode counts both ends. The number starts at zero on every launch and when the Count Interval changes.

### Power saver

With **Power Saver** on, the timer still advances every second and alerts fire on time. Only drawing is reduced: a running counter is drawn at multiples of five seconds and at every endpoint, and a paused screen refreshes its clock every five seconds. Button presses always redraw at once.

### Starting values and edge cases

- The app launches paused at the start of the saved direction: zero for Count Up, the interval for Count Down.
- After a one-time timer finishes, Select restarts it from the start of its direction.
- Opening Settings pauses the timer without changing its value. Leaving Settings keeps the current value unless you changed the Count Interval, in which case the counter reloads to the new starting value. Changing Count Direction keeps the value. It always stays paused until you start it.
- The interval minimum is one second. Selecting `00:00` in the picker stores one second instead of zero, so repeated mode never collapses both endpoints to zero.

## Application design

The [manifest](manifest.xml) registers `CountUpDownApp` as a foreground watch app with minimum Connect IQ API **3.0.0**. Its entry point returns a view and a behavior delegate. The delegate owns timekeeping, input, and endpoint decisions. The view renders the values that the delegate supplies.

```mermaid
flowchart TD
    App["CountUpDownApp"] -->|creates| View["CountUpDownView"]
    App -->|creates| Delegate["CountUpDownDelegate"]
    Input["Keys, swipes and taps"] --> Delegate
    Tick["One-second timer"] --> Delegate
    Delegate -->|counter, direction and mode| View
    Delegate -->|endpoint feedback| Attention["Toybox.Attention"]
    Delegate -->|opens| Menu["Settings menu and time picker"]
    Menu -->|writes preferences| Settings["Settings"]
    Settings -->|interval and preferences| Delegate
    Layout["Layout XML and bitmaps"] --> View
```

### Launch, redraw, and exit

```mermaid
sequenceDiagram
    participant OS as Connect IQ
    participant App as CountUpDownApp
    participant Pref as Settings
    participant Ctrl as CountUpDownDelegate
    participant UI as CountUpDownView
    OS->>App: onStart
    App->>Pref: loadSettings
    OS->>App: getInitialView
    App->>UI: Create view
    App->>Ctrl: Create delegate
    Ctrl->>Pref: Read direction, modes and interval
    Ctrl->>Ctrl: Start repeating 1000 ms callback
    OS->>UI: onLayout
    loop Each tick while the timer screen is active
        opt Counting
            Ctrl->>Ctrl: Advance one second and handle endpoint
        end
        Ctrl->>UI: Update range, counter and indicators
        Ctrl->>OS: Request redraw
        OS->>UI: onUpdate
    end
    opt Back while paused, or confirmed while counting
        Ctrl->>OS: System.exit
        OS->>App: onStop
    end
```

The app advances an integer once per timer callback. It does not record a start timestamp or restore elapsed time across launches. On redraw, the view reads the watch clock separately, formats the counter as `MM:SS`, draws the layout labels, then overlays the selected icons.

### What survives a restart?

| Data | Where it lives | When it is saved or restored |
| --- | --- | --- |
| All settings | Application storage, with defaults in application properties | Saved the moment they change, including direction changes made with Up/Down. `onStart()` reads them into memory. Mirrored mode's automatic reversals are not saved, so the next launch uses the direction you chose. |
| Counter value, reset counter and running/paused flag | Delegate memory | A new session starts paused, with the reset counter at zero. |

The [property resource](resources/properties/properties.xml) declares the defaults for a fresh install: 30 seconds, Count Up, Repeated, and Reset.

### Source map

| File | Responsibility |
| --- | --- |
| [monkey.jungle](monkey.jungle) and [manifest.xml](manifest.xml) | SDK project entry, app class, supported products, language, and permissions. |
| [CountUpDownApp.mc](source/CountUpDownApp.mc) | Lifecycle hooks, initial view/delegate construction, and accessors shared by the screens. |
| [CountUpDownDelegate.mc](source/CountUpDownDelegate.mc) | One-second timer, input mapping, state transitions, endpoint alerts, settings menu construction, and exit flow. |
| [CountUpDownView.mc](source/CountUpDownView.mc) | Drawable lookup, clock and counter formatting, device-shape layout, and bitmap rendering. |
| [Settings.mc](source/Settings.mc) | Reads settings at launch and saves each change to storage. |
| [SettingsMenuDelegate.mc](source/SettingsMenu/SettingsMenuDelegate.mc) | Dispatches menu selections, writes toggles, and restarts the timer with the final settings when the menu closes. |
| [TimePicker.mc](source/SettingsMenu/TimePicker.mc) | Two numeric picker columns, a separator, and accept/cancel handling. Converts the selection to seconds. |
| [ConfirmationDialogDelegate.mc](source/ConfirmationDialog/ConfirmationDialogDelegate.mc) | Forwards the exit dialog response to the timer delegate. |
| [Utils.mc](source/Utils.mc) | Debug logging with optional line termination through separate methods. Release builds use empty implementations. |
| [Layout](resources/layouts/layout.xml), [bitmap definitions](resources/resources.xml), [strings](resources/strings/strings.xml) | Main-screen text elements, icon resource IDs, and shared UI text. |

## Build-and-test guide

### Supported targets

The launcher icon is shipped at each watch's native size. Sizes other than the 40×40 default live in a device-specific or common resource folder, so the compiler never rescales the icon. AMOLED models also get larger on-screen icons (direction arrows, repeat, count-type, speaker, and vibration) in that folder's `drawables/icons`, so they stay proportional to the higher-resolution display instead of looking undersized.

Watches that can use the same icons share one common folder, assigned per product in [monkey.jungle](monkey.jungle): `resources-common-416x416` serves the fēnix 8 43 mm and the fēnix 9 / 9 Pro 43 mm, and `resources-common-454x454` serves the fēnix 8 47 mm/51 mm and the fēnix 9 / 9 Pro 47 mm and 51 mm. The `devices.txt` file in each, and in the default `resources` folder, lists the watches and their relevant properties. To add a watch to a common folder, add its line to `monkey.jungle` and its entry to `devices.txt`; do not copy the folder.

#### Everyday / lifestyle

| Watch | SDK product ID | Launcher icon | Useful check |
| --- | --- | --- | --- |
| vívoactive 5 | `vivoactive5` | 56×56 | Round AMOLED, touch input |
| vívoactive 6 | `vivoactive6` | 54×54 | Round AMOLED, touch input |
| Venu 3 | `venu3` | 70×70 | Largest launcher icon in the project |
| Venu 3S | `venu3s` | 70×70 | Smaller body, same 70×70 icon as Venu 3 |
| Venu 4 41 mm | `venu441mm` | 54×54 | Smaller round AMOLED |
| Venu 4 45 mm | `venu445mm` | 65×65 | Round AMOLED |
| Venu X1 | `venux1` | 65×65 | Rectangular AMOLED, 448×486 |
| Venu Sq | `venusq` | 36×36 | Rectangular layout, touch input, vibration |
| Venu Sq 2 | `venusq2` | 40×40 | Status text above the icon row, vibration, Beep hidden |

#### Running

| Watch | SDK product ID | Launcher icon | Useful check |
| --- | --- | --- | --- |
| Forerunner 165 | `fr165` | 54×54 | Round AMOLED |
| Forerunner 165 Music | `fr165m` | 54×54 | Same layout as the 165 |
| Forerunner 255 / 255 Music | `fr255`, `fr255m` | 40×40 | Memory-in-pixel display, button input |
| Forerunner 255S / 255S Music | `fr255s`, `fr255sm` | 40×40 | Smallest round target, 218×218 |
| Forerunner 265 | `fr265` | 60×60 | Round AMOLED, 416×416 |
| Forerunner 265S | `fr265s` | 60×60 | Smaller round AMOLED, 360×360 |
| Forerunner 570 42 mm | `fr57042mm` | 54×54 | Round AMOLED, 390×390 |
| Forerunner 570 47 mm | `fr57047mm` | 65×65 | Round AMOLED, 454×454 |
| Forerunner 955 | `fr955` | 40×40 | Memory-in-pixel display |
| Forerunner 965 | `fr965` | 65×65 | Round AMOLED |
| Forerunner 970 | `fr970` | 65×65 | Round AMOLED |

#### Outdoor / premium

| Watch | SDK product ID | Launcher icon | Useful check |
| --- | --- | --- | --- |
| fēnix E | `fenixe` | 60×60 | Round AMOLED, 416×416 |
| Enduro 3 | `enduro3` | 40×40 | Memory-in-pixel display, 280×280 |
| fēnix 7 | `fenix7` | 40×40 | Round layout and button input |
| fēnix 7 Pro | `fenix7pro` | 40×40 | Beep toggle and both endpoint tones |
| fēnix 7 Pro (no Wi-Fi) | `fenix7pronowifi` | 40×40 | Model-specific build |
| fēnix 7S | `fenix7s` | 40×40 | Smaller round layout |
| fēnix 7X | `fenix7x` | 40×40 | Larger round layout |
| fēnix 8 43mm | `fenix843mm` | 60×60 | AMOLED, 60×60 launcher icon |
| fēnix 8 47mm/51mm | `fenix847mm` | 65×65 | AMOLED, 65×65 launcher icon |
| fēnix 8 Pro | `fenix8pro47mm` | 65×65 | AMOLED, 65×65 launcher icon |
| fēnix 8 Solar 47mm | `fenix8solar47mm` | 40×40 | Solar/MIP display |
| fēnix 8 Solar 51mm | `fenix8solar51mm` | 40×40 | Solar/MIP display |
| fēnix 9 43mm | `fenix943mm` | 60×60 | Round AMOLED, 416×416 |
| fēnix 9 47mm/51mm | `fenix947mm` | 65×65 | Round AMOLED, 454×454 |
| fēnix 9 Pro 43mm | `fenix9pro43mm` | 60×60 | Round AMOLED, 416×416 |
| fēnix 9 Pro 47mm | `fenix9pro47mm` | 65×65 | Round AMOLED, 454×454 |
| fēnix 9 Pro 51mm | `fenix9pro51mm` | 65×65 | Round AMOLED, 466×466, the only target of this size |
| fēnix 9 Pro Solar 47mm | `fenix9prosolar47mm` | 40×40 | Solar/MIP display, 260×260 |
| fēnix 9 Pro Solar 51mm | `fenix9prosolar51mm` | 40×40 | Solar/MIP display, 280×280 |

The fēnix 5 and fēnix 6 families are **not** in the manifest: current SDK releases no longer ship their device profiles, and listing unrecognized IDs makes **Export Project** fail with "Device ids … are not recognized". Their product IDs are preserved in [`manifest.xml.bak`](manifest.xml.bak) so a separate legacy branch can build them with an older SDK. fēnix 3, fēnix 3 HR, and fēnix Chronos are also absent — they are Connect IQ 1.4 devices, below the manifest's `minApiLevel` of 3.0.0, and the Settings screen depends on `WatchUi.Menu2`, which needs API 3.1.

### Run in the simulator or on a watch

1. Install Garmin's Connect IQ SDK Manager, an SDK, the target's device profile, and the Monkey C extension for VS Code. Configure a developer signing key and run **Monkey C: Verify Installation**. [Garmin setup guide](https://developer.garmin.com/connect-iq/connect-iq-basics/getting-started/)
2. Open the folder containing `monkey.jungle`, open a Monkey C source file, and use **Run → Start Debugging**. Choose a product ID from the table. For layout and capability testing, try both `venusq2` and `fenix7pro`. [Monkey C extension guide](https://developer.garmin.com/connect-iq/reference-guides/visual-studio-code-extension/)
3. For a physical watch, use **Monkey C: Build for Device**, choose the matching product, and copy the resulting `.prg` to the watch's `GARMIN/APPS` directory. Disconnect the device and open CountUpDown from its apps. [Garmin sideloading instructions](https://developer.garmin.com/connect-iq/connect-iq-basics/your-first-app/)

For a command-line debug build, run this from the repository root with the SDK's `bin` directory on your `PATH`. Set `GARMIN_DEVELOPER_KEY` to the path of your DER signing key. Start the Connect IQ simulator before running `monkeydo`.

```sh
mkdir -p build/venusq2
monkeyc -f monkey.jungle -d venusq2 -y "$GARMIN_DEVELOPER_KEY" -o build/venusq2/CountUpDown.prg
monkeydo build/venusq2/CountUpDown.prg venusq2
```

Add `-r` to `monkeyc` for a release build. In debug builds, `Utils.log(message)` prints a line and `Utils.logWithNewline(message, false)` prints a fragment. Release builds skip the print operations. Expressions passed as log arguments can still incur work, including string construction inside the one-second callback.

### Change the app version

Set `version` on `<iq:application>` in `manifest.xml`, then run this from the repository root before building:

```sh
python3 tools/sync_version.py
```

Connect IQ apps cannot read their own manifest, so the script copies the version into `resources/strings/version.xml`, which **Settings > Version** shows. Do not edit that file by hand.

### Manual checks

The repository has no automated timer test suite. Set the interval to three seconds, press Back from Settings, then Select or tap to start each run.

| Check | Action | Expected result |
| --- | --- | --- |
| Pause and resume | Start a countdown, pause at two, wait, then resume | The counter holds at two while the clock advances; the next running tick shows one. |
| Restart from Settings | Try both directions with a three-second interval. Wait in the picker before returning to Settings and pressing Back. | The timer stays paused until Select or a tap. Down shows three then two; Up shows zero then one. |
| Endpoints and modes | Try each row of the three-second chart above | The displayed values and endpoint alerts follow that row. |
| Direction change | During a longer countdown, switch to Up | The next tick increments the existing counter. |
| Independent alerts | On a tone-capable watch, try Beep only, Vibrate only, both, and neither | Each enabled output fires at the endpoint. Use a physical watch to check audible and tactile behavior. |
| Device-specific UI | Compare Settings and the main screen on Venu Sq 2 and fēnix 7 Pro | Venu Sq 2 omits Beep and places icons below the status text. fēnix 7 Pro offers Beep and uses the round layout. |
| Exit | Press Back while counting and answer No, then Yes. Relaunch and press Back while paused | No keeps the timer counting. While paused the app closes without asking. |
| Persistence | Change every setting, leave the app without the exit dialog, and relaunch | Every setting is kept, and the counter starts paused at the start of its direction. |
| Hold at reset | Turn it on with a five-second maximum. Let one hold time out and end the next with Back, Up, or a tap | The alert repeats until then. Any press only ends the hold; Back does not exit. |
| Reset counter | Run three intervals, then change the Count Interval | The number rises to three, then returns to zero. |
| Power saver | Turn it on and count down from 32 | The screen shows 30, 25, 20 and so on, and the alert at zero is on time. |

### References

The original project references Garmin SDK samples **Attention**, **ConfirmationDialog**, **MenuTest**, **Menu2Sample**, **Picker**, and **Timer**, and [V. Budnyi's videos](https://www.youtube.com/@vbudnyi).
