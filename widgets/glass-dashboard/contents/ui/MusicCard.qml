import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import org.kde.kirigami as Kirigami
import org.kde.plasma.private.mpris as Mpris

Item {
    id: music

    Style { id: pal }

    implicitHeight: row.implicitHeight

    Mpris.Mpris2Model { id: mpris }

    readonly property var player: mpris.currentPlayer
    readonly property bool hasPlayer: player !== null && player !== undefined
    readonly property bool playing: hasPlayer && player.playbackStatus === Mpris.PlaybackStatus.Playing
    readonly property real trackLength: hasPlayer ? player.length : 0
    readonly property real trackPosition: hasPlayer ? player.position : 0
    readonly property string title: hasPlayer && player.track ? player.track : "Nothing playing"
    readonly property string artist: hasPlayer && player.artist ? String(player.artist) : ""

    function fmt(us) {
        const s = Math.max(0, Math.floor(us / 1000000));
        return Math.floor(s / 60) + ":" + String(s % 60).padStart(2, "0");
    }

    function seekTo(fraction) {
        if (!hasPlayer || !player.canSeek || trackLength <= 0)
            return;
        const target = Math.round(trackLength * Math.max(0, Math.min(1, fraction)));
        try {
            player.position = target;
        } catch (e) {
            try { player.Seek(target - trackPosition); } catch (e2) {}
        }
    }

    // Plasma doesn't push position changes on its own; ask every second.
    Timer {
        interval: 1000
        repeat: true
        running: music.playing
        onTriggered: {
            if (music.hasPlayer && typeof music.player.updatePosition === "function")
                music.player.updatePosition();
        }
    }

    component CtlButton: Item {
        id: btn
        property string iconName
        property bool primary: false
        property bool enabledState: true
        property color accentColor
        property color iconColor
        property color hoverColor
        property real unit
        signal clicked()

        implicitWidth: unit * (primary ? 2.2 : 1.8)
        implicitHeight: implicitWidth
        opacity: enabledState ? 1 : 0.35

        Rectangle {
            anchors.fill: parent
            radius: width / 2
            color: btn.primary ? btn.accentColor
                               : (mouse.containsMouse ? btn.hoverColor : "transparent")
            scale: mouse.pressed ? 0.92 : 1
            Behavior on scale { NumberAnimation { duration: pal.dur(90) } }
        }
        Kirigami.Icon {
            anchors.centerIn: parent
            width: parent.width * 0.55
            height: width
            source: btn.iconName
            isMask: true
            color: btn.iconColor
        }
        MouseArea {
            id: mouse
            anchors.fill: parent
            hoverEnabled: true
            enabled: btn.enabledState
            cursorShape: Qt.PointingHandCursor
            onClicked: btn.clicked()
        }
    }

    RowLayout {
        id: row
        anchors.left: parent.left
        anchors.right: parent.right
        spacing: pal.unit * 0.8

        // --- Album art ------------------------------------------------------
        Item {
            id: artBox
            Layout.preferredWidth: pal.unit * 5.5 * pal.artScale
            Layout.preferredHeight: Layout.preferredWidth
            Layout.alignment: Qt.AlignTop
            readonly property real r: Math.min(width / 2, pal.radius * 0.6)

            Rectangle {
                anchors.fill: parent
                radius: artBox.r
                color: pal.chip
                border.width: 1
                border.color: pal.border
            }
            Kirigami.Icon {
                anchors.centerIn: parent
                width: parent.width * 0.45
                height: width
                source: "media-album-cover"
                opacity: 0.5
                visible: art.status !== Image.Ready
                isMask: true
                color: pal.text
            }
            Image {
                id: art
                anchors.fill: parent
                source: music.hasPlayer && music.player.artUrl ? music.player.artUrl : ""
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
                sourceSize: Qt.size(300, 300)
                visible: false
            }
            Rectangle {
                id: artMask
                anchors.fill: parent
                radius: artBox.r
                visible: false
                layer.enabled: true
            }
            MultiEffect {
                anchors.fill: parent
                source: art
                maskEnabled: true
                maskSource: artMask
                maskThresholdMin: 0.5
                maskSpreadAtMin: 1.0
                visible: art.status === Image.Ready
            }
        }

        // --- Title, controls, progress ---------------------------------------
        ColumnLayout {
            Layout.fillWidth: true
            spacing: pal.unit * 0.25

            Text {
                Layout.fillWidth: true
                text: music.title
                color: pal.text
                elide: Text.ElideRight
                font.family: pal.font
                font.pixelSize: pal.unit * 1.05
                font.weight: Font.DemiBold
                layer.enabled: pal.glowText
                layer.effect: GlowEffect {
                    glowColor: pal.accent
                    strength: pal.glowStrength * 0.7
                }
            }
            Text {
                Layout.fillWidth: true
                text: music.artist
                visible: text.length > 0
                color: pal.text
                opacity: 0.7
                elide: Text.ElideRight
                font.family: pal.font
                font.pixelSize: pal.unit * 0.85
            }

            RowLayout {
                spacing: pal.unit * 0.25
                CtlButton {
                    unit: pal.unit
                    accentColor: pal.accent
                    iconColor: pal.text
                    hoverColor: pal.chip
                    iconName: "media-skip-backward"
                    enabledState: music.hasPlayer && music.player.canGoPrevious
                    onClicked: music.player.Previous()
                }
                CtlButton {
                    unit: pal.unit
                    accentColor: pal.accent
                    iconColor: pal.text
                    hoverColor: pal.chip
                    primary: true
                    iconName: music.playing ? "media-playback-pause" : "media-playback-start"
                    enabledState: music.hasPlayer
                    onClicked: music.playing ? music.player.Pause() : music.player.Play()
                }
                CtlButton {
                    unit: pal.unit
                    accentColor: pal.accent
                    iconColor: pal.text
                    hoverColor: pal.chip
                    iconName: "media-skip-forward"
                    enabledState: music.hasPlayer && music.player.canGoNext
                    onClicked: music.player.Next()
                }
            }

            // Progress bar (click to seek)
            Item {
                id: progress
                Layout.fillWidth: true
                Layout.topMargin: 2
                implicitHeight: Math.max(3, pal.unit * 0.22)
                visible: music.trackLength > 0

                Rectangle {
                    anchors.fill: parent
                    radius: height / 2
                    color: pal.track
                }
                Rectangle {
                    height: parent.height
                    radius: height / 2
                    color: pal.accent
                    width: parent.width * Math.max(0, Math.min(1, music.trackPosition / Math.max(1, music.trackLength)))
                    Behavior on width { NumberAnimation { duration: pal.on("smoothBars") ? pal.dur(900) : 0 } }
                }
                MouseArea {
                    anchors.fill: parent
                    anchors.topMargin: -6
                    anchors.bottomMargin: -6
                    cursorShape: Qt.PointingHandCursor
                    onClicked: mouse => music.seekTo(mouse.x / progress.width)
                }
            }
            RowLayout {
                Layout.fillWidth: true
                visible: music.trackLength > 0
                Text {
                    text: music.fmt(music.trackPosition)
                    color: pal.text
                    opacity: 0.6
                    font.family: pal.font
                    font.pixelSize: pal.unit * 0.7
                }
                Item { Layout.fillWidth: true }
                Text {
                    text: music.fmt(music.trackLength)
                    color: pal.text
                    opacity: 0.6
                    font.family: pal.font
                    font.pixelSize: pal.unit * 0.7
                }
            }
        }
    }
}
