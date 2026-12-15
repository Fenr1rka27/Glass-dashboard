import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts
import org.kde.kirigami as Kirigami

// Glass Konsole: colours, window, tabs, the Starship prompt and fastfetch with
// a pixel-art logo. Settings are saved to ~/.config/glass-widgets/terminal.json and
// written out by terminal_style.py (same code as `glass-widgets --setup-terminal`).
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
    readonly property var logos: [
        { id: "cat", name: "Ice cat" },
        { id: "crystal", name: "Ice crystal" },
        { id: "none", name: "Text logo" }
    ]
    property var sprite: backend.pixelSprite(t.pixelLogo === "none" ? "cat" : t.pixelLogo)

    function set(key, value) {
        const c = JSON.parse(JSON.stringify(t));
        c[key] = value;
        t = c;
        saveTimer.restart();
    }
    function reload() {
        t = backend.terminalSettings();
        schemes = backend.colorSchemes();
        sprite = backend.pixelSprite(t.pixelLogo === "none" ? "cat" : t.pixelLogo);
    }
    Timer {
        id: saveTimer
        interval: 400
        onTriggered: if (backend.saveTerminalSettings(page.t)) page.reload()
    }

    actions: [
        Kirigami.Action {
            text: "Open Konsole"
            icon.name: "utilities-terminal"
            tooltip: "Open a terminal window with these settings"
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

        // ---- one-click setup ------------------------------------------------
        Kirigami.InlineMessage {
            Layout.fillWidth: true
            visible: true
            type: Kirigami.MessageType.Information
            text: "<b>Glass Konsole</b>: see-through blurred background, colours from your theme, "
                + "no menubar or toolbars, glass tabs, a pill-shaped Starship prompt and fastfetch with a pixel-art logo."
                + (!page.t.starshipInstalled || !page.t.fastfetchInstalled || !page.t.nerdFont
                   ? "<br>Missing: " + [!page.t.starshipInstalled ? "starship" : "", !page.t.fastfetchInstalled ? "fastfetch" : "",
                                       !page.t.nerdFont ? "ttf-jetbrains-mono-nerd" : ""].filter(x => x).join(", ")
                     + " (install with pacman)" : "")
            actions: [
                Kirigami.Action {
                    text: "Set up everything"
                    icon.name: "run-build"
                    onTriggered: {
                        saveTimer.stop();
                        if (backend.setupTerminal()) {
                            page.reload();
                            win.showPassiveNotification("Done. Close Konsole and open it again to see it.");
                        }
                    }
                }
            ]
        }

        // ---- live preview ----------------------------------------------------
        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: Kirigami.Units.gridUnit * 13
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
                clip: true
                readonly property color bg: page.scheme ? page.scheme.background : "#1e1e2e"
                readonly property color fg: page.scheme ? page.scheme.foreground : "#e0e0e0"
                readonly property var sw: page.scheme ? page.scheme.swatch : ["#e06c75", "#98c379", "#e5c07b", "#61afef", "#c678dd", "#56b6c2"]
                color: Qt.rgba(bg.r, bg.g, bg.b, page.t.opacity)

                RowLayout {
                    anchors.fill: parent
                    anchors.margins: page.t.margin
                    spacing: Kirigami.Units.largeSpacing

                    // pixel-art logo, like fastfetch draws it
                    Canvas {
                        id: logoCanvas
                        Layout.alignment: Qt.AlignTop
                        readonly property int px: 4
                        visible: page.t.fastfetch && page.t.pixelLogo !== "none"
                        Layout.preferredWidth: 20 * px
                        Layout.preferredHeight: page.sprite.rows.length * px
                        onPaint: {
                            const ctx = getContext("2d");
                            ctx.reset();
                            const rows = page.sprite.rows, cols = page.sprite.colors;
                            for (let y = 0; y < rows.length; y++)
                                for (let x = 0; x < rows[y].length; x++) {
                                    const c = cols[rows[y][x]];
                                    if (!c) continue;
                                    ctx.fillStyle = c;
                                    ctx.fillRect(x * px, y * px, px, px);
                                }
                        }
                        Connections { target: page; function onSpriteChanged() { logoCanvas.requestPaint() } }
                    }
                    Text {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        textFormat: Text.RichText
                        color: termBox.fg
                        font.family: page.t.fontFamily
                        font.pixelSize: page.t.fontSize * 1.3
                        lineHeight: 1 + page.t.lineSpacing * 0.08
                        horizontalAlignment: page.t.center ? Text.AlignHCenter : Text.AlignLeft
                        readonly property string acc: termBox.sw[3]
                        function c(col, s) { return '<span style="color:' + col + '">' + s + '</span>'; }
                        text: c(acc, "<b>fenr1r</b>@cachyos") + "<br>"
                            + c(acc, "os") + "&nbsp;&nbsp;CachyOS Linux<br>"
                            + c(acc, "wm") + "&nbsp;&nbsp;KWin (Wayland)<br>"
                            + c(acc, "term") + "&nbsp;" + "konsole" + "<br>"
                            + c(termBox.sw[0], "●") + " " + c(termBox.sw[1], "●") + " " + c(termBox.sw[2], "●") + " "
                            + c(termBox.sw[3], "●") + " " + c(termBox.sw[4], "●") + " " + c(termBox.sw[5], "●") + "<br><br>"
                            + (page.t.starship
                               ? '<span style="background:' + acc + ';color:' + termBox.bg + '">&nbsp;fenr1r&nbsp;</span> '
                                 + '<span style="background:' + Qt.lighter(acc, 1.5) + ';color:' + termBox.bg + '">&nbsp;~/Downloads&nbsp;</span> '
                                 + c(acc, "main") + "<br>" + c(acc, "❯") + " "
                               : c(termBox.sw[1], "fenr1r@cachyos") + " " + c(termBox.sw[3], "~") + " ❯ ")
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
                    Layout.preferredWidth: Kirigami.Units.gridUnit * 14
                    model: page.schemes.map(s => s.name)
                    Binding on currentIndex { value: page.schemes.findIndex(s => s.id === page.t.colorScheme) }
                    onActivated: index => page.set("colorScheme", page.schemes[index].id)
                }
                QQC2.Button {
                    text: "Make one from my theme"
                    icon.name: "color-management"
                    onClicked: {
                        saveTimer.stop();
                        if (backend.generateGlassScheme(page.t)) {
                            page.reload();
                            win.showPassiveNotification("Glass colours made from your theme");
                        }
                    }
                }
            }
            RowLayout {
                Kirigami.FormData.label: "Background opacity:"
                QQC2.Slider {
                    Layout.preferredWidth: Kirigami.Units.gridUnit * 12
                    from: 0.2; to: 1; stepSize: 0.02
                    Binding on value { value: page.t.opacity }
                    onMoved: page.set("opacity", value)
                }
                QQC2.Label { text: Math.round(page.t.opacity * 100) + "%" }
            }
            QQC2.Switch {
                text: "Blur what's behind the terminal"
                Binding on checked { value: page.t.blur }
                onToggled: page.set("blur", checked)
            }

            Item { Kirigami.FormData.isSection: true; Kirigami.FormData.label: "Window" }
            QQC2.CheckBox {
                text: "Hide the menubar (Ctrl+Shift+M brings it back)"
                Binding on checked { value: page.t.hideMenubar }
                onToggled: page.set("hideMenubar", checked)
            }
            QQC2.CheckBox {
                text: "Hide the toolbars (right-click still has every action)"
                Binding on checked { value: page.t.hideToolbars }
                onToggled: page.set("hideToolbars", checked)
            }
            QQC2.CheckBox {
                text: "Rounded glass tabs in your theme colours"
                Binding on checked { value: page.t.glassTabs }
                onToggled: page.set("glassTabs", checked)
            }
            QQC2.ComboBox {
                Kirigami.FormData.label: "Tabs at:"
                model: ["Top", "Bottom"]
                Binding on currentIndex { value: page.t.tabsBottom ? 1 : 0 }
                onActivated: index => page.set("tabsBottom", index === 1)
            }

            Item { Kirigami.FormData.isSection: true; Kirigami.FormData.label: "Prompt and fetch" }
            QQC2.Switch {
                text: "Starship prompt (glass pills)" + (page.t.starshipInstalled ? "" : "  · needs: sudo pacman -S starship")
                Binding on checked { value: page.t.starship }
                onToggled: page.set("starship", checked)
            }
            QQC2.Switch {
                text: "Styled fastfetch" + (page.t.fastfetchInstalled ? "" : "  · needs: sudo pacman -S fastfetch")
                Binding on checked { value: page.t.fastfetch }
                onToggled: page.set("fastfetch", checked)
            }
            QQC2.ComboBox {
                visible: page.t.fastfetch
                Kirigami.FormData.label: "fastfetch logo:"
                model: page.logos.map(l => l.name)
                Binding on currentIndex { value: Math.max(0, page.logos.findIndex(l => l.id === page.t.pixelLogo)) }
                onActivated: index => page.set("pixelLogo", page.logos[index].id)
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
                model: ["Block", "Beam", "Underline"]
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
                        if (backend.makeGlassProfileDefault()) page.reload();
                    }
                }
            }
            QQC2.CheckBox {
                text: "Plasma opens Konsole as its terminal (Dolphin, Ctrl+Alt+T)"
                Binding on checked { value: page.t.defaultTerminal }
                onToggled: page.set("defaultTerminal", checked)
            }
            QQC2.Label {
                Layout.fillWidth: true
                wrapMode: Text.WordWrap
                opacity: 0.7
                text: "Changes show in new Konsole windows (window and tab changes after closing Konsole fully). "
                    + "Your old config files are kept as *.bak-glass."
            }
        }
    }
}
