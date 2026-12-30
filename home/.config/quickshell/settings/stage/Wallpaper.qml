// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   W A L L P A P E R                                                      │
// │   the wallpaper in use, under a preview                                  │
// │                                                                          │
// │   github.com/andreumassanet/impasto                                      │
// │                                                                          │
// ╰──────────────────────────────────────────────────────────────────────────╯

import QtQuick
import QtQuick.Effects

import "../../theme"
import "../../services"

// `softened` steps it back, for a preview of something small on it.
Item {
    id: root

    property bool softened: false
    property int blurred: 0

    Image {
        id: picture

        anchors.fill: parent
        visible: !root.softened && root.blurred === 0
        source: WallpaperService.currentWallpaper ? `file://${WallpaperService.currentWallpaper}` : ""
        sourceSize.width: 1700
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
    }

    MultiEffect {
        anchors.fill: parent
        source: picture
        visible: !picture.visible && picture.status === Image.Ready
        autoPaddingEnabled: false
        blurEnabled: true
        blur: 1
        blurMax: Math.max(1, root.blurred > 0 ? root.blurred : 24)
        brightness: root.softened ? -0.12 : 0
    }

    Rectangle {
        anchors.fill: parent
        visible: picture.status !== Image.Ready
        color: Theme.islandSurface
    }
}
