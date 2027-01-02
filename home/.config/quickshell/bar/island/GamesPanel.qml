// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   G A M E S   P A N E L                                                  │
// │   arcade · the game shelf and the running game                           │
// │                                                                          │
// │   github.com/andreumassanet/impasto                                      │
// │                                                                          │
// ╰──────────────────────────────────────────────────────────────────────────╯

import QtQuick
import Quickshell
import QtQuick.Layouts

import "../../theme"
import "../../services"
import "../../components"
import "./games"

// The arcade: a shelf of tiles, one per game with its best (the arrows move,
// Enter plays, a click plays). Opening a game morphs the island to that game's
// size. Escape goes back to the shelf, then closes.
//
// The frame around each game lives here: score and best, the way back, the
// game-over overlay, and R to restart. The games themselves know nothing about bests.
FocusScope {
    id: root

    signal closed()

    readonly property string playing: GamesService.playing
    readonly property var game: GamesService.entry(root.playing)

    // Focus on open, or the arrows go to whatever had the keyboard before.
    Component.onCompleted: root.forceActiveFocus()

    // Closing the panel leaves the game, so it reopens on the shelf.
    Component.onDestruction: GamesService.leave()

    Keys.onEscapePressed: event => {
        if (root.playing === "") {
            event.accepted = false
            return
        }
        GamesService.leave()
    }

    Loader {
        anchors.fill: parent
        focus: true
        sourceComponent: root.playing === "" ? shelf : frame
    }

    // ── SHELF ───────────────────────────────────────────────────────────────

    Component {
        id: shelf

        Item {
            id: page

            readonly property int count: GamesService.catalogue.length

            // At the declared size, not the island's, which is still growing.
            readonly property int roomWidth: GamesService.shelfWidth - 2 * Theme.panelPadding
            readonly property int tileWidth: Math.floor((page.roomWidth
                - (GamesService.shelfColumns - 1) * Theme.panelGap) / GamesService.shelfColumns)

            // The game the keyboard is on: the one last opened, to begin with.
            property int current: Math.max(0, GamesService.catalogue.findIndex(
                item => item.id === GamesService.lastOpened))

            // Explicit: `focus: true` down the chain does not reach an item
            // inside a Loader.
            Component.onCompleted: page.forceActiveFocus()

            function goTo(index: int): void {
                page.current = Math.max(0, Math.min(page.count - 1, index))
            }

            function play(): void {
                const chosen = GamesService.catalogue[page.current]
                if (chosen)
                    GamesService.open(chosen.id)
            }

            Keys.onLeftPressed: page.goTo(page.current - 1)
            Keys.onRightPressed: page.goTo(page.current + 1)
            Keys.onUpPressed: {
                if (page.current >= GamesService.shelfColumns)
                    page.goTo(page.current - GamesService.shelfColumns)
            }
            Keys.onDownPressed: page.goTo(page.current + GamesService.shelfColumns)
            Keys.onReturnPressed: page.play()
            Keys.onEnterPressed: page.play()
            Keys.onSpacePressed: page.play()
            Keys.onPressed: event => {
                if (event.key === Qt.Key_Home)
                    page.goTo(0)
                else if (event.key === Qt.Key_End)
                    page.goTo(page.count - 1)
                else
                    return
                event.accepted = true
            }

            Grid {
                y: Theme.panelTop - Theme.panelPadding
                columns: GamesService.shelfColumns
                spacing: Theme.panelGap

                Repeater {
                    model: GamesService.catalogue

                    Rise {
                        id: slot

                        required property int index
                        required property var modelData

                        readonly property bool chosen: slot.index === page.current
                        readonly property color tint: GamesService.tintOf(slot.modelData.id)

                        order: Math.floor(slot.index / GamesService.shelfColumns)
                            + slot.index % GamesService.shelfColumns
                        width: page.tileWidth
                        height: GamesService.tileHeight

                        Rectangle {
                            anchors.fill: parent
                            radius: Theme.radiusMedium
                            color: slot.chosen ? Theme.accentTint
                                : press.containsMouse ? Theme.surfaceHoverIn(QsWindow.window)
                                : Theme.surfaceIn(QsWindow.window)
                            scale: press.pressed ? Theme.pressed : 1

                            Behavior on color { ColorAnimation { duration: Theme.durationFast } }
                            Behavior on scale { Move { duration: Theme.durationMedium } }

                            Column {
                                anchors.centerIn: parent
                                width: parent.width - 12

                                // The drawing in the tint its board is in.
                                Icon {
                                    anchors.horizontalCenter: parent.horizontalCenter
                                    name: slot.modelData.icon
                                    size: 34
                                    active: true
                                    color: slot.tint
                                }

                                Item { width: 1; height: 9 }

                                Text {
                                    width: parent.width
                                    horizontalAlignment: Text.AlignHCenter
                                    textFormat: Text.PlainText
                                    text: slot.modelData.name
                                    elide: Text.ElideRight
                                    font.family: Theme.fontFamily
                                    font.pixelSize: Theme.fontSizeSmall
                                    font.weight: Font.DemiBold
                                    color: Theme.text
                                }

                                Item { width: 1; height: 2 }

                                Text {
                                    width: parent.width
                                    horizontalAlignment: Text.AlignHCenter
                                    textFormat: Text.PlainText
                                    text: GamesService.played(slot.modelData.id)
                                        ? Tr.t("Best %1").arg(GamesService.bestText(slot.modelData.id))
                                        : Tr.tIn("games", "New")
                                    elide: Text.ElideRight
                                    font.family: Theme.fontFamily
                                    font.pixelSize: Theme.fontSizeLabel
                                    font.features: ({ "tnum": 1 })
                                    color: slot.chosen ? Theme.accentInk
                                        : GamesService.played(slot.modelData.id) ? Theme.textMuted : Theme.textFaint
                                }
                            }

                            MouseArea {
                                id: press

                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    page.current = slot.index
                                    page.play()
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    // ── FRAME ───────────────────────────────────────────────────────────────

    Component {
        id: frame

        ColumnLayout {
            id: round

            // Whether the round that just ended beat the best. Set from the
            // record, and cleared on restart.
            property bool beaten: false

            readonly property var played: board.game
            readonly property bool over: round.played ? round.played.over : false
            readonly property int score: round.played ? round.played.score : 0
            // A puzzle is solved, or lost if it has a way to be; the rest just
            // end.
            readonly property bool solved: root.game !== null && root.game.lower
                && !(round.played && round.played.lost === true)
            readonly property string unit: ({
                moves: Tr.t("Moves"), seconds: Tr.t("Time")
            })[root.game ? root.game.unit : ""] ?? Tr.t("Score")

            spacing: GamesService.stripGap

            function again(): void {
                round.beaten = false
                if (round.played)
                    round.played.restart()
            }

            // R restarts at any time. Enter and Space do too once the round
            // is over; while it runs they belong to the game. No game uses R.
            // A key still held from the round does not start the next one.
            Keys.onPressed: event => {
                if (event.isAutoRepeat)
                    return
                const again = event.key === Qt.Key_R
                    || (round.over && (event.key === Qt.Key_Return
                        || event.key === Qt.Key_Enter || event.key === Qt.Key_Space))
                if (!again)
                    return
                round.again()
                event.accepted = true
            }

            Connections {
                target: round.played

                function onFinished(score: int): void {
                    round.beaten = GamesService.record(root.playing, score)
                }
            }

            // The way back, the score and the best, and a new round. No name
            // and no key hints.
            Item {
                Layout.fillWidth: true
                Layout.fillHeight: false
                Layout.preferredHeight: GamesService.stripHeight

                RoundButton {
                    anchors.left: parent.left
                    anchors.verticalCenter: tally.verticalCenter
                    icon: "left"
                    onClicked: GamesService.leave()
                }

                Row {
                    id: tally

                    anchors.horizontalCenter: parent.horizontalCenter
                    anchors.bottom: parent.bottom
                    height: Theme.panelHeader
                    spacing: 32

                    // One figure over its name. The score's beats when it
                    // changes, so every game has one piece of feedback the
                    // frame gives it for free.
                    component Reading: Column {
                        id: reading

                        property string label: ""
                        property int value: 0
                        property bool leads: false
                        property bool beats: false

                        anchors.verticalCenter: parent.verticalCenter

                        onValueChanged: if (reading.beats && reading.value !== 0) beat.restart()

                        Text {
                            id: figure

                            anchors.horizontalCenter: parent.horizontalCenter
                            textFormat: Text.PlainText
                            text: GamesService.say(root.playing, reading.value)
                            font.family: Theme.fontDisplay
                            font.pixelSize: Theme.fontSizeTitle
                            font.weight: Font.DemiBold
                            font.features: ({ "tnum": 1 })
                            color: reading.leads ? Theme.text : Theme.textMuted

                            Move {
                                id: beat

                                target: figure
                                property: "scale"
                                from: 1.22
                                to: 1
                                duration: Theme.durationMedium
                            }
                        }

                        Text {
                            anchors.horizontalCenter: parent.horizontalCenter
                            textFormat: Text.PlainText
                            text: reading.label
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.fontSizeLabel
                            color: Theme.textMuted
                        }
                    }

                    Reading {
                        label: round.unit
                        value: round.score
                        leads: true
                        // A clock would beat every second.
                        beats: root.game !== null && root.game.unit !== "seconds"
                    }

                    Reading {
                        visible: GamesService.played(root.playing)
                        label: Tr.t("Best")
                        value: GamesService.bestOf(root.playing)
                    }
                }

                RoundButton {
                    anchors.right: parent.right
                    anchors.verticalCenter: tally.verticalCenter
                    icon: "restart"
                    onClicked: {
                        round.again()
                        if (round.played)
                            round.played.forceActiveFocus()
                    }
                }
            }

            Item {
                Layout.fillWidth: true
                Layout.fillHeight: true

                GameBoard {
                    id: board

                    anchors.fill: parent
                    gameId: root.playing
                    tint: GamesService.tintOf(root.playing)
                }

                // Over the board once the round ends; the board stays visible
                // beneath it.
                Rectangle {
                    anchors.fill: parent
                    visible: opacity > 0
                    opacity: round.over ? 1 : 0
                    radius: Theme.radiusMedium
                    color: Theme.scrim

                    Behavior on opacity {
                        Fade {}
                    }

                    // A beaten best throws a ring behind the card.
                    Burst {
                        id: fanfare

                        anchors.centerIn: parent
                        tint: Theme.indicatorWarn
                        spread: 120
                        sparks: 10
                        span: 620
                    }

                    // `parent` inside a Connections is the Burst's parent, not
                    // the Burst, so the ring is played by name.
                    Connections {
                        target: round

                        function onBeatenChanged(): void {
                            if (round.beaten)
                                fanfare.play()
                        }
                    }

                    // The end of the round on a card of its own, which lands
                    // rather than appears.
                    Rectangle {
                        id: card

                        anchors.centerIn: parent
                        width: Math.max(220, ending.implicitWidth + 56)
                        height: ending.implicitHeight + 44
                        radius: Theme.radiusMedium
                        color: Theme.surfaceIn(QsWindow.window)
                        scale: round.over ? 1 : Theme.pressed

                        Behavior on scale { Move {} }

                        Column {
                            id: ending

                            anchors.centerIn: parent
                            Icon {
                                anchors.horizontalCenter: parent.horizontalCenter
                                name: round.beaten ? "star" : root.game ? root.game.icon : ""
                                size: 40
                                active: true
                                color: round.beaten ? Theme.indicatorWarn : board.tint
                            }

                            Item { width: 1; height: 10 }

                            Text {
                                anchors.horizontalCenter: parent.horizontalCenter
                                textFormat: Text.PlainText
                                text: round.beaten ? Tr.t("New best")
                                    : round.solved ? Tr.t("Solved") : Tr.t("Game over")
                                font.family: Theme.fontFamily
                                font.pixelSize: Theme.fontSizeMedium
                                font.weight: Font.DemiBold
                                color: Theme.text
                            }

                            Text {
                                anchors.horizontalCenter: parent.horizontalCenter
                                textFormat: Text.PlainText
                                text: GamesService.say(root.playing, round.score)
                                font.family: Theme.fontDisplay
                                font.pixelSize: Theme.fontSizeFigure
                                font.weight: Font.DemiBold
                                font.features: ({ "tnum": 1 })
                                color: round.beaten ? Theme.indicatorWarn : Theme.text
                            }

                            Text {
                                anchors.horizontalCenter: parent.horizontalCenter
                                textFormat: Text.PlainText
                                text: round.unit
                                font.family: Theme.fontFamily
                                font.pixelSize: Theme.fontSizeSmall
                                color: Theme.textMuted
                            }

                            Item { width: 1; height: 16 }

                            PillButton {
                                anchors.horizontalCenter: parent.horizontalCenter
                                implicitHeight: Theme.controlHeight
                                horizontalPadding: 20
                                text: Tr.t("Play again")
                                active: true
                                onClicked: round.again()
                            }
                        }
                    }

                    // A click on the wash is the same as the button.
                    MouseArea {
                        anchors.fill: parent
                        z: -1
                        onClicked: round.again()
                    }
                }
            }
        }
    }
}
