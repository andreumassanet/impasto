// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   W I D G E T   F A C E                                                  │
// │   what every widget's face is built on · margins, heading, sizes         │
// │                                                                          │
// │   github.com/andreumassanet/impasto                                      │
// │                                                                          │
// ╰──────────────────────────────────────────────────────────────────────────╯

import QtQuick

import "../../theme"
import "../../services"
import "../../components"

// The one layout behind every face: the same margin on every side, the
// module's mark and name on the first line, an aside at its end, and the rest
// of the room from `body` down. A face lays itself out at whatever shape it
// is given; `scaled` sizes figures and drawings to the square, whose side
// depends on the screen, while words keep the shell's own type sizes.
Item {
    id: root

    property string family: "2x2"
    property string variant: ""

    // Colours resolved by the widget. Faces read these rather than `Theme`.
    property var ink: DesktopService.inkFor(null)

    // The desktop row, for what is the widget's own. Null on the tray.
    property var row: null

    readonly property bool small: root.family === "2x2"
    readonly property bool wide: root.family === "4x2"
    readonly property bool large: root.family === "4x4"
    readonly property bool band: root.family === "8x2"

    readonly property int pad: Theme.widgetPadding

    // The side of one 2×2 square, and what is under a second one on a 4×4.
    readonly property real side: root.large
        ? (root.height - Theme.desktopGutter) / 2 : root.height
    readonly property real half: root.side + Theme.desktopGutter

    function scaled(size: real): int {
        return Math.round(size * root.side / 200)
    }

    // ── HEADING ─────────────────────────────────────────────────────────────

    property string icon: ""
    property string title: ""
    property string aside: ""
    property color tint: root.ink.accent
    property color asideTint: root.ink.faint
    // For a mark that is not in the icon set.
    property Component mark: null

    readonly property bool headed: root.title !== ""

    // Where the room under the heading starts.
    readonly property int body: root.headed ? 46 : root.pad

    Item {
        id: head

        visible: root.headed
        x: root.pad
        y: root.pad - 2
        width: root.width - 2 * root.pad
        height: 22

        Icon {
            id: symbol

            visible: root.icon !== "" && root.mark === null
            anchors.verticalCenter: parent.verticalCenter
            name: root.icon
            size: Theme.iconMedium
            active: true
            color: root.tint
        }

        Loader {
            anchors.verticalCenter: parent.verticalCenter
            width: Theme.iconMedium
            height: Theme.iconMedium
            active: root.mark !== null
            sourceComponent: root.mark
        }

        Words {
            x: root.icon !== "" || root.mark !== null ? 28 : 0
            anchors.verticalCenter: parent.verticalCenter
            width: parent.width - x - (last.visible ? last.width + 8 : 0)
            text: root.title
            font.weight: Font.DemiBold
            color: root.ink.muted
        }

        Words {
            id: last

            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            visible: root.aside !== ""
            text: root.aside
            color: root.asideTint
        }
    }
}
