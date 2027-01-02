// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   A P P E A R A N C E   S E C T I O N                                    │
// │   appearance · palette, windows, fonts and motion                        │
// │                                                                          │
// │   github.com/andreumassanet/impasto                                      │
// │                                                                          │
// ╰──────────────────────────────────────────────────────────────────────────╯

import QtQuick
import QtQuick.Layouts

import "../theme"
import "../services"
import "../components"

// The wallpaper and its palette, the terminal, type and the shell's motion.
// What Hyprland does to windows is `WindowsSection`.
SettingsSection {
    id: root

    // The visible part; set by `SettingsPanel`.
    property string tab: ""

    signal panelRequested(string panel)

    Component.onCompleted: {
        FontService.load()
        IconService.load()
    }

    // The names `theme_manager.py` takes in `themeTargets`.
    readonly property var themeApplications: [
        { id: "terminal", label: "kitty" }, { id: "greeting", label: Tr.t("Terminal greeting") },
        { id: "btop", label: "btop" }, { id: "cava", label: "cava" },
        { id: "yazi", label: "yazi" }, { id: "nvim", label: "Neovim" },
        { id: "imv", label: "imv" }, { id: "gtk", label: "GTK" },
        { id: "qt", label: Tr.t("Qt and KDE") }, { id: "vesktop", label: "Vesktop" },
        { id: "spotify", label: "Spotify" }, { id: "vscodium", label: "VSCodium" },
        { id: "zen", label: "Zen" }, { id: "nautilus", label: "Nautilus" },
        { id: "tmux", label: "tmux" }
    ]

    function themeTargetOn(id: string): bool {
        const targets = SettingsService.themeTargets
        return SettingsService.shapeOf(targets) !== "list" || targets.indexOf(id) >= 0
    }

    // Null stays for "all", so a program added later is on by default.
    function setThemeTarget(id: string, on: bool): void {
        const kept = root.themeApplications.map(app => app.id)
            .filter(name => name === id ? on : root.themeTargetOn(name))
        SettingsService.set("themeTargets", kept.length === root.themeApplications.length ? null : kept)
    }

    // ── WALLPAPER ───────────────────────────────────────────────────────────

    ColumnLayout {
        Layout.fillWidth: true
        spacing: root.spacing
        visible: root.tab === "wallpaper"

        // Theme and wallpaper are chosen in the island's appearance panel;
        // this row only opens it.
        SettingGroup {
            SettingRow {
                label: Tr.t("Theme and wallpaper")

                PillButton {
                    text: Tr.t("Choose")
                    icon: "palette"
                    active: true
                    onClicked: root.panelRequested("appearance")
                }
            }
        }

        // Each tile plays its awww transition in miniature under the pointer.
        SettingGroup {
            title: Tr.t("Transition")

            SettingTiles {
                subject: Tr.t("Effect")

                Repeater {
                    model: WallpaperService.transitions

                    PreviewTile {
                        id: transitionTile

                        required property var modelData

                        stageHeight: 52
                        caption: Tr.t(transitionTile.modelData.label)
                        selected: SettingsService.wallpaperTransition === transitionTile.modelData.id
                        onPicked: SettingsService.set("wallpaperTransition", transitionTile.modelData.id)

                        WallpaperTransitionPreview {
                            anchors.centerIn: parent
                            width: parent.width
                            height: parent.height
                            corner: 0
                            effect: transitionTile.modelData.id
                            looping: transitionTile.hovered
                        }
                    }
                }
            }
        }

        // What `theme_manager.py` writes when the palette changes. Left on,
        // each program gets a theme file in its own config folder.
        SettingGroup {
            SettingFold {
                readonly property int on: root.themeApplications.filter(app => root.themeTargetOn(app.id)).length

                label: Tr.t("Programs that follow the palette")
                reading: on === root.themeApplications.length ? Tr.t("All of them")
                    : Tr.t("%1 of %2").arg(on).arg(root.themeApplications.length)

                Repeater {
                    model: root.themeApplications

                    SettingRow {
                        id: applicationRow

                        required property var modelData

                        label: applicationRow.modelData.label

                        ToggleSwitch {
                            checked: root.themeTargetOn(applicationRow.modelData.id)
                            onToggled: checked => root.setThemeTarget(applicationRow.modelData.id, checked)
                        }
                    }
                }
            }
        }
    }

    // ── TERMINAL ────────────────────────────────────────────────────────────

    ColumnLayout {
        Layout.fillWidth: true
        spacing: root.spacing
        visible: root.tab === "terminal"

        SettingGroup {
            GroundRow {
                key: "terminalGround"
            }
        }

        // The tiles play the generated greeting scenes in the current palette.
        SettingGroup {
            title: Tr.t("Greeting")
            note: Tr.t("What fa plays beside the machine's facts. fa koi plays that scene once.")

            SettingRow {
                label: Tr.t("Greet when a terminal opens")

                ToggleSwitch {
                    checked: SettingsService.greetingOnOpen
                    onToggled: checked => SettingsService.set("greetingOnOpen", checked)
                }
            }

            SettingTiles {
                subject: Tr.t("Scene")

                Repeater {
                    model: ThemeService.greetings

                    PreviewTile {
                        id: greetingTile

                        required property var modelData

                        stageHeight: 124
                        caption: Tr.t(greetingTile.modelData.label)
                        selected: SettingsService.greeting === greetingTile.modelData.id
                        onPicked: SettingsService.set("greeting", greetingTile.modelData.id)

                        GreetingPreview {
                            anchors.centerIn: parent
                            scene: greetingTile.modelData.id
                            version: ThemeService.greetingStamp
                        }
                    }
                }
            }
        }
    }

    // ── ICONS ───────────────────────────────────────────────────────────────

    ColumnLayout {
        Layout.fillWidth: true
        spacing: root.spacing
        visible: root.tab === "icons"

        SettingGroup {
            title: Tr.t("Application icons")
            note: Tr.t("In the dock, the launcher and everywhere the shell draws an application. Any icon theme you install appears here.")

            GridLayout {
                readonly property bool partsRows: true

                Layout.fillWidth: true
                columns: 2
                rowSpacing: Theme.panelGap
                columnSpacing: Theme.panelGap

                Repeater {
                    model: IconService.themes

                    PreviewTile {
                        id: iconTile

                        required property var modelData

                        stageHeight: 72
                        caption: iconTile.modelData.label
                        selected: IconService.theme === iconTile.modelData.id
                        onPicked: SettingsService.set("iconTheme", iconTile.modelData.id)

                        Row {
                            anchors.centerIn: parent
                            spacing: 10

                            Repeater {
                                model: iconTile.modelData.samples

                                Image {
                                    required property string modelData

                                    width: 34
                                    height: 34
                                    source: `file://${modelData}`
                                    sourceSize: Qt.size(68, 68)
                                    asynchronous: true
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    // ── TYPE ────────────────────────────────────────────────────────────────
    //
    // Families come from fontconfig: Qt silently substitutes a family that is
    // not installed, so a typed name could look applied when it is not.

    ColumnLayout {
        Layout.fillWidth: true
        spacing: root.spacing
        visible: root.tab === "type"

        SettingGroup {
            title: Tr.t("Interface")

            SettingBlock {
                padding: 6

                FontPicker {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 180
                    families: FontService.sans
                    current: SettingsService.fontFamily
                    sample: Tr.t("The quick brown fox 0123")
                    onPicked: family => SettingsService.set("fontFamily", family)
                }
            }
        }

        SettingGroup {
            title: Tr.t("Monospace")
            note: Tr.t("The terminal's, and the shell's for keys and commands. The marks of languages and programs in the terminal need a Nerd Font.")

            SettingBlock {
                padding: 6

                FontPicker {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 180
                    families: FontService.mono
                    current: SettingsService.fontMono
                    sample: "il1 O0 {} => 0123"
                    onPicked: family => SettingsService.set("fontMono", family)
                }
            }
        }
    }

    // ── MOTION ──────────────────────────────────────────────────────────────
    //
    // The shell's own pace; the windows' animation is Hyprland's, on the
    // Windows page, and neither can use the other's curves.

    ColumnLayout {
        Layout.fillWidth: true
        spacing: root.spacing
        visible: root.tab === "motion"

        SettingGroup {
            SettingRow {
                label: Tr.t("Game mode")
                reading: Tr.t("No animations, blur, glass or shadows")

                ToggleSwitch {
                    checked: SettingsService.gameMode
                    onToggled: checked => SettingsService.set("gameMode", checked)
                }
            }
        }

        SettingGroup {
            title: Tr.t("Pace")

            // Named only when no preset matches, since the chosen tile
            // already says which it is.
            SettingTiles {
                subject: Tr.t("Pace")
                reading: Theme.motionPresets.some(
                    row => row.scale === SettingsService.motionScale
                        && row.curve === SettingsService.motionCurve) ? "" : Tr.t("Custom")

                Repeater {
                    model: Theme.motionPresets

                    PreviewTile {
                        id: shellTile

                        required property var modelData

                        stageHeight: 52
                        caption: Tr.t(shellTile.modelData.label)
                        selected: SettingsService.motionScale === shellTile.modelData.scale
                            && SettingsService.motionCurve === shellTile.modelData.curve
                        onPicked: {
                            SettingsService.set("motionScale", shellTile.modelData.scale)
                            SettingsService.set("motionCurve", shellTile.modelData.curve)
                        }

                        IslandMotionPreview {
                            anchors.centerIn: parent
                            preset: shellTile.modelData
                            playing: shellTile.hovered
                            ink: shellTile.ink
                        }
                    }
                }
            }
        }
    }
}
