// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   S E T T I N G S   P A N E L                                            │
// │   sections on the left, one page at a time on the right                  │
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

// Sidebar and page. `SettingsWindow` owns the window; this owns the sections.
//
// Settings are filed by what they change, not by how they are applied, so the
// window rounding is under Windows rather than on a compositor page. The
// sidebar is grouped into categories and a long section is split into parts:
// two levels of navigation, no more.
//
// The header, the parts and the preview (`Stage`) stay put and the settings
// scroll under them, so what a slider does is in view wherever the slider is.
Item {
    id: root

    signal closed()
    signal panelRequested(string panel)

    readonly property int gap: Theme.panelPadding
    readonly property int sidebarWidth: 230

    // ── THE GROUPS ──────────────────────────────────────────────────────────

    readonly property var categories: [
        { id: "shell",   label: Tr.t("The shell") },
        { id: "desk",    label: Tr.t("The desk") },
        { id: "session", label: Tr.t("The session") }
    ]

    // ── THE SECTIONS ────────────────────────────────────────────────────────
    //
    // One row per page. `keywords` are extra search terms beyond the label.
    readonly property var sections: [
        { id: "bar", category: "shell", icon: "bar", label: Tr.t("Bar"),
          blurb: Tr.t("Its style, what sits on it, and the workspaces"),
          tabs: [{ id: "style", label: Tr.t("Style") },
                 { id: "layout", label: Tr.t("Layout") },
                 { id: "workspaces", label: Tr.t("Workspaces") }],
          keywords: "bar style grouped spread one capsule bezel frame rounded corners screen sides capsules wallpaper every screen monitors height margin scale ground glass classic liquid shadow layout left right split drag catalogue chip icon ring figure hover shape modules media claude battery timer volume brightness network wifi speed download upload traffic bluetooth weather stats cpu updates pet capture record screenshot buttons workspaces strip dots bars rings numbers roman kanji greek apps icons shown available shared per screen",
          page: barPage },

        { id: "island", category: "shell", icon: "island", label: Tr.t("Island"),
          blurb: Tr.t("At rest, beside the time, and when something arrives"),
          tabs: [{ id: "island", label: Tr.t("At rest") },
                 { id: "notifications", label: Tr.t("Notifications") }],
          keywords: "island notch floating glance hover clock time date seconds format beside running activities privacy microphone camera recording virtual machines workspace notification notifications toast do not disturb silence timeout history clear",
          page: islandPage },

        { id: "controls", category: "shell", icon: "sliders", label: Tr.t("Control centre"),
          blurb: Tr.t("What the island opens onto when you click it"),
          tabs: [],
          keywords: "controls control centre center panel doors buttons row pet games notes board tasks kanban stats blocks grid toggles tiles arrange edit tray wifi bluetooth airplane microphone focus song music recognise shazam keep awake caffeine clock time",
          page: controlsPage },

        { id: "launcher", category: "shell", icon: "search", label: Tr.t("Launcher"),
          blurb: Tr.t("What it finds, its prefixes and the clipboard history"),
          tabs: [{ id: "results", label: Tr.t("Results") },
                 { id: "sigils", label: Tr.t("Prefixes") },
                 { id: "clipboard", label: Tr.t("Clipboard") }],
          keywords: "launcher search apps results fallback fallbacks web address url browser terminal command calculate run window timer note task board prefix sigil order recent frequency clipboard history copy paste images wipe lock",
          page: launcherPage },

        { id: "dock", category: "shell", icon: "dock", label: Tr.t("Dock"),
          blurb: Tr.t("The shelf on the edge and the applications kept on it"),
          tabs: [],
          keywords: "dock apps applications launcher pinned kept favourite favorite running edge bottom left right align icon size magnify ground glass classic liquid background opacity shadow autohide taskbar menu windows close every screen monitors",
          page: dockPage },

        { id: "widgets", category: "shell", icon: "widgets", label: Tr.t("Desktop"),
          blurb: Tr.t("What sits on the wallpaper, under the windows"),
          tabs: [],
          keywords: "widgets desktop wallpaper widget place drag size shape arrange edit tray face style variant ground glass classic liquid background opacity shadow edges deck notes spectrum empty workspace",
          page: widgetsPage },

        { id: "modules", category: "shell", icon: "puzzle", label: Tr.t("Modules"),
          blurb: Tr.t("What they know, on the bar, the desktop and the panels"),
          tabs: [],
          keywords: "modules weather location place city github contributions username markets crypto bitcoin price currency exchange rate pet creature plush paper pixel egg species style lyrics lrclib song music media card cover shape round circle captures screenshots recordings photos file names suffix calendar events google outlook icloud ics ical link agenda khal notes note handwriting claude codex folder account usage",
          page: modulesPage },

        { id: "appearance", category: "desk", icon: "palette", label: Tr.t("Appearance"),
          blurb: Tr.t("The wallpaper, the terminal, the icons, the type and the motion"),
          tabs: [{ id: "wallpaper", label: Tr.t("Wallpaper") },
                 { id: "terminal", label: Tr.t("Terminal") },
                 { id: "icons", label: Tr.t("Icons") },
                 { id: "type", label: Tr.t("Type") },
                 { id: "motion", label: Tr.t("Motion") }],
          keywords: "appearance theme colour color palette wallpaper transition fade wipe wave circle random terminal greeting fastfetch open kitty ground glass greeting fastfetch fa scene lava lamp critters koi invaders font family sans mono nerd icons icon theme set papirus colloid whitesur typeface animation speed pace curve easing motion game mode performance",
          page: appearancePage },

        { id: "windows", category: "desk", icon: "windows", label: Tr.t("Windows"),
          blurb: Tr.t("How windows are laid out, drawn and moved"),
          tabs: [],
          keywords: "windows layout dwindle master scrolling rounding border gaps inner outer opacity inactive blur refraction glass hyprglass shadow animation preset hyprland",
          page: windowsPage },

        { id: "scratchpads", category: "desk", icon: "scratch", label: Tr.t("Scratchpads"),
          blurb: Tr.t("Workspaces with a name, a key, an icon and a command"),
          tabs: [],
          keywords: "scratchpad scratchpads special workspace named toggle key shortcut command script terminal app launch icon glyph",
          page: scratchpadsPage },

        { id: "monitors", category: "desk", icon: "monitor", label: Tr.t("Displays"),
          blurb: Tr.t("Where each screen sits, how it runs, and the laptop lid"),
          tabs: [],
          keywords: "displays monitor screen resolution refresh scale rotate transform vrr mirror extend primary lid clamshell laptop close brightness dim darker below backlight floor",
          page: monitorsPage },

        { id: "input", category: "desk", icon: "mouse", label: Tr.t("Input"),
          blurb: Tr.t("The keyboard, the pointer and the cursor"),
          tabs: [],
          keywords: "input keyboard layout repeat mouse sensitivity pointer cursor size colour color shake find",
          page: inputPage },

        { id: "keys", category: "desk", icon: "keyboard", label: Tr.t("Keys"),
          blurb: Tr.t("Every shortcut, and the profile keeps them"),
          tabs: [{ id: "shell", label: Tr.t("The shell") },
                 { id: "compositor", label: Tr.t("Windows and system") }],
          keywords: "keys shortcut shortcuts binding hotkey super rebind zen hide widgets",
          page: keysPage },

        { id: "session", category: "session", icon: "lock", label: Tr.t("Session"),
          blurb: Tr.t("Your account, the lock screen, and when you leave"),
          tabs: [{ id: "lock", label: Tr.t("Lock screen") },
                 { id: "face", label: Tr.t("Face unlock") },
                 { id: "idle", label: Tr.t("When you leave") }],
          keywords: "session lock blur password suspend security idle timeout sleep screen off dpms away never lock after avatar picture name account clock stacked inline flip face unlock howdy camera infrared enrol enroll scan faces recognise music song lyrics cover now playing",
          page: sessionPage },

        { id: "system", category: "session", icon: "cpu", label: Tr.t("System"),
          blurb: Tr.t("Profiles, updates, the language and this machine"),
          tabs: [{ id: "profiles", label: Tr.t("Profiles") },
                 { id: "updates", label: Tr.t("Updates") },
                 { id: "machine", label: Tr.t("This machine") }],
          keywords: "system about version update updates upgrade changelog commits cpu memory uptime reset defaults language spanish english profile profiles switch rename duplicate delete import export backup file json changed files edited deleted restore wallpapers .new config dotfiles keep mine",
          page: systemPage }
    ]

    // ── THE GUIDE ───────────────────────────────────────────────────────────
    //
    // Where the help button takes each page, or one part of it, on the
    // documentation site. Keyed "section" or "section/part".
    readonly property string guideRoot: "https://andreumassanet.github.io/impasto-docs/"
    readonly property var guides: ({
        "bar": "shell/bar/",
        "bar/layout": "shell/bar/#layout",
        "bar/workspaces": "shell/bar/#workspaces",
        "island": "shell/island/",
        "island/notifications": "shell/island/#notifications",
        "controls": "shell/control-centre/",
        "launcher": "shell/launcher/",
        "launcher/sigils": "shell/launcher/#prefixes",
        "launcher/clipboard": "shell/launcher/#clipboard",
        "dock": "shell/dock/",
        "widgets": "shell/desktop/",
        "modules": "shell/modules/",
        "appearance": "shell/appearance/",
        "appearance/terminal": "shell/appearance/#terminal",
        "appearance/icons": "shell/appearance/#icons",
        "appearance/type": "shell/appearance/#type",
        "appearance/motion": "shell/appearance/#motion",
        "windows": "shell/windows/",
        "scratchpads": "shell/scratchpads/",
        "monitors": "shell/displays/",
        "input": "shell/input/",
        "keys": "shell/keys/",
        "session": "shell/session/",
        "session/face": "shell/session/#face-unlock",
        "session/idle": "shell/session/#when-you-leave",
        "system": "shell/system/",
        "system/updates": "shell/system/#updates",
        "system/machine": "shell/system/#this-machine"
    })

    readonly property string guide: root.guideRoot
        + (root.guides[`${root.section}/${root.tab}`] ?? root.guides[root.section] ?? "")

    // ── NAVIGATION ──────────────────────────────────────────────────────────
    //
    // A history rather than a single id, so a page that links to another can
    // be left with the back button.
    property var trail: [{ section: "bar", tab: "style" }]
    property int cursor: 0

    readonly property string section: root.trail[root.cursor].section
    readonly property string tab: root.trail[root.cursor].tab

    readonly property var current:
        root.sections.find(entry => entry.id === root.section) ?? root.sections[0]

    function firstTab(id: string): string {
        const entry = root.sections.find(other => other.id === id)
        return entry && entry.tabs.length > 0 ? entry.tabs[0].id : ""
    }

    // The part each section was last left on.
    property var visited: ({})

    function visit(id: string, part: string): void {
        root.visited = Object.assign({}, root.visited, { [id]: part })
    }

    function go(id: string, wanted: string): void {
        const part = wanted !== ""
            ? wanted : (root.visited[id] ?? root.firstTab(id))
        if (id === root.section && part === root.tab)
            return
        root.visit(id, part)
        const path = root.trail.slice(0, root.cursor + 1)
        path.push({ section: id, tab: part })
        root.trail = path
        root.cursor = path.length - 1
        page.toTop()
    }

    function show(part: string): void {
        if (part === root.tab)
            return
        root.visit(root.section, part)
        const path = root.trail.slice()
        path[root.cursor] = { section: root.section, tab: part }
        root.trail = path
        page.toTop()
    }

    function back(): void {
        if (root.cursor > 0) {
            root.cursor--
            page.toTop()
        }
    }

    function forward(): void {
        if (root.cursor < root.trail.length - 1) {
            root.cursor++
            page.toTop()
        }
    }

    // ── SEARCH ──────────────────────────────────────────────────────────────
    //
    // Two levels, as the window has: the pages that match, and under each the
    // settings on it that do (`SettingsIndex`). Picking a setting opens its
    // part, scrolls to it and lights it for a moment.
    property string filter: ""

    readonly property string term: root.filter.trim().toLowerCase()

    function matches(entry: var): bool {
        // Labels are translated; keywords are English, so both languages match.
        const parts = entry.tabs.map(part => part.label).join(" ").toLowerCase()
        return entry.label.toLowerCase().includes(root.term)
            || entry.keywords.includes(root.term)
            || entry.blurb.toLowerCase().includes(root.term)
            || parts.includes(root.term)
    }

    // The settings of a page whose name, in either language, has the term.
    function settingsIn(section: string): var {
        if (root.term.length < 2)
            return []
        return SettingsIndex.entries.filter(entry => entry.section === section
            && (entry.name.toLowerCase().includes(root.term)
                || Tr.t(entry.name).toLowerCase().includes(root.term)))
    }

    // Flattened, each row with its own place, so one highlight can slide
    // between them: a heading per group that has pages, the pages, and while
    // searching the settings found on each.
    readonly property var sidebar: {
        const rows = []
        let y = 0
        const add = (row, height) => {
            rows.push(Object.assign(row, { y: y, height: height }))
            y += height
        }
        for (const group of root.categories) {
            const members = root.sections.filter(entry => entry.category === group.id)
                .map(entry => ({ entry: entry, found: root.settingsIn(entry.id) }))
                .filter(row => root.term === "" || row.found.length > 0 || root.matches(row.entry))
            if (members.length === 0)
                continue
            add({ kind: "heading", label: group.label }, 30)
            for (const row of members) {
                add({ kind: "page", label: row.entry.label, icon: row.entry.icon, id: row.entry.id }, 37)
                for (const setting of row.found.slice(0, 6))
                    add({ kind: "setting", label: Tr.t(setting.name), id: row.entry.id,
                          tab: setting.tab, name: setting.name }, 32)
            }
        }
        return rows
    }

    readonly property var here:
        root.sidebar.find(row => row.kind === "page" && row.id === root.section) ?? null

    function openRow(row: var): void {
        if (row.kind === "page")
            root.go(row.id, "")
        else if (row.kind === "setting")
            root.reveal(row.id, row.tab, row.name)
    }

    // Enter opens the first setting found, or the first page.
    function openFirst(): void {
        const row = root.sidebar.find(entry => entry.kind === "setting")
            ?? root.sidebar.find(entry => entry.kind === "page")
        if (row)
            root.openRow(row)
    }

    // The part is laid out before anything can be found in it.
    property string wanted: ""

    function reveal(section: string, tab: string, name: string): void {
        root.go(section, tab)
        root.wanted = name
        finder.tries = 12
        finder.restart()
    }

    // By a row's name first, then a strip of tiles', then a group's.
    function named(top: var, label: string, buried: bool): var {
        return root.find(top, item => item.label !== undefined && Tr.t(item.label) === label && item.found !== undefined, buried)
            ?? root.find(top, item => item.subject === label && item.found !== undefined, buried)
            ?? root.find(top, item => item.title === label && item.rows !== undefined, buried)
    }

    // The closed `SettingFold` that holds the name, if one does.
    function foldOf(top: var, label: string): var {
        return root.find(top, item => item.folds === true && !item.open
            && root.named(item.inside, label, true) !== null, false)
    }

    Timer {
        id: finder

        // A page, and what is long on it, may still be building.
        property int tries: 0

        interval: 90
        onTriggered: {
            const label = Tr.t(root.wanted)
            const hit = root.named(pageLoader.item, label, false)
            if (!hit) {
                const fold = root.foldOf(pageLoader.item, label)
                if (fold) {
                    fold.open = true
                    finder.restart()
                } else if (finder.tries > 0) {
                    finder.tries -= 1
                    finder.restart()
                }
                return
            }
            const at = hit.mapToItem(body, 0, 0).y
            page.glide(at - Math.max(12, (page.height - 60 - hit.height) / 2))
            if (hit.found === undefined)
                return
            if (root.lit)
                root.lit.found = false
            hit.found = true
            root.lit = hit
            dim.restart()
        }
    }

    property Item lit: null

    Timer {
        id: dim

        interval: 1400
        onTriggered: {
            if (root.lit)
                root.lit.found = false
            root.lit = null
        }
    }

    // `buried` looks through what is not showing too, for the inside of a
    // closed fold, where nothing is.
    function find(item: var, test: var, buried: bool): var {
        if (!item || (!item.visible && !buried))
            return null
        if (test(item))
            return item
        for (const child of item.children) {
            const hit = root.find(child, test, buried)
            if (hit)
                return hit
        }
        return null
    }

    // ── SIDEBAR ─────────────────────────────────────────────────────────────

    Item {
        id: side

        x: root.gap
        width: root.sidebarWidth
        height: root.height

        // The name in the script face, beside the palette board painted in the
        // active palette.
        Row {
            x: 6
            y: 14
            spacing: 10

            PaletteBoard {
                anchors.verticalCenter: parent.verticalCenter
                size: 34
            }

            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: "impasto"
                font.family: Theme.fontSignature
                font.pixelSize: Theme.fontSizeFigure
                color: Theme.text
            }
        }

        TextEntry {
            id: search

            y: 66
            width: parent.width
            height: 42
            icon: "search"
            onCard: false
            placeholder: Tr.t("Search settings")
            onEdited: text => root.filter = text
            onAccepted: root.openFirst()

            Component.onCompleted: search.input.forceActiveFocus()
        }

        Flickable {
            id: list

            y: 112
            width: parent.width
            height: parent.height - y
            contentWidth: width
            contentHeight: rows.height + root.gap
            boundsBehavior: Flickable.StopAtBounds
            clip: true

            // The page you are on stays in view in a short window.
            function follow(): void {
                if (!root.here)
                    return
                const least = root.here.y + root.here.height + 40 - list.height
                const most = root.here.y - 34
                list.contentY = Math.max(0, Math.min(Math.max(least, Math.min(list.contentY, most)),
                                                     list.contentHeight - list.height))
            }

            onHeightChanged: list.follow()

            Connections {
                target: root
                function onHereChanged(): void { list.follow() }
            }

            Item {
                id: rows

                readonly property var tail: root.sidebar[root.sidebar.length - 1] ?? null

                width: parent.width
                height: rows.tail ? rows.tail.y + rows.tail.height : 0

                Rectangle {
                    id: mark

                    // Off while the list itself changes under a search.
                    property bool settled: false

                    visible: root.here !== null
                    y: root.here ? root.here.y : 0
                    width: parent.width
                    height: 37
                    radius: height / 2
                    color: Theme.accentTint

                    Behavior on y { enabled: mark.settled && root.term === ""; Move {} }

                    Component.onCompleted: Qt.callLater(() => mark.settled = true)
                }

                Repeater {
                    model: root.sidebar

                    Item {
                        id: entry

                        required property var modelData

                        readonly property bool heading: entry.modelData.kind === "heading"
                        readonly property bool page: entry.modelData.kind === "page"
                        readonly property bool active: entry.page && entry.modelData.id === root.section

                        y: entry.modelData.y
                        width: rows.width
                        height: entry.modelData.height

                        Rectangle {
                            anchors.fill: parent
                            visible: !entry.heading && !entry.active
                            radius: height / 2
                            color: Theme.surfaceIn(QsWindow.window)
                            opacity: press.containsMouse ? 1 : 0

                            Behavior on opacity { Fade { duration: Theme.durationFast } }
                        }

                        // The same circle round every page's icon; it squares
                        // off and fills when the page is the one open.
                        Rectangle {
                            visible: entry.page
                            x: 5
                            anchors.verticalCenter: parent.verticalCenter
                            width: 28
                            height: 28
                            radius: entry.active ? 10 : 14
                            color: entry.active ? Theme.accentFill : Theme.surfaceIn(QsWindow.window)

                            Behavior on radius { Move {} }
                            Behavior on color { ColorAnimation { duration: Theme.durationFast } }

                            Icon {
                                anchors.centerIn: parent
                                name: entry.modelData.icon ?? ""
                                size: 17
                                active: entry.active
                                color: entry.active ? Theme.accentOn : Theme.textMuted
                            }
                        }

                        Text {
                            x: entry.heading ? 14 : 44
                            width: parent.width - x - 12
                            anchors.verticalCenter: entry.heading ? undefined : parent.verticalCenter
                            anchors.bottom: entry.heading ? parent.bottom : undefined
                            anchors.bottomMargin: 7
                            text: entry.modelData.label
                            elide: Text.ElideRight
                            font.family: Theme.fontFamily
                            font.pixelSize: entry.page ? Theme.fontSizeRegular : Theme.fontSizeSmall
                            font.weight: entry.active || entry.heading ? Font.DemiBold : Font.Medium
                            color: entry.active ? Theme.text : Theme.textMuted
                        }

                        MouseArea {
                            id: press

                            anchors.fill: parent
                            enabled: !entry.heading
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.openRow(entry.modelData)
                        }
                    }
                }
            }
        }

        Text {
            y: 130
            x: 14
            width: parent.width - 28
            visible: root.sidebar.length === 0
            text: Tr.t("Nothing by that name")
            wrapMode: Text.WordWrap
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSizeSmall
            color: Theme.textFaint
        }

        Veil { shown: !list.atYEnd }
    }

    // ── PAGE ────────────────────────────────────────────────────────────────

    Item {
        id: main

        x: root.gap + root.sidebarWidth + 18
        width: root.width - x - root.gap
        height: root.height

        SettingsHero {
            id: hero

            y: 18
            width: parent.width
            icon: root.current.icon
            title: root.current.label
            detail: root.current.blurb

            RoundButton {
                icon: "left"
                available: root.cursor > 0
                iconColor: Theme.textMuted
                onClicked: root.back()
            }

            RoundButton {
                icon: "right"
                available: root.cursor < root.trail.length - 1
                iconColor: Theme.textMuted
                onClicked: root.forward()
            }

            // This page, or this part of it, on the documentation site.
            RoundButton {
                icon: "help"
                onClicked: Qt.openUrlExternally(root.guide)
            }

            RoundButton {
                icon: "close"
                onClicked: root.closed()
            }
        }

        // The page's parts.
        SegmentedControl {
            id: parts

            visible: root.current.tabs.length > 0
            y: 82
            height: 40
            implicitHeight: 40
            width: Math.min(parent.width, Math.max(implicitWidth, root.current.tabs.length * 120))
            stretch: true
            onCard: false
            options: root.current.tabs
            current: root.tab
            onSelected: id => root.show(id)
        }

        Stage {
            id: stage

            y: parts.visible ? 132 : 82
            width: parent.width
            height: root.height > 720 ? 172 : 140
            section: root.section
            tab: root.tab
        }

        // Sections never scroll on their own.
        Flickable {
            id: page

            readonly property real start: stage.visible ? stage.y + stage.height + Theme.panelGap
                : parts.visible ? 132 : 82

            // Off the top edge a little, so a row scrolling away is not cut
            // against the preview.
            y: page.start
            width: parent.width
            height: parent.height - y
            clip: true
            contentWidth: width
            contentHeight: body.implicitHeight + 40
            boundsBehavior: Flickable.StopAtBounds

            function toTop(): void {
                slide.stop()
                page.contentY = 0
            }

            function glide(wanted: real): void {
                slide.to = Math.max(0, Math.min(wanted, page.contentHeight - page.height))
                slide.restart()
            }

            Move { id: slide; target: page; property: "contentY" }

            ColumnLayout {
                id: body

                width: page.width

                Loader {
                    id: pageLoader

                    Layout.fillWidth: true
                    // Built over several frames, so the click that changes page is
                    // answered at once by the sidebar and the heading.
                    asynchronous: true
                    sourceComponent: root.current.page

                    onLoaded: {
                        pageLoader.item.tab = Qt.binding(() => root.tab)
                        arrive.restart()
                    }

                    transform: Translate { id: drop }

                    ParallelAnimation {
                        id: arrive

                        Fade { target: pageLoader; property: "opacity"; from: 0; to: 1 }
                        Move { target: drop; property: "y"; from: Theme.riseBy; to: 0 }
                    }

                    Connections {
                        target: root
                        function onTabChanged(): void { arrive.restart() }
                        function onSectionChanged(): void {
                            if (pageLoader.status === Loader.Ready)
                                return
                            arrive.stop()
                            pageLoader.opacity = 0
                        }
                    }
                }
            }
        }

        Veil { shown: !page.atYEnd }
    }

    // What scrolls goes under the foot of the window rather than being cut.
    component Veil: Rectangle {
        property bool shown: true

        anchors.bottom: parent.bottom
        width: parent.width
        height: 60
        opacity: shown ? 1 : 0
        gradient: Gradient {
            GradientStop { position: 0; color: Qt.alpha(Theme.island, 0) }
            GradientStop { position: 1; color: Theme.island }
        }

        Behavior on opacity { Fade { duration: Theme.durationFast } }
    }

    Component { id: barPage;        BarSection {
        onPartRequested: part => root.show(part) } }
    Component { id: islandPage;     IslandSection {} }
    // Widgets are arranged on the desktop itself, behind this window.
    Component { id: widgetsPage;    WidgetsSection {
        onArranging: root.closed() } }
    Component { id: modulesPage;    ModulesSection {} }
    // Open the control centre before closing, while this panel still exists
    // to emit the request.
    Component { id: controlsPage;   ControlsSection {
        onArranging: {
            root.panelRequested("controls")
            root.closed()
        } } }
    Component { id: dockPage;       DockSection {} }
    Component { id: launcherPage;   LauncherSection {} }
    Component { id: appearancePage; AppearanceSection {
        onPanelRequested: name => root.panelRequested(name) } }
    Component { id: windowsPage;    WindowsSection {} }
    Component { id: inputPage;      InputSection {} }
    Component { id: monitorsPage;   MonitorsSection {} }
    Component { id: scratchpadsPage; ScratchpadsSection {} }
    Component { id: keysPage;       KeysSection {} }
    Component { id: sessionPage;    SessionSection {} }
    Component { id: systemPage;     SystemSection {} }
}
