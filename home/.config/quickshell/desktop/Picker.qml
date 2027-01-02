// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   P I C K E R                                                            │
// │   choosing a photo widget's picture · places, folders, thumbnails        │
// │                                                                          │
// │   github.com/andreumassanet/impasto                                      │
// │                                                                          │
// ╰──────────────────────────────────────────────────────────────────────────╯

import QtQuick
import QtCore
import Qt.labs.folderlistmodel
import Quickshell
import Quickshell.Widgets

import "../theme"
import "../services"
import "../components"

// A page of the widget's editor: the places down the side, the folder as
// thumbnails. A click on a folder goes into it and a click on a picture is the
// choice. Pointer only, so there is no typed path and no search.
Item {
    id: root

    property string key: ""
    property var row: null

    readonly property string current: typeof root.row?.picture === "string" ? root.row.picture : ""
    readonly property int pad: Theme.panelPadding
    readonly property int thumb: 108
    readonly property int below: root.pad + Theme.controlHeight + 10

    readonly property string home: Quickshell.env("HOME")

    function local(url: var): string {
        const text = String(url)
        return text.startsWith("file://") ? decodeURIComponent(text.slice(7)) : text
    }

    function parentOf(path: string): string {
        const cut = path.lastIndexOf("/")
        return cut <= 0 ? "/" : path.slice(0, cut)
    }

    function choose(path: string): void {
        DesktopService.setPicture(root.key, path)
        DesktopService.picking = ""
    }

    // A user folder goes by its name on disk, in the language of the machine
    // that made it. One that is the home itself is left out.
    readonly property var places: [
        { icon: "image", label: "",
          path: root.local(StandardPaths.writableLocation(StandardPaths.PicturesLocation)) },
        { icon: "brush", label: Tr.t("Wallpapers"),
          path: `${Quickshell.env("XDG_DATA_HOME") || root.home + "/.local/share"}/wallpapers` },
        { icon: "download", label: "",
          path: root.local(StandardPaths.writableLocation(StandardPaths.DownloadLocation)) },
        { icon: "monitor", label: "",
          path: root.local(StandardPaths.writableLocation(StandardPaths.DesktopLocation)) },
        { icon: "home", label: Tr.t("Home"), path: root.home }
    ].filter(place => place.label !== "" || place.path !== root.home)

    // Opens on the current picture's folder, else the pictures folder.
    property string folder: root.current !== ""
        ? root.parentOf(root.current) : root.places[0].path

    // The place the folder is in: the longest path it starts with.
    readonly property int place: {
        let best = -1
        let length = -1
        root.places.forEach((place, index) => {
            const inside = root.folder === place.path || root.folder.startsWith(place.path + "/")
            if (inside && place.path.length > length) {
                best = index
                length = place.path.length
            }
        })
        return best
    }

    // The folder from the home down: ~ › Imágenes › Fondos.
    readonly property string trail: {
        const inside = root.folder === root.home || root.folder.startsWith(root.home + "/")
        const shown = inside ? "~" + root.folder.slice(root.home.length) : root.folder
        const parts = shown.split("/").filter(part => part !== "")
        return (inside ? parts : ["/"].concat(parts)).join(" › ")
    }

    // ── HEADING ─────────────────────────────────────────────────────────────

    Item {
        x: root.pad
        y: root.pad
        width: parent.width - 2 * root.pad
        height: Theme.controlHeight

        RoundButton {
            id: back

            icon: "arrowleft"
            available: root.folder !== "/"
            onClicked: root.folder = root.parentOf(root.folder)
        }

        Column {
            anchors.verticalCenter: parent.verticalCenter
            x: back.width + 14
            width: cancel.x - x - 14

            Text {
                text: Tr.t("Choose a picture")
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSizeMedium
                font.weight: Font.DemiBold
                color: Theme.text
            }

            Text {
                width: parent.width
                textFormat: Text.PlainText
                text: root.trail
                elide: Text.ElideLeft
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSizeLabel
                color: Theme.textMuted
            }
        }

        RoundButton {
            id: cancel

            anchors.right: parent.right
            icon: "close"
            onClicked: DesktopService.picking = ""
        }
    }

    // ── PLACES ──────────────────────────────────────────────────────────────

    Column {
        id: side

        x: root.pad
        y: root.below
        width: 176
        spacing: Theme.joinGap

        Repeater {
            model: root.places

            JoinedRow {
                required property var modelData
                required property int index

                width: side.width
                implicitHeight: 44
                first: index === 0
                last: index === root.places.length - 1
                padding: 12
                active: index === root.place
                icon: modelData.icon
                title: modelData.label !== "" ? modelData.label : modelData.path.split("/").pop()
                onClicked: root.folder = modelData.path
            }
        }
    }

    // ── FOLDER ──────────────────────────────────────────────────────────────

    FolderListModel {
        id: listing

        folder: DesktopService.urlOf(root.folder)
        nameFilters: DesktopService.pictureTypes.map(type => `*.${type}`)
        caseSensitive: false
        sortCaseSensitive: false
        showDirsFirst: true
        showHidden: false
    }

    GridView {
        id: grid

        x: side.x + side.width + 12
        y: root.below
        width: parent.width - x - 6
        height: parent.height - y
        bottomMargin: root.pad
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        cellWidth: grid.width / Math.max(1, Math.floor(grid.width / (root.thumb + 14)))
        cellHeight: root.thumb + 34
        model: listing

        delegate: Item {
            id: tile

            required property string fileName
            required property string filePath
            required property url fileUrl
            required property bool fileIsDir

            readonly property bool chosen: !tile.fileIsDir && tile.filePath === root.current

            width: grid.cellWidth
            height: grid.cellHeight
            scale: press.pressed ? Theme.pressed : 1

            Behavior on scale { Move { duration: Theme.durationMedium } }

            Rectangle {
                anchors.fill: picture
                anchors.margins: -4
                visible: tile.chosen
                radius: picture.radius + 4
                color: "transparent"
                border.color: Theme.accentInk
                border.width: 2
            }

            ClippingRectangle {
                id: picture

                anchors.horizontalCenter: parent.horizontalCenter
                y: 4
                width: root.thumb
                height: root.thumb
                radius: Theme.radiusMedium
                color: press.containsMouse ? Theme.surfaceHoverIn(QsWindow.window) : Theme.surfaceIn(QsWindow.window)

                Image {
                    anchors.fill: parent
                    visible: !tile.fileIsDir
                    source: tile.fileIsDir ? "" : tile.fileUrl
                    fillMode: Image.PreserveAspectCrop
                    asynchronous: true
                    sourceSize.width: root.thumb * 2
                    sourceSize.height: root.thumb * 2
                }

                Icon {
                    anchors.centerIn: parent
                    visible: tile.fileIsDir
                    name: "folder"
                    size: 40
                    active: true
                    color: press.containsMouse ? Theme.accentInk : Theme.textMuted
                }
            }

            Text {
                y: picture.y + picture.height + 7
                anchors.horizontalCenter: parent.horizontalCenter
                width: root.thumb + 4
                horizontalAlignment: Text.AlignHCenter
                elide: Text.ElideMiddle
                textFormat: Text.PlainText
                text: tile.fileName
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSizeLabel
                color: press.containsMouse || tile.chosen ? Theme.text : Theme.textMuted
            }

            MouseArea {
                id: press

                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: {
                    if (tile.fileIsDir)
                        root.folder = tile.filePath
                    else
                        root.choose(tile.filePath)
                }
            }
        }
    }

    Column {
        anchors.centerIn: grid
        visible: listing.status === FolderListModel.Ready && listing.count === 0
        spacing: 10

        Icon {
            anchors.horizontalCenter: parent.horizontalCenter
            name: "folder"
            size: 40
            color: Theme.textFaint
        }

        Text {
            text: Tr.t("No pictures here")
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSizeSmall
            color: Theme.textMuted
        }
    }
}
