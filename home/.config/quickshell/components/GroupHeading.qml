// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   G R O U P   H E A D I N G                                              │
// │   settings group heading · with optional details                         │
// │                                                                          │
// │   github.com/andreumassanet/impasto                                      │
// │                                                                          │
// ╰──────────────────────────────────────────────────────────────────────────╯

import QtQuick
import QtQuick.Layouts

import "../theme"

// A settings group's name. `note` and `hint` open together behind the info
// mark, by click rather than hover so the page does not shift under the
// pointer.
ColumnLayout {
    id: root

    property string title: ""
    property string note: ""
    property string hint: ""

    property bool opened: false

    readonly property string told:
        [root.note, root.hint].filter(text => text !== "").join(" ")

    Layout.fillWidth: true
    spacing: 4

    RowLayout {
        Layout.fillWidth: true
        Layout.leftMargin: 6
        spacing: 6

        Text {
            textFormat: Text.PlainText
            text: root.title
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSizeSmall
            font.weight: Font.DemiBold
            color: Theme.textMuted
        }

        Icon {
            visible: root.told !== ""
            name: "info"
            size: Theme.iconSmall
            active: root.opened
            color: root.opened ? Theme.accentInk
                : hintMouse.containsMouse ? Theme.text : Theme.textFaint

            MouseArea {
                id: hintMouse
                anchors.fill: parent
                anchors.margins: -6
                hoverEnabled: true
                cursorShape: Qt.WhatsThisCursor
                onClicked: root.opened = !root.opened
            }
        }

        Item { Layout.fillWidth: true }
    }

    Text {
        Layout.fillWidth: true
        Layout.leftMargin: 6
        Layout.rightMargin: 20
        Layout.bottomMargin: 4
        visible: root.opened && root.told !== ""
        textFormat: Text.PlainText
        text: root.told
        wrapMode: Text.WordWrap
        lineHeight: 1.15
        font.family: Theme.fontFamily
        font.pixelSize: Theme.fontSizeSmall
        color: Theme.textMuted
    }
}
