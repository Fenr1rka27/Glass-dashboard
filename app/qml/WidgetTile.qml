import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts
import org.kde.kirigami as Kirigami

// Card on the home page for one widget.
Rectangle {
    id: tile

    property string iconName
    property string title
    property string subtitle
    property string buttonText
    property bool dimmed: false
    signal activated()

    implicitHeight: row.implicitHeight + Kirigami.Units.largeSpacing * 2
    radius: Kirigami.Units.cornerRadius * 2
    color: hover.hovered ? Qt.rgba(Kirigami.Theme.highlightColor.r, Kirigami.Theme.highlightColor.g, Kirigami.Theme.highlightColor.b, 0.12) : Kirigami.Theme.alternateBackgroundColor
    border.width: 1
    border.color: hover.hovered ? Kirigami.Theme.highlightColor : Qt.rgba(Kirigami.Theme.textColor.r, Kirigami.Theme.textColor.g, Kirigami.Theme.textColor.b, 0.12)
    Behavior on color { ColorAnimation { duration: Kirigami.Units.shortDuration } }

    HoverHandler { id: hover }
    TapHandler { onTapped: tile.activated() }

    RowLayout {
        id: row
        anchors.fill: parent
        anchors.margins: Kirigami.Units.largeSpacing
        spacing: Kirigami.Units.largeSpacing

        Kirigami.Icon {
            source: tile.iconName
            opacity: tile.dimmed ? 0.6 : 1
            Layout.preferredWidth: Kirigami.Units.iconSizes.large
            Layout.preferredHeight: Kirigami.Units.iconSizes.large
        }
        ColumnLayout {
            Layout.fillWidth: true
            spacing: 0
            Kirigami.Heading {
                level: 4
                text: tile.title
                Layout.fillWidth: true
                elide: Text.ElideRight
            }
            QQC2.Label {
                text: tile.subtitle
                visible: text.length > 0
                Layout.fillWidth: true
                elide: Text.ElideRight
                maximumLineCount: 2
                wrapMode: Text.WordWrap
                opacity: 0.7
            }
        }
        QQC2.Button {
            visible: tile.buttonText.length > 0
            text: tile.buttonText
            onClicked: tile.activated()
        }
    }
}
