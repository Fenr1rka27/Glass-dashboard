/*
 * One magnifying slot in the dock: icon, hover glow, press squish,
 * launch bounce, attention wiggle and the running indicator.
 */
import QtQuick
import org.kde.kirigami as Kirigami
import org.kde.plasma.core as PlasmaCore

Item {
    id: slot

    // --- inputs -----------------------------------------------------------
    required property Item dock          // root representation (for mouse tracking)
    property alias iconSource: icon.source
    property string label: ""
    property string subLabel: ""
    property bool running: false
    property bool active: false
    property bool minimized: false
    property bool attention: false
    property int windowCount: 0

    signal clicked(var mouse)

    // --- geometry ---------------------------------------------------------
    width: dock.slotWidth
    height: dock.height
    z: iconScale            // bigger icons draw on top of their neighbours

    readonly property real centerX: {
        // depends on the pointer so it re-evaluates while hovering
        dock.pointerX;
        return slot.mapToItem(dock, slot.width / 2, 0).x;
    }
    readonly property real proximity: {
        if (!dock.hovering) return 0;
        // spread 0 = only the icon under the pointer pops up
        if (dock.magnifyRange <= 0) return mouse.containsMouse ? 1 : 0;
        const d = Math.abs(dock.pointerX - centerX) / (dock.slotWidth * dock.magnifyRange);
        const t = Math.max(0, 1 - d);
        return t * t * (3 - 2 * t);                    // smoothstep falloff
    }
    readonly property real targetScale: 1 + (dock.maxScale - 1) * proximity

    property real iconScale: targetScale
    readonly property var anim: dock.style.anim
    Behavior on iconScale {
        enabled: slot.anim.enabled
        // without "springy" it is a critically damped (no wobble) spring
        SpringAnimation {
            spring: (slot.anim.dockSpring ? slot.anim.dockStiffness : 8) * slot.anim.speed
            damping: slot.anim.dockSpring ? slot.anim.dockDamping : 1.0
            epsilon: 0.002
        }
    }

    property real pressScale: mouse.pressed && slot.anim.enabled ? slot.anim.dockSquish : 1
    Behavior on pressScale { NumberAnimation { duration: dock.style.dur(140); easing.type: Easing.OutBack } }

    property real bounceY: 0
    property real wiggle: 0

    // --- animations -------------------------------------------------------
    function bounce(times) {
        if (!dock.style.on("dockBounce")) return;
        bounceAnim.loops = Math.max(1, Math.min(times || 2, slot.anim.dockBounceCount));
        bounceAnim.restart();
    }

    SequentialAnimation {
        id: bounceAnim
        NumberAnimation { target: slot; property: "bounceY"; to: dock.iconSize * slot.anim.dockBounceHeight; duration: dock.style.dur(230); easing.type: Easing.OutQuad }
        NumberAnimation { target: slot; property: "bounceY"; to: 0; duration: dock.style.dur(420); easing.type: Easing.OutBounce }
    }

    SequentialAnimation {
        running: slot.attention && dock.style.on("dockWiggle")
        loops: Animation.Infinite
        onStopped: slot.wiggle = 0
        NumberAnimation { target: slot; property: "wiggle"; to: 9;  duration: dock.style.dur(70) }
        NumberAnimation { target: slot; property: "wiggle"; to: -9; duration: dock.style.dur(140) }
        NumberAnimation { target: slot; property: "wiggle"; to: 6;  duration: dock.style.dur(120) }
        NumberAnimation { target: slot; property: "wiggle"; to: 0;  duration: dock.style.dur(90) }
        PauseAnimation { duration: 1400 }
    }

    // --- visuals ----------------------------------------------------------
    // soft accent glow behind the hovered icon
    Rectangle {
        id: glow
        width: dock.iconSize * slot.iconScale + 10
        height: width
        radius: width * 0.3
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: dock.pad - 5 + slot.bounceY
        color: dock.accent
        opacity: mouse.containsMouse ? 0.18 : (slot.active ? 0.10 : 0)
        Behavior on opacity { NumberAnimation { duration: dock.style.dur(200) } }
    }

    Kirigami.Icon {
        id: icon
        width: dock.iconSize
        height: dock.iconSize
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: dock.pad
        active: mouse.containsMouse
        smooth: true

        transform: [
            Rotation {
                origin.x: icon.width / 2
                origin.y: icon.height
                angle: slot.wiggle
            },
            Scale {
                origin.x: icon.width / 2
                origin.y: icon.height
                xScale: slot.iconScale * (1 + (1 - slot.pressScale) * 0.5)   // squish: wider while shorter
                yScale: slot.iconScale * slot.pressScale
            },
            Translate { y: -slot.bounceY }
        ]
    }

    // running indicator: dot(s) for running, a pill for the focused app
    Row {
        visible: dock.indicatorStyle === 0
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: Math.max(3, dock.pad * 0.3)
        spacing: 3
        Repeater {
            model: slot.active ? 1 : Math.min(Math.max(slot.windowCount, slot.running ? 1 : 0), 3)
            delegate: Rectangle {
                height: 5
                width: slot.active ? 18 : 5
                radius: 2.5
                color: dock.ink
                opacity: slot.active ? 0.95 : (slot.minimized ? 0.3 : 0.65)
                Behavior on opacity { NumberAnimation { duration: dock.style.dur(200) } }
                Behavior on width { NumberAnimation { duration: dock.style.dur(260); easing.type: Easing.OutBack } }
            }
        }
    }

    // "line" style: a slim bar that widens for the focused app
    Rectangle {
        visible: dock.indicatorStyle === 1 && slot.running
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: Math.max(3, dock.pad * 0.3)
        height: 3
        radius: 1.5
        width: slot.active ? dock.iconSize * 0.8 : dock.iconSize * 0.35
        color: slot.active ? dock.accent : dock.ink
        opacity: slot.minimized ? 0.3 : 0.85
        Behavior on width { NumberAnimation { duration: dock.style.dur(260); easing.type: Easing.OutCubic } }
        Behavior on color { ColorAnimation { duration: dock.style.dur(200) } }
    }

    PlasmaCore.ToolTipArea {
        anchors.fill: parent
        mainText: slot.label
        subText: slot.subLabel
        location: PlasmaCore.Types.BottomEdge
        interactive: false

        MouseArea {
            id: mouse
            anchors.fill: parent
            hoverEnabled: true
            acceptedButtons: Qt.LeftButton | Qt.MiddleButton | Qt.RightButton
            onClicked: mouse => slot.clicked(mouse)
        }
    }
}
