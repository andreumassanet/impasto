// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   M E D I A   S E R V I C E                                              │
// │   the player worth showing · mpris over d-bus                            │
// │                                                                          │
// │   github.com/andreumassanet/impasto                                      │
// │                                                                          │
// ╰──────────────────────────────────────────────────────────────────────────╯

pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Services.Mpris

// Picks one MPRIS player and exposes it flatly: the one that is playing,
// otherwise the first controllable one, so a paused track stays on the island.
// A player with nothing in it does not count: a browser keeps one registered,
// stopped and without a title, after the tab that played has gone.
Singleton {
    id: root

    // Nor does `playerctld`, which repeats another one, or a browser's own
    // player where KDE's extension describes the same track in full.
    readonly property var players: {
        const extension = player => player.dbusName.endsWith(".plasma-browser-integration")
        const all = Mpris.players.values.filter(player => !player.dbusName.endsWith(".playerctld")
            && (player.isPlaying || (player.trackTitle ?? "") !== ""))
        const extended = all.filter(extension).map(root.pidOf)
        return all.filter(player => extension(player) || root.pidOf(player) === 0
            || extended.indexOf(root.pidOf(player)) < 0)
    }

    readonly property bool several: root.players.length > 1

    // The process a browser's player belongs to, 0 for any other player.
    function pidOf(player: var): int {
        return Number(/\.instance_?(\d+)/.exec(player.dbusName)?.[1] ?? player.metadata?.["kde:pid"] ?? 0)
    }

    // What to call a player. A browser is one player whatever plays in it, so
    // it goes by the web app, or by the site in the title of the window that
    // shows the track ("<page> - <site> - <browser>"). A tab behind another
    // one has no title to read and keeps the browser's name.
    function nameOf(player: var): string {
        const own = player?.identity ?? ""
        const pid = player ? root.pidOf(player) : 0
        if (pid === 0)
            return own
        const windows = [...HyprlandService.clients, ...HyprlandService.specialClients,
                         ...HyprlandService.minimizedClients].filter(client => client.pid === pid)
        const track = player.trackTitle ?? ""
        const showing = track === "" ? undefined : windows.find(client => client.title.includes(track))
        const app = showing ?? (windows.length === 1 ? windows[0] : undefined)
        if (app && /^(crx_|(chrome|chromium|brave|msedge|vivaldi)-.+-)/.test(app.class)) {
            const entry = DesktopEntries.heuristicLookup(app.class)
            if (entry)
                return entry.name
        }
        const rest = showing ? showing.title.slice(showing.title.indexOf(track) + track.length) : ""
        const parts = rest.split(/ [-—–] /).map(part => part.trim()).filter(part => part !== "")
        // The last one is the browser.
        return parts.length > 1 ? parts[parts.length - 2] : own
    }

    onPlayersChanged: {
        if (root.players.length > 1)
            HyprlandService.loadClients()
    }

    // The player picked by hand; the one playing otherwise, and the first it
    // can control. A pick holds until its player goes, or until another one
    // starts while the picked one is silent.
    property var chosen: null

    readonly property var sounding: root.players.filter(player => player.isPlaying)
    property var heard: []
    onSoundingChanged: {
        const started = root.sounding.some(player => root.heard.indexOf(player) < 0)
        root.heard = root.sounding
        if (started && root.chosen && !root.chosen.isPlaying)
            root.chosen = null
    }

    // The next player after the one shown, round and round.
    function cycle(): void {
        if (root.several)
            root.choose(root.players[(root.players.indexOf(root.active) + 1) % root.players.length])
    }

    function choose(player: var): void {
        root.chosen = player
        // A player that is paused pushes no position: ask for one.
        if (root.available)
            root.active.positionChanged()
    }

    readonly property MprisPlayer active: {
        if (root.chosen && root.players.indexOf(root.chosen) >= 0)
            return root.chosen
        const playing = root.players.find(player => player.isPlaying)
        if (playing)
            return playing
        return root.players.find(player => player.canControl) ?? null
    }

    readonly property bool available: root.active !== null
    readonly property bool playing: root.available && root.active.isPlaying

    readonly property string title: root.available ? (root.active.trackTitle ?? "") : ""
    readonly property string artist: root.available ? (root.active.trackArtist ?? "") : ""
    readonly property string album: root.available ? (root.active.trackAlbum ?? "") : ""
    readonly property string artUrl: root.available ? (root.active.trackArtUrl ?? "") : ""
    readonly property string identity: root.available ? root.nameOf(root.active) : ""

    readonly property bool canNext: root.available && root.active.canGoNext
    readonly property bool canPrevious: root.available && root.active.canGoPrevious
    readonly property bool canToggle: root.available && root.active.canTogglePlaying
    readonly property bool canSeek: root.available && root.active.canSeek && root.length > 0

    // Seconds. Streams report no length, so `progress` stays at 0.
    // A browser stream reports a length of days or none: neither is a length.
    readonly property real length: {
        const reported = root.available ? (root.active.length ?? 0) : 0
        return reported > 0 && reported < 86400 ? reported : 0
    }
    readonly property real position: root.available ? (root.active.position ?? 0) : 0
    readonly property bool seekable: root.length > 0
    readonly property real progress: root.seekable
        ? Math.max(0, Math.min(1, root.position / root.length))
        : 0

    // MPRIS does not push position, so it is polled only while something on
    // screen holds a subscribe().
    property int watchers: 0

    readonly property Timer positionTimer: Timer {
        // Often enough for a seek bar and lyrics to follow the music.
        interval: 250
        repeat: true
        running: root.watchers > 0 && root.playing && root.seekable
        onTriggered: {
            if (root.available)
                root.active.positionChanged()
        }
    }

    function subscribe(): void {
        root.watchers += 1
    }

    function release(): void {
        root.watchers = Math.max(0, root.watchers - 1)
    }

    function toggle(): void {
        if (root.canToggle)
            root.active.togglePlaying()
    }

    function next(): void {
        if (root.canNext)
            root.active.next()
    }

    // `fraction` of the track's length.
    function seek(fraction: real): void {
        if (!root.canSeek)
            return
        root.active.position = Math.max(0, Math.min(1, fraction)) * root.length
    }

    function previous(): void {
        if (root.canPrevious)
            root.active.previous()
    }
}
