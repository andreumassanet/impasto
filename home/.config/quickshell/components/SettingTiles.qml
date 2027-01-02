// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   S E T T I N G   T I L E S                                              │
// │   settings choice as preview tiles                                       │
// │                                                                          │
// │   github.com/andreumassanet/impasto                                      │
// │                                                                          │
// ╰──────────────────────────────────────────────────────────────────────────╯

import QtQuick
import QtQuick.Layouts

import "../theme"

// A setting whose options are shapes: `PreviewTile`s side by side, sharing
// the width. They are cards of their own, so this stands on the page and not
// on a row; the name goes over them, and is left out where the group's
// heading already says it.
Item {
    id: root

    readonly property bool partsRows: true

    property string label: ""
    // Named for the search where `label` is left out.
    property string subject: ""

    // Only when it says more than the chosen tile's caption.
    property string reading: ""

    // Same meaning as in `SettingRow`.
    property bool locked: false
    property string reason: ""

    property bool found: false

    default property alias tiles: flow.data

    readonly property string said: root.locked ? root.reason : root.reading

    // Clear of the rows either side: with the group's own hair, a full gap.
    readonly property bool listed: parent !== null && parent.joinsRows === true
    readonly property int clear: Theme.panelGap - Theme.joinGap

    Layout.fillWidth: true
    Layout.topMargin: root.listed && root.y > 1 ? root.clear : 0
    Layout.bottomMargin: root.listed && root.y + root.height < parent.height - 2 * root.clear ? root.clear : 0
    implicitHeight: body.implicitHeight

    ColumnLayout {
        id: body

        width: root.width
        spacing: 8
        opacity: root.locked ? 0.55 : 1

        Behavior on opacity { Fade { duration: Theme.durationFast } }

        RowLayout {
            Layout.fillWidth: true
            Layout.leftMargin: 6
            visible: root.label !== "" || root.said !== ""
            spacing: 8

            Text {
                visible: root.label !== ""
                textFormat: Text.PlainText
                text: root.label
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSizeSmall
                font.weight: Font.DemiBold
                color: root.found ? Theme.accentInk : Theme.textMuted
            }

            Icon {
                visible: root.locked
                name: "lock"
                size: 13
                color: Theme.textMuted
            }

            Text {
                Layout.fillWidth: true
                textFormat: Text.PlainText
                text: root.said
                elide: Text.ElideRight
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSizeSmall
                color: Theme.textFaint
            }
        }

        RowLayout {
            id: flow

            Layout.fillWidth: true
            spacing: Theme.panelGap
            enabled: !root.locked
        }
    }
}
