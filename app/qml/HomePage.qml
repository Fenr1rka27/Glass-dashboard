import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts
import org.kde.kirigami as Kirigami

// Every Glass / Icy widget: the ones placed on your desktop or panels, and
// installed ones you haven't placed yet.
Kirigami.ScrollablePage {
    id: page
    title: "Widgets"

    readonly property var notPlaced: {
        const types = win.placed.map(w => w.type);
        return win.installed.filter(p => types.indexOf(p.id) < 0);
    }

    actions: [
        Kirigami.Action {
            text: "Refresh"
            icon.name: "view-refresh"
            onTriggered: win.refresh()
        },
        Kirigami.Action {
            text: "Restart Plasma"
            icon.name: "system-reboot"
            tooltip: "Reloads all widgets. Use it if a change doesn't show up."
            onTriggered: backend.restartPlasma()
        }
    ]

    Timer { id: refreshLater; interval: 900; onTriggered: win.refresh() }

    ColumnLayout {
        spacing: Kirigami.Units.largeSpacing

        Kirigami.PlaceholderMessage {
            visible: win.installed.length === 0
            Layout.fillWidth: true
            Layout.topMargin: Kirigami.Units.gridUnit * 4
            icon.name: "plasma"
            text: "No Glass widgets installed"
            explanation: "Run ./install.sh in the Glass-dashboard folder, then press Refresh."
        }

        Kirigami.Heading {
            visible: win.placed.length > 0
            level: 3
            text: "On your desktop"
        }

        GridLayout {
            Layout.fillWidth: true
            columns: Math.max(1, Math.floor(page.width / (Kirigami.Units.gridUnit * 16)))
            columnSpacing: Kirigami.Units.largeSpacing
            rowSpacing: Kirigami.Units.largeSpacing

            Repeater {
                model: win.placed
                delegate: WidgetTile {
                    required property var modelData
                    Layout.fillWidth: true
                    iconName: modelData.icon
                    title: modelData.name
                    subtitle: (modelData.inPanel ? "In a panel" : "On the desktop") + (modelData.screen > 0 ? " · screen " + (modelData.screen + 1) : "")
                    buttonText: "Settings"
                    onActivated: win.openWidget(modelData)
                }
            }
        }

        Kirigami.Heading {
            visible: page.notPlaced.length > 0
            Layout.topMargin: Kirigami.Units.largeSpacing
            level: 3
            text: "Installed, not on your desktop"
        }

        GridLayout {
            Layout.fillWidth: true
            columns: Math.max(1, Math.floor(page.width / (Kirigami.Units.gridUnit * 16)))
            columnSpacing: Kirigami.Units.largeSpacing
            rowSpacing: Kirigami.Units.largeSpacing

            Repeater {
                model: page.notPlaced
                delegate: WidgetTile {
                    required property var modelData
                    Layout.fillWidth: true
                    iconName: modelData.icon
                    title: modelData.name
                    subtitle: modelData.description
                    buttonText: modelData.id === "icy.dock" ? "" : "Add to desktop"
                    dimmed: true
                    onActivated: {
                        if (modelData.id === "icy.dock") return;
                        if (backend.addWidget(modelData.id)) {
                            win.showPassiveNotification(modelData.name + " added to your desktop");
                            refreshLater.restart();
                        }
                    }
                }
            }
        }

        QQC2.Label {
            visible: page.notPlaced.some(p => p.id === "icy.dock")
            Layout.fillWidth: true
            wrapMode: Text.WordWrap
            opacity: 0.7
            text: "Icy Dock goes in a panel: run ./setup-dock-panel.sh, or add it to a panel from Plasma's edit mode."
        }
    }
}
