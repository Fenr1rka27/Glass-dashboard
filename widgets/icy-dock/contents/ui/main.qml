/*
 * Icy Dock: a floating glass task manager for a Plasma 6 panel.
 * Colors follow the Plasma accent (set it to "from wallpaper").
 */
import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.extras as PlasmaExtras
import org.kde.plasma.plasma5support as P5Support
import org.kde.kirigami as Kirigami
import org.kde.taskmanager as TaskManager

PlasmoidItem {
    id: root

    preferredRepresentation: fullRepresentation
    Plasmoid.backgroundHints: PlasmaCore.Types.NoBackground
    Plasmoid.constraintHints: Plasmoid.CanFillArea

    readonly property var cfg: Plasmoid.configuration

    // shared theme palette (common/ui/IcyStyle.qml, copied in at build time)
    IcyStyle { id: pal; syncTheme: true }

    // the widget's global shortcut (Configure > Keyboard Shortcuts) opens search
    property Item searchBar: null
    activationTogglesExpanded: false
    Plasmoid.onActivated: {
        if (searchBar && cfg.showSearch) searchBar.toggle();
        else openLauncher();
    }

    // ---------------------------------------------------------------------
    // Task data
    // ---------------------------------------------------------------------
    TaskManager.VirtualDesktopInfo { id: virtualDesktopInfo }
    TaskManager.ActivityInfo { id: activityInfo }

    TaskManager.TasksModel {
        id: tasksModel

        virtualDesktop: virtualDesktopInfo.currentDesktop
        activity: activityInfo.currentActivity
        screenGeometry: Plasmoid.containment.screenGeometry

        filterByVirtualDesktop: root.cfg.onlyCurrentDesktop
        filterByScreen: root.cfg.onlyCurrentScreen
        filterByActivity: true

        groupMode: TaskManager.TasksModel.GroupApplications
        groupInline: false
        sortMode: TaskManager.TasksModel.SortManual
        launchInPlace: true
        separateLaunchers: false
        hideActivatedLaunchers: true

        Component.onCompleted: launcherList = root.cfg.launchers
        onLauncherListChanged: root.cfg.launchers = launcherList
    }

    P5Support.DataSource {
        id: exec
        engine: "executable"
        connectedSources: []
        onNewData: (source, data) => disconnectSource(source)
        function run(cmd) { connectSource(cmd) }
    }

    function openLauncher() {
        const cmds = [
            "dbus-send --session --type=method_call --dest=org.kde.krunner /App org.kde.krunner.App.toggleDisplay",
            "dbus-send --session --type=method_call --dest=org.kde.kglobalaccel /component/kwin org.kde.kglobalaccel.Component.invokeShortcut string:Overview",
            "dbus-send --session --type=method_call --dest=org.kde.plasmashell /PlasmaShell org.kde.PlasmaShell.activateLauncherMenu"
        ];
        exec.run(cmds[Math.max(0, Math.min(2, cfg.launcherAction))]);
    }

    // ---------------------------------------------------------------------
    // Context menu (a real popup window, so it isn't clipped by the panel)
    // ---------------------------------------------------------------------
    PlasmaExtras.Menu {
        id: taskMenu
        property var modelIndex
        property bool isLauncher: false
        property bool hasLauncher: false
        property bool isWindow: false
        property bool isMinimized: false
        property string launcherUrl: ""

        PlasmaExtras.MenuItem {
            text: i18n("New window")
            icon: "window-new"
            visible: taskMenu.isWindow
            onClicked: tasksModel.requestNewInstance(taskMenu.modelIndex)
        }
        PlasmaExtras.MenuItem {
            text: taskMenu.isMinimized ? i18n("Restore") : i18n("Minimize")
            icon: "window-minimize"
            visible: taskMenu.isWindow
            onClicked: tasksModel.requestToggleMinimized(taskMenu.modelIndex)
        }
        PlasmaExtras.MenuItem {
            text: taskMenu.hasLauncher ? i18n("Unpin from dock") : i18n("Pin to dock")
            icon: taskMenu.hasLauncher ? "window-unpin" : "window-pin"
            visible: taskMenu.launcherUrl !== ""
            onClicked: {
                if (taskMenu.hasLauncher)
                    tasksModel.requestRemoveLauncher(taskMenu.launcherUrl);
                else
                    tasksModel.requestAddLauncher(taskMenu.launcherUrl);
            }
        }
        PlasmaExtras.MenuItem { separator: true; visible: taskMenu.isWindow }
        PlasmaExtras.MenuItem {
            text: i18n("Close")
            icon: "window-close"
            visible: taskMenu.isWindow
            onClicked: tasksModel.requestClose(taskMenu.modelIndex)
        }
    }

    // ---------------------------------------------------------------------
    // The dock
    // ---------------------------------------------------------------------
    fullRepresentation: Item {
        id: dockRoot

        // layout inputs for DockIcon
        readonly property real pad: Math.round(iconSize * 0.24)
        readonly property real iconSize: Math.max(16, Math.min(root.cfg.iconSize, height - 2 * Math.round(root.cfg.iconSize * 0.24)))
        readonly property real slotWidth: Math.round(iconSize * (1 + root.cfg.iconSpacing / 100))
        readonly property real pillHeight: iconSize + 2 * pad
        // grow only as far as the panel's height allows (no clipping)
        readonly property real maxScale: Math.max(1, Math.min(root.cfg.magnification, (height - pad * 0.6) / iconSize))
        readonly property real magnifyRange: root.cfg.magnifyRange
        property Item style: pal

        readonly property bool hovering: hover.hovered
        readonly property real pointerX: hover.point.position.x

        // colours, derived from the Plasma accent like the other Icy widgets
                readonly property color accent: pal.accent
        readonly property color ink: pal.text
        readonly property int indicatorStyle: root.cfg.indicatorStyle
        readonly property color frost: pal.surface

        readonly property real contentWidth: row.implicitWidth + pad * 2
        property real animatedWidth: contentWidth
        Behavior on animatedWidth { enabled: pal.on("dockResize"); NumberAnimation { duration: pal.dur(320); easing.type: Easing.OutCubic } }

        Layout.minimumWidth: animatedWidth
        Layout.preferredWidth: animatedWidth
        Layout.maximumWidth: animatedWidth
        Layout.fillHeight: true

        HoverHandler { id: hover }

        // --- glass pill ----------------------------------------------------
        Item {
            id: pill
            visible: root.cfg.drawGlass
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            height: dockRoot.pillHeight

            Rectangle {
                id: glass
                anchors.fill: parent
                radius: Math.min(pal.theme.radius, height / 2)
                color: dockRoot.frost
                border.color: pal.border
                border.width: pal.theme.borderOpacity > 0 ? 1 : 0
                layer.enabled: pal.shadowOpacity > 0
                layer.effect: MultiEffect {
                    shadowEnabled: true
                    shadowColor: pal.alpha(pal.shadowColor, Math.min(1, pal.shadowOpacity * 1.5))
                    shadowBlur: 0.6
                    shadowVerticalOffset: 2
                }
            }
            // top sheen
            Rectangle {
                visible: pal.sheen > 0
                anchors.fill: glass
                anchors.margins: 1
                radius: Math.max(0, glass.radius - 1)
                gradient: Gradient {
                    GradientStop { position: 0.0; color: Qt.rgba(1, 1, 1, Math.min(1, pal.sheen * 1.4)) }
                    GradientStop { position: 0.5; color: Qt.rgba(1, 1, 1, 0.0) }
                }
            }
        }

        // --- contents ------------------------------------------------------
        Row {
            id: row
            anchors.left: parent.left
            anchors.leftMargin: dockRoot.pad
            height: parent.height
            spacing: 0

            DockIcon {
                id: launcherButton
                visible: root.cfg.showLauncher
                dock: dockRoot
                iconSource: root.cfg.launcherIcon
                label: [i18n("Search"), i18n("Overview"), i18n("Applications")][Math.max(0, Math.min(2, root.cfg.launcherAction))]
                onClicked: root.openLauncher()
            }

            SearchBar {
                id: searchBar
                visible: root.cfg.showSearch
                dock: dockRoot
                appletInterface: root
                barWidth: root.cfg.searchWidth
                Component.onCompleted: root.searchBar = searchBar
            }

            Separator { visible: root.cfg.showLauncher || root.cfg.showSearch; pillHeight: dockRoot.pillHeight }

            ListView {
                id: taskList
                orientation: ListView.Horizontal
                interactive: false
                width: contentWidth
                height: parent.height
                model: tasksModel

                add: Transition {
                    enabled: pal.on("dockPop")
                    ParallelAnimation {
                        NumberAnimation { property: "scale"; from: 0.2; to: 1; duration: pal.dur(380); easing.type: Easing.OutBack }
                        NumberAnimation { property: "opacity"; from: 0; to: 1; duration: pal.dur(240) }
                    }
                }
                remove: Transition {
                    enabled: pal.on("dockPop")
                    ParallelAnimation {
                        NumberAnimation { property: "scale"; to: 0.2; duration: pal.dur(220); easing.type: Easing.InCubic }
                        NumberAnimation { property: "opacity"; to: 0; duration: pal.dur(220) }
                    }
                }
                displaced: Transition {
                    enabled: pal.anim.enabled
                    NumberAnimation { properties: "x"; duration: pal.dur(300); easing.type: Easing.OutCubic }
                }

                delegate: DockIcon {
                    id: task
                    required property var model
                    required property int index

                    dock: dockRoot
                    iconSource: model.decoration
                    label: model.AppName || model.display || ""
                    subLabel: model.ChildCount > 1 ? i18np("%1 window", "%1 windows", model.ChildCount)
                                                   : (model.IsLauncher ? "" : (model.display || ""))
                    running: model.IsWindow === true || model.IsStartup === true
                    active: model.IsActive === true
                    minimized: model.IsMinimized === true && model.ChildCount <= 1
                    attention: model.IsDemandingAttention === true
                    windowCount: model.ChildCount || (model.IsWindow ? 1 : 0)

                    property int cycle: 0
                    readonly property bool starting: model.IsStartup === true
                    onStartingChanged: if (starting) bounce(4)
                    Component.onCompleted: if (starting) bounce(4)

                    onClicked: mouse => {
                        const idx = tasksModel.makeModelIndex(index);
                        if (mouse.button === Qt.RightButton) {
                            taskMenu.modelIndex = idx;
                            taskMenu.isLauncher = model.IsLauncher === true;
                            taskMenu.hasLauncher = model.HasLauncher === true;
                            taskMenu.isWindow = model.IsWindow === true;
                            taskMenu.isMinimized = model.IsMinimized === true;
                            taskMenu.launcherUrl = model.LauncherUrlWithoutIcon ? model.LauncherUrlWithoutIcon.toString() : "";
                            taskMenu.visualParent = task;
                            taskMenu.openRelative();
                            return;
                        }
                        if (mouse.button === Qt.MiddleButton) {
                            tasksModel.requestNewInstance(idx);
                            bounce(2);
                            return;
                        }
                        if (model.IsLauncher) {
                            tasksModel.requestActivate(idx);
                            bounce(3);
                        } else if (model.ChildCount > 1) {
                            // cycle through the app's windows
                            cycle = (cycle + 1) % model.ChildCount;
                            tasksModel.requestActivate(tasksModel.makeModelIndex(index, cycle));
                        } else if (model.IsActive) {
                            tasksModel.requestToggleMinimized(idx);
                        } else {
                            tasksModel.requestActivate(idx);
                        }
                    }
                }
            }

            Separator { visible: root.cfg.showClock; pillHeight: dockRoot.pillHeight }

            Clock {
                visible: root.cfg.showClock
                height: parent.height
                bottomPad: dockRoot.pad
                pillHeight: dockRoot.pillHeight - 2 * dockRoot.pad
                ink: dockRoot.ink
                flip: pal.on("clockFlip")
                durationScale: pal.anim.enabled ? 1 / pal.anim.speed : 0
            }
        }
    }

    component Separator: Item {
        property real pillHeight: Math.round(root.cfg.iconSize * 1.48)
        width: Math.round(Kirigami.Units.gridUnit * 0.9)
        height: parent ? parent.height : 0
        Rectangle {
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.bottom: parent.bottom
            anchors.bottomMargin: (parent.pillHeight - height) / 2
            width: 1.5
            height: parent.pillHeight * 0.5
            radius: 1
            color: pal.text
            opacity: 0.3
        }
    }
}
