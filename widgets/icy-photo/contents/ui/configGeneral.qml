import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts
import QtQuick.Dialogs
import org.kde.kirigami as Kirigami
import org.kde.kcmutils as KCM

KCM.SimpleKCM {
    property alias cfg_path: path.text
    property alias cfg_interval: interval.value
    property alias cfg_shuffle: shuffle.checked
    property alias cfg_fitMode: fitMode.currentIndex
    property alias cfg_showBorder: showBorder.checked

    function local(url) {
        return decodeURIComponent(url.toString().replace(/^file:\/\//, ""));
    }

    FileDialog {
        id: filePicker
        title: "Choose a picture"
        nameFilters: ["Images (*.png *.jpg *.jpeg *.webp *.gif *.bmp *.avif)"]
        onAccepted: path.text = local(selectedFile)
    }
    FolderDialog {
        id: folderPicker
        title: "Choose a folder of pictures"
        onAccepted: path.text = local(selectedFolder)
    }

    Kirigami.FormLayout {
        QQC2.TextField {
            id: path
            Kirigami.FormData.label: "Picture or folder:"
            Layout.preferredWidth: Kirigami.Units.gridUnit * 16
            placeholderText: "/home/you/Pictures/favorite.png"
        }
        RowLayout {
            QQC2.Button {
                icon.name: "image-x-generic"
                text: "Choose picture…"
                onClicked: filePicker.open()
            }
            QQC2.Button {
                icon.name: "folder-pictures"
                text: "Choose folder…"
                onClicked: folderPicker.open()
            }
        }

        Item { Kirigami.FormData.isSection: true }

        QQC2.SpinBox {
            id: interval
            Kirigami.FormData.label: "Slideshow every (s):"
            from: 5
            to: 3600
            stepSize: 5
        }
        QQC2.CheckBox {
            id: shuffle
            text: "Shuffle"
        }
        QQC2.ComboBox {
            id: fitMode
            Kirigami.FormData.label: "Fit:"
            model: ["Fill (crop)", "Fit whole picture"]
        }
        QQC2.CheckBox {
            id: showBorder
            Kirigami.FormData.label: "Frame:"
            text: "Frosted border"
        }
    }
}
