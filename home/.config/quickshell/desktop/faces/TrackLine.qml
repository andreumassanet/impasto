// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   T R A C K   L I N E                                                    │
// │   how far the track is, and the time either side                         │
// │                                                                          │
// │   github.com/andreumassanet/impasto                                      │
// │                                                                          │
// ╰──────────────────────────────────────────────────────────────────────────╯

import QtQuick

import "../../theme"
import "../../services"
import "../../components"

// Pressed or dragged, it seeks. Empty for a stream, which has no length.
Item {
    id: root

    property var ink: DesktopService.inkFor(null)
    property color color: root.ink.text
    property color track: root.ink.lifted
    property color faint: root.ink.faint

    height: 24

    // The position is only polled while something draws it.
    Component.onCompleted: MediaService.subscribe()
    Component.onDestruction: MediaService.release()

    function clock(seconds: real): string {
        const whole = Math.floor(seconds)
        return `${Math.floor(whole / 60)}:${String(whole % 60).padStart(2, "0")}`
    }

    Rectangle {
        y: 2
        width: parent.width
        height: 5
        radius: 2.5
        color: root.track

        Rectangle {
            width: parent.width * MediaService.progress
            height: parent.height
            radius: parent.radius
            color: root.color
        }
    }

    Words {
        y: 11
        visible: MediaService.seekable
        text: root.clock(MediaService.position)
        font.pixelSize: Theme.fontSizeLabel
        color: root.faint
    }

    Words {
        y: 11
        anchors.right: parent.right
        visible: MediaService.seekable
        text: root.clock(MediaService.length)
        font.pixelSize: Theme.fontSizeLabel
        color: root.faint
    }

    MouseArea {
        y: -5
        width: parent.width
        height: 20
        enabled: MediaService.canSeek
        cursorShape: Qt.PointingHandCursor
        onPressed: event => MediaService.seek(event.x / width)
        onPositionChanged: event => MediaService.seek(event.x / width)
    }
}
