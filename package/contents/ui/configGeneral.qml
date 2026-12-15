import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import org.kde.kcmutils as KCM

KCM.SimpleKCM {
    id: page

    property bool cfg_showClock
    property bool cfg_showMusic
    property bool cfg_showEqualizer
    property bool cfg_showStats
    property string cfg_sectionOrder
    property alias cfg_use24h: use24h.checked
    property alias cfg_showSeconds: showSeconds.checked
    property alias cfg_showDate: showDate.checked
    property alias cfg_diskPath: diskPath.text

    readonly property var names: ({
        clock: "Clock and date",
        music: "Music player",
        equalizer: "Equalizer",
        stats: "System stats"
    })
    readonly property var keys: ({
        clock: "cfg_showClock",
        music: "cfg_showMusic",
        equalizer: "cfg_showEqualizer",
        stats: "cfg_showStats"
    })
    readonly property var order: {
        const all = ["clock", "music", "equalizer", "stats"];
        const o = String(cfg_sectionOrder || "").split(",")
            .map(s => s.trim()).filter(s => all.includes(s));
        for (const s of all)
            if (!o.includes(s))
                o.push(s);
        return o;
    }

    function move(i, d) {
        const o = order.slice();
        const j = i + d;
        if (j < 0 || j >= o.length)
            return;
        const t = o[i];
        o[i] = o[j];
        o[j] = t;
        cfg_sectionOrder = o.join(",");
    }

    Kirigami.FormLayout {
        ColumnLayout {
            Kirigami.FormData.label: "Sections (top to bottom):"
            spacing: 0

            Repeater {
                model: page.order
                delegate: RowLayout {
                    required property string modelData
                    required property int index

                    QQC2.CheckBox {
                        Layout.fillWidth: true
                        Layout.minimumWidth: Kirigami.Units.gridUnit * 10
                        text: page.names[modelData]
                        checked: page[page.keys[modelData]]
                        onToggled: page[page.keys[modelData]] = checked
                    }
                    QQC2.ToolButton {
                        icon.name: "go-up"
                        enabled: index > 0
                        onClicked: page.move(index, -1)
                        QQC2.ToolTip.text: "Move up"
                        QQC2.ToolTip.visible: hovered
                    }
                    QQC2.ToolButton {
                        icon.name: "go-down"
                        enabled: index < page.order.length - 1
                        onClicked: page.move(index, 1)
                        QQC2.ToolTip.text: "Move down"
                        QQC2.ToolTip.visible: hovered
                    }
                }
            }
            QQC2.Label {
                text: "Tip: add the widget more than once and show one section in each\nto place them separately on the desktop."
                opacity: 0.7
                font: Kirigami.Theme.smallFont
            }
        }

        Item { Kirigami.FormData.isSection: true }

        QQC2.CheckBox {
            id: use24h
            Kirigami.FormData.label: "Clock:"
            text: "24-hour time"
        }
        QQC2.CheckBox {
            id: showSeconds
            text: "Show seconds"
        }
        QQC2.CheckBox {
            id: showDate
            text: "Show date"
        }

        Item { Kirigami.FormData.isSection: true }

        QQC2.TextField {
            id: diskPath
            Kirigami.FormData.label: "Disk to monitor:"
            placeholderText: "/mnt/data"
        }
    }
}
