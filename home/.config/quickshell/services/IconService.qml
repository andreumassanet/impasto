// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   I C O N   S E R V I C E                                                │
// │   the application icons · which theme, and where each one is             │
// │                                                                          │
// │   github.com/andreumassanet/impasto                                      │
// │                                                                          │
// ╰──────────────────────────────────────────────────────────────────────────╯

pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// Quickshell takes its icon theme once, as it starts, so the theme chosen in
// Settings is read here instead: `scripts/icons.py` writes where it keeps each
// application's icon, and `Theme.appIcon` asks for them by name.
Singleton {
    id: root

    readonly property string script: Quickshell.shellPath("scripts/icons.py")
    readonly property string path: `${SettingsService.stateDirectory}/app-icons.json`

    // The theme in use, which is another than the one chosen while that one
    // is not installed.
    property string theme: ""
    property var icons: ({})

    // The themes installed: `{ id, label, samples }`.
    property var themes: []

    function find(name: string): string {
        const file = root.icons[name] ?? root.icons[name.toLowerCase()] ?? ""
        return file === "" ? "" : `file://${file}`
    }

    // Read again whenever the settings page opens, for what was installed since.
    function load(): void {
        listing.running = true
        root.index()
    }

    // Asked for while one runs, it goes again when that one exits.
    function index(): void {
        // Given here: a binding would still name the theme before.
        indexing.command = [root.script, "use", SettingsService.iconTheme, root.path]
        indexing.running = true
    }

    // Empty until the settings are read, which would index the default theme
    // over the one chosen.
    readonly property string chosen: SettingsService.arrived ? SettingsService.iconTheme : ""
    onChosenChanged: {
        if (root.chosen !== "")
            root.index()
    }

    // Read at once, so that the first icons drawn are already this theme's.
    Component.onCompleted: root.file.waitForJob()

    readonly property FileView file: FileView {
        path: root.path
        printErrors: false
        onLoaded: {
            try {
                const read = JSON.parse(text())
                root.icons = read.icons ?? {}
                root.theme = read.theme ?? ""
            } catch (error) {
                console.warn("Cannot parse the icon index:", error)
            }
        }
    }

    readonly property Process indexing: Process {
        id: indexing

        onExited: root.file.reload()
    }

    readonly property Process listing: Process {
        id: listing

        command: [root.script, "list"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    root.themes = JSON.parse(text)
                } catch (error) {
                    console.warn("Cannot parse the icon themes:", error)
                }
            }
        }
    }
}
