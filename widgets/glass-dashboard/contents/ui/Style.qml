import QtQuick
import org.kde.kirigami as Kirigami
import org.kde.plasma.plasmoid

// Resolved look-and-feel values shared by every section.
// Each file creates its own `Style { id: pal }`.
Item {
    visible: false

    readonly property var cfg: Plasmoid.configuration

    // Colors: follow Plasma unless the user picked their own.
    readonly property color accent: cfg.useCustomAccent ? cfg.accentColor : Kirigami.Theme.highlightColor
    // 0 = Icy frost (light), 1 = Dark glass
    readonly property bool icy: cfg.cardStyle !== 1
    function mix(a, b, t) {
        return Qt.rgba(a.r + (b.r - a.r) * t, a.g + (b.g - a.g) * t, a.b + (b.b - a.b) * t, 1);
    }
    readonly property color deep: Qt.rgba(0.04, 0.09, 0.15, 1)
    readonly property color text: cfg.useCustomText ? cfg.textColor : (icy ? mix(accent, deep, 0.82) : "white")
    readonly property color tint: icy ? mix(Qt.rgba(1, 1, 1, 1), accent, 0.14) : cfg.glassTint
    readonly property color border: icy ? Qt.rgba(1, 1, 1, 0.6) : Qt.rgba(1, 1, 1, 0.14)
    readonly property color track: Qt.rgba(text.r, text.g, text.b, 0.12)
    readonly property color chip: icy ? Qt.rgba(1, 1, 1, 0.45) : Qt.rgba(1, 1, 1, 0.08)
    readonly property color eqTop: cfg.useCustomEqColors ? cfg.eqColorTop : Qt.lighter(accent, 1.6)
    readonly property color eqBottom: cfg.useCustomEqColors ? cfg.eqColorBottom : accent

    // Sizes
    readonly property real scale: Math.max(0.5, cfg.uiScale / 100)
    readonly property real unit: Kirigami.Units.gridUnit * scale
    readonly property real clockScale: Math.max(0.3, cfg.clockScale / 100)
    readonly property real artScale: Math.max(0.3, cfg.artScale / 100)

    // Fonts
    readonly property string font: cfg.fontFamily ? cfg.fontFamily : Kirigami.Theme.defaultFont.family
    readonly property string clockFont: cfg.clockFontFamily ? cfg.clockFontFamily : font
    readonly property int clockWeight: [Font.Light, Font.Normal, Font.DemiBold, Font.Bold][Math.max(0, Math.min(3, cfg.clockWeight))]

    // Glow
    readonly property bool glow: cfg.glowEnabled
    readonly property real glowStrength: Math.max(0.05, cfg.glowStrength / 100)
    readonly property bool glowBars: glow && cfg.glowBars
    readonly property bool glowText: glow && cfg.glowText
    readonly property bool glowBorder: glow && cfg.glowBorder
}
