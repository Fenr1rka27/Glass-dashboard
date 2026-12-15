import QtQuick
import QtQuick.Layouts

Item {
    id: clock

    Style { id: style }

    implicitHeight: col.implicitHeight
    property date now: new Date()

    readonly property string timeFormat: style.cfg.use24h
        ? (style.cfg.showSeconds ? "HH:mm:ss" : "HH:mm")
        : (style.cfg.showSeconds ? "h:mm:ss AP" : "h:mm AP")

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

        layer.enabled: style.glowText
        layer.effect: GlowEffect {
            glowColor: style.accent
            strength: style.glowStrength
        }

        Text {
            text: Qt.formatTime(clock.now, clock.timeFormat)
            color: style.text
            font.family: style.clockFont
            font.weight: style.clockWeight
            font.pixelSize: style.unit * 3.4 * style.clockScale
        }
        Text {
            visible: style.cfg.showDate
            text: Qt.formatDate(clock.now, "dddd, d MMMM")
            color: style.text
            opacity: 0.75
            font.family: style.font
            font.pixelSize: style.unit * 0.95 * Math.sqrt(style.clockScale)
        }
    }
}
