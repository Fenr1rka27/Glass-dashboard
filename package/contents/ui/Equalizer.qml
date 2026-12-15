import QtQuick
import QtWebSockets
import org.kde.plasma.plasma5support as P5Support

// Live equalizer. Audio levels come from cava, which a small Python helper
// (contents/code/cava_bridge.py) streams to us over a local websocket.
// Styles: 0 bars, 1 mirrored bars, 2 dots, 3 wave.
Item {
    id: eq

    Style { id: style }

    implicitHeight: style.unit * Math.max(2, style.cfg.eqHeight)

    readonly property int styleMode: Math.max(0, Math.min(3, style.cfg.eqStyle))
    readonly property int barCount: Math.max(8, Math.min(64, style.cfg.barCount))
    readonly property real gapRatio: Math.max(0, Math.min(0.8, style.cfg.eqGap / 100))
    readonly property real slot: width / barCount
    readonly property real gap: slot * gapRatio
    readonly property real barWidth: Math.max(1, slot - gap)
    readonly property real smoothing: Math.max(0, Math.min(0.9, style.cfg.smoothing / 100))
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
        const prev = levels;
        const out = new Array(barCount);
        for (let i = 0; i < barCount; i++) {
            const a = Math.floor(i * n / barCount);
            const b = Math.max(a + 1, Math.floor((i + 1) * n / barCount));
            let s = 0;
            for (let j = a; j < b; j++)
                s += Number(raw[j]) || 0;
            const v = Math.min(1, s / (b - a) / 100);
            const p = prev.length === barCount ? prev[i] : 0;
            out[i] = p * smoothing + v * (1 - smoothing);
        }
        levels = out;
        if (styleMode >= 2)
            canvas.requestPaint();
    }

    onStyleModeChanged: canvas.requestPaint()
    onWidthChanged: canvas.requestPaint()
    onHeightChanged: canvas.requestPaint()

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

    // Everything that's drawn lives in here, so one glow covers it all.
    Item {
        id: visual
        anchors.fill: parent

        layer.enabled: style.glowBars
        layer.effect: GlowEffect {
            glowColor: style.eqBottom
            strength: style.glowStrength
        }

        // Bars and mirrored bars
        Repeater {
            model: eq.styleMode <= 1 ? eq.barCount : 0
            delegate: Rectangle {
                required property int index
                readonly property real level: eq.levels.length > index ? eq.levels[index] : 0
                readonly property bool mirrored: eq.styleMode === 1
                x: index * eq.slot + eq.gap / 2
                width: eq.barWidth
                height: Math.max(3, level * eq.height)
                y: mirrored ? (eq.height - height) / 2 : eq.height - height
                radius: Math.min(width / 2, 4)
                opacity: 0.55 + 0.45 * level
                gradient: Gradient {
                    GradientStop { position: 0.0; color: style.eqTop }
                    GradientStop { position: mirrored ? 0.5 : 1.0; color: style.eqBottom }
                    GradientStop { position: 1.0; color: mirrored ? style.eqTop : style.eqBottom }
                }
            }
        }

        // Dots and wave
        Canvas {
            id: canvas
            anchors.fill: parent
            visible: eq.styleMode >= 2

            function css(c, a) {
                return "rgba(" + Math.round(c.r * 255) + "," + Math.round(c.g * 255) + ","
                       + Math.round(c.b * 255) + "," + a + ")";
            }
            function mix(a, b, t) {
                return Qt.rgba(a.r + (b.r - a.r) * t, a.g + (b.g - a.g) * t, a.b + (b.b - a.b) * t, 1);
            }

            onPaint: {
                const ctx = getContext("2d");
                ctx.reset();
                const n = eq.barCount, w = width, h = height, lv = eq.levels;
                if (w <= 0 || h <= 0)
                    return;

                if (eq.styleMode === 2) {
                    // Dots: stacked circles per column
                    const d = Math.max(2, Math.min(eq.barWidth, h / 4));
                    const step = d * 1.35;
                    const rows = Math.max(1, Math.floor(h / step));
                    for (let i = 0; i < n; i++) {
                        const lit = Math.max(1, Math.round((lv[i] || 0) * rows));
                        const cx = i * eq.slot + eq.slot / 2;
                        for (let r = 0; r < lit; r++) {
                            const t = rows > 1 ? r / (rows - 1) : 0;
                            ctx.fillStyle = css(mix(style.eqBottom, style.eqTop, t), 0.6 + 0.4 * (r + 1) / lit);
                            ctx.beginPath();
                            ctx.arc(cx, h - r * step - d / 2, d / 2, 0, 2 * Math.PI);
                            ctx.fill();
                        }
                    }
                } else {
                    // Wave: smooth curve through the levels, filled below
                    const pts = [];
                    for (let i = 0; i < n; i++)
                        pts.push([n > 1 ? i * w / (n - 1) : w / 2, h - Math.max(0.02, lv[i] || 0) * h * 0.95]);

                    function curve() {
                        ctx.moveTo(pts[0][0], pts[0][1]);
                        for (let i = 1; i < pts.length; i++) {
                            const mx = (pts[i - 1][0] + pts[i][0]) / 2;
                            const my = (pts[i - 1][1] + pts[i][1]) / 2;
                            ctx.quadraticCurveTo(pts[i - 1][0], pts[i - 1][1], mx, my);
                        }
                        ctx.lineTo(pts[pts.length - 1][0], pts[pts.length - 1][1]);
                    }

                    ctx.beginPath();
                    curve();
                    ctx.lineTo(w, h);
                    ctx.lineTo(0, h);
                    ctx.closePath();
                    const grad = ctx.createLinearGradient(0, 0, 0, h);
                    grad.addColorStop(0, css(style.eqTop, 0.55));
                    grad.addColorStop(1, css(style.eqBottom, 0.05));
                    ctx.fillStyle = grad;
                    ctx.fill();

                    ctx.beginPath();
                    curve();
                    ctx.lineWidth = Math.max(2, style.unit * 0.12);
                    ctx.lineJoin = "round";
                    ctx.lineCap = "round";
                    ctx.strokeStyle = css(style.eqTop, 1);
                    ctx.stroke();
                }
            }
        }
    }

    Text {
        anchors.centerIn: parent
        visible: socket.status !== WebSocket.Open && eq.failures >= 3
        text: "Visualizer not running. Install: sudo pacman -S --needed cava python-websockets"
        color: style.text
        opacity: 0.7
        width: parent.width
        horizontalAlignment: Text.AlignHCenter
        wrapMode: Text.WordWrap
        font.family: style.font
        font.pixelSize: style.unit * 0.75
    }
}
