// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   F O N T   P I C K E R                                                  │
// │   every family rendered in itself                                        │
// │                                                                          │
// │   github.com/andreumassanet/impasto                                      │
// │                                                                          │
// ╰──────────────────────────────────────────────────────────────────────────╯

import QtQuick
import QtQuick.Layouts
import Quickshell

import "../theme"
import "../components"

// The installed families, each row set in the family it names, opening on the
// one in use. Sits in a `SettingBlock`.
ColumnLayout {
    id: root

    property var families: []
    property string current: ""
    property string sample: ""

    signal picked(string family)

    // The stored value may be a comma-separated stack; the first entry is
    // the one selected.
    readonly property string preferred: root.current.split(",")[0].trim()

    Item {
        Layout.fillWidth: true
        Layout.fillHeight: true

        Text {
            anchors.centerIn: parent
            visible: root.families.length === 0
            text: Tr.t("Reading installed fonts…")
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSizeSmall
            color: Theme.textMuted
        }

        ListView {
            id: list

            anchors.fill: parent
            clip: true
            model: ScriptModel {
                values: root.families
            }
            boundsBehavior: Flickable.StopAtBounds
            onCountChanged: Qt.callLater(list.settle)
            Component.onCompleted: Qt.callLater(list.settle)

            function settle(): void {
                const at = root.families.indexOf(root.preferred)
                if (at >= 0)
                    list.positionViewAtIndex(at, ListView.Center)
            }

            delegate: Rectangle {
                id: row

                required property string modelData
                readonly property bool active: row.modelData === root.preferred

                width: ListView.view.width
                height: 40
                radius: Theme.radiusMedium - 6
                color: row.active ? Theme.accentTint
                    : rowMouse.containsMouse ? Theme.surfaceHoverIn(QsWindow.window)
                    : Qt.alpha(Theme.surfaceHoverIn(QsWindow.window), 0)

                Behavior on color { ColorAnimation { duration: Theme.durationFast } }

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 14
                    anchors.rightMargin: 14
                    spacing: 14

                    Text {
                        Layout.preferredWidth: row.width * 0.45
                        textFormat: Text.PlainText
                        text: row.modelData
                        elide: Text.ElideRight
                        font.family: row.modelData
                        font.pixelSize: Theme.fontSizeRegular
                        font.weight: row.active ? Font.DemiBold : Font.Normal
                        color: Theme.text
                    }

                    Text {
                        Layout.fillWidth: true
                        textFormat: Text.PlainText
                        text: root.sample
                        horizontalAlignment: Text.AlignRight
                        elide: Text.ElideRight
                        font.family: row.modelData
                        font.pixelSize: Theme.fontSizeSmall
                        color: row.active ? Theme.accentInk : Theme.textMuted
                    }

                    // Keeps its place, so the samples line up.
                    Icon {
                        opacity: row.active ? 1 : 0
                        name: "check"
                        size: Theme.iconSmall
                        color: Theme.accentInk
                    }
                }

                MouseArea {
                    id: rowMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.picked(row.modelData)
                }
            }
        }
    }
}
