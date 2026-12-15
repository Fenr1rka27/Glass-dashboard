import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts
import org.kde.kirigami as Kirigami

// Get widgets: our own collection straight from GitHub, plus the KDE Store.
Kirigami.ScrollablePage {
    id: page
    title: "Get widgets"

    property var items: []
    property bool loading: true
    property bool busy: false
    property string status: ""

    function versionNewer(remote, local) {
        const a = String(remote).split(".").map(Number), b = String(local).split(".").map(Number);
        for (let i = 0; i < Math.max(a.length, b.length); i++) {
            if ((a[i] || 0) !== (b[i] || 0)) return (a[i] || 0) > (b[i] || 0);
        }
        return false;
    }
    function install(folders) {
        busy = true;
        status = "Downloading and installing…";
        backend.installFromCollection(folders);
    }

    Component.onCompleted: backend.fetchCollection()
    Connections {
        target: backend
        function onCollectionReady(list) { page.items = list; page.loading = false; }
        function onInstallFinished(ok, message) {
            page.busy = false;
            page.status = message;
            win.refresh();
            page.loading = true;
            backend.fetchCollection();
        }
    }

    actions: [
        Kirigami.Action {
            text: "Update all"
            icon.name: "update-none"
            enabled: !page.busy && page.items.some(i => i.installedVersion && page.versionNewer(i.remoteVersion, i.installedVersion))
            onTriggered: page.install(page.items.filter(i => i.installedVersion && page.versionNewer(i.remoteVersion, i.installedVersion)).map(i => i.folder))
        },
        Kirigami.Action {
            text: "KDE Store…"
            icon.name: "get-hot-new-stuff"
            tooltip: "Browse and install community widgets from store.kde.org"
            onTriggered: win.openStore("plasmoids.knsrc", "KDE Store: widgets")
        }
    ]

    ColumnLayout {
        spacing: Kirigami.Units.largeSpacing

        QQC2.Label {
            Layout.fillWidth: true
            wrapMode: Text.WordWrap
            opacity: 0.7
            text: "The Glass collection, straight from " + backend.sourceLabel() + ". For other people's widgets, use KDE Store… at the top."
        }

        Kirigami.InlineMessage {
            Layout.fillWidth: true
            visible: page.status.length > 0
            text: page.status
            type: page.busy ? Kirigami.MessageType.Information
                 : (page.status.indexOf("failed") >= 0 ? Kirigami.MessageType.Error : Kirigami.MessageType.Positive)
            actions: [
                Kirigami.Action {
                    visible: !page.busy && page.status.indexOf("Restart") >= 0
                    text: "Restart Plasma"
                    icon.name: "system-reboot"
                    onTriggered: backend.restartPlasma()
                }
            ]
        }

        QQC2.BusyIndicator {
            visible: page.loading
            running: visible
            Layout.alignment: Qt.AlignHCenter
        }

        Repeater {
            model: page.items
            delegate: Rectangle {
                id: card
                required property var modelData
                readonly property bool installedNow: modelData.installedVersion.length > 0
                readonly property bool updatable: installedNow && page.versionNewer(modelData.remoteVersion, modelData.installedVersion)
                Layout.fillWidth: true
                implicitHeight: row.implicitHeight + Kirigami.Units.largeSpacing * 2
                radius: Kirigami.Units.cornerRadius * 2
                color: Kirigami.Theme.alternateBackgroundColor
                border.width: 1
                border.color: Qt.rgba(Kirigami.Theme.textColor.r, Kirigami.Theme.textColor.g, Kirigami.Theme.textColor.b, 0.12)

                RowLayout {
                    id: row
                    anchors.fill: parent
                    anchors.margins: Kirigami.Units.largeSpacing
                    spacing: Kirigami.Units.largeSpacing
                    Kirigami.Icon {
                        source: card.modelData.icon
                        Layout.preferredWidth: Kirigami.Units.iconSizes.large
                        Layout.preferredHeight: Kirigami.Units.iconSizes.large
                    }
                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 0
                        Kirigami.Heading { level: 4; text: card.modelData.name }
                        QQC2.Label {
                            Layout.fillWidth: true
                            text: card.modelData.description
                            wrapMode: Text.WordWrap
                            opacity: 0.75
                        }
                        QQC2.Label {
                            text: card.installedNow
                                  ? "Installed " + card.modelData.installedVersion + (card.updatable ? "  →  " + card.modelData.remoteVersion + " available" : "")
                                  : "Version " + card.modelData.remoteVersion
                            font: Kirigami.Theme.smallFont
                            color: card.updatable ? Kirigami.Theme.positiveTextColor : Kirigami.Theme.disabledTextColor
                        }
                    }
                    QQC2.Button {
                        enabled: !page.busy && (!card.installedNow || card.updatable)
                        text: !card.installedNow ? "Install" : (card.updatable ? "Update" : "Installed")
                        icon.name: !card.installedNow ? "download" : (card.updatable ? "update-none" : "checkmark")
                        onClicked: page.install([card.modelData.folder])
                    }
                }
            }
        }
    }
}
