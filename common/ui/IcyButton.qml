import QtQuick
import QtQuick.Layouts
import org.kde.kirigami as Kirigami

// Pill button: icon only, or icon + label. `primary` fills it with the accent.
Item {
    id: btn

    property string iconName
    property string label: ""
    property bool primary: false
    property real size: pal.unit * 2
    signal clicked()

    IcyStyle { id: pal }

    implicitHeight: size
    implicitWidth: label.length > 0 ? row.implicitWidth + size * 0.9 : size

    Rectangle {
        anchors.fill: parent
        radius: height / 2
        color: btn.primary ? pal.primary : (mouse.containsMouse ? pal.chipHover : pal.chip)
        border.width: btn.primary ? 0 : 1
        border.color: pal.chipBorder
        scale: mouse.pressed && pal.on("buttonPress") ? 0.9 : 1
        Behavior on scale { NumberAnimation { duration: pal.dur(mouse.pressed ? 90 : 260); easing.type: Easing.OutBack } }
        Behavior on color { ColorAnimation { duration: pal.dur(120) } }
    }

    RowLayout {
        id: row
        anchors.centerIn: parent
        spacing: btn.size * 0.25

        Kirigami.Icon {
            Layout.preferredWidth: btn.size * 0.5
            Layout.preferredHeight: btn.size * 0.5
            source: btn.iconName
            isMask: true
            color: btn.primary ? pal.primaryText : pal.text
        }
        Text {
            visible: btn.label.length > 0
            text: btn.label
            color: btn.primary ? pal.primaryText : pal.text
            font.family: pal.font
            font.pixelSize: btn.size * 0.4
            font.weight: Font.Medium
        }
    }

    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: btn.clicked()
    }
}
