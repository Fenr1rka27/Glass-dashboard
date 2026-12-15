import QtQuick
import org.kde.plasma.plasmoid
import org.kde.plasma.plasma5support as P5Support
import "themes.js" as Themes

// Keeps this widget's cached copy of the shared theme
// (~/.config/glass-widgets/theme.json) up to date, so a theme picked in any
// widget restyles all of them within a few seconds.
Item {
    visible: false
    readonly property string readCmd: Themes.readSharedCommand()

    P5Support.DataSource {
        id: exec
        engine: "executable"
        connectedSources: []
        onNewData: (source, data) => {
            disconnectSource(source);
            const text = (data["stdout"] || "").trim();
            if (text.length > 0 && Themes.parse(text) && text !== Plasmoid.configuration.themeCache)
                Plasmoid.configuration.themeCache = text;
        }
    }

    Timer {
        interval: 3000
        repeat: true
        triggeredOnStart: true
        running: Plasmoid.configuration.themeSource === 0
        onTriggered: exec.connectSource(readCmd)
    }
}
