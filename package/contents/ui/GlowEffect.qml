import QtQuick
import QtQuick.Effects

// Neon-style glow: a colored, centered shadow around whatever it's applied to.
MultiEffect {
    property color glowColor: "white"
    property real strength: 0.5

    shadowEnabled: true
    shadowColor: glowColor
    shadowBlur: Math.max(0.1, strength)
    shadowOpacity: 0.55 + 0.45 * strength
    shadowHorizontalOffset: 0
    shadowVerticalOffset: 0
    shadowScale: 1.0 + 0.03 * strength
    blurMax: 64
}
