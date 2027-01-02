// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   K E Y S   W I N D O W                                                  │
// │   every key in cards, in a window of its own                             │
// │                                                                          │
// │   github.com/andreumassanet/impasto                                      │
// │                                                                          │
// ╰──────────────────────────────────────────────────────────────────────────╯

pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell

import "../../theme"
import "../../components"
import "../../services"

// The key sheet as a window, beside the island's `KeysPanel`: every group of
// keys in its own card, stacked in columns. Type to filter; the first Escape
// clears the filter, the next closes it. A regular toplevel like settings, so
// Hyprland closes, floats and tiles it like any other; `windowrules.lua`
// floats and sizes it, matched on the title.
FloatingWindow {
    id: root

    CornerGuard {}

    // Kept in sync with `visible` both ways, so closing the window from the
    // compositor resets it and it can be opened again.
    property bool shown: false

    function toggle(): void { root.shown = !root.shown }

    property string filter: ""

    readonly property int columnCount: 3

    readonly property var groups: ShortcutService.sheetGroups(root.filter)

    // Masonry: each group goes to the column with the fewest rows so far.
    readonly property var columns: {
        const columns = Array.from({ length: root.columnCount }, () => ({ groups: [], rows: 0 }))
        for (const group of root.groups) {
            const shortest = columns.reduce((best, column) => column.rows < best.rows ? column : best)
            shortest.groups.push(group)
            shortest.rows += group.rows.length + 2
        }
        return columns.map(column => column.groups)
    }

    // Matched by the window rule in `windowrules.lua`.
    title: "Keys"

    implicitWidth: 1240
    implicitHeight: 820

    color: Theme.island
    visible: root.shown

    onVisibleChanged: {
        if (root.visible) {
            HyprlandService.loadBinds()
            field.text = ""
            root.filter = ""
            field.input.forceActiveFocus()
        } else if (root.shown) {
            root.shown = false
        }
    }

    Item {
        anchors.fill: parent

        ColumnLayout {
            id: column

            anchors.fill: parent
            anchors.margins: Theme.panelPadding + Theme.panelGap
            spacing: Theme.rowGap

            RowLayout {
                Layout.fillWidth: true
                spacing: Theme.rowGap

                Text {
                    Layout.leftMargin: 6
                    text: Tr.t("Keys")
                    font.family: Theme.fontDisplay
                    font.pixelSize: Theme.fontSizeTitle
                    font.weight: Font.DemiBold
                    color: Theme.text
                }

                // impasto's keys and the user's own, when there are any of
                // the second.
                SegmentedControl {
                    visible: ShortcutService.sheetTabbed
                    onCard: false
                    options: ShortcutService.sheetTabs
                    current: ShortcutService.sheetTab
                    onSelected: id => ShortcutService.sheetTab = id
                }

                Item { Layout.fillWidth: true }

                SearchField {
                    id: field

                    Layout.preferredWidth: 360
                    Layout.preferredHeight: 48
                    placeholder: Tr.t("Find a key, or what it does…")
                    onEdited: text => root.filter = text
                    // The first Escape clears the filter, the next closes.
                    onPressed: event => {
                        if (event.key !== Qt.Key_Escape)
                            return
                        event.accepted = true
                        if (root.filter === "") {
                            root.shown = false
                        } else {
                            field.text = ""
                            root.filter = ""
                        }
                    }
                }
            }

            Flickable {
                Layout.fillWidth: true
                Layout.fillHeight: true
                contentHeight: columnsRow.implicitHeight
                clip: true
                boundsBehavior: Flickable.StopAtBounds

                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    y: parent.height / 3
                    visible: root.groups.length === 0
                    textFormat: Text.PlainText
                    text: HyprlandService.binds.length === 0 ? Tr.t("Reading the keys…") : Tr.t("No key does that.")
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSizeRegular
                    color: Theme.textMuted
                }

                Row {
                    id: columnsRow

                    width: parent.width
                    spacing: Theme.panelGap

                    Repeater {
                        model: root.columns

                        Column {
                            id: stack

                            required property var modelData

                            width: (columnsRow.width - (root.columnCount - 1) * columnsRow.spacing) / root.columnCount
                            spacing: Theme.panelGap

                            Repeater {
                                model: stack.modelData

                                Card {
                                    id: card

                                    required property var modelData

                                    width: stack.width
                                    height: cardColumn.implicitHeight + 2 * card.padding

                                    ColumnLayout {
                                        id: cardColumn

                                        width: parent.width
                                        spacing: 10

                                        Text {
                                            Layout.bottomMargin: 2
                                            textFormat: Text.PlainText
                                            text: Tr.t(card.modelData.name)
                                            font.family: Theme.fontFamily
                                            font.pixelSize: Theme.fontSizeSmall
                                            font.weight: Font.DemiBold
                                            color: Theme.textMuted
                                        }

                                        Repeater {
                                            model: card.modelData.rows

                                            RowLayout {
                                                id: keyRow

                                                required property var modelData

                                                Layout.fillWidth: true
                                                spacing: Theme.rowGap

                                                Text {
                                                    Layout.fillWidth: true
                                                    textFormat: Text.PlainText
                                                    text: keyRow.modelData.action
                                                    wrapMode: Text.WordWrap
                                                    font.family: Theme.fontFamily
                                                    font.pixelSize: Theme.fontSizeRegular
                                                    font.weight: Font.Medium
                                                    color: Theme.text
                                                }

                                                KeyChords {
                                                    chords: keyRow.modelData.chords
                                                    stacked: true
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
}
