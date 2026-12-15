import QtQuick
import QtWebSockets
import org.kde.kirigami as Kirigami
import org.kde.plasma.plasmoid
import org.kde.plasma.plasma5support as P5Support

// Live equalizer bars. Audio levels come from cava, which a small Python
// helper (contents/code/cava_bridge.py) streams to us over a local websocket.
Item {
    id: eq

    implicitHeight: Kirigami.Units.gridUnit * 4

    readonly property int barCount: Math.max(8, Math.min(64, Plasmoid.configuration.barCount))
    readonly property color accent: Kirigami.Theme.highlightColor
    readonly property real gap: Math.max(2, width / barCount * 0.28)
    readonly property real barWidth: Math.max(1, (width - gap * (barCount - 1)) / barCount)
    readonly property string helperPath: decodeURIComponent(
        Qt.resolvedUrl("../code/cava_bridge.py").toString().replace(/^file:\/\//, ""))

    property var levels: []
    property real lastLaunch: 0
    property int failures: 0

    P5Support.DataSource {
        id: launcher
        engine: "executable"
        connectedSources: []
        onNewData: (sourceName, data) => disconnectSource(sourceName)
    }

    function launchHelper() {
        const now = Date.now();
        if (now - lastLaunch < 5000)
            return;
        lastLaunch = now;
        // setsid -f detaches the helper; if one is already running it exits on its own.
        launcher.connectSource("setsid -f python3 '" + helperPath + "' >/dev/null 2>&1; echo started");
    }

    function handleFrame(msg) {
        const raw = msg.split(";");
        const n = raw[raw.length - 1] === "" ? raw.length - 1 : raw.length;
        if (n <= 0)
            return;
        const out = new Array(barCount);
        for (let i = 0; i < barCount; i++) {
            const a = Math.floor(i * n / barCount);
            const b = Math.max(a + 1, Math.floor((i + 1) * n / barCount));
            let s = 0;
            for (let j = a; j < b; j++)
                s += Number(raw[j]) || 0;
            out[i] = Math.min(1, s / (b - a) / 100);
        }
        levels = out;
    }

    WebSocket {
        id: socket
        url: "ws://127.0.0.1:47811"
        active: false
        onTextMessageReceived: message => eq.handleFrame(message)
        onStatusChanged: {
            if (socket.status === WebSocket.Open) {
                eq.failures = 0;
            } else if (socket.status === WebSocket.Error || socket.status === WebSocket.Closed) {
                socket.active = false;
                eq.levels = [];
                eq.failures++;
                eq.launchHelper();
                reconnect.restart();
            }
        }
    }

    Timer {
        id: reconnect
        interval: 2000
        onTriggered: socket.active = true
    }

    Component.onCompleted: {
        launchHelper();
        reconnect.start();
    }

    Repeater {
        model: eq.barCount
        delegate: Rectangle {
            required property int index
            readonly property real level: eq.levels.length > index ? eq.levels[index] : 0
            x: index * (eq.barWidth + eq.gap)
            width: eq.barWidth
            height: Math.max(3, level * eq.height)
            y: eq.height - height
            radius: Math.min(width / 2, 4)
            opacity: 0.55 + 0.45 * level
            gradient: Gradient {
                GradientStop { position: 0.0; color: Qt.lighter(eq.accent, 1.6) }
                GradientStop { position: 1.0; color: eq.accent }
            }
        }
    }

    Text {
        anchors.centerIn: parent
        visible: socket.status !== WebSocket.Open && eq.failures >= 3
        text: "Visualizer not running. Install: sudo pacman -S --needed cava python-websockets"
        color: "white"
        opacity: 0.7
        width: parent.width
        horizontalAlignment: Text.AlignHCenter
        wrapMode: Text.WordWrap
        font.pixelSize: Kirigami.Units.gridUnit * 0.75
    }
}
