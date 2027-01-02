// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   T O P   R O W                                                          │
// │   the time, the battery and the buttons over the control centre          │
// │                                                                          │
// │   github.com/andreumassanet/impasto                                      │
// │                                                                          │
// ╰──────────────────────────────────────────────────────────────────────────╯

import QtQuick
import Quickshell

import "../../../theme"
import "../../../services"
import "../../../components"

// `ControlsService.topRow`, its left side from the left edge and its right
// side from the right. Each piece is a capsule or a round button of one
// height; buttons shrink so that all of them fit.
//
// Arranging, a piece is dragged along the row or to its other side, the rest
// making room, and off it by its badge or onto the tray. The tray's buttons
// are dropped here through `aim`.
Item {
    id: root

    property bool editing: ControlsService.editing

    signal closed()
    signal panelRequested(string panel)
    signal settingsRequested()

    readonly property int gap: 6
    // Still while the panel opens: the row takes its places with the island's
    // width, and only what changes in it afterwards is seen to move.
    property bool lively: root.editing

    Timer {
        interval: Theme.durationIslandGone
        running: true
        onTriggered: root.lively = true
    }

    readonly property string held: root.editing ? ControlsService.topHeld : ""
    readonly property var landing: root.editing ? ControlsService.topLanding : null

    // The row as it stands, or with the held piece where it would land.
    readonly property var order: {
        const row = ControlsService.topRow
        if (root.held === "")
            return row
        const next = {
            left: row.left.filter(id => id !== root.held),
            right: row.right.filter(id => id !== root.held)
        }
        if (root.landing)
            next[root.landing.side].splice(root.landing.index, 0, root.held)
        return next
    }

    // ── ROOM ────────────────────────────────────────────────────────────────
    //
    // The capsules first, the date when there is room for it, then the
    // buttons share what is left.

    property real timeWidth: 0
    property real datedWidth: 0
    property real chargeWidth: 0

    readonly property int buttons: ControlsService.topIds.filter(id => !ControlsService.topEntry(id).piece).length
    readonly property bool timed: ControlsService.topIds.indexOf("clock") >= 0
    readonly property real spared: root.width
        - (ControlsService.topIds.indexOf("battery") >= 0 ? root.chargeWidth + root.gap : 0)
    readonly property bool dated: root.timed
        && root.spared - root.datedWidth - root.gap >= root.buttons * (Theme.controlHeight + root.gap)
    readonly property int side: root.buttons === 0 ? Theme.controlHeight
        : Math.max(26, Math.min(Theme.controlHeight, Math.floor((root.spared
            - (root.timed ? (root.dated ? root.datedWidth : root.timeWidth) + root.gap : 0))
            / root.buttons) - root.gap))

    // ── PLACES ──────────────────────────────────────────────────────────────

    function placesOf(order: var): var {
        const wide = {}
        for (let index = 0; index < strip.children.length; index++) {
            const child = strip.children[index]
            if (child.pieceId)
                wide[child.pieceId] = child.wanted
        }
        // One out of the tray has no piece here yet.
        const width = id => wide[id] ?? Theme.controlHeight
        const at = {}
        let left = 0
        for (const id of order.left) {
            at[id] = { x: left, width: width(id) }
            left += width(id) + root.gap
        }
        let right = root.width
        for (let index = order.right.length - 1; index >= 0; index--) {
            const id = order.right[index]
            right -= width(id)
            at[id] = { x: right, width: width(id) }
            right -= root.gap
        }
        return { at: at, left: left, right: right }
    }

    readonly property var places: root.placesOf(root.order)

    // Where the held piece would land with the pointer there, worked out
    // from the row without it, so what makes room does not move the answer.
    function aim(scene: point): void {
        const at = root.mapFromItem(null, scene.x, scene.y)
        if (at.y < -Theme.panelPadding || at.y > root.height + Theme.panelPadding
                || at.x < -Theme.panelPadding || at.x > root.width + Theme.panelPadding) {
            ControlsService.topLanding = null
            return
        }
        const row = ControlsService.topRow
        const rest = {
            left: row.left.filter(id => id !== root.held),
            right: row.right.filter(id => id !== root.held)
        }
        const places = root.placesOf(rest)
        // Half of the gap is each side's, and never less than a button's worth
        // after the left's last piece.
        const middle = Math.max((places.left + places.right) / 2, places.left + Theme.controlHeight)
        const side = at.x < middle ? "left" : "right"
        const index = rest[side].filter(id => places.at[id].x + places.at[id].width / 2 < at.x).length
        const now = ControlsService.topLanding
        if (!now || now.side !== side || now.index !== index)
            ControlsService.topLanding = { side: side, index: index }
    }

    // ── PRESSING ────────────────────────────────────────────────────────────

    property string armed: ""

    Timer {
        id: disarm

        interval: 3000
        onTriggered: root.armed = ""
    }

    // A session action that cannot be undone arms on the first press and runs
    // on the second; the panel closes, or a lock would photograph it.
    function press(entry: var): void {
        if (entry.piece) {
            ModuleService.activate(entry.id === "clock" ? "calendar" : "battery")
            return
        }
        if (!entry.session) {
            if (entry.panel === "")
                root.settingsRequested()
            else
                root.panelRequested(entry.panel)
            return
        }
        if (entry.destructive && root.armed !== entry.id) {
            root.armed = entry.id
            disarm.restart()
            return
        }
        root.armed = ""
        disarm.stop()
        SessionService.run(entry.id)
        root.closed()
    }

    SystemClock {
        id: clock

        precision: SettingsService.clockShowsSeconds ? SystemClock.Seconds : SystemClock.Minutes
    }

    // ── THE ROW ─────────────────────────────────────────────────────────────

    // Lit while something would land on it, and there to be seen while empty.
    Rectangle {
        anchors.fill: parent
        anchors.margins: -2
        radius: height / 2
        color: root.landing ? Theme.accentTint : Theme.surfaceIn(QsWindow.window)
        opacity: root.landing ? 0.7 : root.editing && ControlsService.topIds.length === 0 ? 0.55 : 0

        Behavior on opacity { Fade { duration: Theme.durationFast } }

        Text {
            anchors.centerIn: parent
            visible: !root.landing
            text: Tr.t("Drag a button here")
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSizeSmall
            color: Theme.textMuted
        }
    }

    Item {
        id: strip

        anchors.fill: parent

        // Keyed on ids, so a piece keeps its place on screen as it moves.
        Repeater {
            model: ScriptModel {
                values: ControlsService.topIds
            }

            Piece {
                required property string modelData

                pieceId: modelData
            }
        }
    }

    component Piece: Item {
        id: piece

        property string pieceId: ""

        readonly property var entry: ControlsService.topEntry(piece.pieceId)
        readonly property bool capsule: piece.entry?.piece === true
        readonly property bool isArmed: root.armed !== "" && root.armed === piece.pieceId
        readonly property bool carried: drag.active
        readonly property real wanted: piece.isArmed ? words.implicitWidth + 28
            : piece.pieceId === "clock" ? (root.dated ? root.datedWidth : root.timeWidth)
            : piece.pieceId === "battery" ? root.chargeWidth : root.side
        readonly property var place: root.places.at[piece.pieceId] ?? null

        property real carriedX: 0
        property real carriedY: 0
        // Over the tray, as of the last move: the release has no position.
        property bool leaving: false
        property bool settled: false

        x: piece.carried ? piece.carriedX : piece.place ? piece.place.x : piece.x
        y: piece.carried ? piece.carriedY : (root.height - piece.height) / 2
        z: piece.carried ? 2 : tip.visible ? 1 : 0
        width: piece.wanted
        height: piece.capsule ? Theme.controlHeight : root.side

        // Laid out for the first time, a piece is simply there.
        Component.onCompleted: Qt.callLater(() => piece.settled = true)

        Behavior on x { enabled: root.lively && piece.settled && !piece.carried; Move { duration: Theme.durationMedium } }
        Behavior on y { enabled: root.lively && piece.settled && !piece.carried; Move { duration: Theme.durationMedium } }
        Behavior on width { enabled: root.lively && piece.settled; Move { duration: Theme.durationMedium } }

        Rectangle {
            id: ground

            anchors.fill: parent
            radius: height / 2
            color: piece.isArmed ? Theme.redFill
                : mouse.containsMouse || piece.carried ? Theme.surfaceHoverIn(QsWindow.window)
                : Theme.surfaceIn(QsWindow.window)
            scale: mouse.pressed && !root.editing ? Theme.pressed : 1

            Behavior on color { ColorAnimation { duration: Theme.durationFast } }
            Behavior on scale { Move { duration: Theme.durationMedium } }

            Icon {
                anchors.centerIn: parent
                visible: !piece.capsule && !piece.isArmed
                name: piece.entry?.icon ?? ""
                size: Math.round(Theme.iconMedium * root.side / Theme.controlHeight)
            }

            // Armed: what the next press does, in words.
            Text {
                id: words

                anchors.centerIn: parent
                visible: piece.isArmed
                textFormat: Text.PlainText
                text: Tr.t("%1?").arg(Tr.t(piece.entry?.label ?? ""))
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSizeSmall
                font.weight: Font.DemiBold
                color: Theme.accentOn
            }

            Loader {
                anchors.centerIn: parent
                active: piece.capsule
                sourceComponent: piece.pieceId === "clock" ? timeFace : chargeFace
            }
        }

        MouseArea {
            id: mouse

            anchors.fill: parent
            enabled: !root.editing
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: root.press(piece.entry)
        }

        // What a button is, under it.
        Rectangle {
            id: tip

            anchors.horizontalCenter: parent.horizontalCenter
            anchors.top: parent.bottom
            anchors.topMargin: 6
            visible: !piece.capsule && !piece.isArmed && !piece.carried
                && (mouse.containsMouse || over.hovered)
            width: tipText.implicitWidth + 20
            height: tipText.implicitHeight + 10
            radius: height / 2
            color: Theme.islandRaised

            Text {
                id: tipText

                anchors.centerIn: parent
                textFormat: Text.PlainText
                text: Tr.t(piece.entry?.label ?? "")
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSizeSmall
                font.weight: Font.DemiBold
                color: Theme.text
            }
        }

        // ── ARRANGING ───────────────────────────────────────────────────────

        HoverHandler {
            id: over

            enabled: root.editing
            cursorShape: piece.carried ? Qt.ClosedHandCursor : Qt.OpenHandCursor
        }

        // Exclusive from the press, so the panel under it never sees it.
        TapHandler {
            enabled: root.editing
            gesturePolicy: TapHandler.ReleaseWithinBounds
        }

        DragHandler {
            id: drag

            target: null
            enabled: root.editing
            grabPermissions: PointerHandler.CanTakeOverFromAnything

            function follow(): void {
                const at = root.mapFromItem(null, drag.centroid.scenePosition.x, drag.centroid.scenePosition.y)
                piece.carriedX = Math.max(0, Math.min(root.width - piece.width, at.x - piece.width / 2))
                piece.carriedY = Math.max(-Theme.panelPadding, at.y - piece.height / 2)
                root.aim(drag.centroid.scenePosition)
                const board = ControlsService.board
                const over = board?.mapFromItem(null, drag.centroid.scenePosition.x, drag.centroid.scenePosition.y)
                piece.leaving = over !== undefined && ControlsService.overTray(over.x, over.y)
            }

            onActiveChanged: {
                if (drag.active) {
                    ControlsService.selected = ""
                    ControlsService.topHeld = piece.pieceId
                    drag.follow()
                    return
                }
                if (piece.leaving) {
                    piece.leaving = false
                    ControlsService.topHeld = ""
                    ControlsService.topLanding = null
                    ControlsService.placeTop(piece.pieceId, "", 0)
                    return
                }
                ControlsService.dropTop()
            }
            onCentroidChanged: {
                if (drag.active)
                    drag.follow()
            }
        }

        EditBadge {
            visible: root.editing && !piece.carried
            size: 20
            onClicked: ControlsService.placeTop(piece.pieceId, "", 0)
        }
    }

    // ── FACES ───────────────────────────────────────────────────────────────

    Component {
        id: timeFace

        Row {
            id: timeRow

            spacing: 9

            Binding { target: root; property: "timeWidth"; value: time.implicitWidth + 32 }
            Binding { target: root; property: "datedWidth"; value: time.implicitWidth + timeRow.spacing + date.implicitWidth + 32 }

            Text {
                id: time

                textFormat: Text.PlainText
                text: Tr.date(clock.date, SettingsService.clockShowsSeconds
                    ? SettingsService.clockFormat.replace("mm", "mm:ss")
                    : SettingsService.clockFormat)
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSizeMedium
                font.weight: Font.DemiBold
                font.features: ({ "tnum": 1 })
                color: Theme.text
            }

            Text {
                id: date

                anchors.baseline: time.baseline
                visible: root.dated
                textFormat: Text.PlainText
                text: Tr.date(clock.date, "ddd d MMM")
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSizeSmall
                font.weight: Font.Medium
                color: Theme.textMuted
            }
        }
    }

    Component {
        id: chargeFace

        Row {
            id: charge

            spacing: 8

            Binding { target: root; property: "chargeWidth"; value: charge.implicitWidth + 28 }

            Icon {
                anchors.verticalCenter: parent.verticalCenter
                name: BatteryService.icon
                size: Theme.iconMedium
                color: BatteryService.tint
            }

            Text {
                anchors.verticalCenter: parent.verticalCenter
                textFormat: Text.PlainText
                text: `${BatteryService.percent}%`
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSizeSmall
                font.weight: Font.DemiBold
                font.features: ({ "tnum": 1 })
                color: Theme.text
            }
        }
    }
}
