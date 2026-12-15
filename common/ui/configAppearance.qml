import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import org.kde.kcmutils as KCM
import org.kde.kquickcontrols as KQControls
import org.kde.plasma.plasma5support as P5Support
import "themes.js" as Themes

// Theme editor shared by every Icy widget.
// Pick a preset, tweak any colour, share it as a code. In "shared" mode the
// theme is written to ~/.config/glass-widgets/theme.json and every widget
// follows it; "this widget only" keeps it to this one widget.
KCM.SimpleKCM {
    id: page

    property int cfg_themeSource
    property string cfg_themeLocal
    property string cfg_themeCache
    property int cfg_cardStyle
    property alias cfg_uiScale: uiScale.value
    property alias cfg_showShadow: showShadow.checked
    property alias cfg_showSheen: showSheen.checked

    // the theme being edited (always fully normalized)
    property var work: Themes.preset("icy")
    property bool showAdvanced: false
    property string status: ""
    // set by the Glass Settings app: edits the shared theme only, saved via `writer`
    property bool globalMode: false
    property var writer: null

    readonly property var fontList: ["System default"].concat(Qt.fontFamilies())

    Component.onCompleted: work = Themes.effective(cfg_themeSource, cfg_themeCache, cfg_themeLocal, cfg_cardStyle)

    // ---- editing ---------------------------------------------------------
    function set(key, value) {
        const t = Themes.copy(work);
        t[key] = value;
        if (key !== "name") t.id = "custom";
        work = Themes.normalize(t);
        commit();
    }
    function apply(theme) {
        work = Themes.normalize(theme);
        commit();
    }
    function commit() {
        const json = Themes.toJson(work);
        cfg_themeLocal = json;
        if (cfg_themeSource === 0) {
            cfg_themeCache = json;
            writeTimer.restart();
        }
    }
    function hex(c) {
        const h = v => ("0" + Math.round(v * 255).toString(16)).slice(-2);
        return "#" + h(c.r) + h(c.g) + h(c.b);
    }

    P5Support.DataSource {
        id: exec
        engine: "executable"
        connectedSources: []
        onNewData: (source, data) => disconnectSource(source)
    }
    Timer {
        id: writeTimer
        interval: 350
        onTriggered: page.writer ? page.writer(Themes.toJson(page.work)) : exec.connectSource(Themes.writeSharedCommand(page.work))
    }

    // hidden helper for "copy to clipboard"
    TextEdit { id: clip; visible: false }

    // ---- resolved colours for previews (mirrors IcyStyle) ------------------
    component Palette: QtObject {
        property var t: Themes.preset("icy")
        function c(v) { return Qt.tint(v, "transparent") }
        function mix(a, b, k) { a = c(a); b = c(b); return Qt.rgba(a.r + (b.r - a.r) * k, a.g + (b.g - a.g) * k, a.b + (b.b - a.b) * k, 1) }
        function alpha(v, a) { v = c(v); return Qt.rgba(v.r, v.g, v.b, a) }
        readonly property color accent: t.accent === "auto" ? Kirigami.Theme.highlightColor : c(t.accent)
        readonly property color deep: Qt.rgba(0.04, 0.09, 0.15, 1)
        readonly property color text: t.text === "auto" ? (t.dark ? mix("white", accent, 0.06) : mix(accent, deep, 0.82)) : c(t.text)
        readonly property color surface: alpha(mix(t.surface, accent, t.accentTint), t.surfaceOpacity)
        readonly property color border: alpha(t.border, t.borderOpacity)
        readonly property color chip: alpha(t.chip, t.chipOpacity)
        readonly property color primary: t.primary === "auto" ? (t.dark ? accent : mix(accent, deep, 0.15)) : c(t.primary)
        readonly property color primaryText: (0.2126 * primary.r + 0.7152 * primary.g + 0.0722 * primary.b) > 0.6 ? deep : "white"
    }

    // stand-in "wallpaper" so glass opacity is visible in previews
    component Backdrop: Rectangle {
        property color tone: Kirigami.Theme.highlightColor
        gradient: Gradient {
            orientation: Gradient.Horizontal
            GradientStop { position: 0.0; color: Qt.lighter(tone, 1.5) }
            GradientStop { position: 0.55; color: tone }
            GradientStop { position: 1.0; color: Qt.darker(tone, 1.8) }
        }
    }

    component ColorRow: RowLayout {
        id: crow
        property string key
        property bool allowAuto: false
        property string autoText: "Auto"
        property color resolved
        readonly property bool isAuto: page.work[key] === "auto"
        QQC2.CheckBox {
            visible: crow.allowAuto
            text: crow.autoText
            Binding on checked { value: crow.isAuto }
            onToggled: page.set(crow.key, checked ? "auto" : page.hex(crow.resolved))
        }
        KQControls.ColorButton {
            enabled: !crow.isAuto
            showAlphaChannel: false
            Binding on color { value: crow.isAuto ? crow.resolved : page.work[crow.key] }
            onAccepted: c => page.set(crow.key, page.hex(c))
        }
    }

    component PercentSlider: RowLayout {
        id: ps
        property string key
        property real max: 1
        QQC2.Slider {
            Layout.preferredWidth: Kirigami.Units.gridUnit * 11
            from: 0; to: ps.max * 100; stepSize: 1
            Binding on value { value: page.work[ps.key] * 100 }
            onMoved: page.set(ps.key, value / 100)
        }
        QQC2.Label {
            text: Math.round(page.work[ps.key] * 100) + "%"
            Layout.minimumWidth: Kirigami.Units.gridUnit * 2.5
        }
    }

    Palette { id: live; t: page.work }

    ColumnLayout {
        spacing: Kirigami.Units.largeSpacing

        // ---- live preview ----------------------------------------------
        Backdrop {
            Layout.fillWidth: true
            Layout.preferredHeight: Kirigami.Units.gridUnit * 8
            radius: 10
            tone: live.accent

            Rectangle {
                anchors.centerIn: parent
                width: Kirigami.Units.gridUnit * 17
                height: Kirigami.Units.gridUnit * 6.2
                radius: page.work.radius
                color: live.surface
                border.width: page.work.borderOpacity > 0 ? 1 : 0
                border.color: live.border

                Rectangle {
                    anchors.fill: parent
                    radius: parent.radius
                    visible: showSheen.checked && page.work.sheen > 0
                    gradient: Gradient {
                        GradientStop { position: 0.0; color: Qt.rgba(1, 1, 1, page.work.sheen) }
                        GradientStop { position: 0.5; color: "transparent" }
                    }
                }

                RowLayout {
                    anchors.fill: parent
                    anchors.margins: Kirigami.Units.gridUnit * 0.8
                    spacing: Kirigami.Units.gridUnit * 0.6
                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 2
                        QQC2.Label {
                            text: "12:34"
                            color: live.text
                            font.family: page.work.font || Kirigami.Theme.defaultFont.family
                            font.pixelSize: Kirigami.Units.gridUnit * 1.7
                            font.weight: Font.Light
                        }
                        QQC2.Label {
                            text: page.work.name
                            color: Qt.rgba(live.text.r, live.text.g, live.text.b, 0.62)
                            font.family: page.work.font || Kirigami.Theme.defaultFont.family
                        }
                        Rectangle {
                            Layout.fillWidth: true
                            Layout.topMargin: 4
                            height: 4; radius: 2
                            color: Qt.rgba(live.text.r, live.text.g, live.text.b, 0.12)
                            Rectangle { width: parent.width * 0.6; height: parent.height; radius: 2; color: live.accent }
                        }
                    }
                    Rectangle {
                        Layout.preferredWidth: Kirigami.Units.gridUnit * 4.2
                        Layout.preferredHeight: Kirigami.Units.gridUnit * 1.9
                        radius: height / 2
                        color: live.primary
                        QQC2.Label { anchors.centerIn: parent; text: "Lock"; color: live.primaryText }
                    }
                    Rectangle {
                        Layout.preferredWidth: Kirigami.Units.gridUnit * 1.9
                        Layout.preferredHeight: Layout.preferredWidth
                        radius: width / 2
                        color: live.chip
                        border.width: 1
                        border.color: live.border
                        Kirigami.Icon { anchors.centerIn: parent; width: 16; height: 16; source: "system-shutdown"; isMask: true; color: live.text }
                    }
                }
            }
        }

        // ---- presets -------------------------------------------------------
        Kirigami.Heading { level: 4; text: "Themes" }
        Flow {
            Layout.fillWidth: true
            spacing: Kirigami.Units.smallSpacing
            Repeater {
                model: Themes.PRESETS
                delegate: Item {
                    id: tile
                    required property var modelData
                    readonly property var theme: Themes.normalize(modelData)
                    readonly property bool selected: page.work.id === theme.id
                    width: Kirigami.Units.gridUnit * 7
                    height: Kirigami.Units.gridUnit * 4.6

                    Palette { id: tp; t: tile.theme }

                    Backdrop {
                        anchors.fill: parent
                        radius: 10
                        tone: tp.accent
                        border.width: tile.selected ? 2 : 0
                        border.color: Kirigami.Theme.highlightColor
                    }
                    Rectangle {
                        anchors.fill: parent
                        anchors.margins: Kirigami.Units.smallSpacing * 2
                        anchors.bottomMargin: Kirigami.Units.gridUnit * 1.4
                        radius: Math.min(tile.theme.radius / 2, height / 2)
                        color: tp.surface
                        border.width: 1
                        border.color: tp.border
                        Row {
                            anchors.centerIn: parent
                            spacing: 5
                            QQC2.Label { text: "Aa"; color: tp.text; font.bold: true }
                            Rectangle { width: 12; height: 12; radius: 6; color: tp.accent; anchors.verticalCenter: parent.verticalCenter }
                            Rectangle { width: 18; height: 10; radius: 5; color: tp.primary; anchors.verticalCenter: parent.verticalCenter }
                        }
                    }
                    QQC2.Label {
                        anchors.bottom: parent.bottom
                        anchors.bottomMargin: 3
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: tile.theme.name
                        color: "white"
                        font: Kirigami.Theme.smallFont
                        style: Text.Outline
                        styleColor: Qt.rgba(0, 0, 0, 0.35)
                    }
                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: page.apply(tile.theme)
                    }
                }
            }
        }

        Kirigami.FormLayout {
            Layout.fillWidth: true

            QQC2.ComboBox {
                visible: !page.globalMode
                Kirigami.FormData.label: "Applies to:"
                model: ["All widgets (shared theme)", "This widget only"]
                Binding on currentIndex { value: page.cfg_themeSource }
                onActivated: {
                    if (currentIndex === 0) {
                        const shared = Themes.parse(page.cfg_themeCache);
                        page.cfg_themeSource = 0;
                        page.apply(shared ? shared : page.work);
                    } else {
                        page.cfg_themeSource = 1;
                        page.commit();
                    }
                }
            }
            QQC2.TextField {
                Kirigami.FormData.label: "Theme name:"
                Binding on text { value: page.work.name }
                onEditingFinished: if (text !== page.work.name) page.set("name", text)
            }

            Item { Kirigami.FormData.isSection: true; Kirigami.FormData.label: "Colours" }

            QQC2.CheckBox {
                Kirigami.FormData.label: "Mode:"
                text: "Dark theme (light text)"
                Binding on checked { value: page.work.dark }
                onToggled: page.set("dark", checked)
            }
            ColorRow { Kirigami.FormData.label: "Background:"; key: "surface"; resolved: live.surface }
            PercentSlider { Kirigami.FormData.label: "Background opacity:"; key: "surfaceOpacity" }
            ColorRow { Kirigami.FormData.label: "Accent:"; key: "accent"; allowAuto: true; autoText: "From wallpaper / Plasma"; resolved: live.accent }
            PercentSlider { Kirigami.FormData.label: "Accent tint in background:"; key: "accentTint"; max: 0.6 }
            ColorRow { Kirigami.FormData.label: "Text:"; key: "text"; allowAuto: true; resolved: live.text }
            ColorRow { Kirigami.FormData.label: "Border:"; key: "border"; resolved: live.border }
            PercentSlider { Kirigami.FormData.label: "Border opacity:"; key: "borderOpacity" }

            RowLayout {
                Kirigami.FormData.label: "Corner roundness:"
                QQC2.Slider {
                    Layout.preferredWidth: Kirigami.Units.gridUnit * 11
                    from: 0; to: 48; stepSize: 1
                    Binding on value { value: page.work.radius }
                    onMoved: page.set("radius", value)
                }
                QQC2.Label { text: Math.round(page.work.radius) + " px" }
            }
            QQC2.ComboBox {
                Kirigami.FormData.label: "Font:"
                Layout.preferredWidth: Kirigami.Units.gridUnit * 14
                model: page.fontList
                Binding on currentIndex { value: Math.max(0, page.fontList.indexOf(page.work.font)) }
                onActivated: page.set("font", currentIndex === 0 ? "" : currentText)
            }

            QQC2.Button {
                Kirigami.FormData.label: "More:"
                text: page.showAdvanced ? "Hide advanced colours" : "Show advanced colours"
                icon.name: page.showAdvanced ? "arrow-up" : "arrow-down"
                onClicked: page.showAdvanced = !page.showAdvanced
            }
            ColorRow { visible: page.showAdvanced; Kirigami.FormData.label: "Buttons (filled):"; key: "primary"; allowAuto: true; resolved: live.primary }
            ColorRow { visible: page.showAdvanced; Kirigami.FormData.label: "Buttons (round) & tiles:"; key: "chip"; resolved: live.chip }
            PercentSlider { visible: page.showAdvanced; Kirigami.FormData.label: "Button opacity:"; key: "chipOpacity" }
            ColorRow { visible: page.showAdvanced; Kirigami.FormData.label: "Shadow:"; key: "shadow"; resolved: Qt.tint(page.work.shadow, "transparent") }
            PercentSlider { visible: page.showAdvanced; Kirigami.FormData.label: "Shadow strength:"; key: "shadowOpacity" }
            PercentSlider { visible: page.showAdvanced; Kirigami.FormData.label: "Top shine:"; key: "sheen"; max: 0.6 }
            PercentSlider { visible: page.showAdvanced; Kirigami.FormData.label: "Bottom accent glow:"; key: "glow"; max: 0.5 }

            Item { Kirigami.FormData.isSection: true; Kirigami.FormData.label: "Share" }

            RowLayout {
                Kirigami.FormData.label: "Theme code:"
                QQC2.Button {
                    text: "Copy theme code"
                    icon.name: "edit-copy"
                    onClicked: {
                        clip.text = Themes.encode(page.work);
                        clip.selectAll();
                        clip.copy();
                        page.status = "Copied. Paste it anywhere to share this theme.";
                    }
                }
            }
            RowLayout {
                Kirigami.FormData.label: "Import:"
                QQC2.TextField {
                    id: importField
                    Layout.preferredWidth: Kirigami.Units.gridUnit * 14
                    placeholderText: "Paste a GW1:… code"
                }
                QQC2.Button {
                    text: "Apply"
                    enabled: importField.text.length > 0
                    onClicked: {
                        const t = Themes.decode(importField.text);
                        if (t) {
                            page.apply(t);
                            importField.text = "";
                            page.status = "Imported \"" + t.name + "\".";
                        } else {
                            page.status = "That code isn't a valid theme.";
                        }
                    }
                }
            }
            QQC2.Label {
                visible: page.status.length > 0
                text: page.status
                opacity: 0.75
            }

            Item { visible: !page.globalMode; Kirigami.FormData.isSection: true; Kirigami.FormData.label: "This widget" }

            RowLayout {
                visible: !page.globalMode
                Kirigami.FormData.label: "Size:"
                QQC2.Slider { id: uiScale; Layout.preferredWidth: Kirigami.Units.gridUnit * 11; from: 60; to: 200; stepSize: 5 }
                QQC2.Label { text: Math.round(uiScale.value) + "%" }
            }
            QQC2.CheckBox { id: showSheen; visible: !page.globalMode; Kirigami.FormData.label: "Effects:"; text: "Shine and glow" }
            QQC2.CheckBox { id: showShadow; visible: !page.globalMode; text: "Drop shadow" }
        }
    }
}
