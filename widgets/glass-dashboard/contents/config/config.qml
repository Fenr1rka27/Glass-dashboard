import QtQuick
import org.kde.plasma.configuration

ConfigModel {
    ConfigCategory {
        name: "General"
        icon: "configure"
        source: "configGeneral.qml"
    }
    ConfigCategory {
        name: "Theme"
        icon: "preferences-desktop-color"
        source: "configAppearance.qml"
    }
    ConfigCategory {
        name: "Dashboard style"
        icon: "preferences-desktop-theme"
        source: "configDashboard.qml"
    }
    ConfigCategory {
        name: "Equalizer"
        icon: "view-media-equalizer"
        source: "configEqualizer.qml"
    }
}
