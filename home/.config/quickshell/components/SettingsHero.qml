// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   S E T T I N G S   H E R O                                              │
// │   settings page heading                                                  │
// │                                                                          │
// │   github.com/andreumassanet/impasto                                      │
// │                                                                          │
// ╰──────────────────────────────────────────────────────────────────────────╯

import QtQuick
import QtQuick.Layouts

import "../theme"

// Every settings page's header: its mark, its name, one plain sentence, and
// the window's buttons at the end.
RowLayout {
    id: root

    property string icon: ""
    property string title: ""
    property string detail: ""

    default property alias buttons: tail.data

    spacing: 14

    Rectangle {
        implicitWidth: 48
        implicitHeight: 48
        radius: 16
        color: Theme.accentFill

        Icon {
            anchors.centerIn: parent
            name: root.icon
            size: 26
            active: true
            color: Theme.accentOn
        }
    }

    ColumnLayout {
        Layout.fillWidth: true
        spacing: 0

        Text {
            Layout.fillWidth: true
            textFormat: Text.PlainText
            text: root.title
            elide: Text.ElideRight
            font.family: Theme.fontDisplay
            font.pixelSize: Theme.fontSizeTitle
            font.weight: Font.DemiBold
            color: Theme.text
        }

        Text {
            Layout.fillWidth: true
            textFormat: Text.PlainText
            text: root.detail
            elide: Text.ElideRight
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSizeSmall
            color: Theme.textMuted
        }
    }

    Row {
        id: tail

        Layout.alignment: Qt.AlignVCenter
        spacing: 6
    }
}
