import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import "../common/themes.js" as Themes

// Konsole customization. Everything is saved to a "Glass" Konsole profile;
// new Konsole windows and tabs use it once it's the default.
Kirigami.ScrollablePage {
    id: page
    title: "Terminal"

    property var t: backend.terminalSettings()
    property var schemes: backend.colorSchemes()
    readonly property var fonts: backend.monospaceFonts()
    readonly property var scheme: {
        for (let i = 0; i < schemes.length; i++) if (schemes[i].id === t.colorScheme) return schemes[i];
        return null;
    }
    property real opacityValue: scheme ? scheme.opacity : 0.85
    property bool blurValue: scheme ? scheme.blur : true

    function set(key, value) {
        const c = JSON.parse(JSON.stringify(t));
        c[key] = value;
        t = c;
        saveTimer.restart();
    }
    Timer {
        id: saveTimer
        interval: 350
        onTriggered: if (backend.saveTerminalSettings(page.t)) page.t = backend.terminalSettings()
    }

    // ---- colours generated from the shared Glass theme ------------------------
    function mix(a, b, k) { return Qt.rgba(a.r + (b.r - a.r) * k, a.g + (b.g - a.g) * k, a.b + (b.b - a.b) * k, 1) }
    function hex(c) {
        const h = v => ("0" + Math.round(Math.max(0, Math.min(1, v)) * 255).toString(16)).slice(-2);
        return "#" + h(c.r) + h(c.g) + h(c.b);
    }
    function generateGlassScheme() {
        const theme = Themes.parse(backend.readShared("theme.json")) || Themes.preset("icy");
        const accent = theme.accent === "auto" ? Kirigami.Theme.highlightColor : Qt.tint(theme.accent, "transparent");
        const deep = Qt.rgba(0.04, 0.07, 0.11, 1);
        const white = Qt.rgba(1, 1, 1, 1);
        const bg = theme.dark ? mix(Qt.tint(theme.surface, "transparent"), deep, 0.35) : mix(accent, deep, 0.86);
        const fg = mix(white, accent, 0.08);
        const base = ["#000000", "#e06c75", "#98c379", "#e5c07b", hex(accent), "#c678dd", hex(Qt.lighter(accent, 1.35)), "#ffffff"];
        const ansi = base.map((c, i) => i === 0 ? hex(mix(bg, white, 0.18)) : (i === 7 ? hex(mix(fg, bg, 0.15)) : c));
        const bright = ansi.map((c, i) => i === 0 ? hex(mix(bg, white, 0.38)) : hex(Qt.lighter(c, 1.18)));
        const ok = backend.writeGlassScheme({
            background: hex(bg), foreground: hex(fg), faint: hex(mix(fg, bg, 0.45)),
            ansi: ansi, ansiBright: bright
        }, opacityValue, blurValue);
        if (ok) {
            schemes = backend.colorSchemes();
            set("colorScheme", "GlassTheme");
            win.showPassiveNotification("Glass colour scheme created from your theme");
        }
    }
    function applyOpacity() {
        if (!scheme) return;
        if (backend.setSchemeOpacity(scheme.id, opacityValue, blurValue))
            schemes = backend.colorSchemes();
    }
    Timer { id: opacityTimer; interval: 300; onTriggered: page.applyOpacity() }

    actions: [
        Kirigami.Action {
            text: "Open Konsole"
            icon.name: "utilities-terminal"
            tooltip: "Open a Konsole window with these settings"
            onTriggered: { saveTimer.stop(); backend.saveTerminalSettings(page.t); backend.launchKonsole(); }
        },
        Kirigami.Action {
            text: "More colour schemes…"
            icon.name: "get-hot-new-stuff"
            onTriggered: win.openStore("konsole.knsrc", "KDE Store: terminal colour schemes")
        }
    ]

    ColumnLayout {
        spacing: Kirigami.Units.largeSpacing

        // ---- live preview --------------------------------------------------
        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: Kirigami.Units.gridUnit * 11
            radius: Kirigami.Units.cornerRadius * 2
            clip: true
            gradient: Gradient {
                orientation: Gradient.Horizontal
                GradientStop { position: 0; color: Qt.lighter(Kirigami.Theme.highlightColor, 1.5) }
                GradientStop { position: 1; color: Qt.darker(Kirigami.Theme.highlightColor, 1.6) }
            }

            Rectangle {
                id: termBox
                anchors.fill: parent
                anchors.margins: Kirigami.Units.gridUnit
                radius: 10
                readonly property color bg: page.scheme ? page.scheme.background : "#1e1e2e"
                readonly property color fg: page.scheme ? page.scheme.foreground : "#e0e0e0"
                readonly property var sw: page.scheme ? page.scheme.swatch : ["#e06c75", "#98c379", "#e5c07b", "#61afef", "#c678dd", "#56b6c2"]
                color: Qt.rgba(bg.r, bg.g, bg.b, page.opacityValue)

                Text {
                    anchors.fill: parent
                    anchors.margins: page.t.margin
                    textFormat: Text.RichText
                    color: termBox.fg
                    font.family: page.t.fontFamily
                    font.pixelSize: page.t.fontSize * 1.35
                    lineHeight: 1 + page.t.lineSpacing * 0.08
                    horizontalAlignment: page.t.center ? Text.AlignHCenter : Text.AlignLeft
                    text: '<span style="color:' + termBox.sw[1] + '">fenr1r@cachyos</span> <span style="color:' + termBox.sw[3] + '">~/Downloads</span> ❯ ls<br>'
                        + '<span style="color:' + termBox.sw[3] + '">glass-themes</span>  <span style="color:' + termBox.sw[1] + '">install.sh</span>  notes.txt  <span style="color:' + termBox.sw[4] + '">wallpaper.png</span><br>'
                        + '<span style="color:' + termBox.sw[1] + '">fenr1r@cachyos</span> <span style="color:' + termBox.sw[3] + '">~</span> ❯ git status<br>'
                        + 'On branch <span style="color:' + termBox.sw[5] + '">themes</span> · <span style="color:' + termBox.sw[0] + '">2 changes</span> · <span style="color:' + termBox.sw[2] + '">ahead 1</span><br>'
                        + '<span style="color:' + termBox.sw[1] + '">fenr1r@cachyos</span> <span style="color:' + termBox.sw[3] + '">~</span> ❯ '
                }
                // cursor
                Rectangle {
                    id: cursor
                    x: page.t.margin + Kirigami.Units.gridUnit * 13.5
                    y: page.t.margin + (page.t.fontSize * 1.35) * (1 + page.t.lineSpacing * 0.08) * 4.1
                    width: page.t.cursorShape === 1 ? 2 : page.t.fontSize * 0.8
                    height: page.t.cursorShape === 2 ? 2 : page.t.fontSize * 1.5
                    color: termBox.fg
                    SequentialAnimation on opacity {
                        running: page.t.blinking
                        loops: Animation.Infinite
                        NumberAnimation { to: 0; duration: 500 }
                        NumberAnimation { to: 1; duration: 500 }
                        onStopped: cursor.opacity = 1
                    }
                }
            }
        }

        Kirigami.FormLayout {
            Layout.fillWidth: true

            Item { Kirigami.FormData.isSection: true; Kirigami.FormData.label: "Colours" }
            RowLayout {
                Kirigami.FormData.label: "Colour scheme:"
                QQC2.ComboBox {
                    id: schemeBox
                    Layout.preferredWidth: Kirigami.Units.gridUnit * 14
                    model: page.schemes.map(s => s.name)
                    Binding on currentIndex { value: page.schemes.findIndex(s => s.id === page.t.colorScheme) }
                    onActivated: index => page.set("colorScheme", page.schemes[index].id)
                }
                QQC2.Button {
                    text: "Make one from my theme"
                    icon.name: "color-management"
                    onClicked: page.generateGlassScheme()
                }
            }
            RowLayout {
                Kirigami.FormData.label: "Background opacity:"
                QQC2.Slider {
                    Layout.preferredWidth: Kirigami.Units.gridUnit * 12
                    from: 0.2; to: 1; stepSize: 0.05
                    Binding on value { value: page.opacityValue }
                    onMoved: { page.opacityValue = value; opacityTimer.restart(); }
                }
                QQC2.Label { text: Math.round(page.opacityValue * 100) + "%" }
            }
            QQC2.Switch {
                text: "Blur what's behind the terminal"
                Binding on checked { value: page.blurValue }
                onToggled: { page.blurValue = checked; opacityTimer.restart(); }
            }

            Item { Kirigami.FormData.isSection: true; Kirigami.FormData.label: "Text" }
            RowLayout {
                Kirigami.FormData.label: "Font:"
                QQC2.ComboBox {
                    Layout.preferredWidth: Kirigami.Units.gridUnit * 14
                    model: page.fonts
                    Binding on currentIndex { value: Math.max(0, page.fonts.indexOf(page.t.fontFamily)) }
                    onActivated: index => page.set("fontFamily", page.fonts[index])
                }
                QQC2.SpinBox {
                    from: 6; to: 32
                    Binding on value { value: Math.round(page.t.fontSize) }
                    onValueModified: page.set("fontSize", value)
                }
            }
            QQC2.SpinBox {
                Kirigami.FormData.label: "Extra line spacing:"
                from: 0; to: 8
                Binding on value { value: page.t.lineSpacing }
                onValueModified: page.set("lineSpacing", value)
            }

            Item { Kirigami.FormData.isSection: true; Kirigami.FormData.label: "Layout" }
            RowLayout {
                Kirigami.FormData.label: "Padding:"
                QQC2.Slider {
                    Layout.preferredWidth: Kirigami.Units.gridUnit * 12
                    from: 0; to: 40; stepSize: 1
                    Binding on value { value: page.t.margin }
                    onMoved: page.set("margin", Math.round(value))
                }
                QQC2.Label { text: page.t.margin + " px" }
            }
            QQC2.CheckBox {
                text: "Center the text area"
                Binding on checked { value: page.t.center }
                onToggled: page.set("center", checked)
            }
            QQC2.ComboBox {
                Kirigami.FormData.label: "Scrollbar:"
                model: ["Left", "Right", "Hidden"]
                Binding on currentIndex { value: page.t.scrollbar }
                onActivated: index => page.set("scrollbar", index)
            }

            Item { Kirigami.FormData.isSection: true; Kirigami.FormData.label: "Cursor" }
            QQC2.ComboBox {
                Kirigami.FormData.label: "Shape:"
                model: ["Block", "I-beam", "Underline"]
                Binding on currentIndex { value: page.t.cursorShape }
                onActivated: index => page.set("cursorShape", index)
            }
            QQC2.CheckBox {
                text: "Blinking"
                Binding on checked { value: page.t.blinking }
                onToggled: page.set("blinking", checked)
            }

            Item { Kirigami.FormData.isSection: true; Kirigami.FormData.label: "Use it" }
            RowLayout {
                Kirigami.FormData.label: "Default profile:"
                QQC2.Label {
                    text: page.t.isDefault ? "✓ Konsole opens with the Glass profile" : "Konsole uses another profile"
                    color: page.t.isDefault ? Kirigami.Theme.positiveTextColor : Kirigami.Theme.textColor
                }
                QQC2.Button {
                    visible: !page.t.isDefault
                    text: "Make Glass the default"
                    onClicked: {
                        saveTimer.stop();
                        backend.saveTerminalSettings(page.t);
                        if (backend.makeGlassProfileDefault()) page.t = backend.terminalSettings();
                    }
                }
            }
            QQC2.Label {
                Layout.fillWidth: true
                wrapMode: Text.WordWrap
                opacity: 0.7
                text: "Changes apply to new Konsole windows and tabs. Windows that are already open keep their current look."
            }
        }
    }
}
