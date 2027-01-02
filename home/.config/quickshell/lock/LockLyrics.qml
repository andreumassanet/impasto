// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   L O C K   L Y R I C S                                                  │
// │   the words as they are sung · rising from the horizon                   │
// │                                                                          │
// │   github.com/andreumassanet/impasto                                      │
// │                                                                          │
// ╰──────────────────────────────────────────────────────────────────────────╯

import QtQuick
import QtQuick.Effects

import "../theme"
import "../services"
import "../components"

// The lyrics, a line at a time: the one being sung lit, the ones gone fading
// upwards, the ones to come rising from below. Only lyrics that carry their
// times are shown here.
Item {
    id: root

    // One pixel of a 1080-line screen.
    property real unit: 1

    // Beside the clock: from the left, and larger.
    property bool aside: false

    readonly property bool lined: LyricsService.available && LyricsService.synced
        && !LyricsService.instrumental

    readonly property int textSize: Math.round((root.aside ? 54 : 46) * root.unit)

    Presence { service: MediaService }
    Presence { service: LyricsService }

    ListView {
        id: lines

        anchors.fill: parent
        model: root.lined ? LyricsService.lines : []
        spacing: Math.round(22 * root.unit)
        interactive: false
        currentIndex: LyricsService.current
        highlightRangeMode: ListView.StrictlyEnforceRange
        preferredHighlightBegin: root.height * 0.5 - root.textSize * 0.6
        preferredHighlightEnd: root.height * 0.5 + root.textSize * 0.6
        highlightMoveDuration: 2 * Theme.durationMorph
        header: Item { width: 1; height: lines.height }
        footer: Item { width: 1; height: lines.height }

        layer.enabled: true
        layer.effect: MultiEffect {
            maskEnabled: true
            maskSource: fade
            maskThresholdMin: 0.5
            maskSpreadAtMin: 1
        }

        delegate: Text {
            id: verse

            required property var modelData
            required property int index

            readonly property int away: verse.index - LyricsService.current

            width: lines.width
            textFormat: Text.PlainText
            text: verse.modelData.text !== "" ? verse.modelData.text : "♪"
            horizontalAlignment: root.aside ? Text.AlignLeft : Text.AlignHCenter
            wrapMode: Text.Wrap
            font.family: Theme.fontDisplay
            font.pixelSize: root.textSize
            font.weight: Font.Bold
            font.letterSpacing: -0.02 * root.textSize
            color: Theme.text
            opacity: verse.away === 0 ? 1 : verse.away < 0 ? 0.28 : 0.5

            Behavior on opacity {
                NumberAnimation { duration: Theme.durationMorph; easing.type: Theme.easing }
            }
        }
    }

    Rectangle {
        id: fade

        anchors.fill: lines
        visible: false
        layer.enabled: true
        gradient: Gradient {
            GradientStop { position: 0.0; color: "transparent" }
            GradientStop { position: 0.3; color: "white" }
            GradientStop { position: 0.75; color: "white" }
            GradientStop { position: 1.0; color: "transparent" }
        }
    }
}
