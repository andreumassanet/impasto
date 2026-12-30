// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   S H O R T C U T   S E R V I C E                                        │
// │   keybindings per profile · reading and rebinding                        │
// │                                                                          │
// │   github.com/andreumassanet/impasto                                      │
// │                                                                          │
// ╰──────────────────────────────────────────────────────────────────────────╯

pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io

import "../theme"

// Keys belong to the profile: the `keys` setting maps each bind description
// in `hypr/keybinds.lua` to a combination, so switching profile switches the
// compositor's binds as well as the shell's.
//
// The Lua config cannot read the settings, so the active profile's keys are
// written to `keys.tsv` in the state directory and Hyprland is reloaded.
// Rebinding over `hyprctl eval` is not an option: Lua binds show up in
// `hyprctl binds` as `__lua`, so their actions cannot be read back.
//
// The description is the only field that survives into `hyprctl binds`, so it
// is the key on both sides.
Singleton {
    id: root

    // The shell's shortcuts, in settings order.
    //
    //   name         what shell.qml registers and the dispatcher names
    //   label        display name
    //   description  as written in keybinds.lua; must match exactly
    readonly property var catalogue: [
        { name: "launcher",       label: "Launcher",             description: "Shell · Open the launcher" },
        { name: "superTap",       label: "Tap Super",            description: "Shell · Open the launcher when Super is tapped" },
        { name: "workspaceNumber", label: "Hold Super",          description: "Shell · Show the workspace numbers while Super is held" },
        { name: "controls",       label: "Control centre",       description: "Shell · Open the control centre" },
        { name: "overview",       label: "Workspace overview",   description: "Shell · Open the workspace overview" },
        { name: "settings",       label: "Settings",             description: "Shell · Open settings" },
        { name: "appearance",     label: "Appearance",           description: "Shell · Open appearance" },
        { name: "palette",        label: "Palette",              description: "Shell · Open the palette" },
        { name: "stats",          label: "System statistics",    description: "Shell · Open system statistics" },
        { name: "session",        label: "Session menu",         description: "Session · Session menu" },
        { name: "lock",           label: "Lock the screen",      description: "Session · Lock the screen" },
        { name: "pet",            label: "Pet",                  description: "Shell · Open the pet" },
        { name: "games",          label: "Games",                description: "Shell · Open the games" },
        { name: "notes",          label: "Notes",                description: "Shell · Open the notes" },
        { name: "board",          label: "Task board",           description: "Shell · Open the task board" },
        { name: "keys",           label: "Keys",                 description: "Shell · Show every key" },
        { name: "cheatsheetWindow", label: "Keys in a window",   description: "Shell · Open the cheatsheet in a window" },
        { name: "zen",            label: "Zen",                  description: "Shell · Hide or show the bar" },
        { name: "widgets",        label: "Hide the widgets",     description: "Shell · Hide or show the desktop widgets" },
        { name: "game",           label: "Game mode",            description: "Shell · Turn game mode on or off" },
        { name: "layout",         label: "Window layout",        description: "Windows · Cycle the layout" },
        { name: "packages",       label: "Packages",             description: "Shell · Open the packages" },
        { name: "machines",       label: "Virtual machines",     description: "Shell · Open the virtual machines" },
        { name: "servers",        label: "Development servers",  description: "Shell · Open the development servers" },
        { name: "screentime",     label: "Screen time",          description: "Shell · Open the screen time" },
        { name: "camera",         label: "Camera effects",       description: "Shell · Open the camera effects" },
        { name: "clipboard",      label: "Clipboard history",    description: "Shell · Open the clipboard history" },
        { name: "emoji",          label: "Emoji",                description: "Shell · Pick an emoji" },
        { name: "picker",         label: "Colour picker",        description: "Shell · Pick a colour off the screen" },
        { name: "capture",        label: "Capture",              description: "Shell · Open the capture surface" },
        { name: "captureRegion",  label: "Capture a region",     description: "Shell · Capture a region" },
        { name: "captureWindow",  label: "Capture a window",     description: "Shell · Capture a window" },
        { name: "captureScreen",  label: "Capture the screen",   description: "Shell · Capture the whole screen" },
        { name: "captureEdit",    label: "Capture and annotate", description: "Shell · Capture a region and annotate it" },
        { name: "captureText",    label: "Read a region",        description: "Shell · Read a region as text" },
        { name: "widgetsEdit", label: "Arrange the widgets", description: "Shell · Arrange the desktop widgets" },
        { name: "media", label: "Media panel", description: "Shell · Open the media panel" },
        { name: "connectivity", label: "Wi-Fi and Bluetooth", description: "Shell · Open Wi-Fi, Bluetooth and Sound" },
        { name: "dismissNotification", label: "Dismiss a notification", description: "Shell · Dismiss the notification" },
        { name: "osk",            label: "On-screen keyboard",   description: "Shell · Show or hide the on-screen keyboard" },
        { name: "record",         label: "Record the screen",    description: "Shell · Start or stop recording the screen" }
    ]

    readonly property var keys: SettingsService.keys

    // ── TABLE ───────────────────────────────────────────────────────────────
    //
    // Every bind with the profile's combination: the compositor's in config
    // order, then unbound shell shortcuts, then any other unbound keys the
    // profile names (Hyprland does not list unbound binds). Switches are left
    // out. The profile's value wins, so a row updates before the reload lands.
    readonly property var table: {
        const kept = root.keys ?? ({})
        const rows = []
        const seen = ({})
        const add = (description, bound) => {
            if (description === "" || seen[description])
                return
            seen[description] = true
            const own = kept[description]
            rows.push({
                description: description,
                combination: typeof own === "string" ? own : bound
            })
        }
        for (const bind of HyprlandService.binds) {
            if (!(bind.key || "").startsWith("switch:"))
                add(bind.description ?? "", HyprlandService.spell(bind))
        }
        for (const item of root.catalogue)
            add(item.description, "")
        for (const description in kept)
            add(description, "")
        return rows
    }

    readonly property var index: {
        const out = ({})
        for (const row of root.table)
            out[row.description] = row
        return out
    }

    // In `hl.bind` syntax. Empty when unbound or before the bind list is read.
    function current(description: string): string {
        return root.index[description]?.combination ?? ""
    }

    // Mouse binds are shown but not editable; the editor records key presses.
    function fixed(description: string): bool {
        return root.current(description).includes("mouse")
    }

    // Hyprland accepts duplicate binds (both fire), so check beforehand.
    function clash(combination: string, exclude: string): string {
        const wanted = combination.toUpperCase()
        const other = root.table.find(row => row.description !== exclude
            && row.combination !== "" && row.combination.toUpperCase() === wanted)
        if (!other)
            return ""
        const split = other.description.indexOf(" · ")
        return split < 0 ? other.description : other.description.slice(split + 3)
    }

    // Writes the whole table, since a profile built from defaults has no keys
    // stored yet. Refused until the bind list has been read.
    function rebind(description: string, combination: string): void {
        if (combination === "" || !root.index[description]
                || HyprlandService.binds.length === 0)
            return
        const next = ({})
        for (const row of root.table)
            next[row.description] = row.description === description
                ? combination : row.combination
        SettingsService.set("keys", next)
    }

    // ── KEYS.TSV ────────────────────────────────────────────────────────────
    //
    // `description<TAB>combination` per line, since the Lua config cannot
    // parse JSON. Empty for a profile with no keys of its own.
    readonly property string keysHeader:
        "# The keys of the profile in use: a bind's description, a tab, and its\n"
        + "# combination, empty for none. Written by the shell from Settings → Keys\n"
        + "# and read by hypr/modules/keybinds.lua, so an edit here is overwritten.\n"

    function flat(text: string): string {
        return String(text).replace(/[\t\r\n]+/g, " ").trim()
    }

    readonly property string keysText: {
        const kept = root.keys ?? ({})
        const lines = []
        for (const description in kept) {
            if (typeof kept[description] === "string")
                lines.push(`${root.flat(description)}\t${root.flat(kept[description])}`)
        }
        return lines.length === 0 ? "" : root.keysHeader + lines.join("\n") + "\n"
    }

    onKeysTextChanged: root.writeKeys()

    // Only once both files are read and they differ, so a normal login
    // writes and reloads nothing.
    function writeKeys(): void {
        if (!SettingsService.arrived || !root.keysFile.known)
            return
        if (root.keysFile.says === root.keysText)
            return
        root.keysFile.says = root.keysText
        root.keysFile.setText(root.keysText)
    }

    readonly property FileView keysFile: FileView {
        property bool known: false
        property string says: ""

        path: `${SettingsService.stateDirectory}/keys.tsv`
        printErrors: false

        // Deferred: a save started from inside the load handler writes the
        // file but never emits `saved`, so Hyprland would not reload.
        onLoaded: {
            says = text()
            known = true
            Qt.callLater(root.writeKeys)
        }
        onLoadFailed: {
            says = ""
            known = true
            Qt.callLater(root.writeKeys)
        }
        onSaved: root.reloader.running = true
        onSaveFailed: error => console.warn("The keys could not be written:", error)
    }

    readonly property Process reloader: Process {
        command: ["hyprctl", "reload"]
        onExited: HyprlandService.loadBinds()
    }

    readonly property Connections settingsArrive: Connections {
        target: SettingsService

        function onArrivedChanged(): void {
            root.writeKeys()
            root.writeScratchpads()
        }
    }

    // ── SCRATCHPADS ─────────────────────────────────────────────────────────
    //
    // The scratchpads of Settings → Scratchpads (`overviewScratchpads`), one
    // line each for `hypr/modules/keybinds.lua`: name, combination, label and
    // command, tab-separated. A change writes the file and reloads Hyprland,
    // like the keys.
    readonly property string scratchpadsHeader:
        "# The scratchpads: name, combination, label, command. Written by the shell\n"
        + "# from Settings → Scratchpads and read by hypr/modules/keybinds.lua, so an\n"
        + "# edit here is overwritten.\n"

    // `Super+Ctrl+M` as `SUPER + CTRL + M`; "" for anything with no key in it.
    function spell(keys: string): string {
        const aliases = ({ super: "SUPER", win: "SUPER", windows: "SUPER", meta: "SUPER",
                           ctrl: "CTRL", control: "CTRL", alt: "ALT", shift: "SHIFT" })
        const parts = String(keys ?? "").split("+").map(part => part.trim()).filter(part => part !== "")
        if (parts.length === 0)
            return ""
        const key = parts.pop()
        if (aliases[key.toLowerCase()] !== undefined)
            return ""
        return parts.map(part => aliases[part.toLowerCase()] ?? part.toUpperCase())
            .concat([key]).join(" + ")
    }

    readonly property string scratchpadsText: {
        const lines = []
        for (const pad of Array.from(SettingsService.overviewScratchpads ?? [])) {
            const name = root.flat(pad.name ?? "").replace(/[^A-Za-z0-9_-]/g, "")
            if (name === "")
                continue
            lines.push([name, root.spell(pad.keys ?? ""), root.flat(pad.label ?? ""),
                        root.flat(pad.command ?? "")].join("\t"))
        }
        return lines.length === 0 ? "" : root.scratchpadsHeader + lines.join("\n") + "\n"
    }

    // Typing in a field changes the text with every letter, and each write
    // reloads Hyprland: wait for a pause.
    onScratchpadsTextChanged: root.scratchpadsSettle.restart()

    readonly property Timer scratchpadsSettle: Timer {
        interval: 900
        onTriggered: root.writeScratchpads()
    }

    function writeScratchpads(): void {
        if (!SettingsService.arrived || !root.scratchpadsFile.known)
            return
        if (root.scratchpadsFile.says === root.scratchpadsText)
            return
        root.scratchpadsFile.says = root.scratchpadsText
        root.scratchpadsFile.setText(root.scratchpadsText)
    }

    readonly property FileView scratchpadsFile: FileView {
        property bool known: false
        property string says: ""

        path: `${SettingsService.stateDirectory}/scratchpads.tsv`
        printErrors: false

        onLoaded: {
            says = text()
            known = true
            Qt.callLater(root.writeScratchpads)
        }
        onLoadFailed: {
            says = ""
            known = true
            Qt.callLater(root.writeScratchpads)
        }
        onSaved: root.reloader.running = true
        onSaveFailed: error => console.warn("The scratchpads could not be written:", error)
    }

    // ── KEY NAMES ───────────────────────────────────────────────────────────
    //
    // Qt key codes to xkb names, written out because xkb's punctuation names
    // (`comma`, `bracketleft`) cannot be derived. Modifiers map to "": they
    // are picked as chips, and one held on the way to the real key is ignored.
    readonly property var keyNames: ({
        [Qt.Key_Space]: "space",
        [Qt.Key_Tab]: "TAB",
        [Qt.Key_Return]: "Return",
        [Qt.Key_Enter]: "Return",
        [Qt.Key_Escape]: "Escape",
        [Qt.Key_Backspace]: "BackSpace",
        [Qt.Key_Delete]: "Delete",
        [Qt.Key_Insert]: "Insert",
        [Qt.Key_Home]: "Home",
        [Qt.Key_End]: "End",
        [Qt.Key_PageUp]: "Prior",
        [Qt.Key_PageDown]: "Next",
        [Qt.Key_Left]: "Left",
        [Qt.Key_Right]: "Right",
        [Qt.Key_Up]: "Up",
        [Qt.Key_Down]: "Down",
        [Qt.Key_Print]: "Print",
        [Qt.Key_Comma]: "comma",
        [Qt.Key_Period]: "period",
        [Qt.Key_Slash]: "slash",
        [Qt.Key_Backslash]: "backslash",
        [Qt.Key_Minus]: "minus",
        [Qt.Key_Equal]: "equal",
        [Qt.Key_Semicolon]: "semicolon",
        [Qt.Key_Apostrophe]: "apostrophe",
        [Qt.Key_QuoteLeft]: "grave",
        [Qt.Key_BracketLeft]: "bracketleft",
        [Qt.Key_BracketRight]: "bracketright"
    })

    function keyName(code: int): string {
        if (code >= Qt.Key_A && code <= Qt.Key_Z)
            return String.fromCharCode(65 + code - Qt.Key_A)
        if (code >= Qt.Key_0 && code <= Qt.Key_9)
            return String.fromCharCode(48 + code - Qt.Key_0)
        if (code >= Qt.Key_F1 && code <= Qt.Key_F12)
            return `F${code - Qt.Key_F1 + 1}`
        return root.keyNames[code] ?? ""
    }

    // ── KEY SHEET ───────────────────────────────────────────────────────────
    //
    // The keys panel: everything bound right now, from `hyprctl binds`.
    // Binds sharing a category, modifiers and description up to a trailing
    // number or direction are folded into one row, and a second key for an
    // action (`…, from the power button`) goes on the action's own row.
    // Switches are left out, and so is Caps Lock, which is only listened to.

    // Unlisted categories follow, in config order.
    readonly property var sheetOrder: ["Shell", "Applications", "Windows", "Workspaces",
                                       "Session", "Utilities", "Media"]

    readonly property var modifierCaps: [
        { bit: 64, cap: "Super" },
        { bit: 4,  cap: "Ctrl" },
        { bit: 8,  cap: "Alt" },
        { bit: 1,  cap: "Shift" }
    ]

    // Keycap labels where the xkb name will not do. Arrows come from the icon
    // font: the interface font lacks them and falls back to colour emoji.
    readonly property var keyCaps: ({
        left: "󰁍", right: "󰁔", up: "󰁝", down: "󰁅",
        SUPER_L: "Super", SUPER_R: "Super", Caps_Lock: "Caps Lock",
        TAB: "Tab", Return: "Enter", space: "Space", Escape: "Esc",
        comma: ",", period: ".", slash: "/", minus: "-", equal: "=",
        "mouse:272": "Left button", "mouse:273": "Right button",
        mouse_down: "Wheel down", mouse_up: "Wheel up",
        XF86AudioRaiseVolume: "Vol +", XF86AudioLowerVolume: "Vol −",
        XF86AudioMute: "Mute", XF86AudioMicMute: "Mic mute",
        XF86MonBrightnessUp: "Bright +", XF86MonBrightnessDown: "Bright −",
        XF86AudioPlay: "Play", XF86AudioNext: "Next", XF86AudioPrev: "Previous",
        XF86PowerOff: "Power button"
    })

    function capOf(key: string): string {
        if (root.keyCaps[key] !== undefined)
            return root.keyCaps[key]
        return key.startsWith("XF86") ? key.slice(4) : key
    }

    // impasto's own descriptions read `Category · Action`; what a user's
    // config adds usually reads `Category: Action`, or has no category. The
    // separator tells the two apart, and the second form is read as a
    // category too rather than piled under "Other".
    function sheetParts(text: string): var {
        const dot = text.indexOf(" · ")
        if (dot >= 0)
            return { category: text.slice(0, dot), action: text.slice(dot + 3), origin: "core" }
        const colon = text.indexOf(": ")
        if (colon > 0)
            return { category: text.slice(0, colon), action: text.slice(colon + 2), origin: "custom" }
        return { category: "Other", action: text, origin: "custom" }
    }

    // Every group, impasto's and the user's apart even when they share a
    // category's name.
    readonly property var sheetAll: {
        const groups = ({})
        const order = []
        for (const bind of HyprlandService.binds) {
            const key = bind.key || ""
            if (key === "" || key.startsWith("switch:"))
                continue
            const parts = root.sheetParts(bind.description ?? "")
            if (key === "Caps_Lock" && parts.origin === "core")
                continue
            const category = parts.category
            const action = parts.action !== "" ? parts.action : key
            const slot = `${parts.origin}|${category}`

            // A trailing number or direction, which varies within a fold.
            const folded = action.match(/^(.*) (\d+|left|right|up|down)$/)
            const base = folded ? folded[1] : action
            const kind = !folded ? "" : (/^\d+$/.test(folded[2]) ? "digits" : "words")

            if (!groups[slot]) {
                groups[slot] = { name: category, origin: parts.origin, rows: [] }
                order.push(slot)
            }
            const rows = groups[slot].rows
            const same = kind === "" ? null : rows.find(row => row.base === base
                && row.kind === kind && row.modmask === bind.modmask)
            if (same) {
                same.keys.push(key)
                continue
            }
            const other = action.match(/^(.*?)(?:, from .+| \(.+\)| when Super is tapped)$/)
            const first = other ? rows.find(row => row.action === other[1]) : null
            if (first) {
                first.others.push({ modmask: bind.modmask, keys: [key], kind: "" })
                continue
            }
            rows.push({ base: base, action: action, kind: kind,
                        modmask: bind.modmask, keys: [key], others: [] })
        }

        const ranked = order.slice().sort((a, b) => {
            const ia = root.sheetOrder.indexOf(groups[a].name)
            const ib = root.sheetOrder.indexOf(groups[b].name)
            return (ia < 0 ? 99 + order.indexOf(a) : ia) - (ib < 0 ? 99 + order.indexOf(b) : ib)
        })

        return ranked.map(slot => ({
            name: groups[slot].name,
            origin: groups[slot].origin,
            rows: groups[slot].rows.map(row => ({
                action: row.keys.length > 1 ? row.base : row.action,
                chords: [row].concat(row.others).map(root.chordOf),
                keys: row.others.reduce((keys, other) => keys.concat(other.keys), row.keys)
            }))
        }))
    }

    // One way to press a row, as caps. Super on its own is one cap, though
    // Hyprland gives it as the modifier and the key.
    function chordOf(press: var): var {
        const caps = root.modifierCaps
            .filter(modifier => press.modmask & modifier.bit)
            .map(modifier => modifier.cap)
        if (press.kind === "digits" && press.keys.length > 1)
            return caps.concat([`${press.keys[0]}…${press.keys[press.keys.length - 1]}`])
        for (const key of press.keys) {
            const cap = root.capOf(key)
            if (caps.indexOf(cap) < 0)
                caps.push(cap)
        }
        return caps
    }

    // With keys of the user's own, the sheet is on two tabs, impasto's and
    // theirs; without, it is one list and there are no tabs.
    readonly property bool sheetTabbed: root.sheetAll.some(group => group.origin === "custom")
    property string sheetTab: "core"
    readonly property var sheet: root.sheetTabbed
        ? root.sheetAll.filter(group => group.origin === root.sheetTab) : root.sheetAll

    readonly property var sheetTabs: [
        { id: "core", label: "impasto" },
        { id: "custom", label: Tr.t("Yours") }
    ]

    // What a search term can start with: the words of the action and its
    // group, the caps, and the xkb names behind them (Return for Enter, each
    // digit of a folded run).
    function sheetWords(group: var, row: var): var {
        const words = `${group.name} ${row.action} ${[].concat(...row.chords).join(" ")} ${row.keys.join(" ")}`
            .toLowerCase().split(/[^a-z0-9]+/)
        for (const key of row.keys)
            words.push(key.toLowerCase())
        return words.filter(word => word !== "")
    }

    // The groups that still have rows, keeping the rows every term of
    // `query` begins a word of. Terms split on spaces and on `+`.
    function sheetGroups(query: string): var {
        const terms = query.toLowerCase().split(/[\s+]+/).filter(term => term !== "")
        return root.sheet
            .map(group => ({
                name: group.name,
                rows: group.rows.filter(row => {
                    const words = root.sheetWords(group, row)
                    return terms.every(term => words.some(word => word.startsWith(term)))
                })
            }))
            .filter(group => group.rows.length > 0)
    }

    // The same as one list, headings between groups.
    function sheetFind(query: string): var {
        const out = []
        for (const group of root.sheetGroups(query)) {
            out.push({ heading: true, name: group.name })
            group.rows.forEach((row, at) => out.push({
                heading: false, action: row.action, chords: row.chords,
                first: at === 0, last: at === group.rows.length - 1
            }))
        }
        return out
    }

    // Declared for the island: a field over a list that scrolls.
    readonly property int sheetWidth: 620
    readonly property int sheetHeight: 640
    readonly property int sheetFieldHeight: Theme.searchHeight
    readonly property int sheetRowHeight: 42
    readonly property int sheetHeadingHeight: 36

    // ── RELOAD ──────────────────────────────────────────────────────────────

    // Touched from `shell.qml` so it exists from boot and can write the keys
    // of a profile switched to before settings is opened.
    Component.onCompleted: HyprlandService.loadBinds()

    // Every reload rebinds (this service, a profile switch, Reset).
    readonly property Connections reloads: Connections {
        target: Hyprland

        function onRawEvent(event): void {
            if (event.name === "configreloaded")
                root.settle.restart()
        }
    }

    // The bind list is stale immediately after a reload.
    readonly property Timer settle: Timer {
        interval: 400
        onTriggered: HyprlandService.loadBinds()
    }
}
