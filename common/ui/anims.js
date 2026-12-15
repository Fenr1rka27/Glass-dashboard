.pragma library

// Animation settings shared by every widget. Lives in
// ~/.config/glass-widgets/animations.json and is edited by the Glass Settings app.
// Every key is optional and falls back to DEFAULTS.

var DEFAULTS = {
    enabled: true,          // master switch
    speed: 1.0,             // 0.25 .. 3, higher = faster

    // cards and buttons
    cardIntro: true,        // fade + rise when a widget appears
    cardHover: true,        // gentle lift when the pointer is over a card
    buttonPress: true,      // squish on press
    smoothBars: true,       // progress / usage bars glide to new values
    crossfade: true,        // photo frame crossfade

    // dock
    dockSpring: true,       // springy hover pop
    dockStiffness: 5.0,     // 1 .. 12
    dockDamping: 0.32,      // 0.1 .. 1 (1 = no wobble)
    dockBounce: true,       // bounce on launch
    dockBounceHeight: 0.5,  // fraction of icon size, 0.1 .. 1.2
    dockBounceCount: 3,     // 1 .. 6
    dockSquish: 0.86,       // icon height while pressed, 0.6 .. 1
    dockWiggle: true,       // wiggle when an app wants attention
    dockPop: true,          // icons pop in / out as apps open and close
    dockResize: true,       // dock width glides when apps are added
    clockFlip: true,        // dock clock digits slide in
    popupSlide: true        // search popup slides up
};

var RANGES = {
    speed: [0.25, 3], dockStiffness: [1, 12], dockDamping: [0.1, 1],
    dockBounceHeight: [0.1, 1.2], dockBounceCount: [1, 6], dockSquish: [0.6, 1]
};

function normalize(a) {
    var out = JSON.parse(JSON.stringify(DEFAULTS));
    if (a && typeof a === "object") {
        for (var k in DEFAULTS) {
            if (a[k] !== undefined && a[k] !== null && typeof a[k] === typeof DEFAULTS[k])
                out[k] = a[k];
        }
    }
    for (var r in RANGES)
        out[r] = Math.max(RANGES[r][0], Math.min(RANGES[r][1], Number(out[r])));
    out.dockBounceCount = Math.round(out.dockBounceCount);
    return out;
}

function parse(json) {
    if (!json) return normalize(null);
    try { return normalize(JSON.parse(json)); } catch (e) { return normalize(null); }
}
