import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts
import org.kde.kirigami as Kirigami

// Switch the system icon theme (with previews) or download new ones.
Kirigami.ScrollablePage {
    id: page
    title: "Icons"

    property var themes: backend.iconThemes()

    actions: [
        Kirigami.Action {
            text: "Get new icon themes…"
            icon.name: "get-hot-new-stuff"
            onTriggered: win.openStore("icons.knsrc", "KDE Store: icon themes")
        },
        Kirigami.Action {
            text: "Refresh"
            icon.name: "view-refresh"
            onTriggered: page.themes = backend.iconThemes()
        }
    ]

    GridLayout {
        columns: Math.max(1, Math.floor(page.width / (Kirigami.Units.gridUnit * 18)))
        columnSpacing: Kirigami.Units.largeSpacing
        rowSpacing: Kirigami.Units.largeSpacing

        Repeater {
            model: page.themes
            delegate: Rectangle {
                id: tile
                required property var modelData
                Layout.fillWidth: true
                implicitHeight: col.implicitHeight + Kirigami.Units.largeSpacing * 2
                radius: Kirigami.Units.cornerRadius * 2
                color: modelData.current
                       ? Qt.rgba(Kirigami.Theme.highlightColor.r, Kirigami.Theme.highlightColor.g, Kirigami.Theme.highlightColor.b, 0.15)
                       : Kirigami.Theme.alternateBackgroundColor
                border.width: modelData.current ? 2 : 1
                border.color: modelData.current ? Kirigami.Theme.highlightColor
                                                : Qt.rgba(Kirigami.Theme.textColor.r, Kirigami.Theme.textColor.g, Kirigami.Theme.textColor.b, 0.12)

                ColumnLayout {
                    id: col
                    anchors.fill: parent
                    anchors.margins: Kirigami.Units.largeSpacing
                    spacing: Kirigami.Units.smallSpacing

                    Flow {
                        Layout.fillWidth: true
                        spacing: Kirigami.Units.smallSpacing
                        Repeater {
                            model: tile.modelData.preview
                            delegate: Image {
                                required property string modelData
                                source: modelData
                                sourceSize.width: 32
                                sourceSize.height: 32
                                width: 32; height: 32
                                asynchronous: true
                            }
                        }
                        QQC2.Label {
                            visible: tile.modelData.preview.length === 0
                            text: "(no preview)"
                            opacity: 0.6
                        }
                    }
                    RowLayout {
                        Layout.fillWidth: true
                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 0
                            Kirigami.Heading { level: 4; text: tile.modelData.name; Layout.fillWidth: true; elide: Text.ElideRight }
                            QQC2.Label {
                                text: tile.modelData.current ? "In use" : (tile.modelData.user ? "Downloaded" : "Installed")
                                font: Kirigami.Theme.smallFont
                                opacity: 0.7
                            }
                        }
                        QQC2.Button {
                            visible: !tile.modelData.current
                            text: "Use"
                            onClicked: {
                                if (backend.applyIconTheme(tile.modelData.id)) {
                                    win.showPassiveNotification(tile.modelData.name + " icons applied");
                                    page.themes = backend.iconThemes();
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
