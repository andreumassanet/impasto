// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   E D G E   G R I P                                                      │
// │   the handle that makes the control centre wider or narrower             │
// │                                                                          │
// │   github.com/andreumassanet/impasto                                      │
// │                                                                          │
// ╰──────────────────────────────────────────────────────────────────────────╯

import QtQuick

import "../../../theme"
import "../../../services"
import "../../../components"

// In the panel's margin while it is arranged, on either side and at the foot.
// The island is centred, so half of the width it is pulled to is the distance
// to the middle (`ControlsService.pull`); its top stays where it is, so the
// foot is as far as the pointer (`pullRows`).
Item {
    id: root

    required property Item board
    property bool foot: false

    readonly property int thickness: pull.containsMouse || pull.pressed ? 6 : 4

    width: root.foot ? 120 : Theme.panelPadding
    height: root.foot ? Theme.panelPadding : 120

    Rectangle {
        anchors.centerIn: parent
        width: root.foot ? 56 : root.thickness
        height: root.foot ? root.thickness : 56
        radius: Math.min(width, height) / 2
        color: pull.containsMouse || pull.pressed ? Theme.accentInk : Theme.textFaint

        Behavior on width { Fade { duration: Theme.durationFast } }
        Behavior on height { Fade { duration: Theme.durationFast } }
        Behavior on color { ColorAnimation { duration: Theme.durationFast } }
    }

    // A MouseArea and not a DragHandler: it holds the pointer from the press,
    // and the grip is narrower than the first step of a fast pull.
    MouseArea {
        id: pull

        anchors.fill: parent
        hoverEnabled: true
        preventStealing: true
        cursorShape: root.foot ? Qt.SizeVerCursor : Qt.SizeHorCursor

        onPressed: ControlsService.beginPull()
        onReleased: ControlsService.endPull()
        onCanceled: ControlsService.endPull()
        onPositionChanged: event => {
            if (!pull.pressed)
                return
            if (root.foot) {
                const depth = pull.mapToItem(null, 0, event.y).y - root.board.mapToItem(null, 0, 0).y
                    - Theme.panelPadding / 2
                ControlsService.pullRows(Math.round((depth + Theme.centreGutter) / Theme.centreStrideY))
                return
            }
            const middle = root.board.mapToItem(null, root.board.width / 2, 0).x
            const half = Math.abs(pull.mapToItem(null, event.x, 0).x - middle) - Theme.panelPadding / 2
            ControlsService.pull(Math.round((2 * half + Theme.centreGutter) / Theme.centreStrideX))
        }
    }
}
