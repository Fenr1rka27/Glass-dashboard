import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.kirigami as Kirigami

PlasmoidItem {
    id: root

    preferredRepresentation: fullRepresentation
    Plasmoid.backgroundHints: PlasmaCore.Types.NoBackground

    readonly property var cfg: Plasmoid.configuration

    // A section that loads its QML file on demand. If the file can't load
    // (for example a missing Qt module), it shows a hint instead of breaking
    // the whole widget.
    component SectionLoader: Item {
        id: section
        property alias source: loader.source
        property string hint: ""
        Layout.fillWidth: true
        implicitHeight: loader.status === Loader.Ready && loader.item
                        ? loader.item.implicitHeight
                        : (hintText.visible ? hintText.implicitHeight : 0)

        Loader {
            id: loader
            anchors.fill: parent
            active: section.visible
        }
        Text {
            id: hintText
            width: parent.width
            visible: loader.status === Loader.Error
            text: section.hint
            color: "white"
            opacity: 0.7
            wrapMode: Text.WordWrap
            font.pixelSize: Kirigami.Units.gridUnit * 0.75
        }
    }

    fullRepresentation: Item {
        id: card

        readonly property real pad: Kirigami.Units.gridUnit * 1.1
        property date now: new Date()

        Layout.minimumWidth: Kirigami.Units.gridUnit * 14
        Layout.minimumHeight: Kirigami.Units.gridUnit * 4
        Layout.preferredWidth: Kirigami.Units.gridUnit * 22
        Layout.preferredHeight: content.implicitHeight + pad * 2

        Timer {
            interval: 1000
            running: root.cfg.showClock
            repeat: true
            triggeredOnStart: true
            onTriggered: card.now = new Date()
        }

        // --- Glass card -------------------------------------------------
        Rectangle {
            id: glass
            anchors.fill: parent
            radius: Kirigami.Units.gridUnit * 1.2
            color: Qt.rgba(0.06, 0.07, 0.10, root.cfg.glassOpacity / 100)
            border.width: 1
            border.color: Qt.rgba(1, 1, 1, 0.14)
            layer.enabled: true
            layer.effect: MultiEffect {
                shadowEnabled: true
                shadowColor: "black"
                shadowOpacity: 0.35
                shadowBlur: 0.8
                shadowVerticalOffset: 4
            }
        }
        // Top sheen
        Rectangle {
            anchors.fill: glass
            radius: glass.radius
            gradient: Gradient {
                GradientStop { position: 0.0; color: Qt.rgba(1, 1, 1, 0.10) }
                GradientStop { position: 0.45; color: Qt.rgba(1, 1, 1, 0.0) }
            }
        }
        // Faint accent glow at the bottom
        Rectangle {
            anchors.fill: glass
            radius: glass.radius
            readonly property color a: Kirigami.Theme.highlightColor
            gradient: Gradient {
                GradientStop { position: 0.6; color: "transparent" }
                GradientStop { position: 1.0; color: Qt.rgba(parent.a.r, parent.a.g, parent.a.b, 0.12) }
            }
        }

        // --- Content ----------------------------------------------------
        ColumnLayout {
            id: content
            anchors.fill: parent
            anchors.margins: card.pad
            spacing: Kirigami.Units.gridUnit * 0.9

            ColumnLayout {
                visible: root.cfg.showClock
                spacing: 0
                Layout.fillWidth: true

                Text {
                    text: Qt.formatTime(card.now, root.cfg.use24h ? "HH:mm" : "h:mm AP")
                    color: "white"
                    font.pixelSize: Kirigami.Units.gridUnit * 3.4
                    font.weight: Font.Light
                }
                Text {
                    text: Qt.formatDate(card.now, "dddd, d MMMM")
                    color: "white"
                    opacity: 0.75
                    font.pixelSize: Kirigami.Units.gridUnit * 0.95
                }
            }

            SectionLoader {
                visible: root.cfg.showMusic
                source: "MusicCard.qml"
                hint: "Music controls need Plasma's media controller (plasma-workspace)."
            }

            SectionLoader {
                visible: root.cfg.showEqualizer
                source: "Equalizer.qml"
                hint: "Equalizer needs: sudo pacman -S --needed cava python-websockets qt6-websockets"
                Layout.fillHeight: true
                Layout.minimumHeight: Kirigami.Units.gridUnit * 2.5
            }

            SectionLoader {
                visible: root.cfg.showStats
                source: "StatsRow.qml"
            }
        }
    }
}
