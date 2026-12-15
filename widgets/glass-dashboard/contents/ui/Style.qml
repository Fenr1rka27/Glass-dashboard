import QtQuick

// Glass Dashboard palette: the shared theme palette (IcyStyle, copied in from
// common/ at build time) plus the dashboard's own extras.
// Each file creates its own `Style { id: pal }`; main.qml's one sets syncTheme.
IcyStyle {
    // opaque background colour; main.qml applies the theme opacity itself
    readonly property color tint: mix(theme.surface, accent, theme.accentTint)
    readonly property color eqTop: cfg.useCustomEqColors ? cfg.eqColorTop : Qt.lighter(accent, 1.6)
    readonly property color eqBottom: cfg.useCustomEqColors ? cfg.eqColorBottom : accent

    // Sizes
    readonly property real clockScale: Math.max(0.3, cfg.clockScale / 100)
    readonly property real artScale: Math.max(0.3, cfg.artScale / 100)

    // Fonts
    readonly property string clockFont: cfg.clockFontFamily ? cfg.clockFontFamily : font
    readonly property int clockWeight: [Font.Light, Font.Normal, Font.DemiBold, Font.Bold][Math.max(0, Math.min(3, cfg.clockWeight))]

    // Glow
    readonly property bool glowOn: cfg.glowEnabled
    readonly property real glowStrength: Math.max(0.05, cfg.glowStrength / 100)
    readonly property bool glowBars: glowOn && cfg.glowBars
    readonly property bool glowText: glowOn && cfg.glowText
    readonly property bool glowBorder: glowOn && cfg.glowBorder
}
