// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   D A Y   T A S K S                                                      │
// │   one day of a calendar widget · what is due on it                       │
// │                                                                          │
// │   github.com/andreumassanet/impasto                                      │
// │                                                                          │
// ╰──────────────────────────────────────────────────────────────────────────╯

import QtQuick
import Quickshell

import "../../theme"
import "../../services"
import "../../components"

// The day, how much of it is left, and everything on it, scrolling if needed.
// The face decides when to show it and puts the month back through `back` or
// when the pointer leaves.
Item {
    id: root

    property string day: ""
    property var ink: DesktopService.inkFor(null)

    signal back()

    // The day last shown, kept through the fade-out: `day` is cleared at once,
    // and an emptied list would flash "0 of 0".
    property string shown: ""
    onDayChanged: {
        if (root.day !== "")
            root.shown = root.day
    }

    readonly property var due: root.shown !== "" ? TasksService.on(root.shown) : []
    readonly property var events: root.shown !== "" ? AgendaService.on(root.shown) : []
    readonly property int pending: root.due.filter(task => task.state !== "done").length
    readonly property bool narrow: root.width < 240

    Item {
        id: head

        x: Theme.widgetPadding
        y: Theme.widgetPadding - 6
        width: parent.width - 2 * x
        height: 30

        RoundButton {
            id: arrow

            x: -6
            size: 30
            icon: "left"
            ground: root.ink.raised
            onClicked: root.back()
        }

        Words {
            x: 34
            anchors.verticalCenter: parent.verticalCenter
            width: parent.width - x - (count.visible ? count.width + 8 : 0)
            text: root.shown === "" ? "" : Tr.date(TasksService.dateOf(root.shown), root.narrow ? "ddd d" : "dddd d")
            font.weight: Font.DemiBold
            color: root.ink.text
        }

        Words {
            id: count

            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            visible: root.due.length > 0
            text: root.narrow ? `${root.pending}/${root.due.length}`
                : Tr.t("%1 of %2 to do").arg(root.pending).arg(root.due.length)
            font.pixelSize: Theme.fontSizeLabel
            color: root.ink.muted
        }
    }

    ListView {
        x: Theme.widgetPadding
        y: head.y + head.height + 8
        width: parent.width - 2 * x
        height: parent.height - y - 12
        clip: true
        spacing: 2
        boundsBehavior: Flickable.StopAtBounds
        model: ScriptModel {
            values: root.events.map((event, index) => ({ key: `event-${index}`, event: event, task: null }))
                .concat(root.due.map(task => ({ key: task.key, event: null, task: task })))
            objectProp: "key"
        }

        delegate: Todo {
            required property var modelData

            width: ListView.view.width
            ink: root.ink
            task: modelData.task
            event: modelData.event
            dated: false
        }
    }
}
