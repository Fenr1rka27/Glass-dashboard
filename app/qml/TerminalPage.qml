import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts
import QtQuick.Dialogs
import org.kde.kirigami as Kirigami

// Terminal styling for kitty and Konsole, plus the Starship prompt, fastfetch
// and pixel art. Settings are saved to ~/.config/glass-widgets/terminal.json and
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
        { id: "none", name: "Text logo" },
        { id: "custom", name: "My own image…" }
    ]
    readonly property bool customLogo: String(t.pixelLogo).indexOf("/") >= 0
    property string logoUrl: ""
    property string sceneUrl: ""

    function refreshArt() {
        logoUrl = (t.pixelLogo === "none") ? "" : customLogo ? "file://" + t.pixelLogo
                                                             : backend.pixelArtUrl("logo:" + t.pixelLogo);
        sceneUrl = backend.pixelArtUrl("scene:" + (t.pixelScene || "mountains"));
    }
    Component.onCompleted: refreshArt()

    function set(key, value) {
        const c = JSON.parse(JSON.stringify(t));
        c[key] = value;
        t = c;
        saveTimer.restart();
    }
    function reload() {
        t = backend.terminalSettings();
        schemes = backend.colorSchemes();
        refreshArt();
    }
    Timer {
        id: saveTimer
        interval: 400
        onTriggered: if (backend.saveTerminalSettings(page.t)) page.reload()
    }

    FileDialog {
        id: logoDialog
        title: "Pick a pixel-art image"
        nameFilters: ["PNG images (*.png)"]
        onAccepted: page.set("pixelLogo", decodeURIComponent(selectedFile.toString().replace("file://", "")))
    }

    actions: [
        Kirigami.Action {
            text: page.t.kitty ? "Open kitty" : "Open Konsole"
            icon.name: "utilities-terminal"
            tooltip: "Open a terminal window with these settings"
            onTriggered: { saveTimer.stop(); backend.saveTerminalSettings(page.t); backend.launchTerminal(); }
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
            text: "<b>Glass terminal</b>: see-through blurred background, colours from your theme, "
                + "a pill-shaped Starship prompt and a styled fastfetch"
                + (page.t.kitty ? " with pixel art in kitty." : ".")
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
                            win.showPassiveNotification("Done. Open a new terminal window to see it.");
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

                // pixel-art scene (kitty), faded into the background colour like background_tint
                Image {
                    anchors.fill: parent
                    visible: page.t.kitty && page.t.pixelBackground && page.sceneUrl !== ""
                    source: visible ? page.sceneUrl : ""
                    fillMode: Image.PreserveAspectCrop
                    smooth: false
                    cache: false
                    opacity: (1 - page.t.backgroundTint) * page.t.opacity
                }

                RowLayout {
                    anchors.fill: parent
                    anchors.margins: page.t.margin
                    spacing: Kirigami.Units.largeSpacing

                    Image {
                        Layout.alignment: Qt.AlignTop
                        Layout.preferredWidth: Kirigami.Units.gridUnit * 5
                        Layout.preferredHeight: Kirigami.Units.gridUnit * 5
                        visible: page.t.kitty && page.logoUrl !== ""
                        source: visible ? page.logoUrl : ""
                        fillMode: Image.PreserveAspectFit
                        smooth: false
                        cache: false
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
                            + c(acc, "term") + "&nbsp;" + (page.t.kitty ? "kitty" : "konsole") + "<br>"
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

            Item { Kirigami.FormData.isSection: true; Kirigami.FormData.label: "Pixel art (kitty)"; visible: page.t.kitty }
            RowLayout {
                visible: page.t.kitty
                Kirigami.FormData.label: "fastfetch logo:"
                QQC2.ComboBox {
                    Layout.preferredWidth: Kirigami.Units.gridUnit * 10
                    model: page.logos.map(l => l.name)
                    Binding on currentIndex {
                        value: page.customLogo ? 3 : Math.max(0, page.logos.findIndex(l => l.id === page.t.pixelLogo))
                    }
                    onActivated: index => {
                        if (page.logos[index].id === "custom") logoDialog.open();
                        else page.set("pixelLogo", page.logos[index].id);
                    }
                }
                QQC2.Label {
                    visible: page.customLogo
                    text: String(page.t.pixelLogo).split("/").pop()
                    opacity: 0.7
                }
            }
            QQC2.Switch {
                visible: page.t.kitty
                text: "Pixel-art landscape behind the text"
                Binding on checked { value: page.t.pixelBackground }
                onToggled: page.set("pixelBackground", checked)
            }
            RowLayout {
                visible: page.t.kitty && page.t.pixelBackground
                Kirigami.FormData.label: "Landscape strength:"
                QQC2.Slider {
                    Layout.preferredWidth: Kirigami.Units.gridUnit * 12
                    from: 0.95; to: 0.1; stepSize: 0.05
                    Binding on value { value: page.t.backgroundTint }
                    onMoved: page.set("backgroundTint", value)
                }
                QQC2.Label { text: Math.round((1 - page.t.backgroundTint) * 100) + "%" }
            }
            QQC2.CheckBox {
                visible: page.t.kitty
                text: "Animated cursor trail"
                Binding on checked { value: page.t.cursorTrail }
                onToggled: page.set("cursorTrail", checked)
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
                visible: page.t.konsole
                Kirigami.FormData.label: "Konsole scrollbar:"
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

            Item { Kirigami.FormData.isSection: true; Kirigami.FormData.label: "Konsole"; visible: page.t.konsole }
            RowLayout {
                visible: page.t.konsole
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
            QQC2.Label {
                Layout.fillWidth: true
                wrapMode: Text.WordWrap
                opacity: 0.7
                text: (page.t.kitty ? "kitty updates open windows right away. " : "")
                    + "Konsole, the prompt and fastfetch change in new windows. "
                    + "Your old config files are kept as *.bak-glass."
            }
        }
    }
}
