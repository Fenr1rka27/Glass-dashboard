import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore

// Cookie-shaped analog clock with Roman numerals.
PlasmoidItem {
    id: root

    preferredRepresentation: fullRepresentation
    Plasmoid.backgroundHints: PlasmaCore.Types.NoBackground

    IcyStyle { id: pal; syncTheme: true }

    property date now: new Date()

    Timer {
        interval: 1000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: root.now = new Date()
    }

    readonly property var roman: ["XII", "I", "II", "III", "IV", "V", "VI", "VII", "VIII", "IX", "X", "XI"]

    component Hand: Rectangle {
        id: hand
        property real cx
        property real cy
        property real len
        property real tail: 0
        property real angle
        x: cx - width / 2
        y: cy - len
        height: len + tail
        radius: width / 2
        antialiasing: true
        transform: Rotation {
            origin.x: hand.width / 2
            origin.y: hand.len
            angle: hand.angle
        }
    }

    fullRepresentation: Item {
        id: face

        Layout.minimumWidth: pal.unit * 5
        Layout.minimumHeight: pal.unit * 5
        Layout.preferredWidth: pal.unit * 11
        Layout.preferredHeight: pal.unit * 11

        readonly property real cx: width / 2
        readonly property real cy: height / 2
        readonly property real rad: Math.min(width, height) / 2 - 4
        readonly property real depth: Math.max(0, Math.min(0.3, pal.cfg.waveDepth / 100))
        readonly property int bumps: Math.max(0, pal.cfg.waves)

        readonly property real h: root.now.getHours() % 12
        readonly property real m: root.now.getMinutes()
        readonly property real s: root.now.getSeconds()

        // --- Cookie background -------------------------------------------------
        Canvas {
            id: cookie
            anchors.fill: parent

            readonly property string paintKey: [pal.surface, pal.border, face.bumps, face.depth,
                                                width, height, pal.sheen].join("|")
            onPaintKeyChanged: requestPaint()

            layer.enabled: pal.shadowOpacity > 0
            layer.effect: MultiEffect {
                shadowEnabled: true
                shadowColor: pal.shadowColor
                shadowOpacity: pal.shadowOpacity
                shadowBlur: 0.9
                shadowVerticalOffset: 3
            }

            function css(c) {
                return "rgba(" + Math.round(c.r * 255) + "," + Math.round(c.g * 255) + ","
                       + Math.round(c.b * 255) + "," + c.a + ")";
            }
            function outline(ctx) {
                ctx.beginPath();
                const steps = 360;
                for (let i = 0; i <= steps; i++) {
                    const t = i / steps * 2 * Math.PI;
                    const r = face.rad * (1 - face.depth * (1 - Math.cos(face.bumps * t)) / 2);
                    const x = face.cx + r * Math.sin(t);
                    const y = face.cy - r * Math.cos(t);
                    if (i === 0) ctx.moveTo(x, y); else ctx.lineTo(x, y);
                }
                ctx.closePath();
            }

            onPaint: {
                const ctx = getContext("2d");
                ctx.reset();
                if (face.rad <= 0)
                    return;
                outline(ctx);
                ctx.fillStyle = css(pal.surface);
                ctx.fill();
                if (pal.sheen > 0) {
                    const g = ctx.createLinearGradient(0, face.cy - face.rad, 0, face.cy + face.rad);
                    g.addColorStop(0, "rgba(255,255,255," + pal.sheen + ")");
                    g.addColorStop(0.5, "rgba(255,255,255,0)");
                    ctx.fillStyle = g;
                    ctx.fill();
                }
                ctx.lineWidth = 1.2;
                ctx.strokeStyle = css(pal.border);
                ctx.stroke();
            }
        }

        // --- Roman numerals ------------------------------------------------------
        Repeater {
            model: 12
            delegate: Text {
                required property int index
                readonly property bool quarter: index % 3 === 0
                readonly property real a: index * Math.PI / 6
                readonly property real r: face.rad * (pal.cfg.numerals === 1 ? 0.66 : 0.70)
                visible: pal.cfg.numerals === 0 || (pal.cfg.numerals === 1 && quarter)
                x: face.cx + r * Math.sin(a) - width / 2
                y: face.cy - r * Math.cos(a) - height / 2
                text: root.roman[index]
                color: quarter ? pal.text : pal.subtext
                font.family: pal.cfg.serifNumerals ? "serif" : pal.font
                font.pixelSize: face.rad * (pal.cfg.numerals === 1 ? 0.2 : (quarter ? 0.15 : 0.12))
                font.weight: quarter ? Font.DemiBold : Font.Normal
            }
        }

        // --- Date pill -------------------------------------------------------------
        Rectangle {
            visible: pal.cfg.showDate
            width: dateText.implicitWidth + face.rad * 0.18
            height: face.rad * 0.2
            radius: height / 2
            x: face.cx - width / 2
            y: face.cy + face.rad * 0.32
            color: pal.chip
            border.width: 1
            border.color: pal.chipBorder
            Text {
                id: dateText
                anchors.centerIn: parent
                text: root.now.getDate()
                color: pal.text
                font.family: pal.font
                font.pixelSize: face.rad * 0.11
                font.weight: Font.DemiBold
            }
        }

        // --- Hands -------------------------------------------------------------------
        Hand {
            cx: face.cx
            cy: face.cy
            width: face.rad * 0.075
            len: face.rad * 0.46
            tail: face.rad * 0.06
            angle: (face.h + face.m / 60) * 30
            color: pal.text
        }
        Hand {
            cx: face.cx
            cy: face.cy
            width: face.rad * 0.045
            len: face.rad * 0.7
            tail: face.rad * 0.06
            angle: (face.m + face.s / 60) * 6
            color: pal.primary
        }
        // Seconds: a small dot travelling around the edge
        Rectangle {
            visible: pal.cfg.showSeconds
            readonly property real a: face.s * Math.PI / 30
            readonly property real r: face.rad * 0.8
            width: face.rad * 0.07
            height: width
            radius: width / 2
            x: face.cx + r * Math.sin(a) - width / 2
            y: face.cy - r * Math.cos(a) - height / 2
            color: pal.accent
        }
        // Center cap
        Rectangle {
            width: face.rad * 0.1
            height: width
            radius: width / 2
            x: face.cx - width / 2
            y: face.cy - height / 2
            color: pal.primary
            border.width: 2
            border.color: pal.icy ? "white" : pal.text
        }
    }
}
