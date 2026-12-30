// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   A U D I O   S E R V I C E                                              │
// │   default sink volume and mute · reactive, via pipewire                  │
// │                                                                          │
// │   github.com/andreumassanet/impasto                                      │
// │                                                                          │
// ╰──────────────────────────────────────────────────────────────────────────╯

pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Pipewire

import "../theme"

// Volume state for the default output.
//
// Pipewire pushes changes, so nothing here polls and the OSD reacts on the
// same frame the key is pressed. A sink has to be bound through a tracker
// before its audio properties are readable.
Singleton {
    id: root

    readonly property PwNode sink: Pipewire.defaultAudioSink
    readonly property bool ready: root.sink !== null && root.sink.ready

    readonly property PwNode source: Pipewire.defaultAudioSource
    readonly property bool sourceReady: root.source !== null && root.source.ready
    readonly property bool sourceMuted: root.sourceReady ? root.source.audio.muted : false
    readonly property string sourceIcon: root.sourceMuted ? "󰍭" : "󰍬"

    // Pipewire reports a 0–1 factor; everything above the service speaks
    // percent.
    readonly property int volume: root.ready ? Math.round(root.sink.audio.volume * 100) : 0
    readonly property bool muted: root.ready ? root.sink.audio.muted : false

    readonly property string icon: {
        if (!root.ready || root.muted)
            return "󰝟"
        if (root.volume === 0)
            return "󰕿"
        return root.volume < 50 ? "󰖀" : "󰕾"
    }

    readonly property int sourceVolume: root.sourceReady
        ? Math.round((root.source?.audio?.volume ?? 0) * 100) : 0

    // ── OUTPUTS AND APPLICATIONS ────────────────────────────────────────────
    //
    // For the sound panel: every output that can be chosen, and every
    // application playing, each with its own level. Tracked so their
    // properties and levels are bound.
    // The machine's own outputs first, then the digital ones by number.
    readonly property var outputs: Pipewire.nodes.values
        .filter(node => node.isSink && !node.isStream && node.audio)
        .sort((a, b) => {
            const digital = node => /HDMI|DisplayPort/.test(node.description || node.name) ? 1 : 0
            return digital(a) - digital(b)
                || (a.description || a.name).localeCompare(b.description || b.name, undefined,
                                                          { numeric: true })
        })

    readonly property var streams: Pipewire.nodes.values
        .filter(node => node.type === PwNodeType.AudioOutStream && node.audio)

    // Microphones to choose from: sources that are not a sink's monitor.
    readonly property var inputs: Pipewire.nodes.values
        .filter(node => !node.isSink && !node.isStream && node.audio
                && (node.properties?.["media.class"] ?? "") === "Audio/Source")

    // Every capture stream, tracked so its properties arrive.
    readonly property var inStreams: Pipewire.nodes.values.filter(node =>
        node.type === PwNodeType.AudioInStream)

    // Applications recording: capture streams that are not a capture of what
    // plays — the spectrum's cava, a recorder's system sound, a level meter.
    // Only once bound: a stream that has just appeared has no properties
    // yet, and would pass for a microphone until they come.
    readonly property var captures: root.inStreams.filter(node => {
        if (!node.ready)
            return false
        const props = node.properties ?? {}
        return props["stream.capture.sink"] !== "true" && props["stream.monitor"] !== "true"
            && props["application.name"] !== "cava"
    })

    PwObjectTracker {
        objects: [root.sink, root.source].concat(root.outputs).concat(root.streams)
            .concat(root.inputs).concat(root.inStreams)
    }

    // What every output's description starts with, word by word — on most
    // machines the sound card's name, repeated before each of its outputs.
    readonly property string outputPrefix: {
        const names = root.outputs.map(node => (node.description || node.name).split(" "))
        if (names.length < 2)
            return ""
        let shared = 0
        while (names.every(words => shared < words.length - 1 && words[shared] === names[0][shared]))
            shared++
        return names[0].slice(0, shared).join(" ")
    }

    // An output as a person would call it: without the card's name, and a
    // numbered digital output as the port it is.
    function outputName(node: var): string {
        const full = node.description || node.nickname || node.name
        const short = root.outputPrefix !== "" && full.startsWith(root.outputPrefix)
            ? full.slice(root.outputPrefix.length).trim() : full
        return short.replace(/^HDMI \/ DisplayPort (\d+) Output$/, "HDMI $1")
    }

    function choose(node: var): void {
        Pipewire.preferredDefaultAudioSink = node
    }

    function chooseInput(node: var): void {
        Pipewire.preferredDefaultAudioSource = node
    }

    function streamName(node: var): string {
        const props = node.properties ?? {}
        const raw = props["application.name"] || props["application.process.binary"] || node.name
        return raw.charAt(0).toUpperCase() + raw.slice(1)
    }

    // The application's own icon, named by the stream or by its binary.
    function streamIcon(node: var): string {
        const props = node.properties ?? {}
        const named = props["application.icon-name"] || props["application.process.binary"] || ""
        return named !== "" ? Theme.appIcon(named.toLowerCase()) : ""
    }

    // The most a volume reaches (`SettingsService.volumeMax`), 100 to 150.
    readonly property int ceiling: Math.max(100, Math.min(150, SettingsService.volumeMax))

    function setStreamVolume(node: var, percent: int): void {
        if (node && node.audio)
            node.audio.volume = Math.max(0, Math.min(root.ceiling, percent)) / 100
    }

    function toggleStreamMute(node: var): void {
        if (node && node.audio)
            node.audio.muted = !node.audio.muted
    }

    function setSourceVolume(percent: int): void {
        if (root.sourceReady)
            root.source.audio.volume = Math.max(0, Math.min(root.ceiling, percent)) / 100
    }

    // ── THE SOUND PANEL'S SIZE ──────────────────────────────────────────────
    //
    // Declared, since the island takes its size before the panel exists: a
    // header and the level, then titled sections — the outputs when there is
    // a choice, the applications playing, and the microphone's level with its
    // inputs. The microphone's page is the same shape, for the applications
    // recording. Past `panelTallest` a page scrolls.
    readonly property int panelWidth: Theme.panelWidth
    readonly property int panelTallest: 760
    readonly property int panelTop: Theme.detailBase + Theme.detailGap + Theme.centreLevel
    readonly property int panelHeight: Math.min(root.panelTallest, root.panelTop
        + (root.outputs.length > 1 ? Theme.detailRows(root.outputs.length, Theme.rowHeight) : 0)
        + (root.streams.length > 0 ? Theme.detailLevels(root.streams.length) : 0)
        + (root.sourceReady ? Theme.detailLevels(1) : 0)
        + (root.sourceReady && root.inputs.length > 1
            ? Theme.panelGap + Theme.listHeight(root.inputs.length, Theme.rowHeight) : 0)
        + (root.captures.length > 0 ? Theme.detailLevels(root.captures.length) : 0)
        + (root.easyEffectsAvailable ? Theme.detailRows(1, Theme.rowTall) : 0))

    // ── EASYEFFECTS ─────────────────────────────────────────────────────────
    //
    // An optional row in the sound panel: whether EasyEffects is processing or
    // bypassed, and a button for its window. Installed is probed once; the
    // state is read when the panel opens, and only from a running instance,
    // because asking one that is not running would start it.
    property bool easyEffectsAvailable: false
    property bool easyEffectsRunning: false
    property bool easyEffectsBypassed: false

    readonly property Process easyEffectsProbe: Process {
        command: ["sh", "-c", "command -v easyeffects"]
        running: true
        stdout: StdioCollector {
            onStreamFinished: root.easyEffectsAvailable = text.trim() !== ""
        }
    }

    // `--bypass 3` asks the running instance; it answers 1 when bypassed.
    readonly property Process easyEffectsStatus: Process {
        command: ["sh", "-c", "pgrep -x easyeffects >/dev/null && easyeffects --bypass 3 2>/dev/null"]
        stdout: StdioCollector {
            onStreamFinished: {
                const answer = text.trim()
                root.easyEffectsRunning = answer !== ""
                root.easyEffectsBypassed = answer.endsWith("1")
            }
        }
    }

    function refreshEasyEffects(): void {
        if (root.easyEffectsAvailable)
            root.easyEffectsStatus.running = true
    }

    function openEasyEffects(): void {
        Quickshell.execDetached(["easyeffects"])
    }

    function setVolume(percent: int): void {
        if (!root.ready)
            return
        root.sink.audio.volume = Math.max(0, Math.min(root.ceiling, percent)) / 100
    }

    function toggleMute(): void {
        if (!root.ready)
            return
        root.sink.audio.muted = !root.sink.audio.muted
    }

    function toggleSourceMute(): void {
        if (!root.sourceReady)
            return
        root.source.audio.muted = !root.source.audio.muted
    }
}
