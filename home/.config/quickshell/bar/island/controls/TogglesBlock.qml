// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   T O G G L E S   B L O C K                                              │
// │   quick toggles · paged when they do not fit                             │
// │                                                                          │
// │   github.com/andreumassanet/impasto                                      │
// │                                                                          │
// ╰──────────────────────────────────────────────────────────────────────────╯

import QtQuick
import Quickshell

import "../../../theme"
import "../../../services"
import "../../../components"

// The toggles, laid out in one block (`ControlsService.toggleFace`): tiles
// that say what they are doing, the first ones where they do not all fit, over
// a line of pills with a name under each. One row is all pills.
//
// Pills past the line go on further pages, turned with the wheel on either
// axis, a sideways drag, the chevrons or the dots, which only appear when
// there is more than one page.
Item {
    id: root

    property int cols: 2
    property int rows: 3

    signal panelRequested(string panel)
    signal dismissed()

    // The grid row this block draws (`ControlsService.toggleKeysOf`); empty in
    // the tray preview, which shows the default set.
    property string blockKey: ""

    readonly property var toggles: ControlsService.tilesOf(root.blockKey)
    readonly property var face: ControlsService.toggleFace(root.cols, root.rows, root.toggles.length)
    readonly property var tiles: root.toggles.slice(0, root.face.tiles)
    readonly property var pills: root.toggles.slice(root.face.tiles)
    readonly property int pages: root.face.pages
    readonly property bool paged: root.pages > 1

    // The dots take a lane off the bottom; a single page gives the pills the
    // full height.
    readonly property int lane: root.paged ? Theme.centrePagerLane : 0

    // The tiles' rows are the grid's cells; the pills take what is left.
    readonly property real tileWidth:
        (root.width - (root.face.across - 1) * Theme.centreGutter) / root.face.across
    readonly property real tileHeight: root.face.pills > 0 ? Theme.centreCellHeight
        : (root.height - (root.face.tileRows - 1) * Theme.centreGutter) / root.face.tileRows
    readonly property real pillsTop: root.face.tileRows * Theme.centreStrideY

    // A chevron, hidden (not disabled) at the end it points past.
    component Step: Item {
        id: step

        property string icon: ""
        property bool usable: true

        signal stepped()

        width: 24
        height: root.lane

        Icon {
            anchors.centerIn: parent
            name: step.icon
            size: 12
            color: press.containsMouse ? Theme.text : Theme.textFaint
            opacity: step.usable ? 1 : 0

            Behavior on opacity { Fade { duration: Theme.durationFast } }
        }

        MouseArea {
            id: press

            anchors.fill: parent
            enabled: step.usable
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: step.stepped()
        }
    }

    function press(toggle: var): void {
        toggle.activate()
        if (toggle.closes)
            root.dismissed()
    }

    Presence {
        service: SystemService
        onBegan: NetworkService.refresh()
    }

    Repeater {
        model: ScriptModel {
            values: root.tiles
        }

        QuickTile {
            id: tile

            required property var modelData
            required property int index

            x: (tile.index % root.face.across) * (root.tileWidth + Theme.centreGutter)
            y: Math.floor(tile.index / root.face.across) * (root.tileHeight + Theme.centreGutter)
            width: root.tileWidth
            height: root.tileHeight

            icon: tile.modelData.icon
            label: tile.modelData.label
            detail: tile.modelData.detail
            active: tile.modelData.active
            available: tile.modelData.available
            expandable: tile.modelData.expandable

            onToggled: root.press(tile.modelData)
            onExpanded: root.panelRequested(tile.modelData.panel)
        }
    }

    ListView {
        id: pager

        visible: root.face.pills > 0
        y: root.pillsTop
        width: parent.width
        height: Math.max(0, parent.height - root.pillsTop - root.lane)
        orientation: ListView.Horizontal
        snapMode: ListView.SnapOneItem
        highlightRangeMode: ListView.StrictlyEnforceRange
        highlightMoveDuration: Theme.durationMorph
        boundsBehavior: Flickable.StopAtBounds
        // Paged by the handlers below, not by flicking.
        interactive: false
        clip: true
        spacing: Theme.centreGutter
        model: root.face.pills > 0 ? root.pages : 0

        delegate: Item {
            id: page

            required property int index

            width: pager.width
            height: pager.height

            readonly property var slice:
                root.pills.slice(page.index * root.face.pills, (page.index + 1) * root.face.pills)

            // A single page is filled by the pills there are; on several they
            // keep one width, so a short last page is not stretched.
            readonly property int slots: root.paged ? root.face.pills
                : Math.max(root.cols, page.slice.length)
            readonly property real pillWidth:
                (page.width - (page.slots - 1) * Theme.centreGutter) / page.slots

            Repeater {
                model: ScriptModel {
                    values: page.slice
                }

                TogglePill {
                    id: pill

                    required property var modelData
                    required property int index

                    x: pill.index * (page.pillWidth + Theme.centreGutter)
                    width: page.pillWidth
                    height: page.height

                    icon: pill.modelData.icon
                    label: pill.modelData.brief
                    active: pill.modelData.active
                    available: pill.modelData.available
                    expandable: pill.modelData.expandable

                    onToggled: root.press(pill.modelData)
                    onExpanded: root.panelRequested(pill.modelData.panel)
                }
            }
        }
    }

    // ── PAGING ──────────────────────────────────────────────────────────────
    //
    // One page per notch of 120 (Qt's unit for a wheel detent). Smaller deltas
    // accumulate first, since touchpads send a stream of them and a trailing
    // burst as the fingers lift. A change of direction resets the count.
    property real spun: 0

    function spin(forward: real): void {
        if (forward === 0)
            return
        if (root.spun !== 0 && (root.spun > 0) !== (forward > 0))
            root.spun = 0
        root.spun += forward
        if (Math.abs(root.spun) < 120)
            return
        const step = root.spun > 0 ? 1 : -1
        root.spun = 0
        root.turn(step)
    }

    function goTo(page: int): void {
        root.spun = 0
        pager.currentIndex = Math.max(0, Math.min(root.pages - 1, page))
    }

    function turn(delta: int): void {
        root.goTo(pager.currentIndex + delta)
    }

    // Down and right are both forward. Two handlers because a WheelHandler only
    // reads its own `orientation`; a single vertical one ignores horizontal
    // swipes.
    WheelHandler {
        enabled: root.paged
        orientation: Qt.Vertical
        acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
        onWheel: event => root.spin(-event.angleDelta.y)
    }

    WheelHandler {
        enabled: root.paged
        orientation: Qt.Horizontal
        acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
        onWheel: event => root.spin(-event.angleDelta.x)
    }

    // A sideways drag turns the page too; it takes over from a tile once the
    // pointer has moved past the drag threshold.
    DragHandler {
        id: swipe

        enabled: root.paged
        target: null
        xAxis.enabled: true
        yAxis.enabled: false

        onActiveChanged: {
            if (swipe.active)
                return
            if (swipe.translation.x < -40)
                root.turn(1)
            else if (swipe.translation.x > 40)
                root.turn(-1)
        }
    }

    // ── PAGER ───────────────────────────────────────────────────────────────
    //
    // Dots with a chevron either side. The whole lane height is the hit area,
    // not the dot.
    Row {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        visible: root.paged

        Step {
            icon: "left"
            usable: pager.currentIndex > 0
            onStepped: root.turn(-1)
        }

        Repeater {
            model: root.pages

            Item {
                id: dot

                required property int index

                readonly property bool current: dot.index === pager.currentIndex

                width: mark.width + 5
                height: root.lane

                Rectangle {
                    id: mark

                    anchors.centerIn: parent
                    width: dot.current ? 16 : 5
                    height: 5
                    radius: height / 2
                    color: dot.current ? Theme.text
                        : (spot.containsMouse ? Theme.textMuted : Theme.surfaceRaisedIn(QsWindow.window))

                    Behavior on width { Move { duration: Theme.durationMedium } }
                    Behavior on color { ColorAnimation { duration: Theme.durationFast } }
                }

                MouseArea {
                    id: spot

                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.goTo(dot.index)
                }
            }
        }

        Step {
            icon: "right"
            usable: pager.currentIndex < root.pages - 1
            onStepped: root.turn(1)
        }
    }
}
