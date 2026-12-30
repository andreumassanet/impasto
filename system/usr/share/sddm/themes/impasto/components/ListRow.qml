// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   L I S T   R O W                                                        │
// │   one choice in a list, joined to the ones beside it                     │
// │                                                                          │
// │   github.com/andreumassanet/impasto                                      │
// │                                                                          │
// ╰──────────────────────────────────────────────────────────────────────────╯

import QtQuick

import "."

// The shell's `JoinedRow`: rows sit `Theme.joinGap` apart, and `first` and
// `last` carry the list's corners. Children go on the left.
Rectangle {
    id: root

    property bool first: true
    property bool last: true
    property bool active: false
    property string title: ""
    default property alias media: lead.data

    signal clicked()

    implicitHeight: Theme.rowHeight
    topLeftRadius: root.first ? Theme.radiusMedium : Theme.radiusJoin
    topRightRadius: topLeftRadius
    bottomLeftRadius: root.last ? Theme.radiusMedium : Theme.radiusJoin
    bottomRightRadius: bottomLeftRadius
    color: root.active ? Theme.accentTint
        : mouse.containsMouse ? Theme.islandSurfaceHover : Theme.islandSurface

    Behavior on color { ColorAnimation { duration: Theme.durationFast } }

    Row {
        id: lead

        anchors.left: parent.left
        anchors.leftMargin: Theme.rowPadding
        anchors.verticalCenter: parent.verticalCenter
    }

    // Anchored so the tick's column is always reserved.
    Text {
        anchors.left: lead.right
        anchors.leftMargin: lead.width > 0 ? Theme.rowGap : 0
        anchors.right: tick.left
        anchors.rightMargin: Theme.rowGap
        anchors.verticalCenter: parent.verticalCenter
        text: root.title
        elide: Text.ElideRight
        font.family: Theme.fontFamily
        font.pixelSize: Theme.fontSizeRegular
        font.weight: root.active ? Font.DemiBold : Font.Medium
        color: Theme.text
    }

    Icon {
        id: tick

        anchors.right: parent.right
        anchors.rightMargin: Theme.rowPadding
        anchors.verticalCenter: parent.verticalCenter
        visible: root.active
        name: "check"
        color: Theme.accentInk
    }

    MouseArea {
        id: mouse

        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.clicked()
    }
}
