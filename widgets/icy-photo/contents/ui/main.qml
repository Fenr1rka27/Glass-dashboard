import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import Qt.labs.folderlistmodel
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.kirigami as Kirigami

// Rounded picture tile: one image, or a slideshow of a folder with a crossfade.
PlasmoidItem {
    id: root

    preferredRepresentation: fullRepresentation
    Plasmoid.backgroundHints: PlasmaCore.Types.NoBackground

    IcyStyle { id: pal; syncTheme: true }

    readonly property string path: String(pal.cfg.path || "").trim()
    readonly property bool isFile: /\.(png|jpe?g|webp|gif|bmp|avif)$/i.test(path)

    property int picIndex: 0
    property string current: ""

    FolderListModel {
        id: folder
        folder: root.path && !root.isFile ? "file://" + root.path : ""
        nameFilters: ["*.png", "*.jpg", "*.jpeg", "*.webp", "*.gif", "*.bmp", "*.avif",
                      "*.PNG", "*.JPG", "*.JPEG", "*.WEBP"]
        showDirs: false
        sortField: FolderListModel.Name
        onCountChanged: root.pick(false)
    }

    function pick(advance) {
        if (!path) {
            current = "";
            return;
        }
        if (isFile) {
            current = "file://" + path;
            return;
        }
        if (folder.count === 0) {
            current = "";
            return;
        }
        if (advance) {
            if (pal.cfg.shuffle && folder.count > 1) {
                let n = picIndex;
                while (n === picIndex)
                    n = Math.floor(Math.random() * folder.count);
                picIndex = n;
            } else {
                picIndex = (picIndex + 1) % folder.count;
            }
        } else {
            picIndex = Math.min(picIndex, folder.count - 1);
        }
        current = folder.get(picIndex, "fileUrl").toString();
    }

    onPathChanged: { picIndex = 0; pick(false); }
    Component.onCompleted: pick(false)

    Timer {
        interval: Math.max(5, pal.cfg.interval) * 1000
        running: !root.isFile && folder.count > 1
        repeat: true
        onTriggered: root.pick(true)
    }

    fullRepresentation: Item {
        id: frame

        Layout.minimumWidth: pal.unit * 4
        Layout.minimumHeight: pal.unit * 4
        Layout.preferredWidth: pal.unit * 11
        Layout.preferredHeight: pal.unit * 11

        // Two stacked images; the newer one fades in over the older one.
        property bool showA: true
        property string urlA: ""
        property string urlB: ""
        readonly property string target: root.current

        onTargetChanged: {
            if (showA) { urlB = target; } else { urlA = target; }
        }
        Component.onCompleted: urlA = target

        Rectangle {
            id: shadowShape
            anchors.fill: parent
            radius: pal.radius
            color: pal.surface
            visible: pal.shadowOpacity > 0
            layer.enabled: visible
            layer.effect: MultiEffect {
                shadowEnabled: true
                shadowColor: pal.shadowColor
                shadowOpacity: pal.shadowOpacity
                shadowBlur: 0.9
                shadowVerticalOffset: 3
            }
        }

        Item {
            id: pictures
            anchors.fill: parent
            visible: false

            Image {
                id: imgA
                anchors.fill: parent
                source: frame.urlA
                fillMode: pal.cfg.fitMode === 1 ? Image.PreserveAspectFit : Image.PreserveAspectCrop
                asynchronous: true
                sourceSize: Qt.size(Math.max(512, frame.width * 2), Math.max(512, frame.height * 2))
                opacity: frame.showA ? 1 : 0
                Behavior on opacity { NumberAnimation { duration: pal.on("crossfade") ? pal.dur(700) : 0; easing.type: Easing.InOutQuad } }
                onStatusChanged: if (status === Image.Ready && !frame.showA) frame.showA = true
            }
            Image {
                id: imgB
                anchors.fill: parent
                source: frame.urlB
                fillMode: imgA.fillMode
                asynchronous: true
                sourceSize: imgA.sourceSize
                opacity: frame.showA ? 0 : 1
                Behavior on opacity { NumberAnimation { duration: pal.on("crossfade") ? pal.dur(700) : 0; easing.type: Easing.InOutQuad } }
                onStatusChanged: if (status === Image.Ready && frame.showA) frame.showA = false
            }
        }
        Rectangle {
            id: mask
            anchors.fill: parent
            radius: pal.radius
            visible: false
            layer.enabled: true
        }
        MultiEffect {
            anchors.fill: parent
            source: pictures
            maskEnabled: true
            maskSource: mask
            maskThresholdMin: 0.5
            maskSpreadAtMin: 1.0
        }

        // Frosted border on top
        Rectangle {
            anchors.fill: parent
            radius: pal.radius
            color: "transparent"
            visible: pal.cfg.showBorder
            border.width: Math.max(2, pal.unit * 0.18)
            border.color: pal.border
        }

        // Placeholder
        ColumnLayout {
            anchors.centerIn: parent
            width: parent.width * 0.8
            visible: !root.current
            spacing: pal.unit * 0.4
            Kirigami.Icon {
                Layout.alignment: Qt.AlignHCenter
                Layout.preferredWidth: pal.unit * 2.4
                Layout.preferredHeight: pal.unit * 2.4
                source: "photo"
                isMask: true
                color: pal.subtext
            }
            Text {
                Layout.fillWidth: true
                horizontalAlignment: Text.AlignHCenter
                wrapMode: Text.WordWrap
                text: root.path ? "No pictures found" : "Choose a picture or folder in Configure…"
                color: pal.subtext
                font.family: pal.font
                font.pixelSize: pal.unit * 0.75
            }
        }

        MouseArea {
            anchors.fill: parent
            enabled: !root.isFile && folder.count > 1
            cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
            onClicked: root.pick(true)
        }
    }
}
