import Toybox.Lang;
using Toybox.Application.Storage;
using Toybox.Application.Properties;

//! User preferences.
//!
//! Every change is written to Storage right away, so it survives however the app
//! closes. Reads come from an in-memory copy, because the one-second callback uses
//! them. A preference the user never changed falls back to its default in
//! resources/properties/properties.xml.
class Settings {
    private static var cache as Dictionary = {};

    //! Read every preference once at launch.
    static function loadSettings() {
        cache = {};
        load("countInterval", 30);
        load("countDirectionUp", true);
        load("countTypeMirrored", false);
        load("countRepetitionMode", true);
        load("beepEnabled", true);
        load("vibrateEnabled", true);
        load("holdAtReset", false);
        load("holdMaxSeconds", 10);
        load("powerSaver", false);
    }

    //! Storage holds what the user chose. Version 1.0 kept Beep and Vibrate only in
    //! Properties, and could leave null there for the others after a fresh install.
    private static function load(key, fallback) {
        var value = Storage.getValue(key);
        if (value == null) {
            value = Properties.getValue(key);
        }
        cache[key] = (value != null) ? value : fallback;
    }

    private static function store(key, value) {
        cache[key] = value;
        Storage.setValue(key, value);
    }

    // The shortest interval and the shortest hold are both one second.
    private static function atLeastOne(seconds) {
        return (seconds < 1) ? 1 : seconds;
    }

    // Count interval (seconds)
    static function getInterval() {
        return atLeastOne(cache["countInterval"]);
    }

    static function setInterval(seconds) {
        store("countInterval", atLeastOne(seconds));
    }

    // Count direction the user chose: true = Count Up, false = Count Down.
    // Mirrored mode's automatic reversals are not stored here.
    static function getCountingUp() {
        return cache["countDirectionUp"];
    }

    static function setCountingUp(enabled) {
        store("countDirectionUp", enabled);
    }

    // true = Repeated, false = One Time
    static function getRepeated() {
        return cache["countRepetitionMode"];
    }

    static function setRepeated(enabled) {
        store("countRepetitionMode", enabled);
    }

    // Count type: true = Mirrored, false = Reset
    static function getMirrored() {
        return cache["countTypeMirrored"];
    }

    static function setMirrored(enabled) {
        store("countTypeMirrored", enabled);
    }

    static function getBeepEnabled() {
        return cache["beepEnabled"];
    }

    static function setBeepEnabled(enabled) {
        store("beepEnabled", enabled);
    }

    static function getVibrateEnabled() {
        return cache["vibrateEnabled"];
    }

    static function setVibrateEnabled(enabled) {
        store("vibrateEnabled", enabled);
    }

    // Keep alerting at 0 or the target until a button press or the maximum hold time
    static function getHoldAtReset() {
        return cache["holdAtReset"];
    }

    static function setHoldAtReset(enabled) {
        store("holdAtReset", enabled);
    }

    // Maximum hold time (seconds)
    static function getHoldMaxSeconds() {
        return atLeastOne(cache["holdMaxSeconds"]);
    }

    static function setHoldMaxSeconds(seconds) {
        store("holdMaxSeconds", atLeastOne(seconds));
    }

    // Redraw every five seconds instead of every second
    static function getPowerSaver() {
        return cache["powerSaver"];
    }

    static function setPowerSaver(enabled) {
        store("powerSaver", enabled);
    }
}
