import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import "../common/anims.js" as Anims

// Every animation of every widget, saved to ~/.config/glass-widgets/animations.json.
// Widgets pick changes up within a few seconds.
Kirigami.ScrollablePage {
    id: page
    title: "Animations"

    property var a: Anims.parse(backend.readShared("animations.json"))
    property var kwin: backend.kwinState()
    readonly property bool glassInstalled: backend.glassEffectsInstalled()
    // cached tunables of the Glass Motion effects: id -> {key: value}
    property var fx: ({
        glassmotion_pop: backend.effectConfig("glassmotion_pop"),
        glassmotion_dock: backend.effectConfig("glassmotion_dock"),
        glassmotion_drift: backend.effectConfig("glassmotion_drift")
    })
    function setFx(effect, key, value) {
        const t = JSON.parse(JSON.stringify(fx));
        t[effect][key] = value;
        fx = t;
        backend.setEffectConfig(effect, key, value);
    }

    // pick one effect of a group (the others are switched off); "" = none
    function chooseKwin(group, chosen) {
        group.forEach(e => backend.setKwinEffect(e, e === chosen));
        kwin = backend.kwinState();
    }
    function currentOf(group) {
        for (let i = 0; i < group.length; i++) if (kwin[group[i]]) return group[i];
        return "";
    }

    function set(key, value) {
        const t = JSON.parse(JSON.stringify(a));
        t[key] = value;
        a = Anims.normalize(t);
        saveTimer.restart();
    }
    function dur(ms) { return a.enabled ? Math.round(ms / a.speed) : 0 }

    Timer {
        id: saveTimer
        interval: 300
        onTriggered: backend.writeShared("animations.json", JSON.stringify(page.a, null, 2))
    }

    actions: [
        Kirigami.Action {
            text: "Reset to defaults"
            icon.name: "edit-reset"
            onTriggered: {
                page.a = Anims.normalize(null);
                saveTimer.restart();
            }
        }
    ]

    // ---- reusable rows ------------------------------------------------------
    component EffectChoice: QQC2.ComboBox {
        id: ec
        property var effects: []      // effect ids, same order as labels (after "None")
        property var labels: []
        model: ["None"].concat(labels)
        Binding on currentIndex { value: ec.effects.indexOf(page.currentOf(ec.effects)) + 1 }
        onActivated: index => page.chooseKwin(ec.effects, index === 0 ? "" : ec.effects[index - 1])
    }
    component EffectToggle: QQC2.Switch {
        property string effect
        Binding on checked { value: page.kwin[effect] === true }
        onToggled: { backend.setKwinEffect(effect, checked); page.kwin = backend.kwinState(); }
    }

    component FxTune: RowLayout {
        id: fxt
        property string effect
        property string key
        property real from: 0
        property real to: 1
        property real step: 1
        property var format: v => String(v)
        QQC2.Slider {
            id: fxs
            Layout.preferredWidth: Kirigami.Units.gridUnit * 12
            from: fxt.from; to: fxt.to; stepSize: fxt.step
            Binding on value { value: page.fx[fxt.effect][fxt.key] }
            onMoved: fxTimer.restart()
        }
        Timer { id: fxTimer; interval: 250; onTriggered: page.setFx(fxt.effect, fxt.key, fxs.value) }
        QQC2.Label { text: fxt.format(fxs.value); Layout.minimumWidth: Kirigami.Units.gridUnit * 4 }
    }
    component FxSwitch: QQC2.Switch {
        property string effect
        property string key
        Binding on checked { value: page.fx[effect][key] === true }
        onToggled: page.setFx(effect, key, checked)
    }

    component Toggle: QQC2.Switch {
        property string key
        Binding on checked { value: page.a[key] === true }
        onToggled: page.set(key, checked)
    }
    component Tune: RowLayout {
        id: tune
        property string key
        property real from: 0
        property real to: 1
        property real step: 0.05
        property var format: v => v.toFixed(2)
        QQC2.Slider {
            Layout.preferredWidth: Kirigami.Units.gridUnit * 12
            from: tune.from; to: tune.to; stepSize: tune.step
            Binding on value { value: page.a[tune.key] }
            onMoved: page.set(tune.key, value)
        }
        QQC2.Label {
            text: tune.format(page.a[tune.key])
            Layout.minimumWidth: Kirigami.Units.gridUnit * 4
        }
    }

    ColumnLayout {
        spacing: Kirigami.Units.largeSpacing

        // ---- live preview -------------------------------------------------
        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: Kirigami.Units.gridUnit * 9
            radius: Kirigami.Units.cornerRadius * 2
            gradient: Gradient {
                orientation: Gradient.Horizontal
                GradientStop { position: 0; color: Qt.lighter(Kirigami.Theme.highlightColor, 1.6) }
                GradientStop { position: 1; color: Qt.darker(Kirigami.Theme.highlightColor, 1.4) }
            }

            QQC2.Label {
                anchors.top: parent.top
                anchors.left: parent.left
                anchors.margins: Kirigami.Units.largeSpacing
                text: "Preview: hover the icons, click one to launch"
                color: "white"
            }
            RowLayout {
                anchors.top: parent.top
                anchors.right: parent.right
                anchors.margins: Kirigami.Units.smallSpacing
                QQC2.Button { text: "Attention"; onClicked: previewRow.attention = !previewRow.attention; checkable: true }
            }

            // mini dock
            Rectangle {
                id: miniDock
                anchors.horizontalCenter: parent.horizontalCenter
                anchors.bottom: parent.bottom
                anchors.bottomMargin: Kirigami.Units.largeSpacing
                width: previewRow.width + 24
                height: 58
                radius: 24
                color: Qt.rgba(1, 1, 1, 0.6)
                border.color: Qt.rgba(1, 1, 1, 0.8)

                Row {
                    id: previewRow
                    property bool attention: false
                    anchors.left: parent.left
                    anchors.leftMargin: 12
                    anchors.bottom: parent.bottom
                    height: 120
                    Repeater {
                        model: ["system-file-manager", "utilities-terminal", "internet-web-browser", "multimedia-player", "preferences-system"]
                        delegate: Item {
                            id: slot
                            required property string modelData
                            required property int index
                            width: 52; height: previewRow.height
                            z: s
                            property real s: mouse.containsMouse ? 1.6 : 1
                            Behavior on s {
                                enabled: page.a.enabled
                                SpringAnimation {
                                    spring: (page.a.dockSpring ? page.a.dockStiffness : 8) * page.a.speed
                                    damping: page.a.dockSpring ? page.a.dockDamping : 1.0
                                    epsilon: 0.002
                                }
                            }
                            property real press: mouse.pressed && page.a.enabled ? page.a.dockSquish : 1
                            Behavior on press { NumberAnimation { duration: page.dur(140); easing.type: Easing.OutBack } }
                            property real lift: 0
                            property real wig: 0

                            SequentialAnimation {
                                id: bounce
                                loops: page.a.dockBounceCount
                                NumberAnimation { target: slot; property: "lift"; to: 40 * page.a.dockBounceHeight; duration: page.dur(230); easing.type: Easing.OutQuad }
                                NumberAnimation { target: slot; property: "lift"; to: 0; duration: page.dur(420); easing.type: Easing.OutBounce }
                            }
                            SequentialAnimation {
                                running: previewRow.attention && slot.index === 2 && page.a.enabled && page.a.dockWiggle
                                loops: Animation.Infinite
                                onStopped: slot.wig = 0
                                NumberAnimation { target: slot; property: "wig"; to: 9; duration: page.dur(70) }
                                NumberAnimation { target: slot; property: "wig"; to: -9; duration: page.dur(140) }
                                NumberAnimation { target: slot; property: "wig"; to: 6; duration: page.dur(120) }
                                NumberAnimation { target: slot; property: "wig"; to: 0; duration: page.dur(90) }
                                PauseAnimation { duration: 1400 }
                            }

                            Kirigami.Icon {
                                id: ic
                                source: slot.modelData
                                width: 40; height: 40
                                anchors.horizontalCenter: parent.horizontalCenter
                                anchors.bottom: parent.bottom
                                anchors.bottomMargin: 9
                                transform: [
                                    Rotation { origin.x: 20; origin.y: 40; angle: slot.wig },
                                    Scale {
                                        origin.x: 20; origin.y: 40
                                        xScale: slot.s * (1 + (1 - slot.press) * 0.5)
                                        yScale: slot.s * slot.press
                                    },
                                    Translate { y: -slot.lift }
                                ]
                            }
                            MouseArea {
                                id: mouse
                                anchors.left: parent.left
                                anchors.right: parent.right
                                anchors.bottom: parent.bottom
                                height: 58
                                hoverEnabled: true
                                onClicked: if (page.a.enabled && page.a.dockBounce) bounce.restart()
                            }
                        }
                    }
                }
            }
        }

        Kirigami.FormLayout {
            Layout.fillWidth: true

            Item { Kirigami.FormData.isSection: true; Kirigami.FormData.label: "Everything" }
            Toggle { key: "enabled"; Kirigami.FormData.label: "Animations:"; text: "On" }
            Tune {
                Kirigami.FormData.label: "Speed:"
                enabled: page.a.enabled
                key: "speed"; from: 0.25; to: 3; step: 0.05
                format: v => v === 1 ? "normal" : (v > 1 ? v.toFixed(2) + "× faster" : (1 / v).toFixed(2) + "× slower")
            }

            Item { Kirigami.FormData.isSection: true; Kirigami.FormData.label: "Windows (KWin, applies to all apps)" }
            QQC2.Switch {
                Kirigami.FormData.label: "Window animations:"
                text: "On"
                Binding on checked { value: page.kwin.durationFactor > 0 }
                onToggled: { backend.setWindowAnimationFactor(checked ? 1 : 0); page.kwin = backend.kwinState(); }
            }
            RowLayout {
                Kirigami.FormData.label: "Window speed:"
                enabled: page.kwin.durationFactor > 0
                QQC2.Slider {
                    id: winSpeed
                    Layout.preferredWidth: Kirigami.Units.gridUnit * 12
                    from: 0.25; to: 4; stepSize: 0.05
                    Binding on value { value: page.kwin.durationFactor > 0 ? 1 / page.kwin.durationFactor : 1 }
                    onMoved: winSpeedTimer.restart()
                }
                QQC2.Label {
                    Layout.minimumWidth: Kirigami.Units.gridUnit * 4
                    text: Math.abs(winSpeed.value - 1) < 0.03 ? "normal"
                        : (winSpeed.value > 1 ? winSpeed.value.toFixed(2) + "× faster" : (1 / winSpeed.value).toFixed(2) + "× slower")
                }
                Timer {
                    id: winSpeedTimer
                    interval: 300
                    onTriggered: { backend.setWindowAnimationFactor(1 / winSpeed.value); page.kwin = backend.kwinState(); }
                }
            }
            EffectChoice {
                Kirigami.FormData.label: "Open / close:"
                effects: ["scale", "glide", "fade", "glassmotion_pop"]
                labels: ["Scale (pop)", "Glide (tilt in)", "Fade", "✦ Icy Pop (Glass Motion)"]
            }
            EffectToggle { effect: "fallapart"; text: "Fall apart into pieces when closing" }
            EffectChoice {
                Kirigami.FormData.label: "Minimize:"
                effects: ["squash", "magiclamp", "glassmotion_dock"]
                labels: ["Squash", "Magic lamp (genie)", "✦ Into the dock (Glass Motion)"]
            }
            EffectChoice {
                Kirigami.FormData.label: "Switching desktops:"
                effects: ["slide", "fadedesktop"]
                labels: ["Slide", "Fade"]
            }
            EffectToggle { effect: "maximize"; Kirigami.FormData.label: "Other:"; text: "Animate maximize / restore" }
            QQC2.Switch {
                text: "✦ Drift: menus and tooltips fade in while drifting (Glass Motion)"
                Binding on checked { value: page.kwin.glassmotion_drift === true }
                onToggled: {
                    backend.setKwinEffect("glassmotion_drift", checked);
                    if (checked) backend.setKwinEffect("fadingpopups", false);   // they'd fight over popups
                    page.kwin = backend.kwinState();
                }
            }
            EffectToggle { effect: "fadingpopups"; enabled: !page.kwin.glassmotion_drift; text: "Menus and tooltips fade" }
            EffectToggle { effect: "slidingpopups"; text: "Panel popups slide in" }
            EffectToggle { effect: "wobblywindows"; text: "Wobbly windows while dragging" }
            EffectToggle { effect: "dialogparent"; text: "Dim the window behind a dialog" }

            Kirigami.InlineMessage {
                Layout.fillWidth: true
                visible: !page.glassInstalled
                type: Kirigami.MessageType.Warning
                text: "Glass Motion effects aren't installed yet. Run ./install.sh, then reopen this page."
            }

            Item {
                visible: page.kwin.glassmotion_pop || page.kwin.glassmotion_dock || page.kwin.glassmotion_drift
                Kirigami.FormData.isSection: true
                Kirigami.FormData.label: "Glass Motion tuning"
            }
            FxTune { visible: page.kwin.glassmotion_pop === true; Kirigami.FormData.label: "Icy Pop open:"; effect: "glassmotion_pop"; key: "Duration"; from: 100; to: 900; step: 10; format: v => Math.round(v) + " ms" }
            FxTune { visible: page.kwin.glassmotion_pop === true; Kirigami.FormData.label: "Icy Pop close:"; effect: "glassmotion_pop"; key: "CloseDuration"; from: 80; to: 700; step: 10; format: v => Math.round(v) + " ms" }
            FxTune { visible: page.kwin.glassmotion_pop === true; Kirigami.FormData.label: "Start size:"; effect: "glassmotion_pop"; key: "InScale"; from: 0.5; to: 1; step: 0.01; format: v => Math.round(v * 100) + "%" }
            FxTune { visible: page.kwin.glassmotion_pop === true; Kirigami.FormData.label: "Rise distance:"; effect: "glassmotion_pop"; key: "Rise"; from: 0; to: 120; step: 2; format: v => Math.round(v) + " px" }
            FxTune { visible: page.kwin.glassmotion_pop === true; Kirigami.FormData.label: "Frost flash:"; effect: "glassmotion_pop"; key: "Frost"; from: 0; to: 0.8; step: 0.05; format: v => v <= 0 ? "off" : Math.round(v * 100) + "%" }
            FxSwitch { visible: page.kwin.glassmotion_pop === true; effect: "glassmotion_pop"; key: "Bouncy"; text: "Overshoot (bouncy)" }
            FxTune { visible: page.kwin.glassmotion_dock === true; Kirigami.FormData.label: "Into the dock:"; effect: "glassmotion_dock"; key: "Duration"; from: 150; to: 1000; step: 10; format: v => Math.round(v) + " ms" }
            FxSwitch { visible: page.kwin.glassmotion_dock === true; effect: "glassmotion_dock"; key: "Bouncy"; text: "Spring back out when restored" }
            FxTune { visible: page.kwin.glassmotion_drift === true; Kirigami.FormData.label: "Drift:"; effect: "glassmotion_drift"; key: "Duration"; from: 60; to: 500; step: 10; format: v => Math.round(v) + " ms" }
            FxTune { visible: page.kwin.glassmotion_drift === true; Kirigami.FormData.label: "Drift distance:"; effect: "glassmotion_drift"; key: "Distance"; from: 0; to: 40; step: 1; format: v => Math.round(v) + " px" }

            Item { Kirigami.FormData.isSection: true; Kirigami.FormData.label: "Widgets" }
            Toggle { key: "cardIntro"; enabled: page.a.enabled; Kirigami.FormData.label: "Cards:"; text: "Fade and rise in when they appear" }
            Toggle { key: "cardHover"; enabled: page.a.enabled; text: "Lift slightly on hover" }
            Toggle { key: "buttonPress"; enabled: page.a.enabled; Kirigami.FormData.label: "Buttons:"; text: "Squish when pressed" }
            Toggle { key: "smoothBars"; enabled: page.a.enabled; Kirigami.FormData.label: "Bars:"; text: "Music progress and usage bars glide" }
            Toggle { key: "crossfade"; enabled: page.a.enabled; Kirigami.FormData.label: "Photo frame:"; text: "Crossfade between pictures" }

            Item { Kirigami.FormData.isSection: true; Kirigami.FormData.label: "Dock" }
            Toggle { key: "dockSpring"; enabled: page.a.enabled; Kirigami.FormData.label: "Hover pop:"; text: "Springy" }
            Tune {
                Kirigami.FormData.label: "Spring stiffness:"
                enabled: page.a.enabled && page.a.dockSpring
                key: "dockStiffness"; from: 1; to: 12; step: 0.5
                format: v => v < 3 ? "soft" : (v > 8 ? "snappy" : v.toFixed(1))
            }
            Tune {
                Kirigami.FormData.label: "Wobble:"
                enabled: page.a.enabled && page.a.dockSpring
                key: "dockDamping"; from: 0.1; to: 1; step: 0.02
                format: v => v >= 0.9 ? "none" : (v < 0.25 ? "lots" : Math.round((1 - v) * 100) + "%")
            }
            Toggle { key: "dockBounce"; enabled: page.a.enabled; Kirigami.FormData.label: "Launch:"; text: "Bounce" }
            Tune {
                Kirigami.FormData.label: "Bounce height:"
                enabled: page.a.enabled && page.a.dockBounce
                key: "dockBounceHeight"; from: 0.1; to: 1.2; step: 0.05
                format: v => Math.round(v * 100) + "% of icon"
            }
            Tune {
                Kirigami.FormData.label: "Bounces:"
                enabled: page.a.enabled && page.a.dockBounce
                key: "dockBounceCount"; from: 1; to: 6; step: 1
                format: v => String(Math.round(v))
            }
            Tune {
                Kirigami.FormData.label: "Press squish:"
                enabled: page.a.enabled
                key: "dockSquish"; from: 0.6; to: 1; step: 0.02
                format: v => v >= 0.99 ? "off" : Math.round((1 - v) * 100) + "%"
            }
            Toggle { key: "dockWiggle"; enabled: page.a.enabled; Kirigami.FormData.label: "Attention:"; text: "Wiggle the icon" }
            Toggle { key: "dockPop"; enabled: page.a.enabled; Kirigami.FormData.label: "Apps:"; text: "Pop in and out when opened or closed" }
            Toggle { key: "dockResize"; enabled: page.a.enabled; text: "Dock width glides as apps come and go" }
            Toggle { key: "clockFlip"; enabled: page.a.enabled; Kirigami.FormData.label: "Clock:"; text: "Digits slide in" }
            Toggle { key: "popupSlide"; enabled: page.a.enabled; Kirigami.FormData.label: "Search:"; text: "Popup slides up" }
        }
    }
}
