/*
 * Compact two-line clock at the end of the dock. The minute digits
 * flip in with a little slide whenever the time changes.
 */
import QtQuick
import org.kde.kirigami as Kirigami

Item {
    id: clock

    property real bottomPad: 8
    property real pillHeight: 40
    property color ink: Kirigami.Theme.textColor
    property bool flip: true
    property real durationScale: 1

    property date now: new Date()
    readonly property string timeText: Qt.formatTime(now, Qt.locale().timeFormat(Locale.ShortFormat).replace(/:ss|\.ss/, ""))
    readonly property string dateText: Qt.formatDate(now, "ddd d")

    width: col.implicitWidth + Kirigami.Units.smallSpacing * 3

    Timer {
        interval: 1000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: {
            const n = new Date();
            if (n.getMinutes() !== clock.now.getMinutes() || n.getDate() !== clock.now.getDate())
                clock.now = n;
        }
    }

    Column {
        id: col
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: clock.bottomPad + (clock.pillHeight - implicitHeight) / 2
        spacing: -2

        Text {
            id: timeLabel
            anchors.horizontalCenter: parent.horizontalCenter
            text: clock.timeText
            color: clock.ink
            font.pixelSize: Math.round(clock.pillHeight * 0.42)
            font.weight: Font.DemiBold
            font.features: ({ "tnum": 1 })
            renderType: Text.NativeRendering

            onTextChanged: if (clock.flip && clock.durationScale > 0) flipAnim.restart()
            SequentialAnimation {
                id: flipAnim
                ParallelAnimation {
                    NumberAnimation { target: timeLabel; property: "opacity"; from: 0; to: 1; duration: 260 * clock.durationScale }
                    NumberAnimation { target: slide; property: "y"; from: -6; to: 0; duration: 380 * clock.durationScale; easing.type: Easing.OutBack }
                }
            }
            transform: Translate { id: slide }
        }
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: clock.dateText
            color: clock.ink
            opacity: 0.65
            font.pixelSize: Math.round(clock.pillHeight * 0.28)
            renderType: Text.NativeRendering
        }
    }
}
