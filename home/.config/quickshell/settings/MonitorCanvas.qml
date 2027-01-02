// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   M O N I T O R   C A N V A S                                            │
// │   the screens to scale · dragged into place, snapped to each other       │
// │                                                                          │
// │   github.com/andreumassanet/impasto                                      │
// │                                                                          │
// ╰──────────────────────────────────────────────────────────────────────────╯

pragma ComponentBehavior: Bound

import QtQuick

import "../theme"
import "../services"
import "../components"

// The compositor's coordinate space, scaled to fit. Screens are dragged into
// place and, on release, snap to the nearest edge of another screen within
// reach, so a free drag never leaves a one-pixel gap or an overlap. Snapping
// only on release keeps the plate from jumping under the pointer.
Item {
    id: root

    // `MonitorService.monitors`, or a subset of it.
    property var monitors: []
    property string selected: ""

    signal picked(string description)
    // The whole arrangement as { description: { x, y } }: normalising after
    // a move can shift every screen, not just the one dragged.
    signal arranged(var positions)

    // Disabled screens report zero geometry; the section lists them below.
    readonly property var lit: root.monitors.filter(m => !m.disabled)

    // What a screen takes up in that space. Its width and height are its
    // mode's, in pixels and upright; positions are after scale and rotation.
    function sizeOf(monitor: var): size {
        const scale = monitor.scale > 0 ? monitor.scale : 1
        const turned = (monitor.transform ?? 0) % 2 === 1
        return Qt.size(Math.round((turned ? monitor.height : monitor.width) / scale),
            Math.round((turned ? monitor.width : monitor.height) / scale))
    }

    readonly property int spanX: root.lit.reduce((far, m) => Math.max(far, m.x + root.sizeOf(m).width), 1)
    readonly property int spanY: root.lit.reduce((far, m) => Math.max(far, m.y + root.sizeOf(m).height), 1)

    // ── FIT ─────────────────────────────────────────────────────────────────
    //
    // The span is fitted with a margin and the arrangement centred in it, so
    // a screen can be dropped left of or above all the others. 1.6 leaves 30%
    // of the span free on each side.
    readonly property real slack: 1.6

    readonly property real factor: Math.min(
        (width - 2 * padding) / (root.spanX * root.slack),
        (height - 2 * padding) / (root.spanY * root.slack))

    readonly property int padding: 26

    // Where the origin of the compositor's space sits on the canvas.
    readonly property real originX:
        (width - 2 * padding - root.spanX * root.factor) / 2
    readonly property real originY:
        (height - 2 * padding - root.spanY * root.factor) / 2

    // Snap distance in compositor pixels, derived from a fixed 80 px on the
    // canvas so it feels the same at any scale.
    readonly property int reach: Math.round(80 / Math.max(root.factor, 0.0001))

    // Where a screen dropped at (x, y) snaps to. Each axis is decided on its
    // own, against four candidates per other screen: butted against either
    // side, or aligned with either edge. The nearest within `reach` wins.
    function settle(description: string, wantedX: real, wantedY: real): var {
        const me = root.lit.find(m => m.description === description)
        if (!me)
            return { x: Math.round(wantedX), y: Math.round(wantedY) }

        const mine = root.sizeOf(me)
        let x = Math.round(wantedX)
        let y = Math.round(wantedY)
        let nearestX = root.reach
        let nearestY = root.reach

        for (const other of root.lit) {
            if (other.description === description)
                continue

            const theirs = root.sizeOf(other)
            for (const candidate of [other.x - mine.width, other.x + theirs.width,
                                     other.x, other.x + theirs.width - mine.width]) {
                const gap = Math.abs(candidate - wantedX)
                if (gap < nearestX) {
                    nearestX = gap
                    x = candidate
                }
            }

            for (const candidate of [other.y - mine.height, other.y + theirs.height,
                                     other.y, other.y + theirs.height - mine.height]) {
                const gap = Math.abs(candidate - wantedY)
                if (gap < nearestY) {
                    nearestY = gap
                    y = candidate
                }
            }
        }

        return { x: x, y: y }
    }

    // Every screen's position after the drop, shifted so the layout's top-left
    // is (0, 0). Hyprland accepts negative coordinates; normalising keeps the
    // same arrangement at the same numbers.
    function arrangementWith(description: string, at: var): var {
        const places = ({})
        for (const m of root.lit)
            places[m.description] = m.description === description
                ? { x: at.x, y: at.y }
                : { x: m.x, y: m.y }

        let leftmost = Infinity
        let topmost = Infinity
        for (const key in places) {
            leftmost = Math.min(leftmost, places[key].x)
            topmost = Math.min(topmost, places[key].y)
        }
        for (const key in places) {
            places[key].x -= leftmost
            places[key].y -= topmost
        }
        return places
    }

    // A well in the group's card.
    Rectangle {
        anchors.fill: parent
        radius: Theme.radiusMedium - 6
        color: Theme.island
    }

    Item {
        id: field

        x: root.padding
        y: root.padding
        width: parent.width - 2 * root.padding
        height: parent.height - 2 * root.padding

        Repeater {
            model: root.lit

            Rectangle {
                id: plate

                required property var modelData

                readonly property bool chosen:
                    plate.modelData.description === root.selected
                readonly property size space: root.sizeOf(plate.modelData)

                // Bound to the compositor's position except while dragging.
                x: drag.active ? x : root.originX + plate.modelData.x * root.factor
                y: drag.active ? y : root.originY + plate.modelData.y * root.factor
                width: plate.space.width * root.factor
                height: plate.space.height * root.factor

                radius: Theme.radiusSmall
                color: plate.chosen ? Theme.accentFill
                    : drag.containsMouse ? Theme.islandRaised : Theme.islandSurfaceHover
                z: drag.active ? 2 : (plate.chosen ? 1 : 0)

                Behavior on color { ColorAnimation { duration: Theme.durationFast } }

                Column {
                    anchors.centerIn: parent
                    spacing: 1

                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        textFormat: Text.PlainText
                        text: plate.modelData.name
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontSizeMedium
                        font.weight: Font.DemiBold
                        color: plate.chosen ? Theme.accentOn : Theme.text
                    }

                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        textFormat: Text.PlainText
                        text: `${plate.modelData.width} × ${plate.modelData.height}`
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontSizeSmall
                        font.features: ({ "tnum": 1 })
                        color: plate.chosen ? Theme.accentOn : Theme.textMuted
                        opacity: 0.8
                    }
                }

                // Marks the screen carrying the island.
                Icon {
                    anchors.top: parent.top
                    anchors.right: parent.right
                    anchors.margins: 8
                    visible: MonitorService.primaryName === plate.modelData.name
                    name: "star"
                    active: true
                    size: Theme.iconSmall
                    color: plate.chosen ? Theme.accentOn : Theme.accentInk
                }

                MouseArea {
                    id: drag

                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: drag.active ? Qt.ClosedHandCursor : Qt.OpenHandCursor

                    property bool active: false
                    property real grabX: 0
                    property real grabY: 0

                    onPressed: mouse => {
                        root.picked(plate.modelData.description)
                        drag.grabX = mouse.x
                        drag.grabY = mouse.y
                        drag.active = true
                    }

                    onPositionChanged: mouse => {
                        if (!drag.active)
                            return
                        plate.x += mouse.x - drag.grabX
                        plate.y += mouse.y - drag.grabY
                    }

                    onReleased: {
                        if (!drag.active)
                            return
                        drag.active = false
                        const at = root.settle(
                            plate.modelData.description,
                            (plate.x - root.originX) / root.factor,
                            (plate.y - root.originY) / root.factor)
                        root.arranged(root.arrangementWith(
                            plate.modelData.description, at))
                    }

                    onCanceled: drag.active = false
                }
            }
        }
    }
}
