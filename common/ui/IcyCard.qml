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

    // ---- animations: intro (fade + rise) and hover lift --------------------
    // plain value, not a binding: a binding would snap back to 0 (invisible)
    // whenever the animation settings change
    property real introProgress: 1
    opacity: introProgress
    transform: [
        Translate { y: (1 - card.introProgress) * pal.unit * 0.8 },
        Scale {
            origin.x: card.width / 2
            origin.y: card.height / 2
            xScale: card.liftScale
            yScale: card.liftScale
        }
    ]
    property real liftScale: hover.hovered && pal.on("cardHover") ? 1.012 : 1
    Behavior on liftScale { NumberAnimation { duration: pal.dur(220); easing.type: Easing.OutCubic } }
    HoverHandler { id: hover }
    Component.onCompleted: {
        if (pal.on("cardIntro")) {
            introProgress = 0;
            introAnim.start();
        }
    }
    NumberAnimation {
        id: introAnim
        target: card; property: "introProgress"; from: 0; to: 1
        onStopped: card.introProgress = 1
        duration: Math.max(1, pal.dur(520)); easing.type: Easing.OutCubic
    }

    Layout.minimumWidth: pal.unit * 4
    Layout.minimumHeight: pal.unit * 4
    Layout.preferredWidth: pal.unit * preferredW
    Layout.preferredHeight: pal.unit * preferredH

    Rectangle {
        id: bg
        anchors.fill: parent
        radius: pal.radius
        color: pal.surface
        border.width: pal.theme.borderOpacity > 0 ? 1 : 0
        border.color: pal.border
        layer.enabled: pal.shadowOpacity > 0
        layer.effect: MultiEffect {
            shadowEnabled: true
            shadowColor: pal.shadowColor
            shadowOpacity: pal.shadowOpacity
            shadowBlur: 0.9
            shadowVerticalOffset: 3
        }
    }
    // Frost shine at the top
    Rectangle {
        anchors.fill: bg
        radius: bg.radius
        visible: pal.sheen > 0
        gradient: Gradient {
            GradientStop { position: 0.0; color: Qt.rgba(1, 1, 1, pal.sheen) }
            GradientStop { position: 0.5; color: Qt.rgba(1, 1, 1, 0.0) }
        }
    }
    // Faint accent glow at the bottom
    Rectangle {
        anchors.fill: bg
        radius: bg.radius
        visible: pal.glow > 0
        gradient: Gradient {
            GradientStop { position: 0.65; color: "transparent" }
            GradientStop { position: 1.0; color: pal.alpha(pal.accent, pal.glow) }
        }
    }

    Item {
        id: inner
        anchors.fill: parent
        anchors.margins: card.padding
    }
}
