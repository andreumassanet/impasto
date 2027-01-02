// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   P O P   M E N U                                                        │
// │   context menu · opened at the click position                            │
// │                                                                          │
// │   github.com/andreumassanet/impasto                                      │
// │                                                                          │
// ╰──────────────────────────────────────────────────────────────────────────╯

import QtQuick
import Quickshell

import "../theme"

// The one context menu: the wallpaper's, a widget's, a note's and a row's.
//
// Drawn inside the owning surface, not as a popup (see `DockMenu`). It never
// takes the keyboard: it closes on a click outside, a right click, or a
// choice. Its plate is solid whatever is under it, so it reads over anything.
//
//   rows   [{ id, label, icon, warn }] — `warn` reddens under the pointer,
//          for destructive actions
Item {
    id: root

    property var rows: []

    signal chosen(string id)

    implicitWidth: Theme.dockMenuWidth
    implicitHeight: column.implicitHeight + 2 * Theme.dockMenuPadding
    width: implicitWidth
    height: implicitHeight
    opacity: 0
    scale: 0.96
    transformOrigin: Item.Top

    Component.onCompleted: { root.opacity = 1; root.scale = 1 }

    Behavior on opacity { Fade { duration: Theme.durationFast } }
    Behavior on scale { Move { duration: Theme.durationMedium } }

    Rectangle {
        anchors.fill: parent
        radius: Theme.radiusMedium + Theme.dockMenuPadding
        color: Theme.islandSurfaceHover
    }

    Column {
        id: column

        x: Theme.dockMenuPadding
        y: Theme.dockMenuPadding
        width: root.width - 2 * Theme.dockMenuPadding

        Repeater {
            model: ScriptModel {
                values: root.rows
            }

            Rectangle {
                id: row

                required property var modelData
                readonly property color ink: row.modelData.warn && rowMouse.containsMouse
                    ? Theme.red : Theme.text

                width: column.width
                height: Theme.controlHeight
                radius: Theme.radiusMedium
                color: rowMouse.containsMouse ? Theme.islandRaised : Qt.alpha(Theme.islandRaised, 0)

                Behavior on color { ColorAnimation { duration: Theme.durationFast } }

                Icon {
                    x: 12
                    anchors.verticalCenter: parent.verticalCenter
                    name: row.modelData.icon ?? ""
                    size: Theme.iconBar
                    color: row.ink === Theme.text ? Theme.textMuted : row.ink
                }

                Text {
                    x: 40
                    width: parent.width - x - 12
                    anchors.verticalCenter: parent.verticalCenter
                    textFormat: Text.PlainText
                    text: row.modelData.label
                    elide: Text.ElideRight
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSizeRegular
                    font.weight: Font.Medium
                    color: row.ink
                }

                MouseArea {
                    id: rowMouse

                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.chosen(row.modelData.id)
                }
            }
        }
    }
}
