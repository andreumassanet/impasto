// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   E D I T   T R A Y                                                      │
// │   edit tray · every piece on a card that moves                           │
// │                                                                          │
// │   github.com/andreumassanet/impasto                                      │
// │                                                                          │
// ╰──────────────────────────────────────────────────────────────────────────╯

import QtQuick

import "../theme"

// The card shown while arranging, shared by the desktop and the control
// centre: every piece at its smallest size, packed as a mosaic at one scale so
// each keeps its proportions, to be dragged out or clicked in and resized once
// placed. Anywhere on the card that is not a piece moves it, and so does the
// handle in its top left corner; the handle in the opposite corner resizes it
// in whole columns and rows, the pieces flowing into the new width and the
// rest scrolled by the wheel or the bar in the right margin. It opens at its
// home every time; its size lasts for the session. Arranging ends with Escape
// or the right button. While something is carried the caller can stow it:
// the card fades out of the way and a strip along the bottom takes its place
// as the drop that removes.
//
// Fills its parent; only the card takes the pointer. The caller hands in the
// entries, the packing unit and a `delegate`, which gets `modelData` with the
// piece's `id`, `name` and its box in the mosaic (`x`, `y`, `width`, `height`).
Item {
    id: root

    // [{ id, name, cols, rows, group }]: the smallest footprint, in packing
    // units, and the group it is shown under when there are `groups`.
    property var entries: []

    // [{ id, label }]: sections in this order, each packed on its own under
    // its label. Empty, the card is one mosaic with no words.
    property var groups: []
    property Component delegate: null

    // The card's header: what is on it, and its buttons on the right. None
    // without a title.
    property string title: ""
    property alias actions: actionRow.data
    readonly property int headerHeight: root.title !== "" ? Theme.panelHeader : 0

    // Something over the pieces, scrolled with them. It is given their width
    // and says its own height.
    property Component preface: null
    readonly property real lead: foreword.item ? foreword.item.height + root.street : 0

    // One packing unit in real pixels, the street between two, and the scale
    // the mosaic is drawn at.
    property real unitWidth: 100
    property real unitHeight: 100
    property real unitGap: 0
    property real factor: 0.5
    // The smallest it may be drawn at, for a card that shrinks into its room.
    property real leastFactor: root.factor

    // The size it opens at until it is resized, in columns and rows.
    property int startColumns: 4
    property int startRows: 2

    // Where the card sits until it is moved, and where it was left (null when
    // it never was).
    property real homeX: 0
    property real homeY: 0
    property var at: null

    signal moved(real x, real y)

    // Its size once resized, as { columns, rows } (null when it never was).
    property var size: null

    // Neither moved nor resized: no grip, no corner, and the card's own drag
    // off. A height set here is the card's, the mosaic scrolling inside.
    property bool fixed: false
    property real fixedHeight: 0

    signal resized(int columns, int rows)

    // Highlighted while a dragged item is over it: dropping removes it.
    property bool receiving: false

    // Out of the way while something is carried, the strip standing in for
    // it; still in the scene, so a piece pulled out of it keeps its drag.
    property bool stowed: false
    property string dropLabel: ""
    // Where the strip is drawn, so it can sit over what is being carried.
    property Item zoneParent: root

    readonly property alias card: card
    readonly property alias zone: zone

    // Whether a gesture has hold of the pointer here: the card moved by its
    // edge or its grip, stretched by its corner, or its bar scrubbed. The
    // desktop's card uses it to stay on the screen it is on for as long as
    // the hand is down (`desktop/Tray.qml`).
    readonly property bool holding:
        mover.active || carry.active || stretch.active || scrub.active

    // Wide enough to take hold of the card by its edge.
    readonly property int pad: 24

    // How far the mosaic is scrolled, when the card is shorter than it.
    property real scrolled: 0

    readonly property real street: root.unitGap * root.factor
    readonly property real strideX: (root.unitWidth + root.unitGap) * root.factor
    readonly property real strideY: (root.unitHeight + root.unitGap) * root.factor

    // Length of `count` units and the streets between them.
    function span(count: int, stride: real): real {
        return Math.max(0, count * stride - root.street)
    }

    // ── PACKING ─────────────────────────────────────────────────────────────
    //
    // Tallest first, then widest, then by name, each at the first free place
    // from the top, so the smaller pieces fill the holes the taller ones leave.

    readonly property var order: root.entries.slice().sort((left, right) =>
        right.rows - left.rows || right.cols - left.cols
            || Tr.t(left.name).localeCompare(Tr.t(right.name)))

    readonly property int widest: root.order.reduce((most, entry) => Math.max(most, entry.cols), 1)
    // The widest piece at its own size, and the narrowest the card gets with it
    // and the margins: the bar asks whether the card fits beside the island.
    readonly property real widestSpan: root.widest * (root.unitWidth + root.unitGap) - root.unitGap
    readonly property real narrowest: root.widestSpan * root.leastFactor + 2 * root.pad
    readonly property int tallest: root.order.reduce((most, entry) => Math.max(most, entry.rows), 1)

    // While the corner is pulled, the size under the pointer.
    property int pullColumns: 0
    property int pullRows: 0

    readonly property int columns: root.pullColumns > 0 ? root.pullColumns
        : Math.max(root.widest, root.size ? root.size.columns : root.startColumns)

    // A section's label and the space under it.
    readonly property real headingHeight: Theme.fontSizeLabel + 2 * Theme.cardRowGap

    readonly property var layout: root.groups.length > 0
        ? root.packGroups(root.columns) : root.pack(root.columns, root.order)

    // Each group packed on its own, one under the other, its label above it.
    function packGroups(columns: int): var {
        const pieces = []
        const headings = []
        let top = 0
        for (const group of root.groups) {
            const members = root.order.filter(entry => entry.group === group.id)
            if (members.length === 0)
                continue
            if (headings.length > 0)
                top += root.street
            headings.push({ label: group.label, y: top })
            top += root.headingHeight
            const part = root.pack(columns, members)
            for (const piece of part.pieces)
                pieces.push(Object.assign({}, piece, { top: top }))
            top += root.span(part.rows, root.strideY)
        }
        return { pieces: pieces, headings: headings, height: top,
            rows: Math.ceil((top + root.street) / root.strideY) }
    }

    // As many rows as it was sized to, never fewer than the tallest piece
    // takes nor more than there are.
    readonly property int shownRows: {
        const wanted = root.pullRows > 0 ? root.pullRows
            : root.size ? root.size.rows : root.startRows
        return Math.min(root.layout.rows, Math.max(Math.min(root.tallest, root.layout.rows), wanted))
    }

    readonly property var packed: root.layout.pieces.map(piece => ({
        id: piece.id,
        name: piece.name,
        x: piece.col * root.strideX,
        y: root.lead + (piece.top ?? 0) + piece.row * root.strideY,
        width: root.span(piece.cols, root.strideX),
        height: root.span(piece.rows, root.strideY)
    }))

    function pack(columns: int, entries: var): var {
        const taken = []
        const pieces = entries.map(entry => {
            const cols = Math.min(entry.cols, columns)
            const spot = root.spotFor(taken, columns, cols, entry.rows)
            for (let row = spot.row; row < spot.row + entry.rows; row++) {
                taken[row] = taken[row] ?? []
                for (let col = spot.col; col < spot.col + cols; col++)
                    taken[row][col] = true
            }
            return { id: entry.id, name: entry.name, col: spot.col, row: spot.row, cols: cols, rows: entry.rows }
        })
        return {
            pieces: pieces,
            rows: pieces.reduce((most, piece) => Math.max(most, piece.row + piece.rows), 0)
        }
    }

    function spotFor(taken: var, columns: int, cols: int, rows: int): var {
        for (let row = 0; ; row++) {
            for (let col = 0; col + cols <= columns; col++) {
                let free = true
                for (let r = row; r < row + rows && free; r++)
                    for (let c = col; c < col + cols && free; c++)
                        free = !(taken[r] !== undefined && taken[r][c] === true)
                if (free)
                    return { col: col, row: row }
            }
        }
    }

    function clampX(x: real): real {
        return Math.max(Theme.desktopGutter,
            Math.min(root.width - card.width - Theme.desktopGutter, x))
    }

    function clampY(y: real): real {
        return Math.max(Theme.desktopGutter,
            Math.min(root.height - card.height - Theme.desktopGutter, y))
    }

    // ── CARD ────────────────────────────────────────────────────────────────

    Rectangle {
        id: card

        x: root.clampX(root.at ? root.at.x : root.homeX)
        y: root.clampY(root.at ? root.at.y : root.homeY)

        // No taller than the room; the mosaic scrolls inside when it is.
        width: mosaic.width + 2 * root.pad
        height: root.fixedHeight > 0 ? root.fixedHeight
            : Math.min(root.span(root.shownRows, root.strideY) + 2 * root.pad + root.headerHeight + root.lead,
                Math.max(2 * root.pad, root.height - 2 * Theme.desktopGutter))
        radius: Theme.radiusLarge
        // Tinted while letting go over it takes the piece off.
        color: root.receiving ? Theme.accentTint : Theme.island
        opacity: root.stowed ? 0 : 1

        Behavior on color { ColorAnimation { duration: Theme.durationFast } }
        Behavior on opacity { Fade { duration: Theme.durationFast } }

        // Anywhere but a piece moves the card. The tap is exclusive from the
        // press, so neither the surface below nor a widget behind ever sees
        // it, and the drag on the same item takes the point over. A piece is
        // delivered first and keeps its own.
        HoverHandler {
            enabled: !root.stowed && !root.fixed
            cursorShape: mover.active ? Qt.ClosedHandCursor : Qt.SizeAllCursor
        }

        TapHandler {
            acceptedButtons: Qt.LeftButton | Qt.RightButton
            gesturePolicy: TapHandler.ReleaseWithinBounds
        }

        // Off while the pointer is on a handle or the bar: a press inside both
        // would otherwise go to this drag and move the card instead.
        DragHandler {
            id: mover

            enabled: !root.fixed && !cornerHover.hovered && !stretch.active
                && !gripHover.hovered && !carry.active
                && !railHover.hovered && !scrub.active
            target: card
            xAxis.minimum: Theme.desktopGutter
            xAxis.maximum: root.width - card.width - Theme.desktopGutter
            yAxis.minimum: Theme.desktopGutter
            yAxis.maximum: root.height - card.height - Theme.desktopGutter

            onActiveChanged: {
                if (!mover.active)
                    root.moved(card.x, card.y)
            }
        }

        // ── HEADER ──────────────────────────────────────────────────────────

        Item {
            x: root.pad
            y: Theme.panelPadding
            width: mosaic.width
            height: root.headerHeight
            visible: root.title !== ""

            Text {
                anchors.verticalCenter: parent.verticalCenter
                textFormat: Text.PlainText
                text: root.title
                font.family: Theme.fontDisplay
                font.pixelSize: Theme.fontSizeTitle
                font.weight: Font.DemiBold
                color: Theme.text
            }

            Row {
                id: actionRow

                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                spacing: Theme.panelGap
            }
        }

        // ── MOSAIC ──────────────────────────────────────────────────────────
        //
        // Scrolled by the wheel or the bar rather than a Flickable, which
        // would take the drag that pulls a piece out. A fade at an edge says
        // there is more.

        Item {
            id: viewport

            readonly property real overflow: Math.max(0, mosaic.height - viewport.height)

            x: root.pad
            y: root.pad + root.headerHeight
            width: mosaic.width
            height: card.height - 2 * root.pad - root.headerHeight
            clip: viewport.overflow > 0

            Item {
                id: mosaic

                y: -Math.min(root.scrolled, viewport.overflow)
                width: root.span(root.columns, root.strideX)
                height: root.lead + (root.layout.height ?? root.span(root.layout.rows, root.strideY))

                Loader {
                    id: foreword

                    width: parent.width
                    active: root.preface !== null
                    sourceComponent: root.preface
                }

                // Each group's label, over its part of the mosaic.
                Repeater {
                    model: root.layout.headings ?? []

                    Text {
                        required property var modelData

                        y: root.lead + modelData.y + (root.headingHeight - height) / 2
                        textFormat: Text.PlainText
                        text: Tr.t(modelData.label)
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontSizeSmall
                        font.weight: Font.DemiBold
                        color: Theme.textMuted
                    }
                }

                Repeater {
                    model: root.packed
                    delegate: root.delegate
                }
            }

            Rectangle {
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.top: parent.top
                height: root.pad
                visible: mosaic.y < 0
                gradient: Gradient {
                    GradientStop { position: 0; color: card.color }
                    GradientStop { position: 1; color: Qt.alpha(card.color, 0) }
                }
            }

            Rectangle {
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.bottom: parent.bottom
                height: root.pad
                visible: -mosaic.y < viewport.overflow
                gradient: Gradient {
                    GradientStop { position: 0; color: Qt.alpha(card.color, 0) }
                    GradientStop { position: 1; color: card.color }
                }
            }

            WheelHandler {
                enabled: viewport.overflow > 0
                acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
                onWheel: event => {
                    const delta = event.angleDelta.y !== 0 ? event.angleDelta.y : event.angleDelta.x
                    root.scrolled = Math.max(0, Math.min(viewport.overflow, root.scrolled - delta))
                }
            }
        }

        // ── BAR ─────────────────────────────────────────────────────────────
        //
        // In the right margin while the mosaic is taller than the card: the
        // thumb is the part in view. Dragged, it scrolls; pressed on the
        // track, the thumb's middle goes there first.

        Item {
            id: rail

            readonly property real thumbLength: Math.max(root.pad,
                rail.height * viewport.height / Math.max(1, mosaic.height))
            readonly property real reach: rail.height - rail.thumbLength

            x: card.width - root.pad + (root.pad - rail.width) / 2
            y: viewport.y
            width: 12
            height: viewport.height
            visible: viewport.overflow > 0

            function scrollTo(top: real): void {
                root.scrolled = rail.reach > 0
                    ? Math.max(0, Math.min(1, top / rail.reach)) * viewport.overflow : 0
            }

            HoverHandler {
                id: railHover
            }

            TapHandler {
                gesturePolicy: TapHandler.ReleaseWithinBounds
                onTapped: eventPoint => rail.scrollTo(eventPoint.position.y - rail.thumbLength / 2)
            }

            DragHandler {
                id: scrub

                property real from: 0

                target: null
                xAxis.enabled: false
                grabPermissions: PointerHandler.CanTakeOverFromAnything

                onActiveChanged: {
                    if (!scrub.active)
                        return
                    const pressed = scrub.centroid.pressPosition.y
                    scrub.from = pressed >= thumb.y && pressed <= thumb.y + thumb.height
                        ? thumb.y : pressed - rail.thumbLength / 2
                }

                onTranslationChanged: {
                    if (scrub.active)
                        rail.scrollTo(scrub.from + scrub.translation.y)
                }
            }

            Rectangle {
                id: thumb

                readonly property real lit: scrub.active ? 1 : railHover.hovered ? 0.45 : 0.25

                anchors.horizontalCenter: parent.horizontalCenter
                y: rail.reach * Math.min(root.scrolled, viewport.overflow) / Math.max(1, viewport.overflow)
                width: railHover.hovered || scrub.active ? 6 : 4
                height: rail.thumbLength
                radius: width / 2
                color: scrub.active ? Theme.accentInk
                    : Qt.alpha(Theme.scrimText, thumb.lit)

                Behavior on width { Fade { duration: Theme.durationFast } }
            }
        }

        // ── HANDLES ─────────────────────────────────────────────────────────
        //
        // The widget's badge and handle, on the card: the top left moves it,
        // the bottom right resizes it.

        Rectangle {
            id: grip

            visible: !root.fixed
            anchors.left: parent.left
            anchors.top: parent.top
            anchors.leftMargin: -8
            anchors.topMargin: -8
            width: 24
            height: 24
            radius: 12
            color: carry.active ? Theme.accentFill : Theme.islandRaised

            Behavior on color { ColorAnimation { duration: Theme.durationFast } }

            Icon {
                anchors.centerIn: parent
                name: "move"
                size: 15
            }

            HoverHandler {
                id: gripHover

                cursorShape: carry.active ? Qt.ClosedHandCursor : Qt.SizeAllCursor
            }

            // Exclusive on press, as on the corner, so the card's own tap does
            // not take the point.
            TapHandler {
                gesturePolicy: TapHandler.ReleaseWithinBounds
            }

            DragHandler {
                id: carry

                target: card
                grabPermissions: PointerHandler.CanTakeOverFromAnything
                xAxis.minimum: Theme.desktopGutter
                xAxis.maximum: root.width - card.width - Theme.desktopGutter
                yAxis.minimum: Theme.desktopGutter
                yAxis.maximum: root.height - card.height - Theme.desktopGutter

                onActiveChanged: {
                    if (!carry.active)
                        root.moved(card.x, card.y)
                }
            }
        }

        // Pulled, it measures the box from the card's top left in whole
        // columns and rows, never past the room, never narrower than the
        // widest piece.
        Rectangle {
            id: corner

            visible: !root.fixed
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            anchors.rightMargin: -8
            anchors.bottomMargin: -8
            width: 24
            height: 24
            radius: 12
            color: stretch.active ? Theme.accentFill : Theme.islandRaised

            Behavior on color { ColorAnimation { duration: Theme.durationFast } }

            CornerMark { anchors.centerIn: parent }

            HoverHandler {
                id: cornerHover

                cursorShape: Qt.SizeFDiagCursor
            }

            // Exclusive on press, before the drag below, so the card's own tap
            // does not take the point and turn the pull into a move.
            TapHandler {
                gesturePolicy: TapHandler.ReleaseWithinBounds
            }

            // Once pulling, nothing takes the point from it.
            DragHandler {
                id: stretch

                property real fromWidth: 0
                property real fromHeight: 0

                target: null
                grabPermissions: PointerHandler.CanTakeOverFromAnything

                onActiveChanged: {
                    if (stretch.active) {
                        // Pinned where it is, so it grows from its top left.
                        card.x = card.x
                        card.y = card.y
                        root.moved(card.x, card.y)
                        stretch.fromWidth = mosaic.width
                        stretch.fromHeight = viewport.height
                        root.pullColumns = root.columns
                        root.pullRows = root.shownRows
                        return
                    }
                    root.resized(root.pullColumns, root.pullRows)
                    root.pullColumns = 0
                    root.pullRows = 0
                }

                onCentroidChanged: {
                    if (!stretch.active)
                        return
                    const dx = stretch.centroid.scenePosition.x - stretch.centroid.scenePressPosition.x
                    const dy = stretch.centroid.scenePosition.y - stretch.centroid.scenePressPosition.y
                    const roomX = root.width - Theme.desktopGutter - card.x - 2 * root.pad
                    const roomY = root.height - Theme.desktopGutter - card.y - 2 * root.pad - root.headerHeight
                    const most = Math.max(root.widest, Math.floor((roomX + root.street) / root.strideX))
                    const deepest = Math.max(1, Math.floor((roomY + root.street) / root.strideY))
                    const across = Math.round((stretch.fromWidth + dx + root.street) / root.strideX)
                    const down = Math.round((stretch.fromHeight + dy + root.street) / root.strideY)
                    root.pullColumns = Math.max(root.widest, Math.min(most, across))
                    root.pullRows = Math.max(1, Math.min(deepest, down))
                }
            }
        }
    }

    // ── DROP STRIP ──────────────────────────────────────────────────────────
    //
    // Where the card was home, along the bottom: what is let go on it is
    // taken off. Only drawn while the card is stowed.

    Rectangle {
        id: zone

        parent: root.zoneParent
        z: 20
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: Theme.desktopGutter
        width: dropRow.implicitWidth + 2 * root.pad
        height: Theme.capsuleHeight + 8
        radius: height / 2
        color: root.receiving ? Theme.redFill : Theme.island
        opacity: root.stowed ? 1 : 0
        visible: zone.opacity > 0
        scale: root.receiving ? 1.06 : 1

        Behavior on opacity { Fade { duration: Theme.durationFast } }
        Behavior on scale { Move { duration: Theme.durationMedium } }
        Behavior on color { ColorAnimation { duration: Theme.durationFast } }

        Row {
            id: dropRow

            anchors.centerIn: parent
            spacing: 8

            Icon {
                anchors.verticalCenter: parent.verticalCenter
                name: "trash"
                size: Theme.iconMedium
                active: root.receiving
                color: root.receiving ? Theme.accentOn : Theme.textMuted
            }

            Text {
                anchors.verticalCenter: parent.verticalCenter
                textFormat: Text.PlainText
                text: root.dropLabel
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSizeRegular
                font.weight: Font.Medium
                color: root.receiving ? Theme.accentOn : Theme.text
            }
        }
    }
}
