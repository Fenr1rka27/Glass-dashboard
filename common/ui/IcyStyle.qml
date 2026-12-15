import QtQuick
import org.kde.kirigami as Kirigami
import org.kde.plasma.plasmoid

// Shared palette for the Icy widgets. Each file creates its own `IcyStyle { id: pal }`.
// The accent follows Plasma (so "accent from wallpaper" / Material You recolors everything)
// unless a custom accent is set.
Item {
    visible: false

    readonly property var cfg: Plasmoid.configuration

    function mix(a, b, t) {
        return Qt.rgba(a.r + (b.r - a.r) * t, a.g + (b.g - a.g) * t, a.b + (b.b - a.b) * t, 1);
    }
    function alpha(c, a) {
        return Qt.rgba(c.r, c.g, c.b, a);
    }

    // 0 = Icy frost (light), 1 = Dark glass
    readonly property bool icy: cfg.cardStyle !== 1

    readonly property color accent: cfg.useCustomAccent ? cfg.accentColor : Kirigami.Theme.highlightColor
    readonly property color white: Qt.rgba(1, 1, 1, 1)
    readonly property color deep: Qt.rgba(0.04, 0.09, 0.15, 1)
    readonly property color night: Qt.rgba(0.06, 0.08, 0.12, 1)

    readonly property color text: cfg.useCustomText ? cfg.textColor : (icy ? mix(accent, deep, 0.82) : white)
    readonly property color subtext: alpha(text, 0.62)
    readonly property color faint: alpha(text, 0.35)

    readonly property real surfaceOpacity: Math.max(0, Math.min(1, cfg.cardOpacity / 100))
    readonly property color surface: icy ? alpha(mix(white, accent, 0.14), surfaceOpacity)
                                         : alpha(mix(night, accent, 0.08), surfaceOpacity)
    readonly property color border: icy ? Qt.rgba(1, 1, 1, 0.6) : Qt.rgba(1, 1, 1, 0.14)
    readonly property color chip: icy ? Qt.rgba(1, 1, 1, 0.45) : Qt.rgba(1, 1, 1, 0.08)
    readonly property color chipHover: icy ? Qt.rgba(1, 1, 1, 0.72) : Qt.rgba(1, 1, 1, 0.16)
    readonly property color chipBorder: icy ? Qt.rgba(1, 1, 1, 0.55) : Qt.rgba(1, 1, 1, 0.08)
    readonly property color track: alpha(text, 0.12)
    readonly property color primary: icy ? mix(accent, deep, 0.15) : accent
    readonly property color primaryText: "white"
    readonly property real shadowOpacity: icy ? 0.18 : 0.35

    readonly property real scale: Math.max(0.5, cfg.uiScale / 100)
    readonly property real unit: Kirigami.Units.gridUnit * scale
    readonly property real radius: cfg.cornerRadius * scale
    readonly property string font: cfg.fontFamily ? cfg.fontFamily : Kirigami.Theme.defaultFont.family
}
