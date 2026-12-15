import QtQuick
import QtQuick.Layouts
import QtQuick.Effects

// Frosted card used as the fullRepresentation of most Icy widgets.
// Put the widget's content inside it; preferredW/H are in grid units.
Item {
    id: card

    default property alias content: inner.data
    property real preferredW: 14
    property real preferredH: 8
    // Content unit that grows/shrinks with the widget, so a resized tile
    // scales its contents instead of leaving empty space.
    readonly property real fit: Math.max(0.7, Math.min(2.5,
        Math.min(width / (preferredW * pal.unit), height / (preferredH * pal.unit))))
    readonly property real u: pal.unit * (isFinite(fit) && fit > 0 ? fit : 1)
    property real padding: u * 0.9

    IcyStyle { id: pal }

    Layout.minimumWidth: pal.unit * 4
    Layout.minimumHeight: pal.unit * 4
    Layout.preferredWidth: pal.unit * preferredW
    Layout.preferredHeight: pal.unit * preferredH

    Rectangle {
        id: bg
        anchors.fill: parent
        radius: pal.radius
        color: pal.surface
        border.width: 1
        border.color: pal.border
        layer.enabled: pal.cfg.showShadow
        layer.effect: MultiEffect {
            shadowEnabled: true
            shadowColor: "black"
            shadowOpacity: pal.shadowOpacity
            shadowBlur: 0.9
            shadowVerticalOffset: 3
        }
    }
    // Frost shine at the top
    Rectangle {
        anchors.fill: bg
        radius: bg.radius
        visible: pal.cfg.showSheen
        gradient: Gradient {
            GradientStop { position: 0.0; color: Qt.rgba(1, 1, 1, pal.icy ? 0.32 : 0.10) }
            GradientStop { position: 0.5; color: Qt.rgba(1, 1, 1, 0.0) }
        }
    }
    // Faint accent glow at the bottom
    Rectangle {
        anchors.fill: bg
        radius: bg.radius
        visible: pal.cfg.showSheen
        gradient: Gradient {
            GradientStop { position: 0.65; color: "transparent" }
            GradientStop { position: 1.0; color: pal.alpha(pal.accent, 0.14) }
        }
    }

    Item {
        id: inner
        anchors.fill: parent
        anchors.margins: card.padding
    }
}
