// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   N O T I C E   S E R V I C E                                            │
// │   what the shell itself has to say, as notifications                     │
// │                                                                          │
// │   github.com/andreumassanet/impasto                                      │
// │                                                                          │
// ╰──────────────────────────────────────────────────────────────────────────╯

pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// Sent with notify-send to the shell's own server, so a notice gets the
// island, the history and do-not-disturb like any other. One per key: a second
// `say` takes the first one back.
Singleton {
    id: root

    // key → the notification's id.
    property var ids: ({})

    // `spec`: { summary, body, icon, critical, transient, actions }, with
    // `actions` a list of { id, label, run }. A critical one stays until it is
    // answered or taken back.
    function say(key: string, spec: var): void {
        root.retract(key)
        const actions = spec.actions ?? []
        const command = ["notify-send", "--app-name=impasto", "--print-id",
            `--urgency=${spec.critical ? "critical" : "normal"}`, `--icon=${spec.icon}`]
        if (spec.transient)
            command.push("--transient")
        for (const action of actions)
            command.push(`--action=${action.id}=${action.label}`)
        const sender = root.senderOf.createObject(root, { key: key, actions: actions })
        sender.command = command.concat(["--", spec.summary, spec.body ?? ""])
        sender.running = true
    }

    // Once what it said is no longer true: off the island and the history.
    function retract(key: string): void {
        for (const sender of root.senders.filter(sender => sender.key === key))
            sender.stale = true
        const id = root.ids[key]
        if (id === undefined)
            return
        delete root.ids[key]
        root.close(id)
    }

    function close(id: int): void {
        const entry = NotificationService.history.find(entry => entry.live && entry.id === id)
        if (entry)
            NotificationService.remove(entry)
        else
            NotificationService.server.trackedNotifications.values
                .find(notification => notification.id === id)?.dismiss()
    }

    property list<Process> senders

    // The id comes on the first line; with actions, notify-send then waits,
    // and prints the one chosen.
    readonly property Component senderOf: Component {
        Process {
            id: sender

            property string key
            property var actions: []
            // Taken back before its id was known.
            property bool stale: false

            Component.onCompleted: root.senders.push(sender)

            stdout: SplitParser {
                onRead: line => {
                    if (/^\d+$/.test(line)) {
                        if (sender.stale)
                            root.close(Number(line))
                        else
                            root.ids[sender.key] = Number(line)
                        return
                    }
                    if (!sender.stale)
                        sender.actions.find(action => action.id === line)?.run()
                }
            }
            onExited: {
                root.senders = root.senders.filter(other => other !== sender)
                sender.destroy()
            }
        }
    }
}
