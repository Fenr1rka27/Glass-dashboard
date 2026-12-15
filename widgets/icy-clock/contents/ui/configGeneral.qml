import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import org.kde.kcmutils as KCM

KCM.SimpleKCM {
    property alias cfg_numerals: numerals.currentIndex
    property alias cfg_serifNumerals: serifNumerals.checked
    property alias cfg_showSeconds: showSeconds.checked
    property alias cfg_showDate: showDate.checked
    property alias cfg_waves: waves.value
    property alias cfg_waveDepth: waveDepth.value

    Kirigami.FormLayout {
        QQC2.ComboBox {
            id: numerals
            Kirigami.FormData.label: "Roman numerals:"
            model: ["All twelve (I–XII)", "Quarters only (XII, III, VI, IX)", "None"]
        }
        QQC2.CheckBox {
            id: serifNumerals
            text: "Classic serif font for numerals"
        }
        QQC2.CheckBox {
            id: showSeconds
            Kirigami.FormData.label: "Show:"
            text: "Seconds dot"
        }
        QQC2.CheckBox {
            id: showDate
            text: "Day of the month"
        }

        Item { Kirigami.FormData.isSection: true }

        QQC2.SpinBox {
            id: waves
            Kirigami.FormData.label: "Cookie bumps:"
            from: 0
            to: 24
        }
        RowLayout {
            Kirigami.FormData.label: "Bump depth:"
            QQC2.Slider {
                id: waveDepth
                Layout.preferredWidth: Kirigami.Units.gridUnit * 12
                from: 0
                to: 20
                stepSize: 1
                snapMode: QQC2.Slider.SnapAlways
            }
            QQC2.Label { text: Math.round(waveDepth.value) + "%" }
        }
    }
}
