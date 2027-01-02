// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   T E X T   E N T R Y                                                    │
// │   one line of text · the only field there is                             │
// │                                                                          │
// │   github.com/andreumassanet/impasto                                      │
// │                                                                          │
// ╰──────────────────────────────────────────────────────────────────────────╯

import QtQuick
import Quickshell

import "../theme"

// A pill a line of text is typed in, with a hint while it is empty and, given
// an `icon`, a mark at its head and a cross to empty it. Lit while it has the
// keyboard. The first Escape empties it, the next is let through; `keeps`
// lets every one through.
Rectangle {
    id: root

    property alias text: input.text
    property string placeholder: ""
    property string icon: ""
    property bool keeps: false
    property alias maximumLength: input.maximumLength
    property alias input: input
    // On the island's black rather than on a card.
    property bool onCard: true

    signal edited(string text)
    signal accepted()

    function clear(): void {
        // Not an assignment, which would drop a binding on `text`.
        input.clear()
        root.edited("")
    }

    implicitWidth: 330
    implicitHeight: Theme.segmentHeight
    radius: height / 2
    color: input.activeFocus && root.onCard ? Theme.surfaceRaisedIn(QsWindow.window)
        : root.onCard || input.activeFocus ? Theme.surfaceHoverIn(QsWindow.window)
        : Theme.surfaceIn(QsWindow.window)

    Behavior on color { ColorAnimation { duration: Theme.durationFast } }

    Icon {
        id: mark

        x: 13
        anchors.verticalCenter: parent.verticalCenter
        visible: root.icon !== ""
        name: root.icon
        size: Theme.iconSmall
        color: Theme.textMuted
    }

    TextInput {
        id: input

        anchors.left: parent.left
        anchors.leftMargin: root.icon !== "" ? 40 : 15
        anchors.right: parent.right
        anchors.rightMargin: root.icon !== "" && input.text !== "" ? 34 : 15
        height: parent.height
        verticalAlignment: TextInput.AlignVCenter
        font.family: Theme.fontFamily
        font.pixelSize: Theme.fontSizeSmall
        color: Theme.text
        selectByMouse: true
        selectionColor: Theme.accentFill
        selectedTextColor: Theme.accentOn
        clip: true

        onTextEdited: root.edited(input.text)
        onAccepted: root.accepted()

        Keys.onEscapePressed: event => {
            if (root.keeps || input.text === "") {
                event.accepted = false
                return
            }
            root.clear()
        }

        Text {
            anchors.verticalCenter: parent.verticalCenter
            width: parent.width
            visible: input.text === ""
            textFormat: Text.PlainText
            text: root.placeholder
            elide: Text.ElideRight
            font: input.font
            color: Theme.textFaint
        }
    }

    RoundButton {
        anchors.right: parent.right
        anchors.rightMargin: 4
        anchors.verticalCenter: parent.verticalCenter
        visible: root.icon !== "" && input.text !== ""
        icon: "close"
        size: root.height - 8
        iconSize: 13
        quiet: true
        onClicked: root.clear()
    }
}
