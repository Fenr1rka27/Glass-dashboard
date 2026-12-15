import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import org.kde.kcmutils as KCM

KCM.SimpleKCM {
    id: page

    property string cfg_zones
    property alias cfg_use24h: use24h.checked
    property alias cfg_showDials: showDials.checked

    // "Label=Area/City" pairs, comma separated
    readonly property var entries: String(cfg_zones || "").split(",").map(s => s.trim()).filter(s => s.length > 0)

    function setEntries(list) {
        cfg_zones = list.join(",");
    }

    Kirigami.FormLayout {
        ColumnLayout {
            Kirigami.FormData.label: "Cities:"
            spacing: Kirigami.Units.smallSpacing

            Repeater {
                model: page.entries
                delegate: RowLayout {
                    required property string modelData
                    required property int index
                    QQC2.Label {
                        Layout.preferredWidth: Kirigami.Units.gridUnit * 14
                        text: modelData.replace("=", "  ·  ")
                        elide: Text.ElideRight
                    }
                    QQC2.ToolButton {
                        icon.name: "list-remove"
                        onClicked: {
                            const l = page.entries.slice();
                            l.splice(index, 1);
                            page.setEntries(l);
                        }
                    }
                }
            }

            RowLayout {
                QQC2.TextField {
                    id: newLabel
                    Layout.preferredWidth: Kirigami.Units.gridUnit * 6
                    placeholderText: "Label"
                }
                QQC2.TextField {
                    id: newZone
                    Layout.preferredWidth: Kirigami.Units.gridUnit * 9
                    placeholderText: "Area/City (e.g. Asia/Seoul)"
                }
                QQC2.Button {
                    icon.name: "list-add"
                    text: "Add"
                    enabled: newZone.text.trim().length > 0 && page.entries.length < 6
                    onClicked: {
                        const label = (newLabel.text.trim() || newZone.text.trim().split("/").pop().replace(/_/g, " ")).replace(/[=,'"]/g, "");
                        const l = page.entries.slice();
                        l.push(label + "=" + newZone.text.trim().replace(/[=,'"\s]/g, ""));
                        page.setEntries(l);
                        newLabel.text = "";
                        newZone.text = "";
                    }
                }
            }
            QQC2.Label {
                text: "Up to 6 cities. Time zone names: run  timedatectl list-timezones  in a terminal."
                opacity: 0.7
                font: Kirigami.Theme.smallFont
            }
        }

        Item { Kirigami.FormData.isSection: true }

        QQC2.CheckBox {
            id: use24h
            Kirigami.FormData.label: "Show:"
            text: "24-hour time"
        }
        QQC2.CheckBox {
            id: showDials
            text: "Mini analog dials"
        }
    }
}
