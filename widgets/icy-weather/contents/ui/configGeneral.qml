import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import org.kde.kcmutils as KCM

KCM.SimpleKCM {
    property alias cfg_city: city.text
    property alias cfg_fahrenheit: fahrenheit.checked
    property alias cfg_use24h: use24h.checked
    property alias cfg_refreshMinutes: refreshMinutes.value

    Kirigami.FormLayout {
        QQC2.TextField {
            id: city
            Kirigami.FormData.label: "City:"
            Layout.preferredWidth: Kirigami.Units.gridUnit * 14
            placeholderText: "e.g. Berlin, Tokyo, Austin"
        }
        QQC2.Label {
            text: "Weather data: Open-Meteo (free, no account needed)."
            opacity: 0.7
            font: Kirigami.Theme.smallFont
        }

        Item { Kirigami.FormData.isSection: true }

        QQC2.CheckBox {
            id: fahrenheit
            Kirigami.FormData.label: "Units:"
            text: "Fahrenheit and mph"
        }
        QQC2.CheckBox {
            id: use24h
            text: "24-hour sunrise / sunset"
        }
        QQC2.SpinBox {
            id: refreshMinutes
            Kirigami.FormData.label: "Refresh every (min):"
            from: 5
            to: 120
        }
    }
}
