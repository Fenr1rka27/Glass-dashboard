import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import org.kde.kcmutils as KCM

KCM.SimpleKCM {
    property alias cfg_showClock: showClock.checked
    property alias cfg_showMusic: showMusic.checked
    property alias cfg_showEqualizer: showEqualizer.checked
    property alias cfg_showStats: showStats.checked
    property alias cfg_use24h: use24h.checked
    property alias cfg_barCount: barCount.value
    property alias cfg_glassOpacity: glassOpacity.value
    property alias cfg_diskPath: diskPath.text

    Kirigami.FormLayout {
        QQC2.CheckBox {
            id: showClock
            Kirigami.FormData.label: "Show:"
            text: "Clock and date"
        }
        QQC2.CheckBox {
            id: showMusic
            text: "Music player"
        }
        QQC2.CheckBox {
            id: showEqualizer
            text: "Equalizer bars"
        }
        QQC2.CheckBox {
            id: showStats
            text: "System stats"
        }

        Item { Kirigami.FormData.isSection: true }

        QQC2.CheckBox {
            id: use24h
            Kirigami.FormData.label: "Clock:"
            text: "24-hour time"
        }
        QQC2.SpinBox {
            id: barCount
            Kirigami.FormData.label: "Equalizer bars:"
            from: 8
            to: 64
        }
        RowLayout {
            Kirigami.FormData.label: "Glass darkness:"
            QQC2.Slider {
                id: glassOpacity
                from: 10
                to: 90
                stepSize: 5
            }
            QQC2.Label {
                text: Math.round(glassOpacity.value) + "%"
            }
        }
        QQC2.TextField {
            id: diskPath
            Kirigami.FormData.label: "Disk to monitor:"
            placeholderText: "/mnt/data"
        }
    }
}
