// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   K E Y S   P A N E L                                                    │
// │   keybinding cheat sheet                                                 │
// │                                                                          │
// │   github.com/andreumassanet/impasto                                      │
// │                                                                          │
// ╰──────────────────────────────────────────────────────────────────────────╯

pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell

import "../../theme"
import "../../services"
import "../../components"

// A read-only sheet of key bindings: one field over one list, grouped, the
// action on the left and the keys as caps on the right. The field narrows the
// list by action, group or key. Rebinding happens in the settings window.
//
// Built from `ShortcutService.sheet` (the compositor's bind list, grouped).
ColumnLayout {
    id: root

    signal closed()

    spacing: Theme.panelGap

    readonly property var entries: ShortcutService.sheetFind(field.text)

    // The first rows are up, and the rest can follow.
    property bool built: false

    // Reloaded on open, so rebinds made since startup show up.
    Component.onCompleted: {
        Qt.callLater(() => root.built = true)
        HyprlandService.loadBinds()
        field.input.forceActiveFocus()
    }

    function heightOf(entry: var): int {
        return entry.heading ? ShortcutService.sheetHeadingHeight : ShortcutService.sheetRowHeight
    }

    // Nothing on the sheet is pressed, so the arrows scroll rather than select.
    function scroll(pixels: real): void {
        const bottom = Math.max(0, list.contentHeight - list.height)
        list.contentY = Math.max(0, Math.min(bottom, list.contentY + pixels))
    }

    function press(event: var): void {
        switch (event.key) {
        case Qt.Key_Up: root.scroll(-ShortcutService.sheetRowHeight); break
        case Qt.Key_Down: root.scroll(ShortcutService.sheetRowHeight); break
        case Qt.Key_PageUp: root.scroll(-list.height * 0.8); break
        case Qt.Key_PageDown: root.scroll(list.height * 0.8); break
        default: return
        }
        event.accepted = true
    }

    // ── FIELD ───────────────────────────────────────────────────────────────

    Rise {
        order: 0
        implicitWidth: 0
        implicitHeight: 0
        Layout.topMargin: Theme.panelTop - Theme.panelPadding
        Layout.fillWidth: true
        Layout.preferredHeight: ShortcutService.sheetFieldHeight

        SearchField {
            id: field

            anchors.fill: parent
            placeholder: Tr.t("Find a key, or what it does…")
            onTextChanged: list.contentY = 0
            onPressed: event => root.press(event)
        }
    }

    // impasto's keys and the user's own, when there are any of the second.
    SegmentedControl {
        visible: ShortcutService.sheetTabbed
        Layout.fillWidth: true
        stretch: true
        onCard: false
        options: ShortcutService.sheetTabs
        current: ShortcutService.sheetTab
        onSelected: id => {
            ShortcutService.sheetTab = id
            list.contentY = 0
        }
    }

    // ── LIST ────────────────────────────────────────────────────────────────

    Rise {
        order: 1
        implicitWidth: 0
        implicitHeight: 0
        Layout.fillWidth: true
        Layout.fillHeight: true

        Text {
            anchors.centerIn: parent
            visible: root.entries.length === 0
            textFormat: Text.PlainText
            text: HyprlandService.binds.length === 0 ? Tr.t("Reading the keys…") : Tr.t("No key does that.")
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSizeRegular
            color: Theme.textMuted
        }

        // A plain column, since every row's height is known. In runs of a few
        // rows, each built on its own after the first, so the panel shows
        // without waiting for what is below the fold.
        Flickable {
            id: list

            readonly property int run: 16

            anchors.fill: parent
            clip: true
            contentHeight: column.height
            boundsBehavior: Flickable.StopAtBounds

            Column {
                id: column

                width: list.width
                spacing: Theme.joinGap

                Repeater {
                    model: root.built ? Math.ceil(root.entries.length / list.run)
                        : Math.min(1, root.entries.length)

                    Loader {
                        id: stretch

                        required property int index

                        readonly property var entries: root.entries.slice(
                            stretch.index * list.run, (stretch.index + 1) * list.run)

                        asynchronous: stretch.index > 0
                        width: column.width
                        height: stretch.entries.reduce((sum, entry) => sum + root.heightOf(entry), 0)
                            + Math.max(0, stretch.entries.length - 1) * Theme.joinGap

                        sourceComponent: Column {
                            spacing: Theme.joinGap

                            Repeater {
                                model: ScriptModel {
                                    values: stretch.entries
                                }

                                Loader {
                                    id: entry

                                    required property var modelData

                                    width: column.width
                                    height: root.heightOf(entry.modelData)
                                    sourceComponent: entry.modelData.heading ? heading : line

                                    Component {
                                        id: heading

                                        Item {
                                            Text {
                                                x: 6
                                                anchors.bottom: parent.bottom
                                                anchors.bottomMargin: 8
                                                textFormat: Text.PlainText
                                                text: Tr.t(entry.modelData.name)
                                                font.family: Theme.fontFamily
                                                font.pixelSize: Theme.fontSizeSmall
                                                font.weight: Font.DemiBold
                                                color: Theme.textMuted
                                            }
                                        }
                                    }

                                    Component {
                                        id: line

                                        JoinedRow {
                                            interactive: false
                                            first: entry.modelData.first
                                            last: entry.modelData.last
                                            title: entry.modelData.action

                                            KeyChords {
                                                anchors.verticalCenter: parent.verticalCenter
                                                chords: entry.modelData.chords
                                            }
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
