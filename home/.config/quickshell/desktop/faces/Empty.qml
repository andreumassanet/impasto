// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   E M P T Y                                                              │
// │   a widget with nothing to report · what it is, and why                  │
// │                                                                          │
// │   github.com/andreumassanet/impasto                                      │
// │                                                                          │
// ╰──────────────────────────────────────────────────────────────────────────╯

import QtQuick

import "../../theme"
import "../../services"
import "../../components"

// Over the whole face: the mark on a disc, a title and the reason, and
// optionally the one thing to do about it. Beside each other on a wide face,
// stacked on a square.
Item {
    id: root

    property var ink: DesktopService.inkFor(null)
    property string icon: ""
    property Component mark: null
    property bool off: false
    property string title: ""
    property string note: ""
    property string action: ""

    signal chosen()

    readonly property bool wide: root.width > root.height * 1.5
    readonly property int disc: Math.round(Math.min(root.width, root.height)
        * (root.wide ? 0.5 : root.width > 300 ? 0.24 : 0.36))

    anchors.fill: parent

    Rectangle {
        id: ground

        x: root.wide ? 28 : (parent.width - width) / 2
        y: root.wide ? (parent.height - height) / 2 : (parent.height - height - 12 - words.height) / 2
        width: root.disc
        height: root.disc
        radius: width / 2
        color: root.ink.raised

        Icon {
            visible: root.mark === null
            anchors.centerIn: parent
            name: root.icon
            size: Math.round(root.disc * 0.46)
            active: true
            color: root.ink.muted

            Binding on off { when: root.off; value: true }
        }

        Loader {
            anchors.centerIn: parent
            width: Math.round(root.disc * 0.46)
            height: width
            active: root.mark !== null
            sourceComponent: root.mark
        }
    }

    Column {
        id: words

        x: root.wide ? ground.x + ground.width + 22 : 14
        y: root.wide ? (parent.height - height) / 2 : ground.y + ground.height + 12
        width: parent.width - x - 14
        spacing: 2

        Words {
            width: parent.width
            horizontalAlignment: root.wide ? Text.AlignLeft : Text.AlignHCenter
            text: root.title
            font.pixelSize: root.wide ? Theme.fontSizeLarge : Theme.fontSizeRegular
            font.weight: Font.DemiBold
            color: root.ink.text
        }

        Words {
            visible: root.note !== ""
            width: parent.width
            horizontalAlignment: root.wide ? Text.AlignLeft : Text.AlignHCenter
            wrapMode: Text.WordWrap
            maximumLineCount: 2
            // Some of these are written to follow a figure.
            text: root.note.charAt(0).toUpperCase() + root.note.slice(1)
            font.pixelSize: root.wide ? Theme.fontSizeSmall : Theme.fontSizeLabel
            color: root.ink.muted
        }

        Item {
            visible: root.action !== ""
            x: root.wide ? 0 : (parent.width - width) / 2
            width: button.width
            height: button.height + 8

            PillButton {
                id: button

                y: 8
                text: root.action
                onClicked: root.chosen()
            }
        }
    }
}
