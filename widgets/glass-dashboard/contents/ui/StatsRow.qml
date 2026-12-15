import QtQuick
import QtQuick.Layouts
import org.kde.plasma.plasma5support as P5Support

// CPU, NVIDIA GPU (load + temp), RAM and disk usage, refreshed every 2 seconds.
Item {
    id: stats

    Style { id: pal }

    implicitHeight: tiles.implicitHeight

    readonly property string diskPath: String(pal.cfg.diskPath || "/").replace(/'/g, "")
    readonly property string diskLabel: {
        const parts = diskPath.split("/").filter(s => s.length > 0);
        return parts.length ? parts[parts.length - 1].toUpperCase() : "ROOT";
    }

    property real cpu: -1
    property real ram: -1
    property real gpu: -1
    property real gpuTemp: -1
    property real disk: -1
    property real prevTotal: 0
    property real prevIdle: 0

    readonly property string command:
        "head -n1 /proc/stat; " +
        "grep -E '^(MemTotal|MemAvailable):' /proc/meminfo; " +
        "printf 'GPU:%s\\n' \"$(nvidia-smi --query-gpu=utilization.gpu,temperature.gpu --format=csv,noheader,nounits 2>/dev/null | head -n1)\"; " +
        "printf 'DF:%s\\n' \"$(df -P '" + diskPath + "' 2>/dev/null | tail -n1)\""

    function parse(out) {
        let memTotal = 0, memAvail = 0;
        for (const line of out.split("\n")) {
            if (line.startsWith("cpu ")) {
                const v = line.trim().split(/\s+/).slice(1).map(Number);
                const total = v.reduce((a, b) => a + b, 0);
                const idle = v[3] + (v[4] || 0);
                if (prevTotal > 0 && total > prevTotal)
                    cpu = 100 * (1 - (idle - prevIdle) / (total - prevTotal));
                prevTotal = total;
                prevIdle = idle;
            } else if (line.startsWith("MemTotal:")) {
                memTotal = parseInt(line.split(/\s+/)[1]);
            } else if (line.startsWith("MemAvailable:")) {
                memAvail = parseInt(line.split(/\s+/)[1]);
            } else if (line.startsWith("GPU:")) {
                const g = line.slice(4).split(",").map(s => parseFloat(s));
                gpu = isNaN(g[0]) ? -1 : g[0];
                gpuTemp = isNaN(g[1]) ? -1 : g[1];
            } else if (line.startsWith("DF:")) {
                const f = line.slice(3).trim().split(/\s+/);
                const pct = f.length >= 5 ? parseInt(f[4]) : NaN;
                disk = isNaN(pct) ? -1 : pct;
            }
        }
        if (memTotal > 0)
            ram = 100 * (1 - memAvail / memTotal);
    }

    P5Support.DataSource {
        id: exec
        engine: "executable"
        connectedSources: []
        onNewData: (sourceName, data) => {
            stats.parse(data["stdout"] || "");
            disconnectSource(sourceName);
        }
    }

    Timer {
        interval: 2000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: exec.connectSource(stats.command)
    }

    component Tile: ColumnLayout {
        id: tile
        property string label
        property real value: -1
        property string sub: ""
        property bool hot: false
        property real unit
        property color textColor
        property color accentColor
        property color trackColor
        property string fontFamily

        spacing: unit * 0.15
        Layout.fillWidth: true

        Text {
            text: tile.label
            color: tile.textColor
            opacity: 0.6
            font.family: tile.fontFamily
            font.pixelSize: tile.unit * 0.65
            font.weight: Font.DemiBold
            font.letterSpacing: 1
            elide: Text.ElideRight
            Layout.fillWidth: true
        }
        RowLayout {
            spacing: 4
            Text {
                text: tile.value < 0 ? "—" : Math.round(tile.value) + "%"
                color: tile.textColor
                font.family: tile.fontFamily
                font.pixelSize: tile.unit * 1.1
                font.weight: Font.Medium
            }
            Text {
                text: tile.sub
                visible: tile.sub.length > 0
                color: tile.hot ? "#ff8a80" : tile.textColor
                opacity: tile.hot ? 1 : 0.6
                font.family: tile.fontFamily
                font.pixelSize: tile.unit * 0.72
            }
        }
        Item {
            Layout.fillWidth: true
            implicitHeight: Math.max(3, tile.unit * 0.2)
            Rectangle {
                anchors.fill: parent
                radius: height / 2
                color: tile.trackColor
            }
            Rectangle {
                height: parent.height
                radius: height / 2
                width: parent.width * Math.max(0, Math.min(1, tile.value / 100))
                color: tile.value > 85 ? "#ff6b6b" : tile.accentColor
                Behavior on width { NumberAnimation { duration: pal.on("smoothBars") ? pal.dur(400) : 0; easing.type: Easing.OutCubic } }
            }
        }
    }

    RowLayout {
        id: tiles
        anchors.left: parent.left
        anchors.right: parent.right
        spacing: pal.unit * 0.8
        uniformCellSizes: true

        Tile {
            unit: pal.unit; textColor: pal.text; accentColor: pal.accent; trackColor: pal.track; fontFamily: pal.font
            label: "CPU"
            value: stats.cpu
        }
        Tile {
            unit: pal.unit; textColor: pal.text; accentColor: pal.accent; trackColor: pal.track; fontFamily: pal.font
            label: "GPU"
            value: stats.gpu
            sub: stats.gpuTemp >= 0 ? Math.round(stats.gpuTemp) + "°C" : ""
            hot: stats.gpuTemp >= 80
        }
        Tile {
            unit: pal.unit; textColor: pal.text; accentColor: pal.accent; trackColor: pal.track; fontFamily: pal.font
            label: "RAM"
            value: stats.ram
        }
        Tile {
            unit: pal.unit; textColor: pal.text; accentColor: pal.accent; trackColor: pal.track; fontFamily: pal.font
            label: stats.diskLabel
            value: stats.disk
        }
    }
}
