// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   S E S S I O N   P A N E L                                              │
// │   session menu · lock, suspend, log out, reboot, shut down               │
// │                                                                          │
// │   github.com/andreumassanet/impasto                                      │
// │                                                                          │
// ╰──────────────────────────────────────────────────────────────────────────╯

import QtQuick
import Quickshell

import "../../theme"
import "../../services"
import "../../components"

// The session menu. The same actions (`SessionService.actions`) and the same
// two-press guard as the control centre's power row, in a larger,
// keyboard-first layout: arrows move, Enter commits, and the pointer drives
// the same selection.
FocusScope {
    id: root

    signal closed()

    PointerGate { id: pointer }

    property int selected: 0
    property string armed: ""

    // Focus on open, or the arrows go to whatever had the keyboard before.
    Presence {
        onBegan: root.forceActiveFocus()
        onEnded: {
            root.armed = ""
            root.selected = 0
        }
    }

    readonly property Timer disarm: Timer {
        interval: 3000
        onTriggered: root.armed = ""
    }

    function move(delta: int): void {
        const count = SessionService.actions.length
        root.selected = (root.selected + delta + count) % count
        // Moving away from an armed action disarms it: the confirmation is
        // for that button, not for wherever the cursor ends up next.
        root.armed = ""
    }

    // Destructive actions arm on the first press and run on the second, from
    // the keyboard as from the pointer.
    function activate(action: var): void {
        if (!action)
            return
        if (!action.destructive || root.armed === action.id) {
            root.armed = ""
            root.disarm.stop()
            // Close first, then act: `lock` captures the screen before
            // covering it, and anything still open would end up in the
            // picture.
            root.closed()
            SessionService.run(action.id)
            return
        }
        root.armed = action.id
        root.disarm.restart()
    }

    Keys.onLeftPressed: root.move(-1)
    Keys.onRightPressed: root.move(1)
    Keys.onReturnPressed: root.activate(SessionService.actions[root.selected])
    Keys.onEnterPressed: root.activate(SessionService.actions[root.selected])
    // Tab moves too, and 1 to 5 pick an action at once (a destructive one
    // still asks).
    Keys.onTabPressed: root.move(1)
    Keys.onBacktabPressed: root.move(-1)
    Keys.onPressed: event => {
        if (event.key >= Qt.Key_1 && event.key < Qt.Key_1 + SessionService.actions.length) {
            root.selected = event.key - Qt.Key_1
            root.activate(SessionService.actions[root.selected])
            event.accepted = true
        }
    }

    // Squares, and the selected one opened out with its name. An action asked
    // twice turns red there and asks in words.
    Row {
        id: tiles

        readonly property int closed: root.height - y
        readonly property int opened: width
            - (SessionService.actions.length - 1) * (tiles.closed + Theme.panelGap)

        y: Theme.panelTop - Theme.panelPadding
        width: parent.width
        spacing: Theme.panelGap

        Repeater {
            model: SessionService.actions

            Rise {
                id: tile

                required property var modelData
                required property int index

                readonly property bool isSelected: root.selected === tile.index
                readonly property bool isArmed: root.armed === tile.modelData.id

                // The way from closed to open. What one gains another gives
                // up, so the row keeps its width and the pointer its tile.
                property real share: tile.isSelected ? 1 : 0
                Behavior on share { Move { duration: Theme.durationMedium } }

                order: tile.index
                width: tiles.closed + (tiles.opened - tiles.closed) * tile.share
                height: tiles.closed

                Rectangle {
                    anchors.fill: parent
                    radius: Theme.radiusMedium
                    color: tile.isArmed ? Theme.redFill
                        : tile.isSelected ? Theme.accentFill
                        : Theme.surfaceIn(QsWindow.window)
                    scale: mouse.pressed ? Theme.pressed : 1
                    clip: true

                    Behavior on scale { Move { duration: Theme.durationMedium } }
                    Behavior on color { ColorAnimation { duration: Theme.durationFast } }

                    Icon {
                        id: mark

                        x: (parent.width - width - tile.share * (name.width + name.gap)) / 2
                        anchors.verticalCenter: parent.verticalCenter
                        name: tile.modelData.icon
                        size: Theme.iconHuge
                        active: tile.isSelected
                        color: tile.isSelected ? Theme.accentOn : Theme.text
                    }

                    Text {
                        id: name

                        readonly property int gap: 10

                        x: mark.x + mark.width + name.gap
                        anchors.verticalCenter: parent.verticalCenter
                        width: Math.min(implicitWidth, tiles.opened - mark.width - name.gap - 2 * 14)
                        textFormat: Text.PlainText
                        text: tile.isArmed ? Tr.t("%1?").arg(Tr.t(tile.modelData.label)) : Tr.t(tile.modelData.label)
                        elide: Text.ElideRight
                        opacity: tile.share
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontSizeRegular
                        font.weight: Font.DemiBold
                        color: Theme.accentOn
                    }
                }

                // The pointer drives the same selection as the arrows.
                MouseArea {
                    id: mouse

                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onPositionChanged: event => {
                        if (pointer.moved(tile, event) && root.selected !== tile.index)
                            root.move(tile.index - root.selected)
                    }
                    onClicked: {
                        root.selected = tile.index
                        root.activate(tile.modelData)
                    }
                }
            }
        }
    }
}
