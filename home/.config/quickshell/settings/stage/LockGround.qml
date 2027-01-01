// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   L O C K   G R O U N D                                                  │
// │   the lock's ground and its clock, at any size                           │
// │                                                                          │
// │   github.com/andreumassanet/impasto                                      │
// │                                                                          │
// ╰──────────────────────────────────────────────────────────────────────────╯

import QtQuick
import QtQuick.Effects

import "../../theme"
import "../../services"
import "../../components"
import "../../lock"

// The lock as it is at rest, small: what stands behind it, with the clock
// where the lock puts it when there is one to draw.
Item {
    id: root

    property string ground: SettingsService.lockGround
    // One of LockClock's styles, or empty for the ground alone.
    property string clock: ""
    property var at: null
    // The cover in the wallpaper's place.
    property bool covered: false
    // The whole height of the screen, at the cost of its size.
    property bool whole: false
    // The words of what plays, and the room for them (`LockMiddle`).
    property Component words: null
    property real ceiling: 0
    property real floor: root.height
    readonly property alias aside: middle.aside

    // The cover is never brought to life.
    readonly property bool live: !root.covered && root.ground !== "desktop" && root.ground !== "wallpaper"
    // A preview is wider than a screen: the screen is drawn taller than it and
    // loses its top and its foot.
    readonly property real tall: root.whole ? root.height : Math.max(root.height, Math.min(root.width * 9 / 16, root.height * 1.35))
    readonly property real unit: Math.min(root.tall / 1080, root.width / 1400)

    clip: true

    Item {
        id: behind

        anchors.fill: parent
        visible: false
        layer.enabled: true

        Loader {
            anchors.fill: parent
            sourceComponent: root.live ? null : root.covered ? cover
                : root.ground === "wallpaper" ? paper : desk
        }
    }

    Component { id: paper; Wallpaper {} }

    Component {
        id: cover

        Image {
            source: MediaService.artUrl
            // Its printed border falls outside, as on the lock.
            scale: 1.45
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
            sourceSize.width: 96
        }
    }

    Component {
        id: desk

        Item {
            WindowsPreview {
                width: parent.width / 0.72
                height: parent.height / 0.72
                scale: 0.72
                transformOrigin: Item.TopLeft
            }
        }
    }

    MultiEffect {
        anchors.fill: parent
        visible: !root.live
        source: behind
        autoPaddingEnabled: false
        blurEnabled: true
        blur: 1
        // A smaller screen, so the same blur reaches less far.
        blurMax: root.covered ? Math.min(64, root.height / 4) : Math.max(2, SettingsService.lockBlur * Math.min(0.6, root.height / 400))
        brightness: root.covered ? -0.28 : -0.05
    }

    LiveGround {
        id: canvas

        // At a screen's shape, whatever the preview's.
        anchors.horizontalCenter: parent.horizontalCenter
        y: (root.height - root.tall) / 2
        width: Math.max(root.width, root.tall * 16 / 9)
        height: root.tall
        visible: root.live
        detail: 1024
        dim: 0.4 * middle.lyrical
        style: root.live ? root.ground : "paint"
        source: root.live && WallpaperService.currentWallpaper !== "" ? DesktopService.urlOf(WallpaperService.currentWallpaper) : ""
        figures: root.live && root.clock !== "" ? middle.figures : null
        frame: middle.frame
    }

    LockMiddle {
        id: middle

        anchors.fill: parent
        visible: root.clock !== ""
        style: root.clock
        at: root.at
        unit: root.unit
        ceiling: root.ceiling
        floor: root.floor
        lined: root.words !== null
        words: root.words
        ground: Qt.rect(canvas.x, canvas.y, canvas.width, canvas.height)
    }
}
