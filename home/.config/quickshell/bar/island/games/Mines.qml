// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   M I N E S                                                              │
// │   fifteen mines under a hundred tiles · the clock is the score           │
// │                                                                          │
// │   github.com/andreumassanet/impasto                                      │
// │                                                                          │
// ╰──────────────────────────────────────────────────────────────────────────╯

import QtQuick
import Quickshell

import "../../../theme"
import "../../../services"
import "../../../components"

// Minesweeper. A click digs a tile up: a number says how many of the eight
// around it are mined, and a tile with none opens everything it touches. The
// first is always safe, since the mines are laid after it and clear of it. A
// flag marks a mine: the right button, F, or a click while the flag under the
// board is on. A click on a number whose flags are all placed digs the rest
// round it.
//
// The score is the seconds it took, from the first tile, and lower is better.
// `finished` fires only on a cleared board; a mine ends the round as `lost`.
FocusScope {
    id: root

    // ── CONTRACT ────────────────────────────────────────────────────────────

    property int score: 0
    property bool over: false
    property bool lost: false
    property color tint: Theme.accentFill

    signal finished(int score)

    function restart(): void {
        ending.stop()
        const none = value => Array.from({ length: root.count }, () => value)
        root.mined = none(false)
        root.near = none(0)
        root.flags = none(false)
        root.open = none(false)
        root.laid = false
        root.ended = false
        root.lost = false
        root.blown = -1
        root.flagging = false
        root.selected = Math.floor(root.rows / 2) * root.columns + Math.floor(root.columns / 2)
        root.score = 0
        root.over = false
    }

    // ── BOARD ───────────────────────────────────────────────────────────────

    readonly property int columns: 10
    readonly property int rows: 10
    readonly property int count: root.columns * root.rows
    readonly property int mines: 15

    readonly property int gap: 4
    readonly property int pad: 14
    readonly property int foot: Theme.controlHeight
    readonly property int cell: Math.max(1, Math.floor(Math.min(
        (root.width - 2 * root.pad - (root.columns - 1) * root.gap) / root.columns,
        (root.height - 3 * root.pad - root.foot - (root.rows - 1) * root.gap) / root.rows)))
    readonly property int stride: root.cell + root.gap
    readonly property int span: root.columns * root.stride - root.gap

    // Row-major, one value a tile.
    property var mined: []
    property var near: []
    property var flags: []
    property var open: []

    // Whether the mines are down, and whether the round is decided. `over`
    // follows once the board has been seen.
    property bool laid: false
    property bool ended: false
    // The tile that went off, and the one the last opening spread from.
    property int blown: -1
    property int from: 0

    readonly property int remaining: root.mines - root.flags.filter(flag => flag).length

    // A click flags instead of digging.
    property bool flagging: false
    // Keyboard cursor, shown once a key has moved it.
    property int selected: 0
    property bool keyed: false

    focus: true

    Component.onCompleted: root.restart()

    // Ticks in seconds rather than wall time, so hiding the island pauses the
    // round.
    Timer {
        interval: 1000
        repeat: true
        running: root.laid && !root.ended && !root.over && root.visible
        onTriggered: root.score += 1
    }

    Timer {
        id: ending

        interval: root.lost ? 900 : 500
        onTriggered: {
            root.over = true
            if (!root.lost)
                root.finished(root.score)
        }
    }

    // ── RULES ───────────────────────────────────────────────────────────────

    function around(index: int): var {
        const column = index % root.columns
        const row = Math.floor(index / root.columns)
        const out = []
        for (let y = Math.max(0, row - 1); y <= Math.min(root.rows - 1, row + 1); y++)
            for (let x = Math.max(0, column - 1); x <= Math.min(root.columns - 1, column + 1); x++)
                if (x !== column || y !== row)
                    out.push(y * root.columns + x)
        return out
    }

    // Lays the mines anywhere but on `index` and round it.
    function lay(index: int): void {
        const clear = new Set(root.around(index).concat([index]))
        const free = []
        for (let at = 0; at < root.count; at++)
            if (!clear.has(at))
                free.push(at)
        const mined = root.mined.slice()
        for (let laid = 0; laid < root.mines; laid++)
            mined[free.splice(Math.floor(Math.random() * free.length), 1)[0]] = true
        root.plant(mined)
    }

    function plant(mined: var): void {
        root.mined = mined
        root.near = mined.map((mine, index) =>
            mine ? 0 : root.around(index).filter(at => mined[at]).length)
        root.laid = true
    }

    // Opens these and whatever a clear one spreads to.
    function uncover(tiles: var): void {
        const next = root.open.slice()
        const stack = tiles.filter(index => !next[index] && !root.flags[index])
        const mine = stack.find(index => root.mined[index])
        while (stack.length > 0) {
            const index = stack.pop()
            if (next[index] || root.flags[index] || root.mined[index])
                continue
            next[index] = true
            if (root.near[index] === 0)
                stack.push(...root.around(index))
        }
        root.open = next
        if (mine !== undefined)
            root.lose(mine)
        else if (next.filter(open => open).length === root.count - root.mines)
            root.win()
    }

    function dig(index: int): void {
        if (root.ended || root.over || root.flags[index])
            return
        root.from = index
        if (root.open[index]) {
            root.chord(index)
            return
        }
        if (!root.laid)
            root.lay(index)
        root.uncover([index])
    }

    // A number with as many flags round it as it says: the rest are dug.
    function chord(index: int): void {
        const beside = root.around(index)
        if (root.near[index] > 0
                && beside.filter(at => root.flags[at]).length === root.near[index])
            root.uncover(beside)
    }

    function flag(index: int): void {
        if (root.ended || root.over || root.open[index])
            return
        const next = root.flags.slice()
        next[index] = !next[index]
        root.flags = next
    }

    function win(): void {
        root.flags = root.mined
        root.score = Math.max(1, root.score)
        root.ended = true
        ending.restart()
    }

    function lose(index: int): void {
        root.blown = index
        root.from = index
        root.lost = true
        root.ended = true
        blast.play()
        ending.restart()
    }

    Keys.onPressed: event => {
        let column = root.selected % root.columns
        let row = Math.floor(root.selected / root.columns)
        switch (event.key) {
        case Qt.Key_Up:    case Qt.Key_W: row -= 1;    break
        case Qt.Key_Down:  case Qt.Key_S: row += 1;    break
        case Qt.Key_Left:  case Qt.Key_A: column -= 1; break
        case Qt.Key_Right: case Qt.Key_D: column += 1; break
        case Qt.Key_F: root.flag(root.selected); break
        case Qt.Key_Space:
        case Qt.Key_Return:
        case Qt.Key_Enter:
            if (root.over)
                return
            root.dig(root.selected)
            break
        default: return
        }
        // Clamped at the edges rather than wrapping.
        root.selected = Math.max(0, Math.min(root.rows - 1, row)) * root.columns
            + Math.max(0, Math.min(root.columns - 1, column))
        root.keyed = true
        event.accepted = true
    }

    // ── TILES ───────────────────────────────────────────────────────────────

    // One to eight, each told apart by its hue.
    readonly property var inks: [
        Theme.textFaint, GamesService.tints.blue, GamesService.tints.green,
        GamesService.tints.red, GamesService.tints.yellow, Theme.indicatorTimer,
        Theme.accentInk, Theme.text, Theme.textMuted
    ]

    Rectangle {
        id: ground

        anchors.centerIn: parent
        width: root.span + 2 * root.pad
        height: root.rows * root.stride - root.gap + root.foot + 3 * root.pad
        radius: Theme.radiusMedium
        color: Theme.surfaceIn(QsWindow.window)

        Repeater {
            model: root.count

            Item {
                id: tile

                required property int index

                readonly property bool open: root.open[tile.index] === true
                readonly property bool mine: root.mined[tile.index] === true
                readonly property bool flagged: root.flags[tile.index] === true
                readonly property int near: root.near[tile.index] ?? 0
                // Dug up, or shown for what it was once the round is lost.
                readonly property bool bare: tile.open || (root.lost && tile.mine && !tile.flagged)
                readonly property bool wrong: root.lost && tile.flagged && !tile.mine

                // How far from the tile the opening spread from: each waits
                // for the ones before it.
                readonly property int reach: Math.max(
                    Math.abs(tile.index % root.columns - root.from % root.columns),
                    Math.abs(Math.floor(tile.index / root.columns) - Math.floor(root.from / root.columns)))

                x: root.pad + (tile.index % root.columns) * root.stride
                y: root.pad + Math.floor(tile.index / root.columns) * root.stride
                width: root.cell
                height: root.cell

                Rectangle {
                    anchors.fill: parent
                    visible: tile.index === root.blown
                    radius: Theme.radiusCap
                    color: GamesService.tints.red
                }

                Icon {
                    anchors.centerIn: parent
                    visible: root.lost && tile.mine && !tile.flagged
                    name: "bomb"
                    size: Math.round(root.cell * 0.56)
                    active: true
                    color: tile.index === root.blown ? Theme.island : Theme.text
                }

                Text {
                    anchors.centerIn: parent
                    visible: tile.open && tile.near > 0
                    textFormat: Text.PlainText
                    text: `${tile.near}`
                    font.family: Theme.fontDisplay
                    font.pixelSize: Math.round(root.cell * 0.48)
                    font.weight: Font.DemiBold
                    color: root.inks[tile.near]
                }

                Rectangle {
                    id: cover

                    anchors.fill: parent
                    radius: Theme.radiusCap
                    color: hold.containsMouse && !root.ended
                        ? Qt.tint(Theme.surfaceRaisedIn(QsWindow.window), Qt.alpha(root.tint, 0.3))
                        : Theme.surfaceRaisedIn(QsWindow.window)
                    opacity: tile.bare ? 0 : 1
                    scale: tile.bare ? 0.7 : hold.pressed ? Theme.pressed : 1

                    Behavior on color { ColorAnimation { duration: Theme.durationFast } }
                    Behavior on opacity {
                        SequentialAnimation {
                            PauseAnimation { duration: tile.bare ? tile.reach * 24 : 0 }
                            Fade { duration: Theme.durationFast }
                        }
                    }
                    Behavior on scale {
                        SequentialAnimation {
                            PauseAnimation { duration: tile.bare ? tile.reach * 24 : 0 }
                            Move { duration: Theme.durationMedium }
                        }
                    }

                    // The light on the tile, so it stands off the board.
                    Rectangle {
                        anchors.fill: parent
                        radius: parent.radius

                        gradient: Gradient {
                            GradientStop { position: 0.0; color: Qt.rgba(1, 1, 1, 0.09) }
                            GradientStop { position: 0.5; color: Qt.rgba(1, 1, 1, 0.02) }
                            GradientStop { position: 1.0; color: Qt.rgba(0, 0, 0, 0.12) }
                        }
                    }

                    Icon {
                        id: pennant

                        anchors.centerIn: parent
                        visible: tile.flagged
                        name: "flag"
                        size: Math.round(root.cell * 0.54)
                        active: true
                        off: tile.wrong
                        color: tile.wrong ? Theme.textMuted : root.tint

                        onVisibleChanged: if (pennant.visible) planted.restart()

                        Move {
                            id: planted

                            target: pennant
                            property: "scale"
                            from: 1.5
                            to: 1
                            duration: Theme.durationMedium
                        }
                    }
                }

                MouseArea {
                    id: hold

                    anchors.fill: parent
                    // The gaps are the tiles' too, so none swallows a click.
                    anchors.margins: -root.gap / 2
                    enabled: !root.ended
                    hoverEnabled: true
                    acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
                    onClicked: event => {
                        root.selected = tile.index
                        root.keyed = false
                        if (!tile.open && (event.button === Qt.RightButton
                                || (root.flagging && event.button === Qt.LeftButton)))
                            root.flag(tile.index)
                        else if (tile.open || event.button === Qt.LeftButton)
                            root.dig(tile.index)
                    }
                }
            }
        }

        // The keyboard ring, declared after the tiles so it draws over them.
        Rectangle {
            visible: root.keyed && !root.ended
            x: root.pad + (root.selected % root.columns) * root.stride - 2
            y: root.pad + Math.floor(root.selected / root.columns) * root.stride - 2
            width: root.cell + 4
            height: width
            radius: Theme.radiusCap + 2
            color: "transparent"
            border.color: root.tint
            border.width: 2

            Behavior on x { NumberAnimation { duration: Theme.durationFast; easing.type: Theme.easing } }
            Behavior on y { NumberAnimation { duration: Theme.durationFast; easing.type: Theme.easing } }
        }

        Burst {
            id: blast

            x: root.pad + (Math.max(0, root.blown) % root.columns) * root.stride + root.cell / 2 - width / 2
            y: root.pad + Math.floor(Math.max(0, root.blown) / root.columns) * root.stride
                + root.cell / 2 - height / 2
            tint: GamesService.tints.red
            spread: 70
            sparks: 10
            span: 560
        }

        // The mines without a flag yet, and the way to flag without a right
        // button.
        PillButton {
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.bottom: parent.bottom
            anchors.bottomMargin: root.pad
            implicitHeight: root.foot
            horizontalPadding: 20
            icon: "flag"
            text: `${root.remaining}`
            active: root.flagging
            onClicked: {
                root.flagging = !root.flagging
                root.forceActiveFocus()
            }
        }
    }
}
