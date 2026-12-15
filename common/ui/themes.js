.pragma library

// Theme definitions for the Icy / Glass widgets.
//
// A theme is a plain object; every key is optional and falls back to DEFAULTS.
// Colour values are "#rrggbb" strings, or "auto" where noted:
//   accent  "auto" = follow the Plasma accent (e.g. "accent from wallpaper")
//   text    "auto" = derived from accent + light/dark
//   primary "auto" = derived from accent (filled buttons, highlights)
//
// To add a theme later, append an object to PRESETS. Users can share themes as
// a "GW1:..." code (see encode/decode), and the shared theme every widget
// follows lives in ~/.config/glass-widgets/theme.json.

var VERSION = 1;
var CODE_PREFIX = "GW1:";
var SHARED_DIR = "$HOME/.config/glass-widgets";
var SHARED_FILE = SHARED_DIR + "/theme.json";

var DEFAULTS = {
    id: "custom",
    name: "Custom",
    dark: false,
    surface: "#ffffff",      // card background colour
    surfaceOpacity: 0.60,    // 0..1
    accentTint: 0.14,        // how much accent is mixed into the background, 0..1
    accent: "auto",
    text: "auto",
    primary: "auto",
    border: "#ffffff",
    borderOpacity: 0.60,
    chip: "#ffffff",         // round buttons, chips, tiles inside cards
    chipOpacity: 0.45,
    shadow: "#000000",
    shadowOpacity: 0.18,     // 0 = no shadow
    sheen: 0.32,             // top shine strength, 0 = none
    glow: 0.14,              // accent glow at the bottom of cards, 0 = none
    radius: 24,              // px at 100% size
    font: ""                 // "" = system font
};

var PRESETS = [
    { id: "icy", name: "Icy" },
    { id: "dark-glass", name: "Dark Glass", dark: true,
      surface: "#0f121a", surfaceOpacity: 0.55, accentTint: 0.08,
      border: "#ffffff", borderOpacity: 0.14, chip: "#ffffff", chipOpacity: 0.08,
      shadowOpacity: 0.35, sheen: 0.10 },
    { id: "rose", name: "Rosé",
      surface: "#fff0f3", surfaceOpacity: 0.62, accentTint: 0.06, accent: "#e0708c",
      text: "#4a1d2a", border: "#ffffff", borderOpacity: 0.65, chip: "#ffffff", chipOpacity: 0.5 },
    { id: "matcha", name: "Matcha",
      surface: "#eef5e6", surfaceOpacity: 0.64, accentTint: 0.06, accent: "#78a152",
      text: "#22351a", border: "#ffffff", borderOpacity: 0.6, chip: "#ffffff", chipOpacity: 0.5 },
    { id: "sunset", name: "Sunset",
      surface: "#fff2e5", surfaceOpacity: 0.62, accentTint: 0.10, accent: "#ef8344",
      text: "#4a230f", border: "#ffe7d1", borderOpacity: 0.7, chip: "#ffffff", chipOpacity: 0.45, glow: 0.22 },
    { id: "nord", name: "Nord", dark: true,
      surface: "#2e3440", surfaceOpacity: 0.72, accentTint: 0.0, accent: "#88c0d0",
      text: "#eceff4", border: "#d8dee9", borderOpacity: 0.16, chip: "#d8dee9", chipOpacity: 0.10,
      shadowOpacity: 0.35, sheen: 0.06 },
    { id: "midnight", name: "Midnight Purple", dark: true,
      surface: "#17122b", surfaceOpacity: 0.66, accentTint: 0.06, accent: "#b48cff",
      text: "#ece6ff", border: "#b48cff", borderOpacity: 0.22, chip: "#ffffff", chipOpacity: 0.08,
      shadowOpacity: 0.4, sheen: 0.08, glow: 0.22 }
];

function copy(o) {
    return JSON.parse(JSON.stringify(o));
}

// Fill in every missing key from DEFAULTS and clamp numbers.
function normalize(t) {
    var out = copy(DEFAULTS);
    if (t && typeof t === "object") {
        for (var k in DEFAULTS) {
            if (t[k] !== undefined && t[k] !== null && typeof t[k] === typeof DEFAULTS[k])
                out[k] = t[k];
        }
    }
    var unit = ["surfaceOpacity", "accentTint", "borderOpacity", "chipOpacity", "shadowOpacity", "sheen", "glow"];
    for (var i = 0; i < unit.length; i++)
        out[unit[i]] = Math.max(0, Math.min(1, Number(out[unit[i]]) || 0));
    out.radius = Math.max(0, Math.min(80, Number(out.radius) || 0));
    return out;
}

function preset(id) {
    for (var i = 0; i < PRESETS.length; i++)
        if (PRESETS[i].id === id) return normalize(PRESETS[i]);
    return normalize(PRESETS[0]);
}

function parse(json) {
    if (!json) return null;
    try {
        var t = JSON.parse(json);
        return (t && typeof t === "object") ? normalize(t) : null;
    } catch (e) {
        return null;
    }
}

// JSON with non-ASCII escaped, so it survives base64 and shell quoting.
function toJson(t) {
    return JSON.stringify(normalize(t)).replace(/[\u0080-￿]/g, function (c) {
        return "\\u" + ("0000" + c.charCodeAt(0).toString(16)).slice(-4);
    });
}

function encode(t) {
    return CODE_PREFIX + Qt.btoa(toJson(t));
}

function decode(code) {
    var s = String(code || "").trim();
    if (s.indexOf(CODE_PREFIX) === 0) {
        try { return parse(Qt.atob(s.slice(CODE_PREFIX.length))); } catch (e) { return null; }
    }
    return parse(s);   // also accept raw JSON
}

// Shell command that writes `t` as the shared theme every widget follows.
function writeSharedCommand(t) {
    return "mkdir -p \"" + SHARED_DIR + "\" && printf %s '" + Qt.btoa(toJson(t)) +
           "' | base64 -d > \"" + SHARED_FILE + ".tmp\" && mv \"" + SHARED_FILE + ".tmp\" \"" + SHARED_FILE + "\"";
}

function readSharedCommand() {
    return "cat \"" + SHARED_FILE + "\" 2>/dev/null";
}

// The theme a widget should use right now.
//   source 0 = shared theme (cached copy of theme.json), 1 = this widget only
function effective(source, sharedJson, localJson, legacyCardStyle) {
    var t = source === 0 ? parse(sharedJson) : parse(localJson);
    if (t) return t;
    if (source !== 0) {
        var shared = parse(sharedJson);
        if (shared) return shared;
    }
    return preset(legacyCardStyle === 1 ? "dark-glass" : "icy");
}
