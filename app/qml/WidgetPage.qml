import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts
import org.kde.kirigami as Kirigami

// One placed widget. Shows the widget's own settings pages (the same ones as
// in Plasma's Configure window) and applies every change live.
Kirigami.Page {
    id: page

    property var instance          // {id, type, name, values, ...}
    property var pkg               // {id, name, categories: [{name, icon, source}]}
    property var schema: ({})      // key -> {group, type, default}
    property var pending: ({})
    property var pageKeys: []
    property int tab: 0

    title: instance ? instance.name : ""
    padding: 0

    Component.onCompleted: {
        const map = {};
        backend.schema(instance.type).forEach(e => map[e.key] = e);
        schema = map;
        loadTab(0);
    }

    actions: [
        Kirigami.Action {
            text: "Reset to defaults"
            icon.name: "edit-reset"
            onTriggered: resetDialog.open()
        },
        Kirigami.Action {
            text: "Open in Plasma"
            icon.name: "configure"
            tooltip: "Open Plasma's own settings window for this widget"
            onTriggered: backend.openInPlasma(page.instance.id)
        }
    ]

    // ---- value conversion ---------------------------------------------------
    function hex(c) {
        const h = v => ("0" + Math.round(v * 255).toString(16)).slice(-2);
        return "#" + h(c.r) + h(c.g) + h(c.b);
    }
    function outgoing(key, value) {
        const e = schema[key];
        if (e && e.type === "Color" && value && typeof value === "object") return hex(value);
        if (e && e.type === "StringList" && value && typeof value === "object") return Array.from(value);
        return value;
    }

    // ---- loading a tab ------------------------------------------------------
    function loadTab(index) {
        flushNow();
        tab = index;
        const cat = pkg.categories[index];
        if (!cat) return;
        const keys = backend.pageKeys(cat.source);
        const props = {};
        keys.forEach(k => {
            if (k === "themeCache") props.cfg_themeCache = backend.readShared("theme.json");
            else if (instance.values[k] !== undefined) props["cfg_" + k] = instance.values[k];
        });
        if (keys.indexOf("themeSource") >= 0) {
            // the Theme tab: save the shared theme through the app instead of a shell helper
            props.writer = json => backend.writeShared("theme.json", json);
        }
        pageKeys = keys.filter(k => schema[k] !== undefined);
        loader.setSource(cat.source, props);
    }

    function onChanged(key) {
        const v = outgoing(key, loader.item["cfg_" + key]);
        const p = pending;
        p[key] = v;
        pending = p;
        instance.values[key] = v;
        saveTimer.restart();
    }
    function flushNow() {
        if (saveTimer.running) {
            saveTimer.stop();
            saveTimer.triggered();
        }
    }

    Timer {
        id: saveTimer
        interval: 450
        onTriggered: {
            const p = page.pending;
            page.pending = {};
            if (Object.keys(p).length > 0) {
                if (backend.writeConfig(page.instance.id, page.instance.type, p))
                    savedHint.flash();
            }
        }
    }
    Component.onDestruction: flushNow()

    Kirigami.PromptDialog {
        id: resetDialog
        title: "Reset " + page.title + "?"
        subtitle: "Every setting of this widget goes back to its default. The shared theme isn't touched."
        standardButtons: Kirigami.Dialog.Ok | Kirigami.Dialog.Cancel
        onAccepted: {
            const d = {};
            for (const k in page.schema) {
                if (k === "themeLocal" || k === "launchers") continue;   // keep custom theme copy and pinned apps
                d[k] = page.schema[k].default;
                page.instance.values[k] = page.schema[k].default;
            }
            backend.writeConfig(page.instance.id, page.instance.type, d);
            page.loadTab(page.tab);
        }
    }

    ColumnLayout {
        anchors.fill: parent
        spacing: 0

        QQC2.TabBar {
            id: bar
            Layout.fillWidth: true
            visible: page.pkg.categories.length > 1
            currentIndex: page.tab
            Repeater {
                model: page.pkg.categories
                delegate: QQC2.TabButton {
                    required property var modelData
                    required property int index
                    text: modelData.name
                    icon.name: modelData.icon
                    onClicked: page.loadTab(index)
                }
            }
        }

        Loader {
            id: loader
            Layout.fillWidth: true
            Layout.fillHeight: true
            onLoaded: {
                page.pageKeys.forEach(k => {
                    const sig = item["cfg_" + k + "Changed"];
                    if (sig) sig.connect(() => page.onChanged(k));
                });
            }
        }
    }

    // small "Applied" hint in the corner
    QQC2.Label {
        id: savedHint
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        anchors.margins: Kirigami.Units.largeSpacing
        text: "✓ Applied"
        color: Kirigami.Theme.positiveTextColor
        opacity: 0
        function flash() { fade.restart() }
        SequentialAnimation {
            id: fade
            NumberAnimation { target: savedHint; property: "opacity"; to: 1; duration: 120 }
            PauseAnimation { duration: 900 }
            NumberAnimation { target: savedHint; property: "opacity"; to: 0; duration: 400 }
        }
    }
}
