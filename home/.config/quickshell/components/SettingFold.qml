// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   S E T T I N G   F O L D                                                │
// │   a settings row that opens the ones under it                            │
// │                                                                          │
// │   github.com/andreumassanet/impasto                                      │
// │                                                                          │
// ╰──────────────────────────────────────────────────────────────────────────╯

import QtQuick
import QtQuick.Layouts
import Quickshell

import "../theme"

// A row that opens the rows under it: what few people change on a page, or one
// thing of a list with settings of its own. Closed, the search still finds
// what is inside, and opens it. Sits in a `SettingGroup`.
ColumnLayout {
    id: root

    property string label: Tr.t("More options")
    property string reading: ""
    property bool alarm: false
    property bool open: false

    // Before the name, and between it and the chevron.
    property alias lead: before.data
    property alias control: after.data

    default property alias rows: inner.data

    // For the search: that this is a fold, what it holds, and whether it has
    // just taken you to it.
    readonly property bool folds: true
    readonly property alias inside: inner
    property bool found: false

    Layout.fillWidth: true
    spacing: Theme.joinGap

    Item {
        Layout.fillWidth: true
        implicitHeight: Theme.rowTall

        SettingGround {
            lit: root.found
            over: mouse.containsMouse
        }

        MouseArea {
            id: mouse

            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: root.open = !root.open
        }

        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: Theme.rowPadding
            anchors.rightMargin: Theme.rowPadding
            spacing: Theme.rowGap

            Row {
                id: before

                Layout.alignment: Qt.AlignVCenter
                visible: before.children.length > 0
            }

            SettingLabel {
                Layout.fillWidth: true
                Layout.alignment: Qt.AlignVCenter
                label: root.label
                reading: root.reading
                alarm: root.alarm
            }

            Row {
                id: after

                Layout.alignment: Qt.AlignVCenter
                visible: after.children.length > 0
                spacing: 4
            }

            Icon {
                name: "down"
                size: Theme.iconMedium
                rotation: root.open ? 180 : 0
                color: mouse.containsMouse ? Theme.text : Theme.textMuted

                Behavior on rotation { Move {} }
            }
        }
    }

    ColumnLayout {
        id: inner

        Layout.fillWidth: true
        visible: root.open
        opacity: root.open ? 1 : 0
        spacing: Theme.joinGap

        Behavior on opacity { Fade {} }
    }
}
