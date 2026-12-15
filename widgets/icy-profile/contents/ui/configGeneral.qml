import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts
import QtQuick.Dialogs
import org.kde.kirigami as Kirigami
import org.kde.kcmutils as KCM

KCM.SimpleKCM {
    property alias cfg_avatarPath: avatarPath.text
    property alias cfg_showGreeting: showGreeting.checked
    property alias cfg_showUptime: showUptime.checked
    property alias cfg_showSettings: showSettings.checked

    FileDialog {
        id: picker
        title: "Choose a picture"
        nameFilters: ["Images (*.png *.jpg *.jpeg *.webp *.gif *.bmp)"]
        onAccepted: avatarPath.text = decodeURIComponent(selectedFile.toString().replace(/^file:\/\//, ""))
    }

    Kirigami.FormLayout {
        RowLayout {
            Kirigami.FormData.label: "Avatar:"
            QQC2.TextField {
                id: avatarPath
                Layout.preferredWidth: Kirigami.Units.gridUnit * 14
                placeholderText: "Empty = your KDE user picture"
            }
            QQC2.Button {
                icon.name: "document-open"
                text: "Browse…"
                onClicked: picker.open()
            }
        }
        QQC2.CheckBox {
            id: showGreeting
            Kirigami.FormData.label: "Show:"
            text: "Greeting (Good morning…)"
        }
        QQC2.CheckBox {
            id: showUptime
            text: "Uptime"
        }
        QQC2.CheckBox {
            id: showSettings
            text: "Settings button"
        }
    }
}
