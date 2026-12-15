import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import org.kde.kirigami as Kirigami
import org.kde.plasma.private.mpris as Mpris

Item {
    id: music

    implicitHeight: row.implicitHeight

    Mpris.Mpris2Model { id: mpris }

    readonly property var player: mpris.currentPlayer
    readonly property bool hasPlayer: player !== null && player !== undefined
    readonly property bool playing: hasPlayer && player.playbackStatus === Mpris.PlaybackStatus.Playing
    readonly property real trackLength: hasPlayer ? player.length : 0
    readonly property real trackPosition: hasPlayer ? player.position : 0
    readonly property string title: hasPlayer && player.track ? player.track : "Nothing playing"
    readonly property string artist: hasPlayer && player.artist ? String(player.artist) : ""
    readonly property color accent: Kirigami.Theme.highlightColor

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
        signal clicked()

        implicitWidth: Kirigami.Units.gridUnit * (primary ? 2.2 : 1.8)
        implicitHeight: implicitWidth
        opacity: enabledState ? 1 : 0.35

        Rectangle {
            anchors.fill: parent
            radius: width / 2
            color: btn.primary ? Kirigami.Theme.highlightColor
                               : (mouse.containsMouse ? Qt.rgba(1, 1, 1, 0.14) : "transparent")
            scale: mouse.pressed ? 0.92 : 1
            Behavior on scale { NumberAnimation { duration: 90 } }
        }
        Kirigami.Icon {
            anchors.centerIn: parent
            width: parent.width * 0.55
            height: width
            source: btn.iconName
            isMask: true
            color: "white"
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
        spacing: Kirigami.Units.gridUnit * 0.8

        // --- Album art ------------------------------------------------------
        Item {
            id: artBox
            Layout.preferredWidth: Kirigami.Units.gridUnit * 5.5
            Layout.preferredHeight: Layout.preferredWidth
            Layout.alignment: Qt.AlignTop
            readonly property real r: Kirigami.Units.gridUnit * 0.7

            Rectangle {
                anchors.fill: parent
                radius: artBox.r
                color: Qt.rgba(1, 1, 1, 0.08)
                border.width: 1
                border.color: Qt.rgba(1, 1, 1, 0.10)
            }
            Kirigami.Icon {
                anchors.centerIn: parent
                width: parent.width * 0.45
                height: width
                source: "media-album-cover"
                opacity: 0.5
                visible: art.status !== Image.Ready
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
            spacing: Kirigami.Units.smallSpacing

            Text {
                Layout.fillWidth: true
                text: music.title
                color: "white"
                elide: Text.ElideRight
                font.pixelSize: Kirigami.Units.gridUnit * 1.05
                font.weight: Font.DemiBold
            }
            Text {
                Layout.fillWidth: true
                text: music.artist
                visible: text.length > 0
                color: "white"
                opacity: 0.7
                elide: Text.ElideRight
                font.pixelSize: Kirigami.Units.gridUnit * 0.85
            }

            RowLayout {
                spacing: Kirigami.Units.smallSpacing
                CtlButton {
                    iconName: "media-skip-backward"
                    enabledState: music.hasPlayer && music.player.canGoPrevious
                    onClicked: music.player.Previous()
                }
                CtlButton {
                    primary: true
                    iconName: music.playing ? "media-playback-pause" : "media-playback-start"
                    enabledState: music.hasPlayer
                    onClicked: music.playing ? music.player.Pause() : music.player.Play()
                }
                CtlButton {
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
                implicitHeight: 4
                visible: music.trackLength > 0

                Rectangle {
                    anchors.fill: parent
                    radius: 2
                    color: Qt.rgba(1, 1, 1, 0.15)
                }
                Rectangle {
                    height: parent.height
                    radius: 2
                    color: music.accent
                    width: parent.width * Math.max(0, Math.min(1, music.trackPosition / Math.max(1, music.trackLength)))
                    Behavior on width { NumberAnimation { duration: 900 } }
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
                    color: "white"
                    opacity: 0.6
                    font.pixelSize: Kirigami.Units.gridUnit * 0.7
                }
                Item { Layout.fillWidth: true }
                Text {
                    text: music.fmt(music.trackLength)
                    color: "white"
                    opacity: 0.6
                    font.pixelSize: Kirigami.Units.gridUnit * 0.7
                }
            }
        }
    }
}
