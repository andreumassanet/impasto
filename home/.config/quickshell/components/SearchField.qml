// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   S E A R C H   F I E L D                                                │
// │   the field a panel is searched from · icon, text and what goes beside it│
// │                                                                          │
// │   github.com/andreumassanet/impasto                                      │
// │                                                                          │
// ╰──────────────────────────────────────────────────────────────────────────╯

import QtQuick
import Quickshell

import "../theme"

// The one search field: a card with the text in it, always the keyboard's.
// Children go on its right. `pressed` hands
// over each key before the text takes it; accept it to keep it.
Rectangle {
    id: root

    property string icon: "search"
    // What the field is for, once it is more than a search.
    property color iconColor: Theme.textMuted
    property string placeholder: ""
    property alias text: input.text
    readonly property alias input: input
    default property alias trailing: tail.data

    signal edited(string text)
    signal pressed(var event)

    implicitHeight: Theme.searchHeight
    radius: Theme.radiusMedium
    color: Theme.surfaceIn(QsWindow.window)

    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.IBeamCursor
        onClicked: input.forceActiveFocus()
    }

    Icon {
        id: mark

        x: Theme.rowPadding
        anchors.verticalCenter: parent.verticalCenter
        name: root.icon
        size: Theme.iconLarge
        color: root.iconColor
    }

    TextInput {
        id: input

        anchors.left: mark.right
        anchors.leftMargin: Theme.rowGap
        anchors.right: tail.left
        anchors.rightMargin: Theme.rowGap
        anchors.verticalCenter: parent.verticalCenter
        font.family: Theme.fontFamily
        font.pixelSize: Theme.fontSizeMedium
        color: Theme.text
        clip: true
        selectByMouse: true
        selectionColor: Theme.accentFill
        selectedTextColor: Theme.accentOn

        cursorDelegate: Rectangle {
            id: caret

            property bool lit: true

            width: 2
            radius: 1
            color: Theme.accentInk
            visible: input.activeFocus && caret.lit

            Timer {
                interval: Theme.caretBlink
                repeat: true
                running: input.activeFocus && Theme.lively
                onTriggered: caret.lit = !caret.lit
                onRunningChanged: caret.lit = true
            }

            // Solid while it moves.
            Connections {
                target: input
                function onCursorPositionChanged(): void { caret.lit = true }
            }
        }

        onTextEdited: root.edited(text)
        Keys.onPressed: event => root.pressed(event)

        Text {
            anchors.verticalCenter: parent.verticalCenter
            visible: input.text === ""
            width: parent.width
            elide: Text.ElideRight
            textFormat: Text.PlainText
            text: root.placeholder
            font: input.font
            color: Theme.textFaint
        }
    }

    Row {
        id: tail

        anchors.right: parent.right
        anchors.rightMargin: Math.max(Theme.panelGap, (root.height - childrenRect.height) / 2)
        anchors.verticalCenter: parent.verticalCenter
        spacing: Theme.panelGap
    }
}
