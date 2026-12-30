// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   P O I N T E R   G A T E                                                │
// │   whether the pointer moved, or only what is under it                    │
// │                                                                          │
// │   github.com/andreumassanet/impasto                                      │
// │                                                                          │
// ╰──────────────────────────────────────────────────────────────────────────╯

import QtQuick

// A list that opens, grows or scrolls under a resting pointer sends its rows
// the same events as a pointer crossing them. One per list: a row asks
// `moved` before it takes the selection. The first position only says where
// the pointer rests.
QtObject {
    id: root

    property real lastX: NaN
    property real lastY: NaN

    function moved(item: Item, event: var): bool {
        const at = item.mapToItem(null, event.x, event.y)
        if (isNaN(root.lastX)) {
            root.lastX = at.x
            root.lastY = at.y
            return false
        }
        if (Math.abs(at.x - root.lastX) + Math.abs(at.y - root.lastY) < 2)
            return false
        root.lastX = at.x
        root.lastY = at.y
        return true
    }
}
