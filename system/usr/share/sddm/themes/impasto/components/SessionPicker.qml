// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   S E S S I O N   P I C K E R                                            │
// │   session picker · unfolds upward                                        │
// │                                                                          │
// │   github.com/andreumassanet/impasto                                      │
// │                                                                          │
// ╰──────────────────────────────────────────────────────────────────────────╯

import QtQuick

import "."

// Session chooser in the bottom-right corner; the list unfolds upward.
Item {
    id: root

    property var sessions: null
    property int currentIndex: 0
    property bool expanded: false

    // Read through delegates by role name: SDDM's models have no get(), and
    // numeric role 260 means different things in its user and session models.
    Instantiator {
        id: rows

        model: root.sessions

        delegate: QtObject {
            required property string name
        }
    }

    readonly property var current: rows.count > 0
        ? rows.objectAt(Math.max(0, Math.min(root.currentIndex, rows.count - 1)))
        : null

    readonly property string sessionName: root.current !== null ? root.current.name : ""

    implicitWidth: chip.width
    implicitHeight: Theme.controlHeight

    Capsule {
        id: chip

        anchors.bottom: parent.bottom
        anchors.left: parent.left
        width: label.width + 32
        height: Theme.controlHeight
        hovered: mouse.containsMouse

        Row {
            id: label

            anchors.centerIn: parent
            spacing: 8

            Icon {
                anchors.verticalCenter: parent.verticalCenter
                name: "monitor"
                size: Theme.iconBar
            }

            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: root.sessionName
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSizeSmall
                font.weight: Font.DemiBold
                color: Theme.text
            }
        }

        MouseArea {
            id: mouse

            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: root.expanded = !root.expanded
        }
    }

    Capsule {
        id: sheet

        anchors.bottom: chip.top
        anchors.bottomMargin: Theme.panelGap
        anchors.right: chip.right
        // Wide enough for names like "Hyprland (uwsm-managed)".
        width: Math.max(310, chip.width)
        height: list.height + 2 * Theme.panelPadding
        radius: Theme.radiusLarge
        visible: opacity > 0
        opacity: root.expanded ? 1 : 0
        scale: root.expanded ? 1 : Theme.pressed
        transformOrigin: Item.BottomRight

        Behavior on opacity {
            NumberAnimation { duration: Theme.durationMedium; easing.type: Theme.easing }
        }
        Behavior on scale { Move {} }

        Column {
            id: list

            anchors.centerIn: parent
            width: parent.width - 2 * Theme.panelPadding
            spacing: Theme.joinGap

            Repeater {
                model: root.sessions

                ListRow {
                    required property int index
                    required property string name

                    width: list.width
                    first: index === 0
                    last: index === rows.count - 1
                    active: index === root.currentIndex
                    title: name
                    onClicked: {
                        root.currentIndex = index
                        root.expanded = false
                    }
                }
            }
        }
    }
}
