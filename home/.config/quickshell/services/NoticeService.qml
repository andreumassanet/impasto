// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   N O T I C E   S E R V I C E                                            │
// │   what the shell itself has to tell you, as notifications                │
// │                                                                          │
// │   github.com/andreumassanet/impasto                                      │
// │                                                                          │
// ╰──────────────────────────────────────────────────────────────────────────╯

pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// Sent with notify-send to the shell's own server, so a notice gets the
// island, the history, do-not-disturb and the per-application rules like any
// other. One per key: a second `say` closes the first, rather than replacing
// it in place, which the server takes as an update and does not show again.
Singleton {
    id: root

    // key → the notification's id, while it may still be open.
    property var ids: ({})

    // `spec`: { summary, body, icon, critical, transient, actions }, with
    // `actions` a list of { id, label, run }; id "default" is a click on the
    // notice itself. A critical one stays until it is answered or retracted.
    function say(key: string, spec: var): void {
        root.retract(key)
        const actions = spec.actions ?? []
        const command = ["notify-send", "--app-name=Impasto", "--print-id",
            `--urgency=${spec.critical ? "critical" : "normal"}`,
            `--icon=${spec.icon ?? "dialog-information"}`]
        if (spec.transient)
            command.push("--transient")
        for (const action of actions)
            command.push(`--action=${action.id}=${action.label}`)
        const sender = root.senderOf.createObject(root, { key: key, actions: actions })
        sender.command = command.concat(["--", spec.summary, spec.body ?? ""])
        sender.running = true
    }

    // Takes a notice back once what it said is no longer true.
    function retract(key: string): void {
        const id = root.ids[key]
        if (!id)
            return
        delete root.ids[key]
        NotificationService.server.trackedNotifications.values
            .find(notification => notification.id === id)?.dismiss()
    }

    // The id comes on the first line; with actions, notify-send then waits,
    // and prints the one chosen.
    readonly property Component senderOf: Component {
        Process {
            id: sender

            property string key
            property var actions: []

            stdout: SplitParser {
                onRead: line => {
                    const id = parseInt(line)
                    if (String(id) === line) {
                        root.ids[sender.key] = id
                        return
                    }
                    sender.actions.find(action => action.id === line)?.run()
                }
            }
            onExited: sender.destroy()
        }
    }
}
