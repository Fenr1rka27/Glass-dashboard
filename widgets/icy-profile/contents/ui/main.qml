import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.kirigami as Kirigami
import org.kde.plasma.plasma5support as P5Support

PlasmoidItem {
    id: root

    preferredRepresentation: fullRepresentation
    Plasmoid.backgroundHints: PlasmaCore.Types.NoBackground

    IcyStyle { id: pal; syncTheme: true }

    property string userName: ""
    property string hostName: ""
    property string systemAvatar: ""
    property real uptimeSec: 0
    property date now: new Date()

    readonly property string avatar: pal.cfg.avatarPath ? pal.cfg.avatarPath : systemAvatar
    readonly property string greeting: {
        const h = now.getHours();
        if (h < 5) return "Good night";
        if (h < 12) return "Good morning";
        if (h < 18) return "Good afternoon";
        return "Good evening";
    }

    function uptimeText(s) {
        const d = Math.floor(s / 86400), h = Math.floor(s % 86400 / 3600), m = Math.floor(s % 3600 / 60);
        if (d > 0) return "Up " + d + "d " + h + "h";
        if (h > 0) return "Up " + h + "h " + m + "m";
        return "Up " + m + "m";
    }

    // User name, host name, uptime and the KDE user picture.
    readonly property string infoCmd:
        "echo \"USER:$(id -un)\"; " +
        "echo \"HOST:$(cat /etc/hostname 2>/dev/null || uname -n)\"; " +
        "echo \"UP:$(cut -d' ' -f1 /proc/uptime)\"; " +
        "for f in \"$HOME/.face.icon\" \"$HOME/.face\" \"/var/lib/AccountsService/icons/$(id -un)\"; do " +
        "if [ -r \"$f\" ]; then echo \"AVATAR:$f\"; break; fi; done"

    P5Support.DataSource {
        id: info
        engine: "executable"
        connectedSources: []
        onNewData: (sourceName, data) => {
            for (const line of String(data["stdout"] || "").split("\n")) {
                if (line.startsWith("USER:")) root.userName = line.slice(5).trim();
                else if (line.startsWith("HOST:")) root.hostName = line.slice(5).trim();
                else if (line.startsWith("UP:")) root.uptimeSec = parseFloat(line.slice(3)) || 0;
                else if (line.startsWith("AVATAR:")) root.systemAvatar = line.slice(7).trim();
            }
            disconnectSource(sourceName);
        }
    }

    // Fire-and-forget commands for the buttons.
    P5Support.DataSource {
        id: runner
        engine: "executable"
        connectedSources: []
        onNewData: (sourceName, data) => disconnectSource(sourceName)
    }
    function run(cmd) { runner.connectSource(cmd); }

    Timer {
        interval: 60000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: {
            root.now = new Date();
            info.connectSource(root.infoCmd);
        }
    }

    fullRepresentation: IcyCard {
        id: card
        preferredW: 15
        preferredH: 7.5

        ColumnLayout {
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            spacing: card.u * 0.9

            RowLayout {
                Layout.fillWidth: true
                spacing: card.u * 0.8

                // Round avatar
                Item {
                    Layout.preferredWidth: card.u * 3.2
                    Layout.preferredHeight: card.u * 3.2

                    Rectangle {
                        anchors.fill: parent
                        radius: width / 2
                        color: pal.chip
                        border.width: 2
                        border.color: pal.border
                    }
                    Kirigami.Icon {
                        anchors.centerIn: parent
                        width: parent.width * 0.55
                        height: width
                        source: "user-identity"
                        isMask: true
                        color: pal.subtext
                        visible: pic.status !== Image.Ready
                    }
                    Image {
                        id: pic
                        anchors.fill: parent
                        source: root.avatar ? "file://" + root.avatar : ""
                        fillMode: Image.PreserveAspectCrop
                        sourceSize: Qt.size(256, 256)
                        asynchronous: true
                        cache: false
                        visible: false
                    }
                    Rectangle {
                        id: mask
                        anchors.fill: parent
                        radius: width / 2
                        visible: false
                        layer.enabled: true
                    }
                    MultiEffect {
                        anchors.fill: parent
                        source: pic
                        maskEnabled: true
                        maskSource: mask
                        maskThresholdMin: 0.5
                        maskSpreadAtMin: 1.0
                        visible: pic.status === Image.Ready
                    }
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 0

                    Text {
                        Layout.fillWidth: true
                        text: root.userName ? root.userName + (root.hostName ? "@" + root.hostName : "") : "…"
                        color: pal.text
                        elide: Text.ElideRight
                        font.family: pal.font
                        font.pixelSize: card.u * 1.0
                        font.weight: Font.DemiBold
                    }
                    Text {
                        Layout.fillWidth: true
                        visible: pal.cfg.showUptime
                        text: root.uptimeText(root.uptimeSec)
                        color: pal.subtext
                        elide: Text.ElideRight
                        font.family: pal.font
                        font.pixelSize: card.u * 0.75
                    }
                    Text {
                        Layout.fillWidth: true
                        visible: pal.cfg.showGreeting
                        text: root.greeting
                        color: pal.subtext
                        elide: Text.ElideRight
                        font.family: pal.font
                        font.pixelSize: card.u * 0.75
                    }
                }
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: card.u * 0.4

                IcyButton {
                    size: card.u * 2
                    primary: true
                    iconName: "system-lock-screen"
                    label: "Lock"
                    onClicked: root.run("loginctl lock-session")
                }
                Item { Layout.fillWidth: true }
                IcyButton {
                    size: card.u * 2
                    visible: pal.cfg.showSettings
                    iconName: "configure"
                    onClicked: root.run("systemsettings")
                }
                IcyButton {
                    size: card.u * 2
                    iconName: "system-shutdown"
                    onClicked: root.run("dbus-send --session --type=method_call --dest=org.kde.LogoutPrompt /LogoutPrompt org.kde.LogoutPrompt.promptAll")
                }
            }
        }
    }
}
