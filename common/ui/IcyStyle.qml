import QtQuick
import org.kde.kirigami as Kirigami
import org.kde.plasma.plasmoid
import "themes.js" as Themes
import "anims.js" as Anims

// Shared palette for the Icy widgets. Each file creates its own `IcyStyle { id: pal }`;
// the widget's root one sets `syncTheme: true` so it follows the shared theme file.
// Every colour comes from the active theme (see themes.js). An "auto" accent follows
// Plasma, so "accent from wallpaper" / Material You still recolours everything.
Item {
    visible: false

    property bool syncTheme: false
    Loader { active: syncTheme; source: "ThemeSync.qml" }

    readonly property var cfg: Plasmoid.configuration
    readonly property var theme: Themes.effective(cfg.themeSource, cfg.themeCache, cfg.themeLocal, cfg.cardStyle)

    function mix(a, b, t) {
        a = toColor(a); b = toColor(b);
        return Qt.rgba(a.r + (b.r - a.r) * t, a.g + (b.g - a.g) * t, a.b + (b.b - a.b) * t, 1);
    }
    function alpha(c, a) {
        c = toColor(c);
        return Qt.rgba(c.r, c.g, c.b, a);
    }
    function toColor(c) {
        return typeof c === "string" ? Qt.tint(c, "transparent") : c;
    }
    function luminance(c) {
        c = toColor(c);
        return 0.2126 * c.r + 0.7152 * c.g + 0.0722 * c.b;
    }

    readonly property bool dark: theme.dark
    readonly property bool icy: !dark            // kept for older widget code

    readonly property color white: Qt.rgba(1, 1, 1, 1)
    readonly property color deep: Qt.rgba(0.04, 0.09, 0.15, 1)

    readonly property color accent: theme.accent === "auto" ? Kirigami.Theme.highlightColor : toColor(theme.accent)
    readonly property color text: theme.text === "auto" ? (dark ? mix(white, accent, 0.06) : mix(accent, deep, 0.82))
                                                         : toColor(theme.text)
    readonly property color subtext: alpha(text, 0.62)
    readonly property color faint: alpha(text, 0.35)

    readonly property real surfaceOpacity: theme.surfaceOpacity
    readonly property color surface: alpha(mix(theme.surface, accent, theme.accentTint), surfaceOpacity)
    readonly property color border: alpha(theme.border, theme.borderOpacity)
    readonly property color chip: alpha(theme.chip, theme.chipOpacity)
    readonly property color chipHover: alpha(theme.chip, Math.min(1, theme.chipOpacity + (dark ? 0.08 : 0.27)))
    readonly property color chipBorder: alpha(theme.border, theme.borderOpacity * 0.9)
    readonly property color track: alpha(text, 0.12)
    readonly property color primary: theme.primary === "auto" ? (dark ? accent : mix(accent, deep, 0.15)) : toColor(theme.primary)
    readonly property color primaryText: luminance(primary) > 0.6 ? deep : "white"
    readonly property color shadowColor: toColor(theme.shadow)
    readonly property real shadowOpacity: cfg.showShadow ? theme.shadowOpacity : 0
    readonly property real sheen: cfg.showSheen ? theme.sheen : 0
    readonly property real glow: cfg.showSheen ? theme.glow : 0

    // ---- animations (shared animations.json) -------------------------------
    readonly property var anim: Anims.parse(cfg.animCache)
    // duration scaled by the global speed; 0 when animations are off
    function dur(ms) { return anim.enabled ? Math.round(ms / anim.speed) : 0 }
    // is a given animation switched on?
    function on(name) { return anim.enabled && anim[name] === true }

    readonly property real scale: Math.max(0.5, cfg.uiScale / 100)
    readonly property real unit: Kirigami.Units.gridUnit * scale
    readonly property real radius: theme.radius * scale
    readonly property string font: theme.font ? theme.font : Kirigami.Theme.defaultFont.family
}
