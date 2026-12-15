import QtQuick
import org.kde.kirigami as Kirigami
import org.kde.plasma.plasmoid

// Resolved look-and-feel values shared by every section.
// Each file creates its own `Style { id: style }`.
Item {
    visible: false

    readonly property var cfg: Plasmoid.configuration

    // Colors: follow Plasma unless the user picked their own.
    readonly property color accent: cfg.useCustomAccent ? cfg.accentColor : Kirigami.Theme.highlightColor
    readonly property color text: cfg.useCustomText ? cfg.textColor : "white"
    readonly property color tint: cfg.glassTint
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
