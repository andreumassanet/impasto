// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   S T A G E   I S L A N D                                                │
// │   the island in a preview · at rest, or opened out over what it holds    │
// │                                                                          │
// │   github.com/andreumassanet/impasto                                      │
// │                                                                          │
// ╰──────────────────────────────────────────────────────────────────────────╯

import QtQuick
import Quickshell

import "../../theme"
import "../../services"
import "../../components"

// Where the island would be over the item it is put in, in its own style and
// ground, cut into the top edge or floating. Children are drawn inside it.
Item {
    id: root

    property bool notched: SettingsService.notched
    property int corner: Theme.capsuleHeight / 2
    property real restWidth: 236
    property real restHeight: Theme.capsuleHeight
    // Nothing of its own under it, on a band that is the ground already.
    property bool bare: false

    readonly property int pad: root.notched ? Theme.barTopMargin : 0

    default property alias content: inside.data

    anchors.horizontalCenter: parent ? parent.horizontalCenter : undefined
    y: root.notched ? 0 : Theme.barTopMargin
    width: root.restWidth
    height: root.restHeight + root.pad

    Behavior on y { Move {} }
    Behavior on width { Move {} }
    Behavior on height { Move {} }

    Rectangle {
        id: shape

        anchors.fill: parent
        visible: !root.bare
        radius: Math.min(root.corner, height / 2)
        topLeftRadius: root.notched ? 0 : radius
        topRightRadius: root.notched ? 0 : radius
        color: Theme.islandGround
        border.color: Theme.islandRim
        border.width: Theme.glass && !root.notched ? 1 : 0

        GlassSheen {
            shape: shape
            visible: Theme.glass
            edges: !root.notched
        }
    }

    NotchFillet {
        visible: root.notched && !root.bare
        x: -width
        mirrored: true
    }

    NotchFillet {
        visible: root.notched && !root.bare
        x: root.width
    }

    Item {
        id: inside

        y: root.pad / 2
        width: parent.width
        height: parent.height - root.pad
    }
}
