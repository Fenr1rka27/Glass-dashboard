import QtQuick
import QtQuick.Layouts

Item {
    id: clock

    Style { id: pal }

    implicitHeight: col.implicitHeight
    property date now: new Date()

    readonly property string timeFormat: pal.cfg.use24h
        ? (pal.cfg.showSeconds ? "HH:mm:ss" : "HH:mm")
        : (pal.cfg.showSeconds ? "h:mm:ss AP" : "h:mm AP")

    Timer {
        interval: 1000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: clock.now = new Date()
    }

    ColumnLayout {
        id: col
        anchors.left: parent.left
        anchors.right: parent.right
        spacing: 0

        layer.enabled: pal.glowText
        layer.effect: GlowEffect {
            glowColor: pal.accent
            strength: pal.glowStrength
        }

        Text {
            text: Qt.formatTime(clock.now, clock.timeFormat)
            color: pal.text
            font.family: pal.clockFont
            font.weight: pal.clockWeight
            font.pixelSize: pal.unit * 3.4 * pal.clockScale
        }
        Text {
            visible: pal.cfg.showDate
            text: Qt.formatDate(clock.now, "dddd, d MMMM")
            color: pal.text
            opacity: 0.75
            font.family: pal.font
            font.pixelSize: pal.unit * 0.95 * Math.sqrt(pal.clockScale)
        }
    }
}
