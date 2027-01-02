// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   M O N I T O R   S E R V I C E                                          │
// │   monitors · saved layouts per set of connected screens                  │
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

// Connected monitors, and the arrangement saved for each set of them.
//
// As with CompositorService, nothing writes to `hypr/*.lua`: the Lua config is
// the fallback, and the user's arrangement lives in the shell's settings and
// is pushed again whenever Hyprland loses it (see `scripts/monitors.py`).
//
// An arrangement is keyed by the set of monitors present, lit or not, so the
// right one comes back by itself on hotplug; a shut lid is the same profile
// with one screen disabled. Monitors are identified by description (make,
// model, serial), which is also what Hyprland's `desc:` matches; connector
// names change between ports.
//
// A profile with no saved arrangement is left to Hyprland's `auto`, so on a
// fresh install this service pushes nothing.
Singleton {
    id: root

    readonly property string script: Quickshell.shellPath("scripts/monitors.py")

    // Every screen plugged in, lit or not, in the shape `monitors.py` returns.
    property var monitors: []
    property bool loaded: false

    readonly property Process reader: Process {
        command: [root.script, "get"]
        stdout: StdioCollector {
            onStreamFinished: {
                if (!text || text.trim() === "")
                    return
                try {
                    root.monitors = JSON.parse(text)
                    root.loaded = true
                } catch (error) {
                    console.warn("Cannot parse the monitors:", error)
                    return
                }
                if (root.recover())
                    return
                root.applyProfile()
                // Only after a change: an empty workspace at login is normal.
                if (root.disturbed) {
                    root.disturbed = false
                    root.rescue()
                }
            }
        }
    }

    function load(): void {
        root.reader.running = true
    }

    function monitorFor(description: string): var {
        return root.monitors.find(monitor => monitor.description === description) ?? null
    }

    // The other way round, for anything that starts from a `ShellScreen`.
    // Empty when the connector is not plugged in.
    function descriptionFor(name: string): string {
        return root.monitors.find(monitor => monitor.name === name)?.description ?? ""
    }


    // ── PROFILE KEY ─────────────────────────────────────────────────────────
    //
    // Descriptions sorted, so the key does not depend on enumeration order.

    readonly property string profile: root.monitors
        .map(monitor => monitor.description)
        .sort()
        .join(" · ")

    readonly property var store: SettingsService.displays

    readonly property var arrangement: (root.store ?? ({}))[root.profile] ?? null

    readonly property bool arranged: root.arrangement !== null

    // ── MIRRORING ───────────────────────────────────────────────────────────
    //
    // Stored per arrangement, not per monitor, and only as intent: the output
    // to mirror is resolved when the rule is built. With no primary chosen it
    // is the laptop's own panel, whatever order the screens came up in.
    readonly property bool mirroring: root.arrangement?.mirror === true

    readonly property string mirrorSource: root.primaryName !== "" ? root.primaryName
        : root.internal && !root.internal.disabled ? root.internal.name
        : root.effectivePrimaryName


    // ── PRIMARY SCREEN ──────────────────────────────────────────────────────
    //
    // The shell's notion, not Hyprland's: what mirroring copies, where windows
    // return, and where the island is before any screen has the focus. Stored
    // by description, matched to a
    // `ShellScreen` by connector name. Falls back to the first screen, which
    // also covers a primary that was just disabled, since disabled outputs
    // drop out of `Quickshell.screens`.

    readonly property string primaryDescription: root.arrangement?.primary ?? ""

    readonly property string primaryName: {
        const wanted = root.monitorFor(root.primaryDescription)
        return (wanted && !wanted.disabled) ? wanted.name : ""
    }

    readonly property var primaryScreen: {
        const screens = Quickshell.screens
        return screens.find(screen => screen.name === root.primaryName)
            ?? screens[0]
            ?? null
    }

    // For rules: unlike `primaryName`, set even when no primary was chosen.
    readonly property string effectivePrimaryName: root.primaryScreen?.name ?? ""


    // ── STORE ───────────────────────────────────────────────────────────────
    //
    // `SettingsService.displays` maps profile key to arrangement. The field
    // whitelist lives in `monitors.py`, which rejects anything else before it
    // reaches `hyprctl eval`.

    function ruleFor(description: string): var {
        return (root.arrangement?.monitors ?? ({}))[description] ?? null
    }

    // The stored rule plus mirroring, which is the arrangement's and so holds
    // for a screen with no rule of its own: one just plugged in has none. A
    // mirrored screen gets no position, which Hyprland would ignore, so
    // `differs` never compares one.
    function effectiveRule(description: string): var {
        const kept = root.ruleFor(description)
        if (!kept && root.arrangement?.mirror === undefined)
            return null
        const rule = Object.assign({}, kept ?? ({}))
        // Who switched it off is the shell's to know, not Hyprland's.
        delete rule.lid
        const found = root.monitorFor(description)
        const source = root.mirrorSource
        if (root.mirroring && source && found && found.name !== source) {
            rule.mirror = source
            delete rule.position
        } else {
            rule.mirror = "none"
        }
        return rule
    }

    // Controls only write the store; `onStoreChanged` pushes, so there is a
    // single path to the compositor.
    function remember(description: string, fields: var): void {
        const kept = Object.assign({}, root.store ?? ({}))
        const profile = Object.assign({ primary: "", monitors: ({}) },
                                      kept[root.profile] ?? ({}))
        const screens = Object.assign({}, profile.monitors ?? ({}))
        screens[description] = Object.assign({}, screens[description] ?? ({}), fields)
        // Switched in the settings, it is no longer the lid's doing.
        if (fields.disabled !== undefined && !fields.lid)
            delete screens[description].lid
        profile.monitors = screens
        kept[root.profile] = profile
        SettingsService.set("displays", kept)
    }

    function rememberMirror(on: bool): void {
        const kept = Object.assign({}, root.store ?? ({}))
        const profile = Object.assign({ primary: "", mirror: false, monitors: ({}) },
                                      kept[root.profile] ?? ({}))
        profile.mirror = on
        kept[root.profile] = profile
        SettingsService.set("displays", kept)
    }

    function rememberPrimary(description: string): void {
        const kept = Object.assign({}, root.store ?? ({}))
        const profile = Object.assign({ primary: "", monitors: ({}) },
                                      kept[root.profile] ?? ({}))
        profile.primary = description
        kept[root.profile] = profile
        SettingsService.set("displays", kept)
    }

    // ── KEEP THIS? ──────────────────────────────────────────────────────────
    //
    // A mode, a scale or a mirror can leave nothing readable to undo it on, so
    // a change made in the settings goes back unless it is kept.
    readonly property int keepWithin: 12

    // The arrangement before the first change not kept yet: { profile, kept }.
    property var before: null

    function tryOut(change: var): void {
        if (root.before === null)
            root.before = { profile: root.profile,
                            kept: SettingsService.copy((root.store ?? ({}))[root.profile] ?? null) }
        change()
        root.askSoon.restart()
        root.undoLater.restart()
    }

    // A dragged slider changes many times and asks once.
    readonly property Timer askSoon: Timer {
        interval: 600
        onTriggered: NoticeService.say("displays", {
            summary: Tr.t("Keep these display settings?"),
            body: Tr.t("They go back in %1 seconds.").arg(root.keepWithin),
            icon: "video-display",
            critical: true,
            transient: true,
            actions: [{ id: "undo", label: Tr.t("Go back"), run: () => root.undo() },
                      { id: "keep", label: Tr.t("Keep"), run: () => root.settle() }]
        })
    }

    readonly property Timer undoLater: Timer {
        interval: root.askSoon.interval + root.keepWithin * 1000
        onTriggered: root.undo()
    }

    function settle(): void {
        root.askSoon.stop()
        root.undoLater.stop()
        root.before = null
        NoticeService.retract("displays")
    }

    function undo(): void {
        const before = root.before
        root.settle()
        if (before === null)
            return
        const kept = Object.assign({}, root.store ?? ({}))
        if (before.kept === null)
            delete kept[before.profile]
        else
            kept[before.profile] = before.kept
        SettingsService.set("displays", kept)
        root.reloader.running = true
    }

    // Also reloads the config: Hyprland keeps whatever was last pushed.
    function forget(): void {
        const kept = Object.assign({}, root.store ?? ({}))
        delete kept[root.profile]
        SettingsService.set("displays", kept)
        root.reloader.running = true
    }

    readonly property Process reloader: Process {
        command: ["hyprctl", "reload"]
        onExited: root.load()
    }


    // ── APPLYING ────────────────────────────────────────────────────────────

    // Coalesces canvas drags and the settings file loading (one change per
    // key).
    onStoreChanged: {
        root.lastApplied = ""
        root.pushSoon.restart()
    }

    readonly property Timer pushSoon: Timer {
        interval: 120
        onTriggered: root.applyProfile()
    }

    // Only rules that disagree with the current state are sent: enabling a
    // screen fires `monitoradded`, which re-reads and then finds nothing left
    // to change. A value Hyprland refuses keeps differing; `lastApplied` stops
    // that from being sent again on every read.
    function differs(description: string, rule: var): bool {
        const found = root.monitorFor(description)
        if (!found)
            return false
        // Only when the rule sets it. A rule without `disabled` must not force
        // the laptop panel back on right after the lid closes.
        if (rule.disabled !== undefined && rule.disabled !== found.disabled)
            return true
        if (found.disabled)
            return false
        return (rule.mode !== undefined && rule.mode !== found.mode)
            || (rule.position !== undefined && rule.position !== found.position)
            || (rule.scale !== undefined && Number(rule.scale) !== Number(found.scale))
            || (rule.transform !== undefined && Number(rule.transform) !== Number(found.transform))
            || (rule.mirror !== undefined && rule.mirror !== found.mirror)
            || (rule.vrr !== undefined && Number(rule.vrr) !== Number(found.vrr))
    }

    function applyProfile(): void {
        if (!root.loaded || root.settling.running)
            return
        const rules = []
        for (const { description } of root.monitors) {
            const rule = root.effectiveRule(description)
            if (!rule || !root.differs(description, rule))
                continue
            rules.push(Object.assign({}, rule, { output: `desc:${description}` }))
        }
        if (rules.length === 0)
            return
        const sent = JSON.stringify(rules)
        if (sent === root.lastApplied) {
            console.warn("Hyprland did not take these monitor settings; not sending them again:", sent)
            return
        }
        root.lastApplied = sent
        root.settling.restart()
        root.applier.command = [root.script, "apply", sent]
        root.applier.running = true
    }

    // The rules last sent, cleared when the arrangement, the screens or the
    // config change. Hyprland can refuse a value (VRR on a panel without it),
    // and the read after applying then still differs.
    property string lastApplied: ""

    // ── RECOVERY ────────────────────────────────────────────────────────────
    //
    // Never leave the machine with no lit screen. Unplugging lands on a
    // different profile key, possibly one never arranged, so a panel disabled
    // under the previous profile stays off. Hyprland only falls back to
    // enabled monitors, and with no output there is no shell to fix it from.
    //
    // Runs after every read, and is deliberately narrow: if nothing present
    // is lit, light everything. A dark screen beside a lit one is left alone,
    // since the lid does exactly that.
    function recover(): bool {
        if (!root.loaded || root.monitors.length === 0)
            return false
        if (root.monitors.some(monitor => !monitor.disabled))
            return false
        const rules = root.monitors.map(monitor => ({
            output: `desc:${monitor.description}`,
            disabled: false,
            mode: "preferred",
            position: "auto",
            scale: 1
        }))
        console.warn("No screen is lit — putting them all back on.")
        root.settling.restart()
        root.applier.command = [root.script, "apply", JSON.stringify(rules)]
        root.applier.running = true
        return true
    }


    // ── WORKSPACES ──────────────────────────────────────────────────────────
    //
    // Hyprland moves workspaces off a removed screen but never moves them
    // back (upstream's choice). This fixes two cases: workspaces with windows
    // stranded on a dark or missing output, and a lit screen showing an empty
    // workspace while its windows sit on another one, e.g. after unplugging
    // breaks a mirror.
    //
    // `hl.dsp.workspace.move`, not `hyprctl dispatch moveworkspacetomonitor`:
    // plain dispatcher names do not resolve with a Lua config.
    readonly property Process workspaces: Process {
        command: ["hyprctl", "workspaces", "-j"]
        stdout: StdioCollector {
            onStreamFinished: {
                let rows = []
                try {
                    rows = JSON.parse(text)
                } catch (error) {
                    return
                }
                if (!Array.isArray(rows))
                    return
                root.rehome(rows)
            }
        }
    }

    function rehome(rows: var): void {
        const lit = root.monitors.filter(monitor => !monitor.disabled)
        if (lit.length === 0)
            return
        const screensChanged = root.screensChanged
        root.screensChanged = false

        // Back to the primary.
        const home = root.effectivePrimaryName !== ""
            ? root.effectivePrimaryName : lit[0].name
        const names = lit.map(monitor => monitor.name)

        // Skip special workspaces: negative ids, owned by whichever monitor
        // shows them, and moving one is an error.
        const real = rows.filter(row => row.id > 0)

        const calls = []
        const stranded = real
            .filter(row => row.windows > 0 && names.indexOf(row.monitor) < 0)
            .sort((a, b) => a.id - b.id)
        for (const row of stranded)
            calls.push(`hl.dispatch(hl.dsp.workspace.move({ workspace = ${row.id}, `
                       + `monitor = "${home}" }))`)

        // Bring forward windows that landed behind another workspace, but
        // only on screens currently showing an empty one.
        for (const monitor of lit) {
            const here = real.filter(row => row.monitor === monitor.name)
            const active = here.find(row => row.id === monitor.workspace)
            if (active && active.windows > 0)
                continue
            const carrying = here.filter(row => row.windows > 0)
                .sort((a, b) => a.id - b.id)
            // After a reload alone only the stranded are brought forward: any
            // other screen stays on the workspace it is on, even an empty one.
            const wanted = monitor.name === home && stranded.length > 0
                ? stranded[0] : (screensChanged ? carrying[0] : undefined)
            // Two calls: `focus` with both a monitor and a workspace reports
            // ok but ignores the workspace. `focus({ workspace })` acts on the
            // focused monitor, so focus that first.
            if (wanted) {
                calls.push(`hl.dispatch(hl.dsp.focus({ monitor = "${monitor.name}" }))`)
                calls.push(`hl.dispatch(hl.dsp.focus({ workspace = ${wanted.id} }))`)
            }
        }

        if (calls.length === 0)
            return
        root.mover.command = ["hyprctl", "eval", calls.join(" ")]
        root.mover.running = true
    }

    readonly property Process mover: Process {}

    // Set when the screens change; cleared by the next read.
    property bool disturbed: false

    // Set when a screen came or went, not for a config reload alone: only then
    // is an empty workspace on a lit screen a result of the change, rather than
    // one the person is on.
    property bool screensChanged: false

    function rescue(): void {
        root.workspaces.running = true
    }


    // ── LID ─────────────────────────────────────────────────────────────────
    //
    // The lid bind calls into the shell, which records the panel's state in
    // the current profile, so later pushes agree with the lid instead of
    // undoing it. With no other screen connected nothing is done; logind
    // handles that case.
    readonly property string internalName: {
        const found = root.monitors.find(monitor =>
            monitor.name.startsWith("eDP") || monitor.name.startsWith("LVDS")
            || monitor.name.startsWith("DSI"))
        return found ? found.name : ""
    }

    readonly property var internal: root.monitors.find(
        monitor => monitor.name === root.internalName) ?? null

    function lid(closed: bool): void {
        if (!root.loaded || !root.internal)
            return
        if (SettingsService.lidPolicy === "system")
            return
        if (!closed) {
            root.opened()
            return
        }
        const others = root.monitors.filter(
            monitor => monitor.name !== root.internalName)
        if (others.length === 0)
            return
        if (SettingsService.lidPolicy === "off")
            root.remember(root.internal.description, { disabled: true, lid: true })
    }

    // Opening always lights the panel, whatever the policy, and in every
    // arrangement the lid had closed: the screens may have changed while it
    // was shut, and that arrangement would come back dark. A panel switched
    // off in the settings of another arrangement stays off there.
    function opened(): void {
        const description = root.internal.description
        const kept = SettingsService.copy(root.store ?? ({}))
        let changed = false
        for (const key in kept) {
            const rule = kept[key].monitors?.[description]
            if (!rule || !(rule.lid || key === root.profile && rule.disabled))
                continue
            rule.disabled = false
            delete rule.lid
            changed = true
        }
        if (changed)
            SettingsService.set("displays", kept)
    }

    // Bringing an output up emits a burst of events. Nothing is pushed while
    // this runs; the read at the end sees the settled state. Applying is not a
    // screen coming or going: one that does fires `monitoradded` or
    // `monitorremoved`, which sets `screensChanged` itself.
    readonly property Timer settling: Timer {
        interval: 600
        onTriggered: {
            root.disturbed = true
            root.load()
        }
    }

    readonly property Process applier: Process {}

    // A reload resets monitors to the Lua config and a hotplug may change the
    // profile; either way, re-read and reconcile.
    readonly property Connections events: Connections {
        target: Hyprland

        function onRawEvent(event): void {
            switch (event.name) {
            case "monitoradded":
            case "monitoraddedv2":
            case "monitorremoved":
            case "monitorremovedv2":
                root.screensChanged = true
                root.lastApplied = ""
                root.hotplug.restart()
                break
            // A reload resets the monitors to the Lua config: send again.
            case "configreloaded":
                root.lastApplied = ""
                root.hotplug.restart()
                break
            }
        }
    }

    // One read per burst of events.
    readonly property Timer hotplug: Timer {
        interval: 250
        onTriggered: {
            root.disturbed = true
            root.load()
        }
    }

    Component.onCompleted: root.load()
}
