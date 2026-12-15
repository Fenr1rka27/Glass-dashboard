import QtQuick
import QtQuick.Controls as QQC2
import org.kde.kirigami as Kirigami
import org.kde.kcmutils as KCM

KCM.SimpleKCM {
    property alias cfg_firstDayMonday: firstDayMonday.checked
    property alias cfg_tintWeekends: tintWeekends.checked
    property alias cfg_showOtherMonths: showOtherMonths.checked

    Kirigami.FormLayout {
        QQC2.CheckBox {
            id: firstDayMonday
            Kirigami.FormData.label: "Calendar:"
            text: "Week starts on Monday"
        }
        QQC2.CheckBox {
            id: tintWeekends
            text: "Tint weekends with the accent color"
        }
        QQC2.CheckBox {
            id: showOtherMonths
            text: "Show days from the previous and next month"
        }
    }
}
