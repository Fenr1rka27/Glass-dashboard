import QtQuick
import QtQuick.Layouts
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore

PlasmoidItem {
    id: root

    preferredRepresentation: fullRepresentation
    Plasmoid.backgroundHints: PlasmaCore.Types.NoBackground

    IcyStyle { id: pal; syncTheme: true }

    property date today: new Date()
    property int viewYear: today.getFullYear()
    property int viewMonth: today.getMonth()

    readonly property bool monday: pal.cfg.firstDayMonday
    readonly property bool showingToday: viewYear === today.getFullYear() && viewMonth === today.getMonth()

    // 42 dates (6 weeks) covering the visible month.
    readonly property var cells: {
        const first = new Date(viewYear, viewMonth, 1);
        const offset = (first.getDay() - (monday ? 1 : 0) + 7) % 7;
        const out = [];
        for (let i = 0; i < 42; i++)
            out.push(new Date(viewYear, viewMonth, 1 - offset + i));
        return out;
    }
    readonly property var dayNames: {
        const out = [];
        for (let i = 0; i < 7; i++) {
            const d = (i + (monday ? 1 : 0)) % 7;
            out.push(Qt.locale().dayName(d, Locale.ShortFormat).slice(0, 2));
        }
        return out;
    }

    function shift(months) {
        const d = new Date(viewYear, viewMonth + months, 1);
        viewYear = d.getFullYear();
        viewMonth = d.getMonth();
    }
    function goToday() {
        viewYear = today.getFullYear();
        viewMonth = today.getMonth();
    }

    Timer {
        interval: 60000
        running: true
        repeat: true
        onTriggered: {
            const n = new Date();
            if (n.getDate() !== root.today.getDate()) {
                const follow = root.showingToday;
                root.today = n;
                if (follow)
                    root.goToday();
            }
        }
    }

    fullRepresentation: IcyCard {
        id: card
        preferredW: 13
        preferredH: 13

        ColumnLayout {
            anchors.fill: parent
            spacing: card.u * 0.4

            RowLayout {
                Layout.fillWidth: true

                Text {
                    Layout.fillWidth: true
                    text: Qt.locale().standaloneMonthName(root.viewMonth) + " " + root.viewYear
                    color: pal.text
                    elide: Text.ElideRight
                    font.family: pal.font
                    font.pixelSize: card.u * 1.05
                    font.weight: Font.DemiBold
                    MouseArea {
                        anchors.fill: parent
                        cursorShape: root.showingToday ? Qt.ArrowCursor : Qt.PointingHandCursor
                        onClicked: root.goToday()
                    }
                }
                IcyButton {
                    size: card.u * 1.6
                    iconName: "go-previous"
                    onClicked: root.shift(-1)
                }
                IcyButton {
                    size: card.u * 1.6
                    iconName: "go-next"
                    onClicked: root.shift(1)
                }
            }

            GridLayout {
                Layout.fillWidth: true
                Layout.fillHeight: true
                columns: 7
                rowSpacing: 0
                columnSpacing: 0
                uniformCellWidths: true
                uniformCellHeights: true

                Repeater {
                    model: root.dayNames
                    delegate: Text {
                        required property string modelData
                        required property int index
                        readonly property bool weekend: root.monday ? index >= 5 : (index === 0 || index === 6)
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        horizontalAlignment: Text.AlignHCenter
                        verticalAlignment: Text.AlignVCenter
                        text: modelData
                        color: weekend && pal.cfg.tintWeekends ? pal.primary : pal.subtext
                        font.family: pal.font
                        font.pixelSize: card.u * 0.7
                        font.weight: Font.DemiBold
                    }
                }

                Repeater {
                    model: root.cells
                    delegate: Item {
                        id: cell
                        required property var modelData
                        readonly property bool inMonth: modelData.getMonth() === root.viewMonth
                        readonly property bool isToday: modelData.getFullYear() === root.today.getFullYear()
                                                        && modelData.getMonth() === root.today.getMonth()
                                                        && modelData.getDate() === root.today.getDate()
                        readonly property bool weekend: modelData.getDay() === 0 || modelData.getDay() === 6
                        Layout.fillWidth: true
                        Layout.fillHeight: true

                        Rectangle {
                            anchors.centerIn: parent
                            width: Math.min(parent.width, parent.height) * 0.86
                            height: width
                            radius: width / 2
                            color: cell.isToday ? pal.primary : (hover.containsMouse ? pal.chip : "transparent")
                        }
                        Text {
                            anchors.centerIn: parent
                            visible: cell.inMonth || pal.cfg.showOtherMonths
                            text: cell.modelData.getDate()
                            color: cell.isToday ? pal.primaryText
                                 : !cell.inMonth ? pal.faint
                                 : (cell.weekend && pal.cfg.tintWeekends ? pal.primary : pal.text)
                            font.family: pal.font
                            font.pixelSize: card.u * 0.8
                            font.weight: cell.isToday ? Font.Bold : Font.Normal
                        }
                        MouseArea {
                            id: hover
                            anchors.fill: parent
                            hoverEnabled: true
                        }
                    }
                }
            }
        }
    }
}
