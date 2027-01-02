// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   L A U N C H E R   P A N E L                                            │
// │   launcher · apps, calculator, windows, timer, clipboard, emoji          │
// │                                                                          │
// │   github.com/andreumassanet/impasto                                      │
// │                                                                          │
// ╰──────────────────────────────────────────────────────────────────────────╯

pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Widgets

import "../../theme"
import "../../services"
import "../../components"

// Application launcher. The first character picks the mode: arithmetic, open
// windows, a countdown, the clipboard history, emoji, or the shell's own
// actions.
Item {
    id: root

    // The query lives in the service: with `launcherFits` on, the panel's
    // height depends on it, and the island needs that before the panel exists.
    readonly property var results: LauncherService.results
    readonly property var mode: LauncherService.modeFor(LauncherService.query)

    // Emoji are a grid of glyphs; every other mode is a list of rows.
    readonly property bool grid: root.mode.id === "emoji"
    readonly property var view: root.grid ? emojiGrid : resultList
    readonly property alias searchField: field.input

    // Loaded here rather than from the search, which runs inside a binding.
    onModeChanged: {
        if (root.mode.id === "emoji")
            EmojiService.load()
    }

    signal closed()

    PointerGate { id: pointer }
    // `>` lists panels as rows; picking one hands the island over.
    signal panelRequested(string panel)
    signal settingsRequested()

    // Seen, so this is where the field takes focus; otherwise the
    // window is focusable but nothing inside receives keys.
    //
    // The window list and the application index are refreshed here too. The
    // index is otherwise built once, when `LauncherService` is first touched,
    // and would miss anything installed since. Refreshing on open is cheaper
    // than watching the XDG directories; the new list lands about 50 ms later.
    //
    // The query is cleared on the way out, not on the way in: the island is sized from the
    // query a frame before this panel shows, so clearing it on open would
    // size the island for the last search and then resize it.
    Presence {
        onBegan: {
            root.searchField.forceActiveFocus()
            HyprlandService.loadClients()
            LauncherService.refresh()
            EmojiService.fresh = false
            if (root.mode.id === "emoji")
                EmojiService.load()
        }
        onEnded: {
            LauncherService.query = ""
            EmojiService.group = ""
        }
    }

    // The list wraps around at both ends. The grid stops at its edges, since
    // a line wrapped to the other end would land in a different column.
    function move(delta: int): void {
        const count = root.results.length
        if (count === 0)
            return
        if (root.grid) {
            const next = emojiGrid.currentIndex + delta
            if (next < 0 || next >= count)
                return
            emojiGrid.currentIndex = next
            emojiGrid.positionViewAtIndex(next, GridView.Contain)
            return
        }
        resultList.currentIndex = (resultList.currentIndex + delta + count) % count
        resultList.positionViewAtIndex(resultList.currentIndex, ListView.Contain)
    }

    function kindColour(kind: string): color {
        switch (kind) {
        case "calculation": return Theme.green
        case "action": return Theme.yellow
        case "timer": return Theme.indicatorTimer
        default: return Theme.accentInk
        }
    }

    // Two kinds are not handed to the service. Panels and settings go up to
    // the island. A mode switches the field to that mode and keeps the
    // launcher open. Everything else the service runs, and the launcher closes.
    function run(entry: var): void {
        if (!entry)
            return
        if (entry.kind === "panel") {
            if (entry.panel === "")
                root.settingsRequested()
            else
                root.panelRequested(entry.panel)
            return
        }
        if (entry.kind === "mode") {
            LauncherService.query = entry.sigil
            root.searchField.forceActiveFocus()
            return
        }
        LauncherService.activate(entry)
        root.closed()
    }

    // Shift or Ctrl with Enter opens a copied image in imv instead of copying
    // it; on any other row it is a plain Enter.
    function confirm(entry: var, modifiers: int): void {
        if (entry && entry.kind === "clip" && entry.file
                && (modifiers & (Qt.ShiftModifier | Qt.ControlModifier))) {
            Quickshell.execDetached(["imv", entry.file])
            root.closed()
            return
        }
        root.run(entry)
    }

    // The row to stay on when the list next changes, instead of the first.
    property int kept: -1

    // Only clipboard entries can be forgotten: they are recorded without being
    // chosen, so a mistake needs a way out. The panel stays open, since
    // deleting usually means deleting several.
    function forgetSelected(): void {
        if (root.mode.id !== "clipboard")
            return
        const entry = root.results[root.view.currentIndex]
        if (!entry)
            return
        root.kept = root.view.currentIndex
        ClipboardService.forget(entry.id)
    }

    // ── KEYS ────────────────────────────────────────────────────────────────
    //
    // Escape is handled by the island for every panel.

    function press(event: var): void {
        const lone = delta => {
            root.move(delta)
            event.accepted = true
        }
        switch (event.key) {
        case Qt.Key_Return:
        case Qt.Key_Enter:
            root.confirm(root.results[root.view.currentIndex], event.modifiers)
            event.accepted = true
            break
        case Qt.Key_Up: lone(root.grid ? -LauncherService.emojiColumns : -1); break
        case Qt.Key_Down: lone(root.grid ? LauncherService.emojiColumns : 1); break
        // In the grid the arrows move along a line; the field is a search
        // term, rarely edited in the middle.
        case Qt.Key_Left: if (root.grid) lone(-1); break
        case Qt.Key_Right: if (root.grid) lone(1); break
        // Tab steps through the emoji groups; elsewhere it does nothing.
        case Qt.Key_Tab:
        case Qt.Key_Backtab:
            if (root.grid)
                EmojiService.stepGroup(event.key === Qt.Key_Tab ? 1 : -1)
            event.accepted = true
            break
        // Shift+Delete: plain Delete edits the text, and this cannot be undone.
        case Qt.Key_Delete:
            if (event.modifiers & Qt.ShiftModifier) {
                root.forgetSelected()
                event.accepted = true
            }
            break
        }
    }

    // The query can be set from outside (a key that opens the launcher in a
    // mode). Typing breaks the `text` binding, so it is resynced here, or the
    // field would show a stale query.
    Connections {
        target: LauncherService

        function onQueryChanged(): void {
            if (field.text !== LauncherService.query)
                field.text = LauncherService.query
        }
    }

    // Rows by what they are, so a row that stays through a keystroke slides to
    // its new place instead of being drawn again.
    readonly property var keyed: root.grid ? []
        : root.results.map(entry => Object.assign({ key: `${entry.kind}:${entry.id}` }, entry))

    ColumnLayout {
        anchors.fill: parent
        anchors.topMargin: Theme.panelTop - Theme.panelPadding
        spacing: LauncherService.gap

        // ── FIELD ───────────────────────────────────────────────────────────
        //
        // Its icon is the mode's, in the accent once a sigil has changed it.
        Rise {
            order: 0
            implicitWidth: 0
            implicitHeight: 0
            Layout.fillWidth: true
            Layout.preferredHeight: LauncherService.fieldHeight

            SearchField {
                id: field

                anchors.fill: parent
                icon: root.mode.icon
                iconColor: root.mode.prefix === "" ? Theme.textMuted : Theme.accentInk
                placeholder: Tr.t("Search…")
                text: LauncherService.query
                onEdited: text => {
                    root.kept = -1
                    LauncherService.query = text
                }
                onPressed: event => root.press(event)

                // The skin tone every emoji that takes one is shown and copied
                // in. Its mark is the tone itself, on a raised hand; a click
                // steps it.
                Rectangle {
                    visible: root.mode.id === "emoji"
                    width: Theme.controlHeight
                    height: Theme.controlHeight
                    radius: height / 2
                    color: tone.containsMouse ? Theme.surfaceRaisedIn(QsWindow.window)
                        : Theme.surfaceHoverIn(QsWindow.window)

                    Behavior on color { ColorAnimation { duration: Theme.durationFast } }

                    Text {
                        anchors.centerIn: parent
                        textFormat: Text.PlainText
                        text: EmojiService.toneMarks[EmojiService.tone]
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontSizeLarge
                    }

                    MouseArea {
                        id: tone

                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: EmojiService.stepTone()
                    }
                }
            }
        }

        // ── GROUPS ──────────────────────────────────────────────────────────
        //
        // The emoji mode's nine groups and the recent picks, each marked by an
        // emoji and nothing else. Tab steps through them.
        Rise {
            order: 1
            implicitWidth: 0
            implicitHeight: 0
            Layout.fillWidth: true
            Layout.preferredHeight: LauncherService.stripHeight
            visible: LauncherService.showsStrip

            Rectangle {
                id: strip

                readonly property real cell: (width - 6) / Math.max(1, EmojiService.groups.length)
                readonly property int chosen: Math.max(0, EmojiService.groups.findIndex(group => group.id === EmojiService.group))

                anchors.fill: parent
                radius: height / 2
                color: Theme.surfaceIn(QsWindow.window)

                Rectangle {
                    x: 3 + strip.chosen * strip.cell
                    y: 3
                    width: strip.cell
                    height: parent.height - 6
                    radius: height / 2
                    color: Theme.surfaceRaisedIn(QsWindow.window)

                    Behavior on x { Move {} }
                }

                Repeater {
                    model: EmojiService.groups

                    delegate: Item {
                        id: group

                        required property var modelData
                        required property int index

                        x: 3 + group.index * strip.cell
                        width: strip.cell
                        height: strip.height

                        Text {
                            anchors.centerIn: parent
                            textFormat: Text.PlainText
                            text: group.modelData.mark
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.fontSizeLarge
                            opacity: strip.chosen === group.index || groupMouse.containsMouse ? 1 : 0.6

                            Behavior on opacity { Fade {} }
                        }

                        MouseArea {
                            id: groupMouse

                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                EmojiService.group = group.modelData.id
                                root.searchField.forceActiveFocus()
                            }
                        }
                    }
                }
            }
        }

        Rise {
            order: 2
            implicitWidth: 0
            implicitHeight: 0
            Layout.fillWidth: true
            Layout.fillHeight: true

            // Explicit empty state. In a sigil mode, usually only the sigil
            // has been typed so far.
            Text {
                x: Theme.rowPadding
                width: parent.width - 2 * x
                height: LauncherService.rowHeight
                verticalAlignment: Text.AlignVCenter
                visible: root.results.length === 0 && LauncherService.query !== ""
                textFormat: Text.PlainText
                text: root.mode.empty
                wrapMode: Text.WordWrap
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSizeSmall
                color: Theme.textMuted
            }

            // ── EMOJI ───────────────────────────────────────────────────────
            //
            // The glyphs alone, as many to a line as fit; the name is only
            // searched.
            GridView {
                id: emojiGrid

                anchors.fill: parent
                visible: root.grid
                clip: true
                cellWidth: width / LauncherService.emojiColumns
                cellHeight: LauncherService.emojiCell
                model: ScriptModel {
                    values: root.grid ? root.results : []

                    onValuesChanged: {
                        emojiGrid.forceLayout()
                        emojiGrid.currentIndex = 0
                        emojiGrid.positionViewAtBeginning()
                    }
                }
                boundsBehavior: Flickable.StopAtBounds
                currentIndex: 0
                highlightFollowsCurrentItem: false
                highlight: Rectangle {
                    readonly property int at: Math.max(0, emojiGrid.currentIndex)

                    visible: emojiGrid.count > 0
                    x: (at % LauncherService.emojiColumns) * emojiGrid.cellWidth
                    y: Math.floor(at / LauncherService.emojiColumns) * emojiGrid.cellHeight
                    width: emojiGrid.cellWidth
                    height: emojiGrid.cellHeight
                    radius: Theme.radiusSmall
                    color: Theme.accentTint

                    Behavior on x { Move { duration: Theme.durationMedium } }
                    Behavior on y { Move { duration: Theme.durationMedium } }
                }

                delegate: Item {
                    id: cell

                    required property var modelData
                    required property int index

                    width: emojiGrid.cellWidth
                    height: emojiGrid.cellHeight

                    Text {
                        anchors.centerIn: parent
                        textFormat: Text.PlainText
                        text: cell.modelData.glyph ?? ""
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.iconHuge
                    }

                    MouseArea {
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onPositionChanged: event => {
                            if (pointer.moved(cell, event))
                                emojiGrid.currentIndex = cell.index
                        }
                        onClicked: root.run(cell.modelData)
                    }
                }
            }

            // ── RESULTS ─────────────────────────────────────────────────────

            ListView {
                id: resultList

                anchors.fill: parent
                anchors.rightMargin: letterStrip.visible ? letterStrip.width + 6 : 0
                visible: !root.grid
                clip: true
                model: ScriptModel {
                    objectProp: "key"
                    values: root.keyed

                    // Back to the top once the rows have landed, not when the list
                    // changes: a row inserted above the selection would shift it.
                    // Something is always selected, so Enter always runs a result.
                    // An entry forgotten hands the selection to the next one.
                    onValuesChanged: {
                        resultList.forceLayout()
                        const at = Math.max(0, Math.min(root.kept, resultList.count - 1))
                        root.kept = -1
                        resultList.currentIndex = at
                        if (at === 0)
                            resultList.positionViewAtBeginning()
                        else
                            resultList.positionViewAtIndex(at, ListView.Contain)
                    }
                }
                boundsBehavior: Flickable.StopAtBounds
                currentIndex: 0

                add: Transition { Fade { property: "opacity"; from: 0; to: 1; duration: Theme.durationFast } }
                remove: Transition { Fade { property: "opacity"; to: 0; duration: Theme.durationFast } }
                move: Transition {
                    Move { property: "y" }
                    Fade { property: "opacity"; to: 1 }
                }
                displaced: Transition {
                    Move { property: "y" }
                    Fade { property: "opacity"; to: 1 }
                }

                // One highlight under the rows, sliding to the chosen one, with
                // the key that runs it.
                highlightFollowsCurrentItem: false
                highlight: Rectangle {
                    visible: resultList.count > 0
                    y: Math.max(0, resultList.currentIndex) * LauncherService.rowHeight
                    width: resultList.width
                    height: LauncherService.rowHeight
                    radius: Theme.radiusMedium
                    color: Theme.accentTint

                    Behavior on y { Move {} }

                    Rectangle {
                        anchors.right: parent.right
                        anchors.rightMargin: 14
                        anchors.verticalCenter: parent.verticalCenter
                        width: 34
                        height: 28
                        radius: Theme.radiusCap
                        color: Theme.accentTintHigh

                        Icon {
                            anchors.centerIn: parent
                            name: "return"
                            size: Theme.iconBar
                            color: Theme.accentInk
                        }
                    }
                }

                delegate: Item {
                    id: row

                    required property var modelData
                    required property int index

                    // Pointer and keyboard share one selection, so Enter always
                    // runs what is lit.
                    readonly property bool selected: resultList.currentIndex === row.index

                    width: resultList.width
                    height: LauncherService.rowHeight

                    // Applications and copied images are pictures; the other
                    // kinds get an icon on a disc.
                    Item {
                        id: badge

                        readonly property bool isApp: row.modelData.kind === "app"
                        readonly property string iconSource: badge.isApp && row.modelData.icon
                            ? Theme.appIcon(row.modelData.icon) : ""

                        // Copied images show a thumbnail: two screenshots often
                        // share a name and a size.
                        readonly property string picture: row.modelData.picture ?? ""

                        x: 12
                        anchors.verticalCenter: parent.verticalCenter
                        width: 36
                        height: 36

                        Image {
                            id: appIcon

                            anchors.fill: parent
                            source: badge.iconSource
                            visible: badge.iconSource !== "" && status === Image.Ready
                            sourceSize.width: 72
                            sourceSize.height: 72
                            asynchronous: true
                        }

                        // ClippingRectangle rather than `clip`, which is
                        // rectangular and would square off the corners.
                        ClippingRectangle {
                            anchors.fill: parent
                            visible: badge.picture !== "" && thumbnail.status === Image.Ready
                            radius: width * Theme.pictureCorner
                            color: Theme.surfaceHoverIn(QsWindow.window)

                            Image {
                                id: thumbnail

                                anchors.fill: parent
                                source: badge.picture
                                fillMode: Image.PreserveAspectCrop
                                asynchronous: true
                                sourceSize.width: 72
                                sourceSize.height: 72
                            }
                        }

                        Rectangle {
                            anchors.fill: parent
                            visible: !appIcon.visible && badge.picture === ""
                            radius: width / 2
                            color: row.selected ? Theme.accentTintHigh : Theme.surfaceIn(QsWindow.window)

                            Behavior on color { ColorAnimation { duration: Theme.durationFast } }

                            Icon {
                                anchors.centerIn: parent
                                name: badge.isApp ? "widgets" : (row.modelData.icon ?? "")
                                size: Theme.iconMedium
                                color: root.kindColour(row.modelData.kind)
                            }
                        }
                    }

                    Column {
                        anchors.left: badge.right
                        anchors.leftMargin: Theme.rowGap
                        anchors.right: marks.left
                        anchors.rightMargin: Theme.rowGap
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 1

                        Text {
                            width: parent.width
                            textFormat: Text.PlainText
                            text: row.modelData.name
                            elide: Text.ElideRight
                            font.family: Theme.fontFamily
                            font.pixelSize: row.modelData.kind === "calculation"
                                ? Theme.fontSizeLarge : Theme.fontSizeRegular
                            font.weight: row.selected ? Font.DemiBold : Font.Medium
                            color: Theme.text
                        }

                        Text {
                            width: parent.width
                            textFormat: Text.PlainText
                            text: row.modelData.subtitle ?? ""
                            visible: text !== ""
                            elide: Text.ElideRight
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.fontSizeSmall
                            color: row.selected ? Theme.accentInk : Theme.textMuted
                        }
                    }

                    // What the row is marked with, stepping aside for the key
                    // on the highlight.
                    Row {
                        id: marks

                        // The distance from the edge moves, never the place: the
                        // row is as wide as an island still growing.
                        property real inset: row.selected ? 58 : 18

                        x: parent.width - width - marks.inset
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 8

                        Behavior on inset { Move { duration: Theme.durationMedium } }

                        // A mode row shows its sigil as a key, so it also
                        // teaches the shortcut.
                        KeyCap {
                            anchors.verticalCenter: parent.verticalCenter
                            visible: label !== ""
                            label: row.modelData.sigil ?? ""
                            ground: row.selected ? Theme.accentTintHigh : Theme.surfaceHoverIn(QsWindow.window)
                            ink: Theme.accentInk
                        }
                    }

                    MouseArea {
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onPositionChanged: event => {
                            if (pointer.moved(row, event))
                                resultList.currentIndex = row.index
                        }
                        onClicked: mouse => root.confirm(row.modelData, mouse.modifiers)
                    }
                }
            }

            // The phone book's A–Z, with the letter of the lit row large in
            // the accent. A press jumps to the first application under it.
            Column {
                id: letterStrip

                readonly property string current: resultList.currentIndex >= 0
                    && resultList.currentIndex < root.results.length
                    ? LauncherService.letterOf(root.results[resultList.currentIndex].name) : ""
                readonly property real cell: LauncherService.letters.length > 0
                    ? Math.min(Theme.fontSizeRegular + 4, height / LauncherService.letters.length) : 0

                anchors.right: parent.right
                anchors.top: parent.top
                anchors.bottom: parent.bottom
                width: Theme.fontSizeRegular + 6
                visible: LauncherService.indexed && root.mode.id === "apps"

                Repeater {
                    model: LauncherService.letters

                    Text {
                        id: letter

                        required property var modelData
                        readonly property bool lit: letterStrip.current === letter.modelData.letter

                        width: letterStrip.width
                        height: letterStrip.cell
                        horizontalAlignment: Text.AlignHCenter
                        verticalAlignment: Text.AlignVCenter
                        textFormat: Text.PlainText
                        text: letter.modelData.letter
                        font.family: Theme.fontFamily
                        font.pixelSize: letter.lit ? Theme.fontSizeLarge : Theme.fontSizeLabel
                        font.weight: letter.lit ? Font.DemiBold : Font.Medium
                        color: letter.lit ? Theme.accentInk
                            : press.containsMouse ? Theme.text : Theme.textMuted

                        Behavior on font.pixelSize { Fade { duration: Theme.durationFast } }

                        MouseArea {
                            id: press

                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                resultList.currentIndex = letter.modelData.index
                                resultList.positionViewAtIndex(letter.modelData.index, ListView.Beginning)
                            }
                        }
                    }
                }
            }
        }
    }
}
