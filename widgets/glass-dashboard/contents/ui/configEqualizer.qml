import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import org.kde.kcmutils as KCM
import org.kde.kquickcontrols as KQControls

KCM.SimpleKCM {
    id: page

    property alias cfg_eqStyle: eqStyle.currentIndex
    property alias cfg_barCount: barCount.value
    property alias cfg_eqHeight: eqHeight.value
    property alias cfg_eqGap: eqGap.value
    property alias cfg_smoothing: smoothing.value
    property alias cfg_useCustomEqColors: useCustomEqColors.checked
    property alias cfg_eqColorTop: eqColorTop.color
    property alias cfg_eqColorBottom: eqColorBottom.color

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
            id: eqStyle
            Kirigami.FormData.label: "Style:"
            model: ["Bars", "Mirrored bars", "Dots", "Wave"]
        }
        QQC2.SpinBox {
            id: barCount
            Kirigami.FormData.label: "Number of bars:"
            from: 8
            to: 64
        }
        QQC2.SpinBox {
            id: eqHeight
            Kirigami.FormData.label: "Minimum height:"
            from: 2
            to: 16
        }
        ValueSlider {
            id: eqGap
            Kirigami.FormData.label: "Gap between bars:"
            from: 0
            to: 80
            stepSize: 5
        }
        ValueSlider {
            id: smoothing
            Kirigami.FormData.label: "Smoothing:"
            from: 0
            to: 90
            stepSize: 5
        }

        Item {
            Kirigami.FormData.isSection: true
            Kirigami.FormData.label: "Colors"
        }
        QQC2.CheckBox {
            id: useCustomEqColors
            Kirigami.FormData.label: "Gradient:"
            text: "Custom (otherwise follows accent color)"
        }
        KQControls.ColorButton {
            id: eqColorTop
            Kirigami.FormData.label: "Top:"
            enabled: useCustomEqColors.checked
        }
        KQControls.ColorButton {
            id: eqColorBottom
            Kirigami.FormData.label: "Bottom:"
            enabled: useCustomEqColors.checked
        }
    }
}
