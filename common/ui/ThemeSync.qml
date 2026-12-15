import QtQuick
import org.kde.plasma.plasmoid
import org.kde.plasma.plasma5support as P5Support
import "themes.js" as Themes

// Keeps this widget's cached copy of the shared theme
// (~/.config/glass-widgets/theme.json) up to date, so a theme picked in any
// widget restyles all of them within a few seconds. Also picks up the shared
// animation settings (~/.config/glass-widgets/animations.json).
Item {
    visible: false
    // one process reads both shared files
    readonly property string readCmd: Themes.readSharedCommand() + "; printf '\\n@@ANIM@@\\n'; cat \"" + Themes.SHARED_DIR + "/animations.json\" 2>/dev/null"

    P5Support.DataSource {
        id: exec
        engine: "executable"
        connectedSources: []
        onNewData: (source, data) => {
            disconnectSource(source);
            const parts = (data["stdout"] || "").split("@@ANIM@@");
            const theme = (parts[0] || "").trim();
            const anim = (parts[1] || "").trim();
            if (Plasmoid.configuration.themeSource === 0 && theme.length > 0 && Themes.parse(theme)
                    && theme !== Plasmoid.configuration.themeCache)
                Plasmoid.configuration.themeCache = theme;
            if (anim !== Plasmoid.configuration.animCache)
                Plasmoid.configuration.animCache = anim;
        }
    }

    Timer {
        interval: 3000
        repeat: true
        triggeredOnStart: true
        running: true
        onTriggered: exec.connectSource(readCmd)
    }
}
