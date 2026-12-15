import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import org.kde.kcmutils as KCM
import org.kde.kquickcontrols as KQControls

KCM.SimpleKCM {
    id: page

    property alias cfg_cardStyle: cardStyle.currentIndex
    property alias cfg_cardOpacity: cardOpacity.value
    property alias cfg_useCustomAccent: useCustomAccent.checked
    property alias cfg_accentColor: accentColor.color
    property alias cfg_useCustomText: useCustomText.checked
    property alias cfg_textColor: textColor.color
    property alias cfg_cornerRadius: cornerRadius.value
    property alias cfg_uiScale: uiScale.value
    property string cfg_fontFamily
    property alias cfg_showShadow: showShadow.checked
    property alias cfg_showSheen: showSheen.checked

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
        QQC2.ComboBox {
            id: cardStyle
            Kirigami.FormData.label: "Style:"
            model: ["Icy frost (light)", "Dark glass"]
        }
        ValueSlider {
            id: cardOpacity
            Kirigami.FormData.label: "Card opacity:"
            from: 0
            to: 95
            stepSize: 5
        }
        RowLayout {
            Kirigami.FormData.label: "Accent:"
            QQC2.CheckBox {
                id: useCustomAccent
                text: "Custom (otherwise follows Plasma / wallpaper)"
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

        Item { Kirigami.FormData.isSection: true }

        ValueSlider {
            id: uiScale
            Kirigami.FormData.label: "Size:"
            from: 60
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
        QQC2.ComboBox {
            Kirigami.FormData.label: "Font:"
            Layout.preferredWidth: Kirigami.Units.gridUnit * 14
            model: page.fontList
            currentIndex: Math.max(0, page.fontList.indexOf(page.cfg_fontFamily))
            onActivated: page.cfg_fontFamily = currentIndex === 0 ? "" : currentText
        }

        Item { Kirigami.FormData.isSection: true }

        QQC2.CheckBox {
            id: showSheen
            Kirigami.FormData.label: "Card:"
            text: "Frost shine"
        }
        QQC2.CheckBox {
            id: showShadow
            text: "Drop shadow"
        }
    }
}
