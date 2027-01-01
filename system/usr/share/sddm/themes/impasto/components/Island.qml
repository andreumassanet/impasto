// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   I S L A N D                                                            │
// │   a padlock at rest, the account and the password awake                  │
// │                                                                          │
// │   github.com/andreumassanet/impasto                                      │
// │                                                                          │
// ╰──────────────────────────────────────────────────────────────────────────╯

import QtQuick

import "."

// The lock screen's island, floating at the top: at the bar's resting size
// it holds a padlock; awake, it opens into what is put inside, laid out at
// the open size and shown as the island reaches it.
Item {
    id: root

    property bool open: false

    // 1 while the screen stands, 0 once the password is right.
    property real held: 1

    // How tall what is inside is.
    property real holds: 0

    default property alias inside: room.data

    readonly property int restWidth: 112
    readonly property int openWidth: 360
    readonly property real openBottom: root.y + room.y + root.holds + Theme.panelPadding

    property real grown: root.open ? 1 : 0

    anchors.horizontalCenter: parent.horizontalCenter
    y: Theme.barTopMargin
    width: root.open ? root.openWidth : root.restWidth
    height: root.open ? root.holds + 2 * Theme.panelPadding : Theme.capsuleHeight

    Behavior on width { Move {} }
    Behavior on height { Move {} }
    Behavior on grown { Move {} }

    Rectangle {
        anchors.fill: parent
        radius: Math.min(Theme.capsuleHeight / 2
            + (Theme.radiusLarge - Theme.capsuleHeight / 2) * root.grown, height / 2)
        color: Theme.island
    }

    Padlock {
        anchors.centerIn: parent
        opacity: root.held * Math.max(0, 1 - 3 * root.grown)
    }

    Item {
        anchors.fill: parent
        clip: true

        Item {
            id: room

            anchors.horizontalCenter: parent.horizontalCenter
            y: Theme.panelPadding
            width: root.openWidth - 2 * Theme.panelPadding
            height: root.holds
            opacity: root.held * Math.max(0, 2 * root.grown - 1)
        }
    }
}
