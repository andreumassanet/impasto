// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   N O T I F I C A T I O N   S E R V I C E                                │
// │   the shell is the notification daemon                                   │
// │                                                                          │
// │   github.com/andreumassanet/impasto                                      │
// │                                                                          │
// ╰──────────────────────────────────────────────────────────────────────────╯

pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Notifications

import "../theme"

// Owns org.freedesktop.Notifications. If another daemon holds the name, the
// server stays unregistered and takes over by itself once it is released.
//
// Only capabilities the island actually renders are declared; claiming more
// makes applications send content that gets dropped.
Singleton {
    id: root

    signal arrived(var notification)

    // Every notification that comes in, shown or not, by the program's name.
    signal received(string appName)

    // For notifications that do not set their own timeout.
    readonly property int defaultTimeout: SettingsService.notificationTimeout

    property var current: null
    property var history: []
    readonly property int historyLimit: 50

    readonly property bool active: root.current !== null
    readonly property bool critical: root.active
        && root.current.urgency === NotificationUrgency.Critical

    readonly property NotificationServer server: NotificationServer {
        id: server

        // Survives a config reload, so editing the shell does not drop a
        // notification that is on screen.
        keepOnReload: true

        bodySupported: true
        bodyMarkupSupported: true
        imageSupported: true

        // Buttons on the island, and a history kept on disk.
        actionsSupported: true
        persistenceSupported: true

        onNotification: notification => {
            // Tracking keeps the object alive past this handler; without it
            // the notification is destroyed as soon as the signal returns.
            notification.tracked = true
            // Kept over a reload: it has been shown and recorded.
            if (notification.lastGeneration)
                root.expireLater(notification)
            else
                root.present(notification)
        }
    }

    // The pointer has moved over the one on the island: it does not go away
    // while somebody is reaching for it.
    property bool watched: false

    // Each notification expires on its own clock from arrival, shown or not:
    // one nobody closes would otherwise stay alive for the whole session.
    // Expiring it closes it, so the island lets go through `closing` below.
    readonly property Component lifetime: Component {
        Timer {
            running: true
        }
    }

    // Whether the history holds this notification, still open.
    function isListed(notification: var): bool {
        return root.history.some(entry => entry.live && entry.id === notification.id)
    }

    function expireLater(notification: var): void {
        let timer = null
        const stop = () => {
            timer?.destroy()
            timer = null
        }
        const start = () => {
            stop()
            const timeout = root.timeoutFor(notification)
            if (timeout <= 0)
                return
            timer = root.lifetime.createObject(root, { interval: timeout })
            timer.triggered.connect(() => {
                if (root.watched && root.current === notification) {
                    timer.interval = 1500
                    timer.restart()
                    return
                }
                stop()
                if (!root.isListed(notification)) {
                    notification.expire()
                    return
                }
                // Only the popup ends. The application keeps the
                // notification as open, so a click in the history can still
                // reach it (a browser takes the user to the tab); the
                // history closes it when it drops the entry.
                if (root.current === notification)
                    root.dismiss()
            })
        }
        start()
        notification.closed.connect(stop)
        // An application that updates its notification in place (a progress
        // bar, the next message of a chat) is telling something new. The
        // summary and the body change one after the other, told once.
        let changed = false
        const again = () => {
            if (changed)
                return
            changed = true
            Qt.callLater(() => {
                changed = false
                if (!root.server.trackedNotifications.values.includes(notification))
                    return
                start()
                root.revise(notification)
            })
        }
        notification.summaryChanged.connect(again)
        notification.bodyChanged.connect(again)
    }

    // Its entry in the history is written anew, at the top, and it is shown
    // again unless it still is. Not a progress under way (the `value` hint),
    // which would come back at every step.
    function revise(notification: var): void {
        const progress = notification.hints?.value
        if (progress !== undefined && progress < 100)
            return
        const old = root.history.find(entry => entry.live && entry.id === notification.id)
        if (old) {
            const entry = root.record(notification)
            old.lock?.destroy()
            root.forgetPictures(old)
            root.history = [entry].concat(root.history.filter(other => other !== old))
            root.save()
        }
        if (root.current !== notification)
            root.show(notification)
    }

    // An application can close its own notification while the island is
    // showing it, and the object goes with it.
    readonly property Connections closing: Connections {
        target: root.current
        function onClosed(reason: int): void {
            root.dismiss()
        }
    }

    function timeoutFor(notification: var): int {
        // Critical urgency waits for the user. Anything else that asks to stay
        // forever is capped, or a misbehaving application owns the island.
        if (notification.urgency === NotificationUrgency.Critical)
            return 0
        if (notification.expireTimeout > 0)
            return Math.min(notification.expireTimeout, 15000)
        return root.defaultTimeout
    }

    // A body as it may be drawn. StyledText loads whatever an <img> names, so
    // a forwarded message could make the shell fetch an address of its
    // choosing. Repeated, since taking one tag out can join up another.
    function withoutImages(body: var): string {
        let text = body ?? ""
        let before
        do {
            before = text
            text = text.replace(/<[\s\u0085]*img\b[^>]*>?/gi, "")
        } while (text !== before)
        return text
    }

    // Closing a notification destroys the object, so the history keeps a copy
    // of what the list draws rather than the notification itself. Pixels sent
    // in a hint are served by that object, so an entry carrying them keeps it
    // alive with a lock until the entry leaves the history.
    //
    // `live` is false for an entry read back from disk: notification ids start
    // again at every login, so only a live entry may be matched to an open
    // notification by its id.
    function record(notification: var): var {
        const pixels = notification.image.startsWith("image://qsimage/")
        const time = Date.now()
        return {
            id: notification.id,
            live: true,
            time: time,
            summary: notification.summary,
            body: root.withoutImages(notification.body),
            appName: notification.appName,
            desktopEntry: notification.desktopEntry ?? "",
            icon: root.keepPicture(notification.appIcon || notification.desktopEntry || "", `${time}-icon`),
            image: root.keepPicture(notification.image, `${time}-image`),
            urgency: notification.urgency,
            lock: pixels ? root.retainer.createObject(root, { object: notification }) : null
        }
    }

    // ── PICTURES ────────────────────────────────────────────────────────────
    //
    // A sender may hand in its picture as a file it deletes soon after (a
    // browser writes one into a temporary directory for each notification).
    // The island draws it at once, but the history draws it again later, so
    // the history keeps its own copy, made while the file is still there.
    readonly property string pictureDirectory: `${SettingsService.stateDirectory}/notification-pictures`

    Component.onCompleted: Quickshell.execDetached(["mkdir", "-p", root.pictureDirectory])

    // The file behind a picture source, "" when it is not a file (an icon
    // name, pixels in a hint).
    function pictureFile(source: string): string {
        for (const prefix of ["image://icon/", "file://", ""]) {
            if (!source.startsWith(prefix))
                continue
            const rest = source.slice(prefix.length)
            return rest.startsWith("/") ? rest : ""
        }
        return ""
    }

    readonly property Component pictureReader: Component {
        FileView {
            blockLoading: true
            printErrors: false
        }
    }

    readonly property Component pictureWriter: Component {
        FileView {
            blockWrites: true
            preload: false
            printErrors: false
        }
    }

    // `source` with its file replaced by a copy in the state directory, named
    // `stem`; `source` itself when there is no file or it cannot be read. The
    // copy is read and written in place, not by a command, which would race
    // the sender deleting the file.
    function keepPicture(source: string, stem: string): string {
        const file = root.pictureFile(source)
        if (file === "" || file.startsWith(`${root.pictureDirectory}/`))
            return source

        const reader = root.pictureReader.createObject(root, { path: file })
        const bytes = reader.data()
        reader.destroy()
        if (!bytes || bytes.byteLength === 0)
            return source

        const extension = /\.[A-Za-z0-9]+$/.test(file) ? file.slice(file.lastIndexOf(".")) : ""
        const copy = `${root.pictureDirectory}/${stem}${extension}`
        const writer = root.pictureWriter.createObject(root, { path: copy })
        writer.setData(bytes)
        writer.destroy()
        return source.replace(file, copy)
    }

    // Removes the copies an entry owns once it leaves the history. A sender
    // names these paths, so only what sits directly in the folder counts.
    function forgetPictures(entry: var): void {
        const folder = `${root.pictureDirectory}/`
        const copies = [entry.icon ?? "", entry.image ?? ""]
            .map(source => root.pictureFile(source))
            .filter(file => file.startsWith(folder) && !file.slice(folder.length).includes("/"))
        if (copies.length > 0)
            Quickshell.execDetached(["rm", "-f", ...copies])
    }

    // A sender's icon: the icon set's picture for it first, by the name it
    // gives, its desktop entry or its own name, so a sender handing in its
    // logo by path, or nothing, still looks like the rest; then that path.
    // "" when there is none.
    function iconOf(named: string, appName: string): string {
        const entry = appName ? DesktopEntries.heuristicLookup(appName) : null
        for (const name of [named, entry?.icon ?? "", appName.toLowerCase()]) {
            if (name === "" || name.includes("/"))
                continue
            const themed = Theme.appIcon(name)
            if (themed !== "")
                return themed
        }
        return root.ownPicture(named)
    }

    // A browser's notification gives its own logo, and the site it speaks for
    // only as the first line of the body (`web.whatsapp.com`). The icon set's
    // picture of that site, by its host, then by the host without its leading
    // labels (`whatsapp.com`), then by its name alone (`whatsapp`); "" when the
    // first line is not a host or the set has none.
    function siteIcon(body: string): string {
        const host = (body ?? "").split("\n")[0].trim().toLowerCase()
        if (!/^([a-z0-9-]+\.)+[a-z]{2,}$/.test(host))
            return ""
        const labels = host.split(".")
        const names = labels.slice(0, -1).map((label, first) => labels.slice(first).join("."))
        names.push(labels[labels.length - 2])
        for (const name of names) {
            const themed = Theme.appIcon(name)
            if (themed !== "")
                return themed
        }
        return ""
    }

    // What a sender gave as a file or a URL, as a source; "" for a name.
    function ownPicture(named: string): string {
        if (named.startsWith("/"))
            return `file://${named}`
        return named.includes("://") ? named : ""
    }

    // Who to say it is from: nobody, for a script that only ran the tool.
    function senderOf(appName: string): string {
        return appName === "notify-send" ? "" : appName
    }

    // What a sender names when it means a state and not an application, drawn
    // as this shell draws it (`Icons`), whatever the icon set has: by the
    // names of the freedesktop spec and of NetworkManager's applet. The first
    // that matches; `impasto-<icon>` is the shell's own.
    readonly property var symbols: [
        [/^nm-signal-(\d+)/, found => ({ name: "wifi", level: Number(found[1]) / 100 })],
        [/^network-wireless.*(excellent|good|ok|weak|none)/, found => ({ name: "wifi",
            level: { excellent: 1, good: 0.75, ok: 0.45, weak: 0.2, none: 0 }[found[1]] })],
        [/^(nm-no-connection|network-(wireless-)?(offline|disconnected|disabled|error))/, () => ({ name: "wifi", off: true })],
        [/^(nm-device-wired|network-(wired|transmit|receive|idle))/, () => ({ name: "ethernet" })],
        [/^(nm-.*(vpn|secure-lock)|network-vpn)/, () => ({ name: "shield" })],
        [/^(nm-|network-wireless|networkmanager|org\.freedesktop\.network-manager)/, () => ({ name: "wifi" })],
        [/^network/, () => ({ name: "network" })],
        [/^battery.*charg/, () => ({ name: "battery", charging: true })],
        [/^battery.*(low|caution|empty|critical)/, () => ({ name: "battery", level: 0.1 })],
        [/^(battery|ac-adapter)/, () => ({ name: "battery" })],
        [/^audio-volume-(muted|off)/, () => ({ name: "volume", off: true })],
        [/^(audio-input|microphone)/, () => ({ name: "mic" })],
        [/^audio-head/, () => ({ name: "headphones" })],
        [/^audio-/, () => ({ name: "volume" })],
        [/^(bluetooth|blueman)/, () => ({ name: "bluetooth" })],
        [/^display-brightness/, () => ({ name: "sun" })],
        [/^video-display/, () => ({ name: "monitor" })],
        [/^(dialog-(password|authentication)|security|system-lock)/, () => ({ name: "lock" })],
        [/^(dialog-(warning|error)|emblem-important|software-update-urgent)/, () => ({ name: "alert" })],
        [/^dialog-(information|question)/, () => ({ name: "info" })],
        [/^(software-update|system-software-update)/, () => ({ name: "update" })],
        [/^(drive|media-)/, () => ({ name: "disk" })],
        [/^(camera|applets-screenshooter)/, () => ({ name: "camera" })],
        [/^(mail|internet-mail)/, () => ({ name: "message" })],
        [/^(alarm|appointment)/, () => ({ name: "clock" })],
        [/^(folder-download|emblem-downloads)/, () => ({ name: "download" })],
        [/^(preferences-desktop-notification|notification)/, () => ({ name: "bell" })],
        [/^impasto-(\w+)$/, found => ({ name: found[1] })]
    ]

    // `{ name, level?, off?, charging? }` for `Icon`, or null.
    function symbolOf(named: string): var {
        const name = named.replace(/^image:\/\/icon\//, "").toLowerCase()
        if (name === "" || name.includes("/"))
            return null
        for (const [pattern, drawn] of root.symbols) {
            const found = pattern.exec(name)
            if (found)
                return drawn(found)
        }
        return null
    }

    // The face of a notification: the sender's picture when it sent one, else
    // a symbol, else the application's icon, and the bell, or the alert, for
    // a sender with nothing. `picture` can still fail to load, and the rest
    // is what is behind it (`NotificationFace`).
    function faceOf(icon: string, appName: string, image: string, critical: bool): var {
        const hinted = image.startsWith("image://icon/") && root.pictureFile(image) === ""
        const symbol = (hinted ? root.symbolOf(image) : null) ?? root.symbolOf(icon)
        const app = symbol ? "" : (hinted ? Theme.appIcon(image.slice("image://icon/".length)) : "")
            || root.iconOf(icon, appName)
        return {
            picture: hinted ? "" : image,
            app: app,
            symbol: symbol ?? ({ name: critical ? "alert" : "bell" })
        }
    }

    // The open notification behind a history entry, while it is still open.
    function openOf(entry: var): var {
        if (!entry || !entry.live)
            return null
        return root.server.trackedNotifications.values.find(n => n.id === entry.id) ?? null
    }

    // ── ACTIONS ─────────────────────────────────────────────────────────────
    //
    // `default` is what clicking the notification does; the rest are its
    // buttons. Invoking one closes the notification unless it is resident.
    function defaultAction(notification: var): var {
        if (!notification)
            return null
        return Array.from(notification.actions)
            .find(action => action.identifier === "default") ?? null
    }

    function buttonsOf(notification: var): var {
        if (!notification)
            return []
        return Array.from(notification.actions)
            .filter(action => action.identifier !== "default" && action.text !== "")
    }

    function invoke(action: var): void {
        if (action)
            action.invoke()
        root.dismiss()
    }

    // An entry in the history, clicked: its notification's default action
    // while the notification is still open (the application takes the user to
    // what it was about), else the application itself, brought up from its
    // window or started. False when there is nothing to do.
    function open(entry: var): bool {
        const action = root.defaultAction(root.openOf(entry))
        if (action) {
            action.invoke()
            return true
        }
        return DockService.showSender(entry.desktopEntry ?? "", entry.appName ?? "")
    }

    // Whether clicking the entry does anything.
    function opens(entry: var): bool {
        return root.defaultAction(root.openOf(entry)) !== null
            || DockService.canShowSender(entry.desktopEntry ?? "", entry.appName ?? "")
    }

    // ── ON THE ISLAND ───────────────────────────────────────────────────────
    //
    // One row, as an incoming call is on a phone's island: the picture, the
    // text, and up to two short buttons at the end. More buttons, or longer
    // ones, would crowd the text out, so they go under it as a row that
    // shares the width. Sizes are declared, since the island takes its shape
    // before the layer exists.
    readonly property int toastPadding: Theme.panelPadding
    // The row: a picture of `toastPicture`, beside a title and up to two
    // lines of body, which is what sets its height.
    readonly property int toastRow: 54
    readonly property int toastPicture: 48
    readonly property int stackedRow: 50

    // One width whatever it says, as a phone's island keeps one expanded
    // shape: the row is laid out inside it, with the app and the time at the
    // far end of the title so a short alert is not text and then nothing.
    readonly property int toastWidth: 420

    readonly property int textGap: 12
    readonly property int buttonGap: 8
    readonly property int buttonPad: 28
    readonly property int buttonHeight: Theme.controlHeight

    // Labels short enough, together and with the title, to sit beside it.
    readonly property int inlineLetters: 20
    readonly property int inlineLine: 34

    function inlineButtons(notification: var): bool {
        const buttons = root.buttonsOf(notification)
        const letters = buttons.reduce((sum, action) => sum + action.text.length, 0)
        return letters === 0 || (buttons.length <= 2 && letters <= root.inlineLetters
            && letters + (notification?.summary ?? "").length <= root.inlineLine)
    }

    readonly property int toastHeight: 2 * root.toastPadding + root.toastRow
        + (root.inlineButtons(root.current) ? 0 : root.stackedRow)

    readonly property Component retainer: Component {
        RetainableLock {
            locked: true
        }
    }

    // Every change to the history comes through here, so no entry leaves it
    // still holding its notification. One still open is closed with it:
    // dismissed when the user took it away, expired when the limit pushed it
    // out.
    function keep(next: var, dismissed: bool): void {
        for (const entry of root.history) {
            if (next.includes(entry))
                continue
            if (entry.lock)
                entry.lock.destroy()
            root.forgetPictures(entry)
            const open = root.openOf(entry)
            if (open) {
                if (dismissed)
                    open.dismiss()
                else
                    open.expire()
            }
        }
        root.history = next
        root.save()
    }

    // The rule for an application (`SettingsService.notificationRules`):
    // "mute" closes it unseen, "silent" keeps it without showing it, "popup"
    // shows it without keeping it; "" is the default.
    function ruleFor(app: string): string {
        const rules = SettingsService.notificationRules ?? ({})
        return rules[app] ?? ""
    }

    function present(notification: var): void {
        const rule = root.ruleFor(notification.appName ?? "")
        if (rule === "mute") {
            notification.dismiss()
            return
        }
        root.received(notification.appName ?? "")

        // A transient notification asks not to be kept.
        if (!notification.transient && rule !== "popup") {
            root.keep([root.record(notification)]
                .concat(root.history)
                .slice(0, root.historyLimit), false)
        }
        root.expireLater(notification)
        root.show(notification)
    }

    function show(notification: var): void {
        const rule = root.ruleFor(notification.appName ?? "")
        // Critical notifications ignore do-not-disturb.
        const isCritical = notification.urgency === NotificationUrgency.Critical
        if (rule === "silent" || (root.doNotDisturb && !isCritical))
            return
        if (root.holding && !isCritical) {
            if (!notification.transient)
                root.held = root.held.concat([notification.appName || notification.summary])
            return
        }

        // Newest wins, except over a critical one. The newcomer is still
        // recorded.
        if (root.critical && !isCritical)
            return

        root.current = notification
        root.arrived(notification)
    }

    // ── HELD ────────────────────────────────────────────────────────────────

    // While the screen is shared or full (`shell.qml`). After, what waited is
    // told in one line.
    property bool holding: false
    property var held: []

    signal released(int count, var senders)

    onHoldingChanged: {
        if (root.holding) {
            if (root.current && !root.critical)
                root.dismiss()
            return
        }
        const waited = root.held
        root.held = []
        if (waited.length > 0)
            root.released(waited.length, Array.from(new Set(waited.map(root.senderOf)))
                .filter(name => name !== ""))
    }

    // Takes it off the island without telling the application it was acted on.
    function dismiss(): void {
        root.current = null
    }

    // The user closed it deliberately, so the application is told.
    function close(): void {
        if (root.current)
            root.current.dismiss()
        root.dismiss()
    }

    function clearHistory(): void {
        root.keep([], true)
    }

    function remove(entry: var): void {
        root.keep(root.history.filter(other => other !== entry), true)
        if (root.current && entry.live && root.current.id === entry.id)
            root.dismiss()
    }

    // ── ON DISK ─────────────────────────────────────────────────────────────
    //
    // The history outlives the shell, in the state directory and shared by
    // every profile. Pixels sent in a hint live in the notification, so an
    // entry that had them comes back with its app's mark instead.
    readonly property FileView store: FileView {
        path: `${SettingsService.stateDirectory}/notifications.json`
        watchChanges: false

        onLoaded: {
            try {
                const kept = JSON.parse(text()).history ?? []
                // Anything already recorded this session goes first.
                root.history = root.history.concat(kept.map(entry => Object.assign({}, entry, {
                    live: false, lock: null, body: root.withoutImages(entry.body)
                }))).slice(0, root.historyLimit)
            } catch (error) {
                console.warn("Cannot read the notification history:", error)
            }
            root.restored = true
        }
        onLoadFailed: root.restored = true
    }

    // Nothing is written until the file has been read, or the first
    // notification of a session would replace the history on disk.
    property bool restored: false

    function save(): void {
        if (!root.restored)
            return
        const plain = root.history.map(entry => ({
            id: entry.id,
            time: entry.time ?? 0,
            summary: entry.summary,
            body: entry.body,
            appName: entry.appName,
            desktopEntry: entry.desktopEntry ?? "",
            icon: entry.icon ?? "",
            image: entry.image.startsWith("image://qsimage/") ? "" : entry.image,
            urgency: entry.urgency
        }))
        root.store.setText(JSON.stringify({ history: plain }))
    }

    // Kept in settings so it survives a restart. Notifications are still
    // recorded while it is on; they just do not take the island.
    readonly property bool doNotDisturb: SettingsService.doNotDisturb

    function toggleDoNotDisturb(): void {
        const silence = !root.doNotDisturb
        SettingsService.set("doNotDisturb", silence)
        if (silence)
            root.dismiss()
    }
}
