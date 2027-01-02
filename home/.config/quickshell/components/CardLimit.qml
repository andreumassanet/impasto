// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   C A R D   L I M I T                                                    │
// │   one limit on a card · its name, how much is used, when it renews       │
// │                                                                          │
// │   github.com/andreumassanet/impasto                                      │
// │                                                                          │
// ╰──────────────────────────────────────────────────────────────────────────╯

import QtQuick
import Quickshell

import "../theme"

// A share of something that renews: a usage window, a charge. An unknown
// share is a dash and an empty bar, never 0 %. `resets` (epoch seconds) is
// said as short as it can be — "2 h 05" within the day, "Thu 14:00" past it —
// unless a `note` says something else.
JoinedRow {
    id: root

    property string glyph: ""
    property string name: ""
    property real fraction: 0
    property bool known: true
    property real resets: 0
    property string note: ""
    property color tint: Theme.accentInk

    readonly property string when: {
        if (root.resets <= 0)
            return ""
        const left = root.resets * 1000 - clock.date.getTime()
        if (left <= 0)
            return Tr.t("renewed")
        const minutes = Math.ceil(left / 60000)
        if (minutes < 60)
            return `${minutes} min`
        if (minutes < 24 * 60)
            return `${Math.floor(minutes / 60)} h ${String(minutes % 60).padStart(2, "0")}`
        // To the nearest minute: a window ends at 16:59:59.
        return Tr.date(new Date(Math.round(root.resets / 60) * 60000), "ddd HH:mm")
    }

    SystemClock {
        id: clock
        precision: SystemClock.Minutes
        enabled: root.resets > 0
    }

    width: parent ? parent.width : 0
    implicitHeight: Theme.rowTall
    interactive: false

    media: Item {
        id: line

        readonly property int start: root.glyph !== "" ? mark.width + Theme.rowGap : 0

        width: root.width - 2 * root.padding
        height: 32

        Icon {
            id: mark

            anchors.verticalCenter: parent.verticalCenter
            visible: root.glyph !== ""
            name: root.glyph
            size: Theme.iconLarge
            color: Theme.textMuted
        }

        Text {
            x: line.start
            width: parent.width - x - share.width - (note.width > 0 ? note.width + 10 : 0) - 10
            textFormat: Text.PlainText
            text: root.name
            elide: Text.ElideRight
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSizeRegular
            font.weight: Font.Medium
            color: Theme.text
        }

        Text {
            id: note

            anchors.right: share.left
            anchors.rightMargin: 10
            anchors.baseline: share.baseline
            textFormat: Text.PlainText
            text: root.note !== "" ? root.note : root.when
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSizeSmall
            font.features: ({ "tnum": 1 })
            color: Theme.textFaint
        }

        Text {
            id: share

            anchors.right: parent.right
            textFormat: Text.PlainText
            text: root.known ? `${Math.round(root.fraction * 100)}%` : "—"
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSizeRegular
            font.weight: Font.DemiBold
            font.features: ({ "tnum": 1 })
            color: Theme.text
        }

        UsageBar {
            x: line.start
            anchors.bottom: parent.bottom
            width: parent.width - x
            progress: root.known ? root.fraction : 0
            fillColor: root.tint
        }
    }
}
