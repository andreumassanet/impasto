// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   J O I N E D R O W                                                      │
// │   a row of a joined list · round only at the list's ends                 │
// │                                                                          │
// │   github.com/andreumassanet/impasto                                      │
// │                                                                          │
// ╰──────────────────────────────────────────────────────────────────────────╯

import QtQuick
import Quickshell

import "../theme"

// The one list row. Rows sit `Theme.joinGap` apart; `first` and `last` carry
// the list's corners. `leading` is an icon, `media` anything else put there;
// children go on the right.
Rectangle {
    id: root

    property bool first: true
    property bool last: true
    property string icon: ""
    property real iconLevel: -1
    property color iconColor: root.active ? Theme.accentInk : Theme.textMuted
    property string title: ""
    property string detail: ""
    property bool active: false
    property bool available: true
    property bool interactive: true
    property int padding: Theme.rowPadding
    property alias media: lead.data
    default property alias trailing: tail.data
    readonly property alias hovered: mouse.containsMouse

    signal clicked()

    implicitHeight: root.detail === "" ? Theme.rowHeight : Theme.rowTall
    topLeftRadius: root.first ? Theme.radiusMedium : Theme.radiusJoin
    topRightRadius: topLeftRadius
    bottomLeftRadius: root.last ? Theme.radiusMedium : Theme.radiusJoin
    bottomRightRadius: bottomLeftRadius
    color: root.active ? Theme.accentTint
        : root.interactive && mouse.containsMouse ? Theme.surfaceHoverIn(QsWindow.window)
        : Theme.surfaceIn(QsWindow.window)

    Behavior on color { ColorAnimation { duration: Theme.durationFast } }

    MouseArea {
        id: mouse

        anchors.fill: parent
        enabled: root.interactive && root.available
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.clicked()
    }

    Item {
        anchors.fill: parent
        anchors.leftMargin: root.padding
        anchors.rightMargin: root.padding
        opacity: root.available ? 1 : Theme.disabled

        Item {
            id: lead

            readonly property bool used: root.icon !== "" || lead.children.length > 1

            anchors.verticalCenter: parent.verticalCenter
            width: lead.used ? childrenRect.width : 0
            height: childrenRect.height

            Icon {
                visible: root.icon !== ""
                name: root.icon
                size: visible ? Theme.iconLarge : 0
                active: root.active
                color: root.iconColor

                Binding on level { when: root.iconLevel >= 0; value: root.iconLevel }
            }
        }

        Column {
            anchors.left: lead.right
            anchors.leftMargin: lead.used ? Theme.rowGap : 0
            anchors.right: tail.left
            anchors.rightMargin: tail.width > 0 ? Theme.rowGap : 0
            anchors.verticalCenter: parent.verticalCenter
            spacing: 2

            Text {
                width: parent.width
                textFormat: Text.PlainText
                text: root.title
                elide: Text.ElideRight
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSizeRegular
                font.weight: root.active ? Font.DemiBold : Font.Medium
                color: Theme.text
            }

            Text {
                visible: root.detail !== ""
                width: parent.width
                textFormat: Text.PlainText
                text: root.detail
                elide: Text.ElideRight
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSizeSmall
                color: root.active ? Theme.accentInk : Theme.textMuted
            }
        }

        Row {
            id: tail

            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            spacing: 10
        }
    }
}
