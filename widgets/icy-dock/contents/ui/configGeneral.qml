import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import org.kde.kcmutils as KCM

KCM.SimpleKCM {
    property alias cfg_iconSize: iconSize.value
    property alias cfg_magnification: magnification.value
    property alias cfg_magnifyRange: magnifyRange.value
    property alias cfg_showLauncher: showLauncher.checked
    property alias cfg_launcherIcon: launcherIcon.text
    property alias cfg_launcherAction: launcherAction.currentIndex
    property alias cfg_showSearch: showSearch.checked
    property alias cfg_searchWidth: searchWidth.value
    property alias cfg_drawGlass: drawGlass.checked
    property alias cfg_indicatorStyle: indicatorStyle.currentIndex
    property alias cfg_iconSpacing: iconSpacing.value
    property alias cfg_showClock: showClock.checked
    property alias cfg_onlyCurrentDesktop: onlyCurrentDesktop.checked
    property alias cfg_onlyCurrentScreen: onlyCurrentScreen.checked

    Kirigami.FormLayout {
        QQC2.SpinBox {
            id: iconSize
            Kirigami.FormData.label: i18n("Icon size:")
            from: 24; to: 96; stepSize: 2
        }
        RowLayout {
            Kirigami.FormData.label: i18n("Magnification:")
            QQC2.Slider { id: magnification; from: 1.0; to: 2.2; stepSize: 0.05 }
            QQC2.Label { text: magnification.value <= 1.0 ? i18n("off") : Math.round(magnification.value * 100) + "%" }
        }
        RowLayout {
            Kirigami.FormData.label: i18n("Magnify spread:")
            QQC2.Slider { id: magnifyRange; from: 0; to: 4.0; stepSize: 0.5 }
            QQC2.Label { text: magnifyRange.value <= 0 ? i18n("only the hovered icon") : i18n("%1 icons wide", magnifyRange.value) }
        }
        QQC2.Label { text: i18n("Animations (spring, bounce, wiggle…) are set in the Glass Settings app."); opacity: 0.7; font: Kirigami.Theme.smallFont }
        RowLayout {
            Kirigami.FormData.label: i18n("Icon spacing:")
            QQC2.Slider { id: iconSpacing; from: 5; to: 70; stepSize: 1 }
            QQC2.Label { text: iconSpacing.value + "%" }
        }
        QQC2.ComboBox {
            id: indicatorStyle
            Kirigami.FormData.label: i18n("Running indicator:")
            model: [i18n("Dots (pill when focused)"), i18n("Line"), i18n("None")]
        }
        QQC2.CheckBox { id: drawGlass; text: i18n("Draw glass background (colours come from the Theme page)") }

        Item { Kirigami.FormData.isSection: true }

        QQC2.CheckBox { id: showLauncher; Kirigami.FormData.label: i18n("Launcher:"); text: i18n("Show launcher button") }
        QQC2.ComboBox {
            id: launcherAction
            Kirigami.FormData.label: i18n("Opens:")
            enabled: showLauncher.checked
            model: [i18n("KRunner search"), i18n("Overview (apps + windows)"), i18n("Plasma application menu")]
        }
        QQC2.TextField {
            id: launcherIcon
            Kirigami.FormData.label: i18n("Icon name:")
            enabled: showLauncher.checked
            placeholderText: "start-here-kde"
        }

        QQC2.CheckBox { id: showSearch; Kirigami.FormData.label: i18n("Search:"); text: i18n("Show app search bar") }
        QQC2.SpinBox { id: searchWidth; Kirigami.FormData.label: i18n("Search bar width:"); from: 100; to: 400; stepSize: 10; enabled: showSearch.checked }
        QQC2.Label {
            text: i18n("Tip: set a shortcut (e.g. Meta) under Keyboard Shortcuts to open the search.")
            font: Kirigami.Theme.smallFont
            opacity: 0.7
        }

        Item { Kirigami.FormData.isSection: true }

        QQC2.CheckBox { id: showClock; Kirigami.FormData.label: i18n("Extras:"); text: i18n("Show clock") }
        QQC2.CheckBox { id: onlyCurrentDesktop; text: i18n("Only show windows from the current desktop") }
        QQC2.CheckBox { id: onlyCurrentScreen; text: i18n("Only show windows from this screen") }
    }
}
