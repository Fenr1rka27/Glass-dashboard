import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import org.kde.kcmutils as KCM
import org.kde.kquickcontrols as KQControls

KCM.SimpleKCM {
    id: page

    // Colors
    // Sizes
    property alias cfg_clockScale: clockScale.value
    property alias cfg_artScale: artScale.value
    // Fonts
    property string cfg_clockFontFamily
    property alias cfg_clockWeight: clockWeight.currentIndex
    // Glow
    property alias cfg_glowEnabled: glowEnabled.checked
    property alias cfg_glowStrength: glowStrength.value
    property alias cfg_glowBars: glowBars.checked
    property alias cfg_glowText: glowText.checked
    property alias cfg_glowBorder: glowBorder.checked

    readonly property var fontList: ["System default"].concat(Qt.fontFamilies())

    component ValueSlider: RowLayout {
        property alias value: slider.value
        property alias from: slider.from
        property alias to: slider.to
        property alias stepSize: slider.stepSize
        property string suffix: "%"
        QQC2.Slider {
            id: slider
            Layout.preferredWidth: Kirigami.Units.gridUnit * 12
            snapMode: QQC2.Slider.SnapAlways
        }
        QQC2.Label {
            text: Math.round(slider.value) + parent.suffix
            Layout.minimumWidth: Kirigami.Units.gridUnit * 2.5
        }
    }

    Kirigami.FormLayout {
        // Colours, opacity, corners and fonts live on the shared Appearance (theme) page.
        Item {
            Kirigami.FormData.isSection: true
            Kirigami.FormData.label: "Sizes"
        }
        ValueSlider {
            id: clockScale
            Kirigami.FormData.label: "Clock size:"
            from: 40
            to: 250
            stepSize: 5
        }
        ValueSlider {
            id: artScale
            Kirigami.FormData.label: "Album art size:"
            from: 50
            to: 200
            stepSize: 5
        }

        // --- Fonts ----------------------------------------------------------
        Item {
            Kirigami.FormData.isSection: true
            Kirigami.FormData.label: "Fonts"
        }
        QQC2.ComboBox {
            Kirigami.FormData.label: "Clock font:"
            Layout.preferredWidth: Kirigami.Units.gridUnit * 14
            model: ["Same as text"].concat(page.fontList.slice(1))
            currentIndex: Math.max(0, model.indexOf(page.cfg_clockFontFamily))
            onActivated: page.cfg_clockFontFamily = currentIndex === 0 ? "" : currentText
        }
        QQC2.ComboBox {
            id: clockWeight
            Kirigami.FormData.label: "Clock weight:"
            model: ["Light", "Regular", "Semi-bold", "Bold"]
        }

        // --- Glow -----------------------------------------------------------
        Item {
            Kirigami.FormData.isSection: true
            Kirigami.FormData.label: "Glow"
        }
        QQC2.CheckBox {
            id: glowEnabled
            Kirigami.FormData.label: "Neon glow:"
            text: "Enabled"
        }
        ValueSlider {
            id: glowStrength
            Kirigami.FormData.label: "Strength:"
            enabled: glowEnabled.checked
            from: 5
            to: 100
            stepSize: 5
        }
        QQC2.CheckBox {
            id: glowBars
            Kirigami.FormData.label: "Glow on:"
            enabled: glowEnabled.checked
            text: "Equalizer"
        }
        QQC2.CheckBox {
            id: glowText
            enabled: glowEnabled.checked
            text: "Clock and song title"
        }
        QQC2.CheckBox {
            id: glowBorder
            enabled: glowEnabled.checked
            text: "Card border"
        }
    }
}
