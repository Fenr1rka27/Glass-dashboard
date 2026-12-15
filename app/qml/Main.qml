import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts
import org.kde.kirigami as Kirigami

Kirigami.ApplicationWindow {
    id: win

    title: "Glass Settings"
    width: Kirigami.Units.gridUnit * 60
    height: Kirigami.Units.gridUnit * 42
    minimumWidth: Kirigami.Units.gridUnit * 36
    minimumHeight: Kirigami.Units.gridUnit * 26

    property var installed: []
    property var placed: []
    property string section: ""

    function refresh() {
        installed = backend.installed();
        placed = backend.instances();
    }
    function packageFor(type) {
        for (let i = 0; i < installed.length; i++)
            if (installed[i].id === type) return installed[i];
        return null;
    }
    function showSection(name) {
        section = name;
        pageStack.clear();
        if (name === "widgets") {
            pageStack.push(Qt.resolvedUrl("HomePage.qml"));
        } else if (name === "theme") {
            const base = backend.appCommonUrl();
            if (!base) {
                showPassiveNotification("Theme editor files are missing. Re-run ./install.sh", "long");
                return;
            }
            pageStack.push(base + "configAppearance.qml", {
                title: "Theme",
                globalMode: true,
                writer: json => backend.writeShared("theme.json", json),
                cfg_themeSource: 0,
                cfg_themeCache: backend.readShared("theme.json"),
                cfg_themeLocal: "",
                cfg_cardStyle: 0,
                cfg_uiScale: 100,
                cfg_showShadow: true,
                cfg_showSheen: true
            });
        } else if (name === "animations") {
            pageStack.push(Qt.resolvedUrl("AnimationsPage.qml"));
        } else if (name === "backup") {
            pageStack.push(Qt.resolvedUrl("BackupPage.qml"));
        }
    }
    function openWidget(instance) {
        const pkg = packageFor(instance.type);
        if (!pkg) return;
        while (pageStack.depth > 1) pageStack.pop();
        pageStack.push(Qt.resolvedUrl("WidgetPage.qml"), { instance: instance, pkg: pkg });
    }

    Component.onCompleted: {
        refresh();
        showSection("widgets");
    }

    Connections {
        target: backend
        function onError(message) { win.showPassiveNotification(message, "long") }
    }

    globalDrawer: Kirigami.GlobalDrawer {
        title: "Glass Settings"
        titleIcon: "preferences-desktop-theme-global"
        modal: !win.wideScreen
        width: Kirigami.Units.gridUnit * 13
        actions: [
            Kirigami.Action {
                text: "Widgets"
                icon.name: "view-grid-symbolic"
                checkable: true
                checked: win.section === "widgets"
                onTriggered: win.showSection("widgets")
            },
            Kirigami.Action {
                text: "Theme"
                icon.name: "preferences-desktop-color"
                checkable: true
                checked: win.section === "theme"
                onTriggered: win.showSection("theme")
            },
            Kirigami.Action {
                text: "Animations"
                icon.name: "preferences-desktop-effects"
                checkable: true
                checked: win.section === "animations"
                onTriggered: win.showSection("animations")
            },
            Kirigami.Action {
                text: "Backup & restore"
                icon.name: "document-save-all"
                checkable: true
                checked: win.section === "backup"
                onTriggered: win.showSection("backup")
            }
        ]
    }

    pageStack.globalToolBar.style: Kirigami.ApplicationHeaderStyle.ToolBar
    pageStack.defaultColumnWidth: Kirigami.Units.gridUnit * 26
}
