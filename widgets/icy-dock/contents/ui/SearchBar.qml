/*
 * Search pill that sits in the dock next to the launcher. Clicking it (or the
 * widget's global shortcut) opens a glass popup right above the dock with a
 * live search field and app results from Plasma's own launcher search.
 */
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QQC2
import org.kde.plasma.core as PlasmaCore
import org.kde.kirigami as Kirigami
import org.kde.plasma.private.kicker as Kicker

Item {
    id: bar

    IcyStyle { id: pal }

    required property Item dock
    required property var appletInterface
    property int barWidth: 170

    readonly property bool open: popup.visible

    width: barWidth + Kirigami.Units.smallSpacing * 2
    height: dock.height

    function toggle() {
        if (popup.visible) {
            popup.visible = false;
        } else {
            field.text = "";
            popup.visible = true;
            popup.requestActivate();
            field.forceActiveFocus();
            if (pal.on("popupSlide")) intro.restart(); else glass.opacity = 1;
        }
    }

    Kicker.RunnerModel {
        id: runnerModel
        appletInterface: bar.appletInterface
        runners: ["krunner_services", "krunner_systemsettings", "calculator"]
        mergeResults: true
        query: field.text
    }

    readonly property var results: runnerModel.count > 0 ? runnerModel.modelForRow(0) : null

    function launch(row) {
        if (!results || row < 0 || row >= results.count) return;
        results.trigger(row, "", null);
        popup.visible = false;
    }

    // ---- the pill in the dock -------------------------------------------
    Rectangle {
        id: pill
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: dock.pad + (dock.iconSize - height) / 2
        width: bar.barWidth
        height: Math.round(dock.iconSize * 0.82)
        radius: height / 2
        color: hoverArea.containsMouse || bar.open ? pal.chipHover : pal.chip
        border.width: 1
        border.color: bar.open ? dock.accent : pal.chipBorder
        scale: hoverArea.pressed ? 0.95 : (hoverArea.containsMouse ? 1.04 : 1)
        Behavior on color { ColorAnimation { duration: pal.dur(180) } }
        Behavior on border.color { ColorAnimation { duration: pal.dur(180) } }
        Behavior on scale { NumberAnimation { duration: pal.dur(180); easing.type: Easing.OutBack } }

        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: Math.round(pill.height * 0.36)
            anchors.rightMargin: Math.round(pill.height * 0.36)
            spacing: Kirigami.Units.smallSpacing

            Kirigami.Icon {
                source: "search"
                color: dock.ink
                isMask: true
                Layout.preferredWidth: Math.round(pill.height * 0.46)
                Layout.preferredHeight: Layout.preferredWidth
            }
            Text {
                Layout.fillWidth: true
                text: field.text.length > 0 ? field.text : i18n("Search apps")
                color: dock.ink
                opacity: field.text.length > 0 ? 0.95 : 0.55
                elide: Text.ElideRight
                font.pixelSize: Math.round(pill.height * 0.4)
                renderType: Text.NativeRendering
            }
        }

        MouseArea {
            id: hoverArea
            anchors.fill: parent
            hoverEnabled: true
            onClicked: bar.toggle()
        }
    }

    // ---- results popup ---------------------------------------------------
    PlasmaCore.Dialog {
        id: popup
        visualParent: pill
        location: PlasmaCore.Types.BottomEdge
        type: PlasmaCore.Dialog.PopupMenu
        flags: Qt.WindowStaysOnTopHint
        hideOnWindowDeactivate: true
        backgroundHints: PlasmaCore.Dialog.NoBackground

        mainItem: Item {
            id: panel
            width: Kirigami.Units.gridUnit * 24
            height: Kirigami.Units.gridUnit * 22

            Keys.forwardTo: [field]

            Rectangle {
                id: glass
                anchors.fill: parent
                radius: pal.theme.radius
                color: pal.alpha(pal.mix(pal.theme.surface, pal.accent, pal.theme.accentTint), Math.max(0.9, pal.surfaceOpacity))
                border.width: 1
                border.color: pal.border

                // slide-up + fade when opened
                opacity: 0
                transform: Translate { id: lift; y: 0 }
            }

            ParallelAnimation {
                id: intro
                NumberAnimation { target: glass; property: "opacity"; from: 0; to: 1; duration: pal.dur(200) }
                NumberAnimation { target: lift; property: "y"; from: 18; to: 0; duration: pal.dur(320); easing.type: Easing.OutCubic }
            }

            ColumnLayout {
                anchors.fill: glass
                anchors.margins: 14
                opacity: glass.opacity
                transform: Translate { y: lift.y }
                spacing: 10

                ListView {
                    id: list
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    clip: true
                    verticalLayoutDirection: ListView.BottomToTop   // best match sits next to the field
                    model: bar.results
                    currentIndex: 0
                    highlightMoveDuration: 120
                    keyNavigationEnabled: false

                    highlight: Rectangle {
                        radius: 14
                        color: Qt.rgba(bar.dock.accent.r, bar.dock.accent.g, bar.dock.accent.b, 0.18)
                    }

                    add: Transition {
                        NumberAnimation { property: "opacity"; from: 0; to: 1; duration: 180 }
                    }

                    delegate: Item {
                        id: row
                        required property int index
                        required property var model
                        width: ListView.view.width
                        height: Kirigami.Units.gridUnit * 2.6

                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: 10
                            anchors.rightMargin: 10
                            spacing: 12
                            Kirigami.Icon {
                                source: row.model.decoration
                                Layout.preferredWidth: Kirigami.Units.iconSizes.medium
                                Layout.preferredHeight: Kirigami.Units.iconSizes.medium
                            }
                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: 0
                                Text {
                                    Layout.fillWidth: true
                                    text: row.model.display || ""
                                    color: bar.dock.ink
                                    elide: Text.ElideRight
                                    font.weight: Font.DemiBold
                                }
                                Text {
                                    Layout.fillWidth: true
                                    visible: text.length > 0
                                    text: row.model.description || ""
                                    color: bar.dock.ink
                                    opacity: 0.6
                                    elide: Text.ElideRight
                                    font: Kirigami.Theme.smallFont
                                }
                            }
                        }
                        MouseArea {
                            anchors.fill: parent
                            hoverEnabled: true
                            onEntered: list.currentIndex = row.index
                            onClicked: bar.launch(row.index)
                        }
                    }

                    Text {
                        anchors.centerIn: parent
                        visible: list.count === 0
                        text: field.text.length ? i18n("No matches") : i18n("Type to search apps and settings")
                        color: bar.dock.ink
                        opacity: 0.5
                    }
                }

                QQC2.TextField {
                    id: field
                    Layout.fillWidth: true
                    placeholderText: i18n("Search apps")
                    color: bar.dock.ink
                    leftPadding: 38
                    font.pixelSize: Math.round(Kirigami.Units.gridUnit * 0.9)
                    background: Rectangle {
                        implicitHeight: 40
                        radius: 20
                        color: pal.chipHover
                        border.width: 1.5
                        border.color: bar.dock.accent
                    }
                    Kirigami.Icon {
                        source: "search"
                        isMask: true
                        color: bar.dock.ink
                        width: 18; height: 18
                        anchors.left: parent.left
                        anchors.leftMargin: 14
                        anchors.verticalCenter: parent.verticalCenter
                    }

                    onTextChanged: list.currentIndex = 0
                    Keys.onUpPressed: list.currentIndex = Math.min(list.count - 1, list.currentIndex + 1)
                    Keys.onDownPressed: list.currentIndex = Math.max(0, list.currentIndex - 1)
                    Keys.onEscapePressed: popup.visible = false
                    onAccepted: bar.launch(list.currentIndex)
                }
            }
        }
    }
}
