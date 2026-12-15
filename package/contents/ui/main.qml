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

    Style { id: style }

    readonly property var cfg: Plasmoid.configuration

    readonly property var sectionFiles: ({
        clock: "Clock.qml",
        music: "MusicCard.qml",
        equalizer: "Equalizer.qml",
        stats: "StatsRow.qml"
    })
    readonly property var sectionHints: ({
        clock: "",
        music: "Music controls need Plasma's media controller (plasma-workspace).",
        equalizer: "Equalizer needs: sudo pacman -S --needed cava python-websockets qt6-websockets",
        stats: ""
    })

    // Sections in the user's order, without the hidden ones.
    readonly property var visibleSections: {
        const all = ["clock", "music", "equalizer", "stats"];
        const order = String(cfg.sectionOrder || "").split(",")
            .map(s => s.trim()).filter(s => all.includes(s));
        for (const s of all)
            if (!order.includes(s))
                order.push(s);
        const shown = {
            clock: cfg.showClock,
            music: cfg.showMusic,
            equalizer: cfg.showEqualizer,
            stats: cfg.showStats
        };
        return order.filter(s => shown[s]);
    }

    // Loads one section file. If it can't load (for example a missing Qt
    // module), it shows a hint instead of breaking the whole widget.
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
        }
        Text {
            id: hintText
            width: parent.width
            visible: loader.status === Loader.Error && section.hint.length > 0
            text: section.hint
            color: "white"
            opacity: 0.7
            wrapMode: Text.WordWrap
            font.pixelSize: Kirigami.Units.gridUnit * 0.75
        }
    }

    fullRepresentation: Item {
        id: card

        readonly property real pad: style.unit * 1.1

        Layout.minimumWidth: style.unit * 12
        Layout.minimumHeight: style.unit * 3
        Layout.preferredWidth: style.unit * 22
        Layout.preferredHeight: content.implicitHeight + pad * 2

        // --- Glass card -------------------------------------------------
        Rectangle {
            id: glass
            anchors.fill: parent
            radius: root.cfg.cornerRadius
            color: Qt.rgba(style.tint.r, style.tint.g, style.tint.b, root.cfg.glassOpacity / 100)
            border.width: root.cfg.showBorder ? 1 : 0
            border.color: Qt.rgba(1, 1, 1, 0.14)
            layer.enabled: root.cfg.showShadow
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
            visible: root.cfg.showSheen
            gradient: Gradient {
                GradientStop { position: 0.0; color: Qt.rgba(1, 1, 1, 0.10) }
                GradientStop { position: 0.45; color: Qt.rgba(1, 1, 1, 0.0) }
            }
        }
        // Faint accent glow at the bottom
        Rectangle {
            anchors.fill: glass
            radius: glass.radius
            visible: root.cfg.showSheen
            gradient: Gradient {
                GradientStop { position: 0.6; color: "transparent" }
                GradientStop { position: 1.0; color: Qt.rgba(style.accent.r, style.accent.g, style.accent.b, 0.12) }
            }
        }
        // Neon border glow
        Rectangle {
            anchors.fill: glass
            radius: glass.radius
            color: "transparent"
            border.width: 1.5
            border.color: style.accent
            visible: style.glowBorder
            layer.enabled: visible
            layer.effect: GlowEffect {
                glowColor: style.accent
                strength: style.glowStrength
            }
        }

        // --- Content ----------------------------------------------------
        ColumnLayout {
            id: content
            anchors.fill: parent
            anchors.margins: card.pad
            spacing: style.unit * 0.9

            Repeater {
                model: root.visibleSections
                delegate: SectionLoader {
                    required property string modelData
                    source: root.sectionFiles[modelData]
                    hint: root.sectionHints[modelData]
                    Layout.fillHeight: modelData === "equalizer"
                    Layout.minimumHeight: modelData === "equalizer" ? style.unit * 2 : 0
                }
            }
        }
    }
}
