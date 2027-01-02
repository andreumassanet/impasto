// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   B O A R D   P A N E L                                                  │
// │   task board · three lanes and the task editor                           │
// │                                                                          │
// │   github.com/andreumassanet/impasto                                      │
// │                                                                          │
// ╰──────────────────────────────────────────────────────────────────────────╯

import QtQuick
import QtQuick.Layouts
import Quickshell

import "../../theme"
import "../../services"
import "../../components"

// The tasks as a kanban: to do, doing, done, with a card per task dragged
// between and within lanes, and New at the top of the first lane. Opening a
// card fills the panel with the task: its line, notes, day and lane.
//
// Opens with the keyboard on New. A task closed without a line is
// discarded. Arrows move between cards, Enter opens one, Space moves it a lane
// along; Escape goes from the task to the board, then closes.
FocusScope {
    id: root

    signal closed()

    readonly property string opened: TasksService.opened
    readonly property var task: TasksService.entry(root.opened)

    readonly property int gap: Theme.panelGap

    // Laid out at the declared size from the first frame, whatever size the
    // island is animating through.
    readonly property int roomWidth: TasksService.panelWidth - 2 * Theme.panelPadding
    readonly property int roomHeight: TasksService.panelHeight - 2 * Theme.panelPadding

    Component.onCompleted: root.forceActiveFocus()
    Component.onDestruction: TasksService.leave()

    // Escape returns to the board when the task was opened there, and closes
    // the island when it came from the calendar.
    Keys.onEscapePressed: event => {
        if (root.opened === "" || TasksService.direct) {
            event.accepted = false
            return
        }
        TasksService.leave()
    }

    function back(): void {
        if (TasksService.direct)
            root.closed()
        else
            TasksService.leave()
    }

    Loader {
        focus: true
        sourceComponent: root.opened === "" ? board : editor
    }

    // ── BOARD ───────────────────────────────────────────────────────────────

    Component {
        id: board

        ColumnLayout {
            id: page

            width: root.roomWidth
            height: root.roomHeight

            // Where the keyboard is: a lane and a card in it. Index -1 in the
            // first lane is New.
            property int cursorLane: 0
            property int cursorIndex: -1

            // What is being dragged, and where it would land.
            property string dragging: ""
            property int dropLane: -1
            property int dropIndex: -1

            // The lanes' lists by index, filled as the lanes are built, so a
            // drop can be placed in one.
            property var lists: ({})

            spacing: 0

            Component.onCompleted: lanes.forceActiveFocus()

            function laneCards(lane: int): var {
                const state = TasksService.states[lane]
                return state ? TasksService.inState(state.id) : []
            }

            function cardUnderCursor(): var {
                return page.laneCards(page.cursorLane)[page.cursorIndex] ?? null
            }

            function lowest(lane: int): int {
                return lane === 0 ? -1 : 0
            }

            function walkLane(delta: int): void {
                const lane = Math.max(0, Math.min(TasksService.states.length - 1, page.cursorLane + delta))
                page.cursorLane = lane
                page.cursorIndex = Math.max(page.lowest(lane),
                    Math.min(page.laneCards(lane).length - 1, page.cursorIndex))
                page.reveal()
            }

            function walkCard(delta: int): void {
                const count = page.laneCards(page.cursorLane).length
                page.cursorIndex = Math.max(page.lowest(page.cursorLane),
                    Math.min(count - 1, page.cursorIndex + delta))
                page.reveal()
            }

            // Scrolls the lane to the card under the cursor.
            function reveal(): void {
                const list = page.lists[page.cursorLane]
                if (!list)
                    return
                if (page.cursorIndex < 0)
                    list.positionViewAtBeginning()
                else
                    list.positionViewAtIndex(page.cursorIndex, ListView.Contain)
            }

            function openCurrent(): void {
                if (page.cursorLane === 0 && page.cursorIndex === -1) {
                    TasksService.create(true)
                    return
                }
                const card = page.cardUnderCursor()
                if (card)
                    TasksService.open(card.key, true)
            }

            // ── DRAGGING ────────────────────────────────────────────────

            function aim(scene: point): void {
                const point = lanes.mapFromItem(null, scene.x, scene.y)
                const lane = Math.max(0, Math.min(TasksService.states.length - 1,
                    Math.floor(point.x / (lanes.laneWidth + root.gap))))
                const list = page.lists[lane]
                let index = page.laneCards(lane).length
                if (list) {
                    const local = list.mapFromItem(lanes, point.x, point.y)
                    const under = list.indexAt(local.x, local.y + list.contentY)
                    if (under >= 0)
                        index = under
                    else if (local.y < 0)
                        index = 0
                }
                page.dropLane = lane
                page.dropIndex = index
                ghost.x = point.x - ghost.width / 2
                ghost.y = point.y - 24
            }

            function drop(): void {
                const key = page.dragging
                const lane = page.dropLane
                const index = page.dropIndex
                page.dragging = ""
                page.dropLane = -1
                page.dropIndex = -1
                const state = TasksService.states[lane]
                if (key === "" || !state)
                    return
                TasksService.place(key, state.id, index)
            }

            // ── LANES ───────────────────────────────────────────────────

            Item {
                id: lanes

                Layout.topMargin: Theme.panelTop - Theme.panelPadding
                Layout.fillWidth: true
                Layout.fillHeight: true

                readonly property real laneWidth:
                    (lanes.width - (TasksService.states.length - 1) * root.gap) / TasksService.states.length

                Keys.onLeftPressed: page.walkLane(-1)
                Keys.onRightPressed: page.walkLane(1)
                Keys.onDownPressed: page.walkCard(1)
                Keys.onUpPressed: page.walkCard(-1)
                Keys.onReturnPressed: page.openCurrent()
                Keys.onEnterPressed: page.openCurrent()
                Keys.onSpacePressed: {
                    const card = page.cardUnderCursor()
                    if (!card)
                        return
                    TasksService.setState(card.key,
                        card.state === "done" ? "todo" : TasksService.stateAfter(card.state))
                }

                Row {
                    anchors.fill: parent
                    spacing: root.gap

                    Repeater {
                        model: TasksService.states

                        Rise {
                            id: lane

                            required property var modelData
                            required property int index

                            readonly property string stateId: lane.modelData.id
                            readonly property var cards: TasksService.inState(lane.stateId)
                            readonly property bool receiving:
                                page.dragging !== "" && page.dropLane === lane.index
                            readonly property bool first: lane.index === 0

                            order: 1 + lane.index
                            width: lanes.laneWidth
                            height: lanes.height

                            Component.onCompleted: {
                                const next = Object.assign({}, page.lists)
                                next[lane.index] = list
                                page.lists = next
                            }

                            Rectangle {
                                anchors.fill: parent
                                radius: Theme.radiusMedium
                                color: lane.receiving ? Theme.accentTint : Theme.surfaceIn(QsWindow.window)

                                Behavior on color { ColorAnimation { duration: Theme.durationFast } }
                            }

                            RowLayout {
                                id: head

                                anchors.left: parent.left
                                anchors.right: parent.right
                                anchors.top: parent.top
                                anchors.margins: 14
                                anchors.bottomMargin: 0
                                spacing: 9

                                Icon {
                                    name: lane.modelData.icon
                                    size: Theme.iconBar
                                    color: lane.receiving ? Theme.accentInk : Theme.textMuted
                                }

                                Text {
                                    Layout.fillWidth: true
                                    textFormat: Text.PlainText
                                    text: lane.modelData.label
                                    font.family: Theme.fontFamily
                                    font.pixelSize: Theme.fontSizeSmall
                                    font.weight: Font.DemiBold
                                    color: Theme.text
                                }

                                Text {
                                    textFormat: Text.PlainText
                                    text: `${lane.cards.length}`
                                    font.family: Theme.fontFamily
                                    font.pixelSize: Theme.fontSizeSmall
                                    font.features: ({ "tnum": 1 })
                                    color: Theme.textFaint
                                }
                            }

                            ListView {
                                id: list

                                anchors.left: parent.left
                                anchors.right: parent.right
                                anchors.top: head.bottom
                                anchors.bottom: parent.bottom
                                anchors.margins: 8
                                anchors.topMargin: 12
                                clip: true
                                spacing: 6
                                model: ScriptModel {
                                    values: lane.cards
                                    objectProp: "key"
                                }
                                boundsBehavior: Flickable.StopAtBounds

                                // New, at the top of the first lane: an empty
                                // card, in the accent when the keyboard is on it.
                                header: Item {
                                    width: list.width
                                    height: lane.first ? 46 : 0
                                    visible: lane.first

                                    readonly property bool current: lanes.activeFocus
                                        && page.cursorLane === 0 && page.cursorIndex === -1

                                    Rectangle {
                                        anchors.fill: parent
                                        anchors.bottomMargin: 6
                                        radius: Theme.radiusSmall
                                        color: parent.current ? Theme.accentTintHigh
                                            : freshMouse.containsMouse ? Theme.surfaceRaisedIn(QsWindow.window)
                                            : Theme.surfaceHoverIn(QsWindow.window)

                                        Behavior on color { ColorAnimation { duration: Theme.durationFast } }

                                        Row {
                                            anchors.centerIn: parent
                                            spacing: 8

                                            Icon {
                                                anchors.verticalCenter: parent.verticalCenter
                                                name: "plus"
                                                size: Theme.iconSmall
                                                color: Theme.textMuted
                                            }

                                            Text {
                                                anchors.verticalCenter: parent.verticalCenter
                                                text: Tr.t("New task")
                                                font.family: Theme.fontFamily
                                                font.pixelSize: Theme.fontSizeSmall
                                                font.weight: Font.DemiBold
                                                color: Theme.text
                                            }
                                        }

                                        MouseArea {
                                            id: freshMouse
                                            anchors.fill: parent
                                            hoverEnabled: true
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: TasksService.create(true)
                                        }
                                    }
                                }

                                // Room after the last card for a drop there,
                                // with its indicator line.
                                footer: Item {
                                    width: list.width
                                    height: 8

                                    Rectangle {
                                        anchors.left: parent.left
                                        anchors.right: parent.right
                                        anchors.verticalCenter: parent.verticalCenter
                                        height: 2
                                        radius: 1
                                        visible: lane.receiving && page.dropIndex >= lane.cards.length
                                        color: Theme.accentInk
                                    }
                                }

                                delegate: Item {
                                    id: card

                                    required property var modelData
                                    required property int index

                                    readonly property var task: card.modelData
                                    readonly property bool done: card.task.state === "done"
                                    readonly property bool overdue: TasksService.isOverdue(card.task)
                                    readonly property bool held: page.dragging === card.task.key
                                    readonly property bool current: lanes.activeFocus
                                        && page.cursorLane === lane.index
                                        && page.cursorIndex === card.index
                                    readonly property bool landing:
                                        lane.receiving && page.dropIndex === card.index
                                    readonly property string more: NotesService.firstLine(card.task.body)

                                    width: list.width
                                    height: body.implicitHeight + 20

                                    Rectangle {
                                        anchors.left: parent.left
                                        anchors.right: parent.right
                                        anchors.top: parent.top
                                        anchors.topMargin: -4
                                        height: 2
                                        radius: 1
                                        visible: card.landing
                                        color: Theme.accentInk
                                    }

                                    Rectangle {
                                        anchors.fill: parent
                                        radius: Theme.radiusSmall
                                        color: card.current ? Theme.accentTintHigh
                                            : cardHover.hovered && !card.held ? Theme.surfaceRaisedIn(QsWindow.window)
                                            : Theme.surfaceHoverIn(QsWindow.window)
                                        opacity: card.held ? Theme.disabled : 1

                                        Behavior on color { ColorAnimation { duration: Theme.durationFast } }
                                    }

                                    RowLayout {
                                        id: body

                                        anchors.left: parent.left
                                        anchors.right: parent.right
                                        anchors.verticalCenter: parent.verticalCenter
                                        anchors.leftMargin: 11
                                        anchors.rightMargin: 11
                                        spacing: 10

                                        // The tick: done, or back to the first
                                        // lane. A child, so its tap wins over
                                        // the card's.
                                        Tick {
                                            Layout.alignment: Qt.AlignTop
                                            size: 18
                                            checked: card.done
                                            onToggled: TasksService.toggle(card.task.key)
                                        }

                                        ColumnLayout {
                                            Layout.fillWidth: true
                                            spacing: 3

                                            Text {
                                                Layout.fillWidth: true
                                                textFormat: Text.PlainText
                                                text: card.task.text
                                                wrapMode: Text.Wrap
                                                maximumLineCount: 2
                                                elide: Text.ElideRight
                                                font.family: Theme.fontFamily
                                                font.pixelSize: Theme.fontSizeSmall
                                                font.weight: Font.Medium
                                                font.strikeout: card.done
                                                color: card.done ? Theme.textFaint : Theme.text
                                            }

                                            // The first line of the notes.
                                            Text {
                                                Layout.fillWidth: true
                                                visible: card.more !== ""
                                                textFormat: Text.PlainText
                                                text: card.more
                                                elide: Text.ElideRight
                                                font.family: Theme.fontFamily
                                                font.pixelSize: Theme.fontSizeLabel
                                                color: Theme.textMuted
                                            }

                                            Row {
                                                visible: card.task.due !== ""
                                                spacing: 5

                                                Icon {
                                                    anchors.verticalCenter: parent.verticalCenter
                                                    name: "calendar"
                                                    size: 13
                                                    color: card.overdue ? Theme.red : Theme.textMuted
                                                }

                                                Text {
                                                    textFormat: Text.PlainText
                                                    text: {
                                                        const day = TasksService.dueLabel(card.task.due)
                                                        return day.charAt(0).toUpperCase() + day.slice(1)
                                                    }
                                                    font.family: Theme.fontFamily
                                                    font.pixelSize: Theme.fontSizeLabel
                                                    font.features: ({ "tnum": 1 })
                                                    color: card.overdue ? Theme.red : Theme.textMuted
                                                }
                                            }
                                        }
                                    }

                                    HoverHandler {
                                        id: cardHover
                                        cursorShape: card.held ? Qt.ClosedHandCursor : Qt.PointingHandCursor
                                    }

                                    TapHandler {
                                        gesturePolicy: TapHandler.ReleaseWithinBounds
                                        onTapped: TasksService.open(card.task.key, true)
                                    }

                                    DragHandler {
                                        id: pull

                                        target: null

                                        onActiveChanged: {
                                            if (pull.active) {
                                                page.dragging = card.task.key
                                                page.aim(pull.centroid.scenePosition)
                                                return
                                            }
                                            page.drop()
                                        }

                                        onCentroidChanged: {
                                            if (pull.active)
                                                page.aim(pull.centroid.scenePosition)
                                        }
                                    }
                                }
                            }
                        }
                    }
                }

                // The card being dragged. Parented to the lanes rather than
                // its list, so it can leave its lane.
                Rectangle {
                    id: ghost

                    readonly property var task: TasksService.entry(page.dragging)

                    z: 10
                    visible: page.dragging !== ""
                    width: lanes.laneWidth - 16
                    height: ghostLine.implicitHeight + 20
                    radius: Theme.radiusSmall
                    color: Theme.accentFill
                    scale: ghost.visible ? 1.03 : 1
                    rotation: ghost.visible ? 1.5 : 0

                    Behavior on scale { Move { duration: Theme.durationMedium } }
                    Behavior on rotation { Move { duration: Theme.durationMedium } }

                    Text {
                        id: ghostLine

                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        anchors.margins: 12
                        textFormat: Text.PlainText
                        text: ghost.task ? ghost.task.text : ""
                        wrapMode: Text.Wrap
                        maximumLineCount: 2
                        elide: Text.ElideRight
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontSizeSmall
                        font.weight: Font.Medium
                        color: Theme.accentOn
                    }
                }
            }
        }
    }

    // ── TASK ────────────────────────────────────────────────────────────────

    Component {
        id: editor

        Item {
            id: sheet

            width: root.roomWidth
            height: root.roomHeight

            readonly property string key: root.opened
            readonly property string due: root.task ? root.task.due : ""

            // Read from the service, not `root.task`: this runs inside the
            // change that built the sheet, before the binding re-evaluates.
            // A new task focuses its line.
            Component.onCompleted: {
                const task = TasksService.entry(root.opened)
                line.text = task ? task.text : ""
                more.text = task ? (task.body ?? "") : ""
                line.cursorPosition = line.length
                line.forceActiveFocus()
            }

            function pick(day: string): void {
                TasksService.setDue(sheet.key, day)
                line.forceActiveFocus()
            }

            // ── HEADING ─────────────────────────────────────────────────

            // The way back, the line, and what can be done with it. No Done
            // button: the lane is the state.
            Rise {
                order: 0
                y: Theme.panelTop - Theme.panelPadding
                width: sheet.width
                height: Theme.panelHeader

                RowLayout {
                    anchors.fill: parent
                    spacing: Theme.panelGap

                    RoundButton {
                        icon: "left"
                        onClicked: root.back()
                    }

                    TextInput {
                        id: line

                        Layout.fillWidth: true
                        Layout.leftMargin: 4
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontSizeLarge
                        font.weight: Font.DemiBold
                        color: Theme.text
                        clip: true
                        selectByMouse: true
                        selectionColor: Theme.accentFill
                        selectedTextColor: Theme.accentOn

                        onTextEdited: TasksService.update(sheet.key, { text: line.text.trim() })
                        // Enter moves on to the notes.
                        Keys.onReturnPressed: more.forceActiveFocus()
                        Keys.onEnterPressed: more.forceActiveFocus()
                        Keys.onDownPressed: more.forceActiveFocus()

                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            visible: line.text === ""
                            text: Tr.t("What has to be done")
                            font: line.font
                            color: Theme.textMuted
                        }
                    }

                    Text {
                        Layout.rightMargin: 4
                        textFormat: Text.PlainText
                        text: TasksService.ageLine(root.task)
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontSizeSmall
                        font.features: ({ "tnum": 1 })
                        color: Theme.textMuted
                    }

                    RoundButton {
                        icon: "trash"
                        onClicked: {
                            const direct = TasksService.direct
                            TasksService.remove(sheet.key)
                            if (direct)
                                root.closed()
                        }
                    }
                }
            }

            Row {
                y: Theme.panelTop - Theme.panelPadding + Theme.panelHeader + Theme.panelGap
                spacing: Theme.panelGap

                // ── NOTES ───────────────────────────────────────────────

                Rise {
                    order: 1
                    width: sheet.width - side.width - Theme.panelGap
                    height: side.height

                    Card {
                        anchors.fill: parent

                        Flickable {
                            id: scroller

                            anchors.fill: parent
                            clip: true
                            contentWidth: width
                            contentHeight: more.height
                            boundsBehavior: Flickable.StopAtBounds

                            function follow(rectangle: rect): void {
                                if (rectangle.y < scroller.contentY)
                                    scroller.contentY = rectangle.y
                                else if (rectangle.y + rectangle.height > scroller.contentY + scroller.height)
                                    scroller.contentY = rectangle.y + rectangle.height - scroller.height
                            }

                            TextEdit {
                                id: more

                                width: scroller.width
                                height: Math.max(more.contentHeight + 8, scroller.height)
                                wrapMode: TextEdit.Wrap
                                textFormat: TextEdit.PlainText
                                font.family: Theme.fontFamily
                                font.pixelSize: Theme.fontSizeRegular
                                color: Theme.text
                                selectByMouse: true
                                selectionColor: Theme.accentFill
                                selectedTextColor: Theme.accentOn

                                onTextChanged: {
                                    if (root.task && more.text !== (root.task.body ?? ""))
                                        TasksService.update(sheet.key, { body: more.text })
                                }
                                onCursorRectangleChanged: scroller.follow(more.cursorRectangle)

                                Text {
                                    visible: more.text === ""
                                    text: Tr.t("Anything else about it")
                                    font: more.font
                                    color: Theme.textMuted
                                }
                            }
                        }
                    }
                }

                // ── STATE AND DAY ───────────────────────────────────────

                Rise {
                    id: side

                    order: 2
                    width: month.implicitWidth
                    height: lanePick.height + Theme.panelGap + month.implicitHeight

                    SegmentedControl {
                        id: lanePick

                        width: parent.width
                        stretch: true
                        onCard: false
                        options: TasksService.states.map(item => ({ id: item.id, label: item.label }))
                        current: root.task ? root.task.state : "todo"
                        onSelected: id => TasksService.setState(sheet.key, id)
                    }

                    // The month beside the task. It takes the keys when pressed,
                    // for the arrows, and Escape gives them back to the line.
                    DayPicker {
                        id: month

                        y: lanePick.height + Theme.panelGap
                        width: implicitWidth
                        height: implicitHeight
                        selected: sheet.due
                        onPicked: day => sheet.pick(day)
                        onDismissed: line.forceActiveFocus()
                    }
                }
            }
        }
    }
}
