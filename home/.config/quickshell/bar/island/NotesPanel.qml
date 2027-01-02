// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   N O T E S   P A N E L                                                  │
// │   notes · the deck and the note editor                                   │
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

// The notes: a deck of every note, with New first. Opening a card fills the
// panel with that note. Escape goes back to the deck, then closes.
//
// Opens with the keyboard ring on New. A note closed blank is discarded.
// Arrows move between cards, Enter opens one, Delete archives it.
FocusScope {
    id: root

    signal closed()

    readonly property string opened: NotesService.opened
    readonly property var note: NotesService.entry(root.opened)

    // Three cards across the island's declared width. The panel is that size
    // from the first frame (the island clips what it has not reached yet), so
    // nothing reflows while it grows.
    readonly property int gap: Theme.panelGap
    readonly property int cardWidth: Math.floor(
        (root.roomWidth - (NotesService.cardsAcross - 1) * root.gap) / NotesService.cardsAcross)
    readonly property int cardHeight: NotesService.cardHeight
    readonly property int roomWidth: NotesService.panelWidth - 2 * Theme.panelPadding
    readonly property int roomHeight: NotesService.panelHeight - 2 * Theme.panelPadding

    Component.onCompleted: root.forceActiveFocus()

    // Closing the panel leaves the note (discarding it if blank), so it
    // reopens on the deck.
    Component.onDestruction: {
        NotesService.leave()
        NotesService.showingArchived = false
    }

    // Escape goes back to the deck when the note was opened there. Opened from
    // elsewhere (a widget, a tab, the detail, a menu), the event is left to
    // the island, which closes the panel.
    Keys.onEscapePressed: event => {
        if (root.opened === "" || NotesService.direct) {
            event.accepted = false
            return
        }
        NotesService.leave()
    }

    // Same rule, for the back arrow and the buttons.
    function back(): void {
        if (NotesService.direct)
            root.closed()
        else
            NotesService.leave()
    }

    // Not `anchors.fill`: a Loader resizes what it loads, and the pages
    // declare their own size (see `roomWidth`).
    Loader {
        focus: true
        sourceComponent: root.opened === "" ? deck : editor
    }

    // ── DECK ────────────────────────────────────────────────────────────────

    Component {
        id: deck

        Item {
            id: page

            // At the room's size, not the island's: see `roomWidth`.
            width: root.roomWidth
            height: root.roomHeight

            // New first, then the deck, then the archived notes if they are
            // shown.
            readonly property var cards: [{ fresh: true }].concat(
                NotesService.showingArchived
                    ? NotesService.live.concat(NotesService.archived)
                    : NotesService.live)

            // Focus the grid with the cursor on New. Explicit: `focus: true`
            // down the chain does not reach an item inside a Loader.
            Component.onCompleted: {
                grid.currentIndex = 0
                grid.forceActiveFocus()
            }

            function openCurrent(): void {
                const card = page.cards[grid.currentIndex]
                if (!card)
                    return
                if (card.fresh)
                    NotesService.create("yellow", true)
                else
                    NotesService.open(card.key, true)
            }

            function archiveCurrent(): void {
                const card = page.cards[grid.currentIndex]
                if (card && !card.fresh && !card.archived)
                    NotesService.archive(card.key, true)
            }

            // Where a note is shown, for the mark in the card's corner.
            function placement(key: string): string {
                return DesktopService.placementOf(key)
            }

            // ── CARDS ───────────────────────────────────────────────────

            Rise {
                order: 1
                y: Theme.panelTop - Theme.panelPadding
                width: page.width
                height: page.height - y

                GridView {
                    id: grid

                    width: parent.width + root.gap
                    height: parent.height
                    clip: true
                    model: ScriptModel {
                        values: page.cards
                        objectProp: "key"
                    }
                    cellWidth: root.cardWidth + root.gap
                    cellHeight: root.cardHeight + root.gap
                    boundsBehavior: Flickable.StopAtBounds
                    currentIndex: 0

                    readonly property bool walking: grid.activeFocus

                    Keys.onLeftPressed: grid.moveCurrentIndexLeft()
                    Keys.onRightPressed: grid.moveCurrentIndexRight()
                    Keys.onDownPressed: grid.moveCurrentIndexDown()
                    Keys.onUpPressed: grid.moveCurrentIndexUp()
                    Keys.onReturnPressed: page.openCurrent()
                    Keys.onEnterPressed: page.openCurrent()
                    Keys.onSpacePressed: page.openCurrent()
                    Keys.onDeletePressed: page.archiveCurrent()

                    delegate: Item {
                        id: slot

                        required property var modelData
                        required property int index

                        readonly property var card: slot.modelData
                        readonly property bool fresh: slot.card.fresh === true
                        readonly property bool current: grid.walking && grid.currentIndex === slot.index

                        width: grid.cellWidth
                        height: grid.cellHeight

                        // New: a plain card and a plus, in the accent when the
                        // keyboard is on it, and the way to the archive.
                        Rectangle {
                            visible: slot.fresh
                            // On its own it takes the row.
                            width: page.cards.length === 1 ? page.width : root.cardWidth
                            height: root.cardHeight
                            radius: Theme.radiusMedium
                            color: slot.current ? Theme.accentTint
                                : freshMouse.containsMouse ? Theme.surfaceHoverIn(QsWindow.window)
                                : Theme.surfaceIn(QsWindow.window)
                            scale: freshMouse.pressed ? Theme.pressed : 1

                            Behavior on color { ColorAnimation { duration: Theme.durationFast } }
                            Behavior on scale { Move { duration: Theme.durationMedium } }

                            Column {
                                anchors.centerIn: parent
                                spacing: 8

                                Icon {
                                    anchors.horizontalCenter: parent.horizontalCenter
                                    name: "plus"
                                    size: Theme.iconHuge
                                    color: slot.current ? Theme.accentInk : Theme.textMuted
                                }

                                Text {
                                    anchors.horizontalCenter: parent.horizontalCenter
                                    text: Tr.t("New note")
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
                                onClicked: NotesService.create("yellow", true)
                            }

                            RoundButton {
                                anchors.right: parent.right
                                anchors.top: parent.top
                                anchors.margins: 8
                                visible: NotesService.archived.length > 0
                                size: Theme.controlSmall
                                quiet: true
                                icon: "archive"
                                active: NotesService.showingArchived
                                onClicked: {
                                    NotesService.showingArchived = !NotesService.showingArchived
                                    grid.forceActiveFocus()
                                }
                            }
                        }

                        // A note in its paper colour, ringed when the keyboard
                        // is on it, with its placement in the corner.
                        Item {
                            visible: !slot.fresh
                            width: root.cardWidth
                            height: root.cardHeight
                            opacity: slot.card.archived ? 0.5 : 1

                            // The paper steps in from the ring round it.
                            Sticky {
                                id: paper

                                anchors.fill: parent
                                anchors.margins: slot.current ? 4 : 0
                                radius: Theme.radiusMedium - anchors.margins
                                note: slot.fresh ? null : slot.card
                                bodySize: Theme.fontSizeMedium

                                Behavior on anchors.margins { Move { duration: Theme.durationMedium } }
                            }

                            Rectangle {
                                anchors.fill: parent
                                radius: Theme.radiusMedium
                                color: "transparent"
                                border.color: Theme.accentInk
                                border.width: 2
                                opacity: slot.current ? 1 : 0

                                Behavior on opacity { Fade { duration: Theme.durationFast } }
                            }

                            Icon {
                                anchors.right: parent.right
                                anchors.bottom: parent.bottom
                                anchors.margins: 12
                                visible: name !== ""
                                name: {
                                    if (slot.fresh)
                                        return ""
                                    if (slot.card.archived)
                                        return "archive"
                                    const place = page.placement(slot.card.key)
                                    return place === "grid" ? "widgets" : place !== "" ? "sidebar" : ""
                                }
                                size: Theme.iconSmall
                                color: Theme.paperInkMuted
                            }

                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: NotesService.open(slot.card.key, true)
                            }
                        }
                    }
                }
            }
        }
    }

    // ── NOTE ────────────────────────────────────────────────────────────────
    //
    // The island paints itself the note's colour and drops its padding while
    // a note is open (`DynamicIsland.paper`), so this draws no background and
    // keeps that padding inside. The title at the top between the way back and
    // what can be done with the note, the body in handwriting, and the colours
    // along the bottom.

    // The shell's round button, in the paper's ink instead of the palette's.
    component PaperButton: Item {
        id: paperButton

        property string icon: ""

        signal clicked()

        implicitWidth: Theme.controlHeight
        implicitHeight: Theme.controlHeight

        Rectangle {
            anchors.fill: parent
            radius: height / 2
            color: Qt.alpha(Theme.paperInk, paperMouse.containsMouse ? 0.16 : 0.08)
            scale: paperMouse.pressed ? Theme.pressed : 1

            Behavior on color { ColorAnimation { duration: Theme.durationFast } }
            Behavior on scale { Move { duration: Theme.durationMedium } }

            Icon {
                anchors.centerIn: parent
                name: paperButton.icon
                size: Theme.iconMedium
                color: Theme.paperInk
            }
        }

        MouseArea {
            id: paperMouse

            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: paperButton.clicked()
        }
    }

    Component {
        id: editor

        Item {
            id: sheet

            // The island's full width from the first frame, so the text does
            // not rewrap while it grows. Not `roomWidth`: the island drops its
            // padding for the paper and this sheet keeps it inside.
            width: NotesService.panelWidth
            height: NotesService.panelHeight

            readonly property string key: root.opened
            readonly property bool archived: root.note ? root.note.archived : false
            readonly property color paper: NotesService.paperOf(root.note ? root.note.tint : "yellow")

            // Set once, not bound: text goes to the service on every keystroke
            // and comes back, and a binding would move the caret to the end
            // each time. Read from the service rather than `root.note`, which
            // has not re-evaluated yet inside the change that built the sheet.
            // A new note focuses its title; one with a title, its body.
            Component.onCompleted: {
                const note = NotesService.entry(root.opened)
                heading.text = note ? note.title : ""
                writing.text = note ? note.text : ""
                writing.cursorPosition = writing.length
                if (heading.text === "")
                    heading.forceActiveFocus()
                else
                    writing.forceActiveFocus()
            }

            function toTitle(): void {
                heading.forceActiveFocus()
                heading.cursorPosition = heading.length
            }

            // The whole band above the line is the title's: a press anywhere on
            // it writes there, at the end.
            MouseArea {
                width: sheet.width
                height: Theme.panelTop + divider.y
                cursorShape: Qt.IBeamCursor
                enabled: !sheet.archived
                onPressed: sheet.toTitle()
            }

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: Theme.panelPadding
                anchors.topMargin: Theme.panelTop
                spacing: Theme.panelGap

                RowLayout {
                    Layout.fillWidth: true
                    Layout.preferredHeight: Theme.panelHeader
                    spacing: Theme.panelGap

                    PaperButton {
                        icon: "left"
                        onClicked: root.back()
                    }

                    TextInput {
                        id: heading

                        Layout.fillWidth: true
                        Layout.leftMargin: 4
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontSizeLarge
                        font.weight: Font.DemiBold
                        color: Theme.paperInk
                        clip: true
                        selectByMouse: true
                        selectionColor: Theme.paperInk
                        selectedTextColor: sheet.paper
                        enabled: !sheet.archived

                        onTextEdited: NotesService.update(sheet.key, { title: heading.text })
                        // Enter, Tab or Down moves on to the body.
                        Keys.onReturnPressed: writing.forceActiveFocus()
                        Keys.onEnterPressed: writing.forceActiveFocus()
                        Keys.onTabPressed: writing.forceActiveFocus()
                        Keys.onDownPressed: writing.forceActiveFocus()

                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            visible: heading.text === ""
                            text: Tr.t("Title")
                            font: heading.font
                            color: Theme.paperInkMuted
                        }
                    }

                    PaperButton {
                        icon: sheet.archived ? "unarchive" : "archive"
                        onClicked: {
                            NotesService.archive(sheet.key, !sheet.archived)
                            root.back()
                        }
                    }

                    PaperButton {
                        icon: "trash"
                        onClicked: {
                            const direct = NotesService.direct
                            NotesService.remove(sheet.key)
                            if (direct)
                                root.closed()
                        }
                    }
                }

                Rectangle {
                    id: divider

                    Layout.fillWidth: true
                    Layout.preferredHeight: 1
                    color: Theme.paperLine
                }

                Flickable {
                    id: scroller

                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    clip: true
                    contentWidth: width
                    contentHeight: writing.contentHeight + 8
                    boundsBehavior: Flickable.StopAtBounds

                    function follow(rectangle: rect): void {
                        if (rectangle.y < scroller.contentY)
                            scroller.contentY = rectangle.y
                        else if (rectangle.y + rectangle.height > scroller.contentY + scroller.height)
                            scroller.contentY = rectangle.y + rectangle.height - scroller.height
                    }

                    // At least the room's height, so a press anywhere below
                    // the text writes at its end.
                    TextEdit {
                        id: writing

                        width: scroller.width
                        height: Math.max(writing.contentHeight, scroller.height)
                        wrapMode: TextEdit.Wrap
                        textFormat: TextEdit.PlainText
                        font.family: Theme.fontHand
                        font.pixelSize: 21
                        color: Theme.paperInk
                        selectByMouse: true
                        selectionColor: Theme.paperInk
                        selectedTextColor: sheet.paper
                        enabled: !sheet.archived

                        onTextChanged: {
                            if (root.note && writing.text !== root.note.text)
                                NotesService.update(sheet.key, { text: writing.text })
                        }
                        onCursorRectangleChanged: scroller.follow(writing.cursorRectangle)

                        // Back to the title: Shift+Tab, or Up on the first line.
                        // Not Backspace at the start: held to clear the body, it
                        // would go on into the title.
                        Keys.onUpPressed: event => {
                            if (writing.cursorRectangle.y < writing.cursorRectangle.height)
                                sheet.toTitle()
                            else
                                event.accepted = false
                        }
                        Keys.onPressed: event => {
                            const backtab = event.key === Qt.Key_Backtab
                                || (event.key === Qt.Key_Tab && (event.modifiers & Qt.ShiftModifier))
                            if (backtab) {
                                sheet.toTitle()
                                event.accepted = true
                            }
                        }

                        Text {
                            visible: writing.text === ""
                            text: Tr.t("Write…  a line that starts [ ] is a box")
                            font: writing.font
                            color: Theme.paperInkMuted
                        }
                    }
                }

                // The colours, and when it was last written on.
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 4

                    Repeater {
                        model: NotesService.tints

                        Item {
                            id: swatch

                            required property string modelData

                            readonly property color colour: NotesService.tintColor(swatch.modelData)
                            readonly property bool current: root.note !== null && root.note.tint === swatch.modelData

                            implicitWidth: Theme.controlSmall
                            implicitHeight: Theme.controlSmall

                            Rectangle {
                                anchors.centerIn: parent
                                width: swatch.current ? 28 : 16
                                height: width
                                radius: width / 2
                                color: "transparent"
                                border.color: Theme.paperInk
                                border.width: swatch.current ? 2 : 0

                                Behavior on width { Move { duration: Theme.durationMedium } }
                            }

                            Rectangle {
                                anchors.centerIn: parent
                                width: 18
                                height: 18
                                radius: 9
                                color: swatch.colour
                            }

                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: NotesService.setTint(sheet.key, swatch.modelData)
                            }
                        }
                    }

                    Item { Layout.fillWidth: true }

                    Text {
                        Layout.rightMargin: 6
                        textFormat: Text.PlainText
                        text: root.note ? NotesService.ageOf(root.note.edited) : ""
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontSizeLabel
                        font.features: ({ "tnum": 1 })
                        color: Theme.paperInkMuted
                    }
                }
            }
        }
    }
}
