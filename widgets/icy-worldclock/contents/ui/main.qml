import QtQuick
import QtQuick.Layouts
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.plasma5support as P5Support

// Times around the world. Uses the system's time zone database via `date`,
// so it handles daylight saving correctly.
PlasmoidItem {
    id: root

    preferredRepresentation: fullRepresentation
    Plasmoid.backgroundHints: PlasmaCore.Types.NoBackground

    IcyStyle { id: pal }

    readonly property var zones: String(pal.cfg.zones || "").split(",")
        .map(s => s.trim()).filter(s => s.indexOf("=") > 0).slice(0, 6)
        .map(s => {
            const i = s.indexOf("=");
            return { label: s.slice(0, i).replace(/['"]/g, ""), zone: s.slice(i + 1).replace(/['"\s]/g, "") };
        })

    property var times: []      // [{label, h, m, day}]
    property int localDay: 0    // day-of-year number for "Tomorrow/Yesterday" labels

    readonly property string command: {
        let c = "echo \"LOCAL|$(date +%j)\"; ";
        for (const z of zones)
            c += "printf '%s|' '" + z.label + "'; TZ='" + z.zone + "' date '+%H|%M|%j'; ";
        return c;
    }

    P5Support.DataSource {
        id: exec
        engine: "executable"
        connectedSources: []
        onNewData: (sourceName, data) => {
            const out = [];
            for (const line of String(data["stdout"] || "").split("\n")) {
                const p = line.split("|");
                if (p[0] === "LOCAL") {
                    root.localDay = parseInt(p[1], 10);
                } else if (p.length >= 4) {
                    out.push({ label: p[0], h: parseInt(p[1], 10), m: parseInt(p[2], 10), day: parseInt(p[3], 10) });
                }
            }
            root.times = out;
            disconnectSource(sourceName);
        }
    }

    Timer {
        interval: 15000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: exec.connectSource(root.command)
    }
    onCommandChanged: exec.connectSource(command)

    function fmt(h, m) {
        const mm = String(m).padStart(2, "0");
        if (pal.cfg.use24h)
            return String(h).padStart(2, "0") + ":" + mm;
        return (h % 12 || 12) + ":" + mm + (h >= 12 ? " PM" : " AM");
    }
    function dayLabel(d) {
        let diff = d - localDay;
        if (diff > 1) diff = -1;      // year wrap
        if (diff < -1) diff = 1;
        return diff > 0 ? "Tomorrow" : diff < 0 ? "Yesterday" : "Today";
    }

    component Dial: Item {
        id: dial
        property real hours
        property real minutes
        property color face
        property color edge
        property color hourColor
        property color minuteColor
        Rectangle {
            anchors.fill: parent
            radius: width / 2
            color: dial.face
            border.width: 1
            border.color: dial.edge
        }
        Rectangle {   // hour hand
            width: dial.width * 0.08
            height: dial.width * 0.28
            radius: width / 2
            x: dial.width / 2 - width / 2
            y: dial.height / 2 - height
            color: dial.hourColor
            antialiasing: true
            transform: Rotation { origin.x: dial.width * 0.04; origin.y: dial.width * 0.28; angle: (dial.hours % 12 + dial.minutes / 60) * 30 }
        }
        Rectangle {   // minute hand
            width: dial.width * 0.06
            height: dial.width * 0.38
            radius: width / 2
            x: dial.width / 2 - width / 2
            y: dial.height / 2 - height
            color: dial.minuteColor
            antialiasing: true
            transform: Rotation { origin.x: dial.width * 0.03; origin.y: dial.width * 0.38; angle: dial.minutes * 6 }
        }
        Rectangle {
            width: dial.width * 0.1
            height: width
            radius: width / 2
            anchors.centerIn: parent
            color: dial.minuteColor
        }
    }

    fullRepresentation: IcyCard {
        id: card
        preferredW: Math.max(8, root.zones.length * 4.5 + 1)
        preferredH: pal.cfg.showDials ? 7 : 4.5

        Text {
            anchors.centerIn: parent
            visible: root.zones.length === 0
            text: "Add cities in Configure…"
            color: pal.subtext
            font.family: pal.font
            font.pixelSize: card.u * 0.8
        }

        RowLayout {
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            spacing: card.u * 0.5

            Repeater {
                model: root.times
                delegate: Rectangle {
                    required property var modelData
                    Layout.fillWidth: true
                    Layout.preferredWidth: 1
                    Layout.preferredHeight: tileCol.implicitHeight + card.u * 1.2
                    radius: Math.max(4, pal.radius * 0.6)
                    color: pal.chip
                    border.width: 1
                    border.color: pal.chipBorder

                    ColumnLayout {
                        id: tileCol
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        anchors.margins: card.u * 0.5
                        spacing: card.u * 0.15

                        Dial {
                            visible: pal.cfg.showDials
                            Layout.alignment: Qt.AlignHCenter
                            Layout.preferredWidth: Math.min(tileCol.width, card.u * 2.8)
                            Layout.preferredHeight: Layout.preferredWidth
                            hours: modelData.h
                            minutes: modelData.m
                            face: pal.icy ? Qt.rgba(1, 1, 1, 0.75) : Qt.rgba(1, 1, 1, 0.08)
                            edge: pal.chipBorder
                            hourColor: pal.text
                            minuteColor: pal.primary
                        }
                        Text {
                            Layout.fillWidth: true
                            horizontalAlignment: Text.AlignHCenter
                            text: root.fmt(modelData.h, modelData.m)
                            color: pal.text
                            font.family: pal.font
                            font.pixelSize: card.u * 1.0
                            font.weight: Font.DemiBold
                        }
                        Text {
                            Layout.fillWidth: true
                            horizontalAlignment: Text.AlignHCenter
                            text: modelData.label
                            color: pal.text
                            elide: Text.ElideRight
                            font.family: pal.font
                            font.pixelSize: card.u * 0.72
                        }
                        Text {
                            Layout.fillWidth: true
                            horizontalAlignment: Text.AlignHCenter
                            text: root.dayLabel(modelData.day)
                            color: pal.subtext
                            font.family: pal.font
                            font.pixelSize: card.u * 0.62
                        }
                    }
                }
            }
        }
    }
}
