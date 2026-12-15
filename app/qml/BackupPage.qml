import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts
import QtQuick.Dialogs
import QtCore
import org.kde.kirigami as Kirigami

// Save / load the whole setup (theme, animations, every widget's settings) as one file.
Kirigami.ScrollablePage {
    id: page
    title: "Backup & restore"

    property string status: ""

    FileDialog {
        id: saveDialog
        title: "Save backup"
        fileMode: FileDialog.SaveFile
        nameFilters: ["Glass Settings backup (*.json)"]
        defaultSuffix: "json"
        currentFile: "file://" + StandardPaths.writableLocation(StandardPaths.HomeLocation) + "/glass-widgets-backup.json"
        onAccepted: page.status = backend.backup(selectedFile.toString())
    }
    FileDialog {
        id: openDialog
        title: "Restore backup"
        fileMode: FileDialog.OpenFile
        nameFilters: ["Glass Settings backup (*.json)", "All files (*)"]
        onAccepted: {
            page.status = backend.restore(openDialog.selectedFile.toString());
            win.refresh();
        }
    }

    ColumnLayout {
        spacing: Kirigami.Units.largeSpacing

        Kirigami.Heading { level: 3; text: "Back up everything" }
        QQC2.Label {
            Layout.fillWidth: true
            wrapMode: Text.WordWrap
            text: "Saves your theme, animation settings and the settings of every placed widget into one file. Keep it with your dotfiles or move it to another computer."
        }
        QQC2.Button {
            text: "Save backup…"
            icon.name: "document-save"
            onClicked: saveDialog.open()
        }

        Kirigami.Separator { Layout.fillWidth: true; Layout.topMargin: Kirigami.Units.largeSpacing }

        Kirigami.Heading { level: 3; text: "Restore" }
        QQC2.Label {
            Layout.fillWidth: true
            wrapMode: Text.WordWrap
            text: "Applies a backup to the widgets on this desktop. A widget that no longer exists is matched to another of the same kind."
        }
        QQC2.Button {
            text: "Restore from file…"
            icon.name: "document-open"
            onClicked: openDialog.open()
        }

        Kirigami.InlineMessage {
            Layout.fillWidth: true
            visible: page.status.length > 0
            text: page.status
            type: Kirigami.MessageType.Information
            showCloseButton: true
        }
    }
}
