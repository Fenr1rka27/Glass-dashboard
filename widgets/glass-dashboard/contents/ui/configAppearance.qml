import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import org.kde.kcmutils as KCM
import org.kde.kquickcontrols as KQControls

KCM.SimpleKCM {
    id: page

    // Colors
    property alias cfg_cardStyle: cardStyle.currentIndex
    property alias cfg_useCustomAccent: useCustomAccent.checked
    property alias cfg_accentColor: accentColor.color
    property alias cfg_useCustomText: useCustomText.checked
    property alias cfg_textColor: textColor.color
    property alias cfg_glassTint: glassTint.color
    property alias cfg_glassOpacity: glassOpacity.value
    property alias cfg_showBorder: showBorder.checked
    property alias cfg_showSheen: showSheen.checked
    property alias cfg_showShadow: showShadow.checked
    // Sizes
    property alias cfg_cornerRadius: cornerRadius.value
    property alias cfg_uiScale: uiScale.value
    property alias cfg_clockScale: clockScale.value
    property alias cfg_artScale: artScale.value
    // Fonts
    property string cfg_fontFamily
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
        // --- Colors ---------------------------------------------------------
        Item {
            Kirigami.FormData.isSection: true
            Kirigami.FormData.label: "Colors"
        }
        QQC2.ComboBox {
            id: cardStyle
            Kirigami.FormData.label: "Style:"
            model: ["Icy frost (light)", "Dark glass"]
        }
        RowLayout {
            Kirigami.FormData.label: "Accent:"
            QQC2.CheckBox {
                id: useCustomAccent
                text: "Custom (otherwise follows Plasma)"
            }
            KQControls.ColorButton {
                id: accentColor
                enabled: useCustomAccent.checked
            }
        }
        RowLayout {
            Kirigami.FormData.label: "Text:"
            QQC2.CheckBox {
                id: useCustomText
                text: "Custom (otherwise automatic)"
            }
            KQControls.ColorButton {
                id: textColor
                enabled: useCustomText.checked
            }
        }
        KQControls.ColorButton {
            id: glassTint
            Kirigami.FormData.label: "Dark glass tint:"
            enabled: cardStyle.currentIndex === 1
        }
        ValueSlider {
            id: glassOpacity
            Kirigami.FormData.label: "Glass opacity:"
            from: 0
            to: 95
            stepSize: 5
        }
        QQC2.CheckBox {
            id: showBorder
            Kirigami.FormData.label: "Card:"
            text: "Thin border"
        }
        QQC2.CheckBox {
            id: showSheen
            text: "Glass shine"
        }
        QQC2.CheckBox {
            id: showShadow
            text: "Drop shadow"
        }

        // --- Sizes ----------------------------------------------------------
        Item {
            Kirigami.FormData.isSection: true
            Kirigami.FormData.label: "Sizes"
        }
        ValueSlider {
            id: uiScale
            Kirigami.FormData.label: "Overall size:"
            from: 60
            to: 200
            stepSize: 5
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
        ValueSlider {
            id: cornerRadius
            Kirigami.FormData.label: "Corner roundness:"
            from: 0
            to: 48
            stepSize: 2
            suffix: " px"
        }

        // --- Fonts ----------------------------------------------------------
        Item {
            Kirigami.FormData.isSection: true
            Kirigami.FormData.label: "Fonts"
        }
        QQC2.ComboBox {
            Kirigami.FormData.label: "Text font:"
            Layout.preferredWidth: Kirigami.Units.gridUnit * 14
            model: page.fontList
            currentIndex: Math.max(0, page.fontList.indexOf(page.cfg_fontFamily))
            onActivated: page.cfg_fontFamily = currentIndex === 0 ? "" : currentText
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
