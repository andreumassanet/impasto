// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   S Y S T E M   S E C T I O N                                            │
// │   system · profiles, machine info and reset                              │
// │                                                                          │
// │   github.com/andreumassanet/impasto                                      │
// │                                                                          │
// ╰──────────────────────────────────────────────────────────────────────────╯

import QtQuick
import QtQuick.Layouts
import Quickshell

import "../theme"
import "../services"
import "../components"

// Three parts: the profiles, with Reset under them (it resets only the active
// profile); updates and the files changed since the install; and this
// machine: language, hardware and the colophon.
SettingsSection {
    id: root

    property string tab: "profiles"

    // `git describe`: a tag alone on a release, tag-commits-ghash between
    // releases, -dirty with edits. The release is the figure; the rest is
    // its note.
    function describe(text: string): var {
        const found = /^(v[^-]+)(?:-(\d+)-g([0-9a-f]+))?(-dirty)?$/.exec(text)
        if (!found)
            return { name: text, note: [] }
        const bits = []
        if (found[2])
            bits.push(`+${found[2]} · ${found[3]}`)
        if (found[4])
            bits.push(Tr.t("edited"))
        return { name: found[1], note: bits }
    }

    // What `setup` recorded, with the branch in front of the note.
    readonly property var release: {
        const found = root.describe(VersionService.version)
        return { name: found.name || "—",
                 note: [VersionService.branch].concat(found.note)
                     .filter(bit => bit !== "").join(" · ") }
    }

    // Where the update would leave that figure, written the same way. The
    // checkout's branch joins it when it is not the one the desk came from,
    // because the offer is then from somewhere else than the line above.
    readonly property string destination: {
        const found = root.describe(VersionService.target)
        const bits = [found.name].concat(found.note)
        if (VersionService.checkoutBranch !== "" && VersionService.branch !== ""
                && VersionService.checkoutBranch !== VersionService.branch)
            bits.push(VersionService.checkoutBranch)
        return bits.filter(bit => bit !== "").join(" · ")
    }

    // Whether there is a checkout to ask about at all: none recorded, or one
    // recorded and no longer there.
    readonly property bool checkout: VersionService.repo !== ""
        && !(VersionService.answered && !VersionService.available)

    // One line on the checkout: what it is doing, what it found, or nothing
    // at all when there is nothing to ask.
    readonly property string waiting: {
        if (!root.checkout)
            return ""
        if (VersionService.answered && VersionService.upstream === "")
            return Tr.t("No remote to compare with")
        if (VersionService.checking)
            return Tr.t("Checking…")
        if (VersionService.checkedAt <= 0)
            return Tr.t("Not checked yet")
        if (VersionService.offline)
            return Tr.t("The remote did not answer")
        if (VersionService.behind === 0)
            return `${Tr.t("Up to date")} · ${Tr.t("checked at")} `
                + Tr.date(new Date(VersionService.checkedAt),
                                SettingsService.clockFormat)
        // What it would become is the Update row's, below it.
        return `${VersionService.behind} `
            + Tr.t(VersionService.behind === 1 ? "commit waiting" : "commits waiting")
    }

    // One line on the changed files, or that there are none.
    readonly property string changes: {
        const bits = []
        const edited = VersionService.edited.length
        const deleted = VersionService.deleted.length
        if (edited > 0)
            bits.push(`${edited} ${Tr.t(edited === 1 ? "file edited" : "files edited")}`)
        if (deleted > 0)
            bits.push(`${deleted} ${Tr.t(deleted === 1 ? "file deleted" : "files deleted")}`)
        return bits.length > 0 ? bits.join(" · ") : Tr.t("Every file as installed")
    }

    // The edited files past the first few are behind "Show all".
    readonly property int shownEdits: 6
    property bool everyEdit: false

    // Deleted paths by the folder they were in, `{ folder, paths }`.
    readonly property var folders: {
        const by = {}
        for (const path of VersionService.deleted) {
            const cut = path.lastIndexOf("/")
            const folder = cut < 0 ? "" : path.slice(0, cut)
            if (!by[folder])
                by[folder] = []
            by[folder].push(path)
        }
        return Object.keys(by).sort().map(folder => ({ folder: folder, paths: by[folder] }))
    }

    function spell(seconds: int): string {
        const days = Math.floor(seconds / 86400)
        const hours = Math.floor((seconds % 86400) / 3600)
        const minutes = Math.floor((seconds % 3600) / 60)
        if (days > 0)
            return `${days}d ${hours}h`
        if (hours > 0)
            return `${hours}h ${minutes}m`
        return `${minutes}m`
    }

    // Something about the machine, to read and not to set.
    component Fact: SettingRow {
        id: fact

        property string value: ""

        Text {
            textFormat: Text.PlainText
            text: fact.value
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSizeRegular
            font.features: ({ "tnum": 1 })
            color: Theme.textMuted
        }
    }

    // ── PROFILES ────────────────────────────────────────────────────────────

    ColumnLayout {
        Layout.fillWidth: true
        visible: root.tab === "profiles"
        spacing: root.spacing

        ProfilesPart {}

        SettingGroup {
            SettingRow {
                label: Tr.t("Reset this profile")
                reading: Tr.t("Every setting back to its default. Screens, language and other profiles stay")

                PillButton {
                    text: Tr.t("Reset")
                    icon: "restart"
                    confirm: true
                    onClicked: {
                        SettingsService.reset()
                        CompositorService.restoreDefaults()
                    }
                }
            }
        }
    }

    // ── THIS MACHINE ────────────────────────────────────────────────────────

    ColumnLayout {
        Layout.fillWidth: true
        visible: root.tab === "machine"
        spacing: root.spacing

        // Each in its own name, whatever is in use.
        SettingGroup {
            SettingFold {
                label: Tr.t("Language")
                reading: Tr.languages.find(entry => entry.id === SettingsService.language)?.label ?? ""

                SettingBlock {
                    GridLayout {
                        Layout.fillWidth: true
                        columns: 5
                        rowSpacing: 8
                        columnSpacing: 8
                        uniformCellWidths: true

                        Repeater {
                            model: Tr.languages

                            PillButton {
                                required property var modelData

                                Layout.fillWidth: true
                                text: modelData.label
                                active: SettingsService.language === modelData.id
                                onClicked: SettingsService.set("language", modelData.id)
                            }
                        }
                    }
                }
            }
        }

        SettingGroup {
            // What `setup` last installed, and the branch it came from.
            Fact {
                label: Tr.t("Version")
                value: [root.release.name, root.release.note].filter(bit => bit !== "").join(" · ")
            }

            Fact {
                label: Tr.t("Processor")
                value: StatsService.cpuModel.replace(/\((R|TM)\)/gi, "").trim() || "—"
            }

            Fact {
                label: Tr.t("Memory")
                value: StatsService.memoryTotal > 0
                    ? `${(StatsService.memoryTotal / 1024 / 1024 / 1024).toFixed(1)} GiB` : "—"
            }

            Fact {
                label: Tr.t("Uptime")
                value: StatsService.uptime > 0 ? root.spell(StatsService.uptime) : "—"
            }
        }

        // Colophon: the palette board over the name in the signature face.
        Item {
            Layout.fillWidth: true
            Layout.topMargin: 12
            Layout.bottomMargin: 8
            implicitHeight: colophon.implicitHeight

            Column {
                id: colophon

                anchors.horizontalCenter: parent.horizontalCenter
                spacing: 2

                PaletteBoard {
                    anchors.horizontalCenter: parent.horizontalCenter
                    size: 76
                }

                Wordmark {
                    anchors.horizontalCenter: parent.horizontalCenter
                    topPadding: 6
                    bottomPadding: 4
                }

                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: Tr.t("A Hyprland shell, and the desk around it")
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSizeSmall
                    color: Theme.textMuted
                }

                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    topPadding: 4
                    text: "github.com/andreumassanet/impasto"
                    font.family: Theme.fontMono
                    font.pixelSize: Theme.fontSizeSmall
                    color: repoMouse.containsMouse ? Theme.accentInk : Theme.textMuted
                    opacity: repoMouse.containsMouse ? 1 : 0.6

                    Behavior on color { ColorAnimation { duration: Theme.durationFast } }

                    MouseArea {
                        id: repoMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: Qt.openUrlExternally(
                            "https://github.com/andreumassanet/impasto")
                    }
                }
            }
        }
    }

    // ── UPDATES ─────────────────────────────────────────────────────────────

    ColumnLayout {
        Layout.fillWidth: true
        visible: root.tab === "updates"
        spacing: root.spacing

        // The remote is asked when the page opens, and only when the last
        // answer is old enough to be worth another.
        onVisibleChanged: {
            if (!visible)
                return
            VersionService.checkStale()
            VersionService.listFiles()
        }

        SettingGroup {
            SettingRow {
                label: "impasto"
                reading: root.waiting
                alarm: VersionService.offline
                locked: !root.checkout
                reason: Tr.t("No checkout to update from")

                PillButton {
                    text: VersionService.checking ? Tr.t("Checking…") : Tr.t("Check")
                    icon: "refresh"
                    enabled: !VersionService.checking
                    onClicked: VersionService.check()
                }
            }

            // Only when there is something to install: with nothing waiting
            // the row is an offer to do nothing. Locked when the pull would
            // refuse, rather than a button that is known to fail.
            SettingRow {
                visible: VersionService.behind > 0
                label: Tr.t("Update")
                reading: Tr.t("To %1, in a terminal").arg(root.destination)
                locked: VersionService.ahead > 0
                reason: Tr.t("Commits of your own are not on the remote")

                PillButton {
                    text: Tr.t("Update")
                    icon: "update"
                    active: true
                    onClicked: VersionService.update()
                }
            }

            // The commits the update would bring, newest first.
            SettingBlock {
                visible: VersionService.commits.length > 0

                Text {
                    text: Tr.t("What is waiting")
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSizeSmall
                    font.weight: Font.DemiBold
                    color: Theme.textMuted
                }

                Repeater {
                    model: VersionService.commits

                    RowLayout {
                        id: entry

                        required property var modelData

                        Layout.fillWidth: true
                        spacing: 10

                        Text {
                            textFormat: Text.PlainText
                            text: entry.modelData.hash
                            font.family: Theme.fontMono
                            font.pixelSize: Theme.fontSizeSmall
                            color: Theme.accentInk
                        }

                        Text {
                            Layout.fillWidth: true
                            textFormat: Text.PlainText
                            text: entry.modelData.subject
                            elide: Text.ElideRight
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.fontSizeSmall
                            color: Theme.text
                        }
                    }
                }

                Text {
                    visible: VersionService.behind > VersionService.commits.length
                    textFormat: Text.PlainText
                    text: `+${VersionService.behind - VersionService.commits.length} `
                        + Tr.t("more")
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSizeSmall
                    color: Theme.textMuted
                }
            }
        }

        // The installed files changed here, each with its way back. Deleted
        // files are gathered by folder: forty wallpapers are one line.
        SettingGroup {
            title: Tr.t("Files you changed")
            note: Tr.t("Updates leave a file you deleted deleted, and a file you edited as you edited it, with any newer version beside it as .new. Restore puts impasto's version back; yours, if there was one, is kept in ~/.local/state/impasto/backups.")

            SettingRow {
                label: Tr.t("Changed files")
                reading: root.changes
                locked: !root.checkout
                reason: Tr.t("No checkout to restore from")

                PillButton {
                    visible: VersionService.deleted.length > 1
                    text: Tr.t("Restore all")
                    icon: "restart"
                    enabled: !VersionService.changing
                    onClicked: VersionService.changeFiles("restore", VersionService.deleted)
                }
            }

            SettingBlock {
                visible: root.folders.length > 0

                Text {
                    text: Tr.t("Deleted")
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSizeSmall
                    font.weight: Font.DemiBold
                    color: Theme.textMuted
                }

                Repeater {
                    model: ScriptModel {
                        values: root.folders
                        objectProp: "folder"
                    }

                    RowLayout {
                        id: folder

                        required property var modelData

                        Layout.fillWidth: true
                        spacing: 10

                        Text {
                            Layout.fillWidth: true
                            textFormat: Text.PlainText
                            text: folder.modelData.paths.length === 1
                                ? `~/${folder.modelData.paths[0]}` : `~/${folder.modelData.folder}/`
                            elide: Text.ElideMiddle
                            font.family: Theme.fontMono
                            font.pixelSize: Theme.fontSizeSmall
                            color: Theme.text
                        }

                        Text {
                            visible: folder.modelData.paths.length > 1
                            textFormat: Text.PlainText
                            text: `${folder.modelData.paths.length} ${Tr.t("files")}`
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.fontSizeSmall
                            color: Theme.textMuted
                        }

                        PillButton {
                            text: Tr.t("Restore")
                            enabled: !VersionService.changing
                            onClicked: VersionService.changeFiles("restore", folder.modelData.paths)
                        }
                    }
                }
            }

            SettingBlock {
                visible: VersionService.edited.length > 0

                Text {
                    text: Tr.t("Edited")
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSizeSmall
                    font.weight: Font.DemiBold
                    color: Theme.textMuted
                }

                Repeater {
                    model: ScriptModel {
                        values: root.everyEdit ? VersionService.edited
                            : VersionService.edited.slice(0, root.shownEdits)
                        objectProp: "path"
                    }

                    RowLayout {
                        id: file

                        required property var modelData

                        Layout.fillWidth: true
                        spacing: 10

                        Text {
                            Layout.fillWidth: true
                            textFormat: Text.PlainText
                            text: `~/${file.modelData.path}`
                            elide: Text.ElideMiddle
                            font.family: Theme.fontMono
                            font.pixelSize: Theme.fontSizeSmall
                            color: Theme.text
                        }

                        Text {
                            visible: file.modelData.waiting
                            text: Tr.t("newer version waiting")
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.fontSizeSmall
                            color: Theme.accentInk
                        }

                        PillButton {
                            visible: file.modelData.waiting
                            text: Tr.t("Keep mine")
                            enabled: !VersionService.changing
                            onClicked: VersionService.changeFiles("keep", [file.modelData.path])
                        }

                        PillButton {
                            text: file.modelData.waiting ? Tr.t("Use the new one") : Tr.t("Reset")
                            active: file.modelData.waiting
                            enabled: !VersionService.changing
                            onClicked: VersionService.changeFiles("reset", [file.modelData.path])
                        }
                    }
                }

                Text {
                    visible: VersionService.edited.length > root.shownEdits
                    textFormat: Text.PlainText
                    text: root.everyEdit ? Tr.t("Show fewer")
                        : `${Tr.t("Show all")} ${VersionService.edited.length}`
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSizeSmall
                    color: more.containsMouse ? Theme.accentInk : Theme.textMuted

                    MouseArea {
                        id: more
                        anchors.fill: parent
                        anchors.margins: -4
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.everyEdit = !root.everyEdit
                    }
                }
            }
        }
    }
}
