// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   E D I T O R   P A G E                                                  │
// │   what a widget lets you change · its variant, size and options          │
// │                                                                          │
// │   github.com/andreumassanet/impasto                                      │
// │                                                                          │
// ╰──────────────────────────────────────────────────────────────────────────╯

import QtQuick
import Quickshell
import Quickshell.Widgets

import "../theme"
import "../services"
import "../components"

// The heading stays; the rest scrolls when the board is not tall enough.
// Every change lands on the row at once.
Item {
    id: root

    property string key: ""
    property var row: null
    property bool shown: true

    readonly property string moduleId: root.row?.id ?? ""
    readonly property var entry: ModuleService.entry(root.moduleId)

    readonly property bool deck: DesktopService.isDeck(root.row)
    readonly property bool strip: DesktopService.isSpectrum(root.row)
    readonly property bool onNote: root.moduleId === "notes"
    readonly property bool onPhoto: root.moduleId === "photo"
    readonly property bool onSpectrum: root.moduleId === "spectrum"
    readonly property bool onClock: root.moduleId === "clock"
    readonly property var looks: DesktopService.spectrumOf(root.onSpectrum ? root.row : null)

    readonly property string family: DesktopService.familyOf(root.row)
    readonly property string variant: DesktopService.variantOf(root.row)
    readonly property var variants: root.deck || root.strip ? []
        : DesktopService.variantsFor(root.moduleId, root.family)

    readonly property int pad: Theme.panelPadding
    readonly property int room: root.width - 2 * root.pad

    // The height that shows all of it.
    readonly property int wanted: list.y + list.contentHeight

    // The caption field lets go when the surface loses the keyboard.
    Connections {
        target: DesktopService

        function onTypingChanged(): void {
            if (!DesktopService.typing)
                caption.input.focus = false
        }
    }

    // ── HEADING ─────────────────────────────────────────────────────────────

    Item {
        id: head

        x: root.pad
        y: root.pad
        width: root.room
        height: Theme.controlHeight

        Icon {
            id: symbol

            x: 6
            anchors.verticalCenter: parent.verticalCenter
            name: DesktopService.symbolOf(root.moduleId)
            size: Theme.iconLarge
            active: true
            color: Theme.accentInk
        }

        // The two whose symbol is somebody's mark.
        Loader {
            x: 6
            anchors.verticalCenter: parent.verticalCenter
            width: Theme.iconMedium
            height: width
            active: symbol.name === ""
            sourceComponent: root.moduleId === "claude" ? claudeMark
                : root.moduleId === "codex" ? codexMark : null

            Component { id: claudeMark; ClaudeMark { color: Theme.accentInk } }
            Component { id: codexMark; CodexMark { color: Theme.accentInk } }
        }

        Text {
            x: 40
            anchors.verticalCenter: parent.verticalCenter
            width: buttons.x - x - 8
            textFormat: Text.PlainText
            text: !root.entry ? "" : root.deck ? Tr.t("Notes on the edge") : Tr.t(root.entry.name)
            elide: Text.ElideRight
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSizeMedium
            font.weight: Font.DemiBold
            color: Theme.text
        }

        Row {
            id: buttons

            anchors.right: parent.right
            spacing: 8

            RoundButton {
                icon: "trash"
                iconColor: hovered ? Theme.red : Theme.text
                onClicked: DesktopService.remove(root.key)
            }

            RoundButton {
                icon: "check"
                active: true
                onClicked: DesktopService.selected = ""
            }
        }
    }

    // ── OPTIONS ─────────────────────────────────────────────────────────────

    Flickable {
        id: list

        // Room in the clip for the ring round the chosen variant.
        x: root.pad - 6
        y: head.y + head.height + 4
        width: root.room + 12
        height: root.height - y
        contentHeight: column.y + column.height + root.pad
        interactive: contentHeight > height + 1
        boundsBehavior: Flickable.StopAtBounds
        clip: true

        Column {
            id: column

            x: 6
            y: 6
            width: root.room
            spacing: 14

            // Each variant as this very widget would wear it.
            Section {
                order: 0
                visible: root.variants.length > 1

                Grid {
                    id: tiles

                    readonly property var shape: DesktopService.sizeFor(root.family, DesktopService.nameOf(root.row))
                    // Four squares in a line, fewer of anything wider.
                    readonly property int across: root.family === "2x2" || root.family === "4x4" ? 4
                        : root.family === "4x2" && root.variants.length === 3 ? 3 : 2
                    readonly property real tile: (root.room - (tiles.columns - 1) * spacing) / tiles.columns

                    width: root.room
                    columns: Math.max(2, Math.min(tiles.across, root.variants.length))
                    spacing: 8

                    Repeater {
                        model: root.variants

                        Item {
                            id: tile

                            required property var modelData

                            readonly property bool current: tile.modelData.id === root.variant
                            readonly property real reduced: root.family === "2x2" || root.family === "4x4"
                                ? Math.min(tiles.tile, 140) : tiles.tile

                            width: tiles.tile
                            height: picture.height + 26
                            scale: press.pressed ? Theme.pressed : 1

                            Behavior on scale { Move { duration: Theme.durationMedium } }

                            Item {
                                id: picture

                                readonly property real by: tile.reduced / tiles.shape.width

                                anchors.horizontalCenter: parent.horizontalCenter
                                width: tile.reduced
                                height: tiles.shape.height * picture.by

                                Rectangle {
                                    anchors.fill: parent
                                    anchors.margins: -4
                                    radius: Theme.widgetRadius * picture.by + 4
                                    color: "transparent"
                                    border.color: Theme.accentInk
                                    border.width: 2
                                    opacity: tile.current ? 1 : 0

                                    Behavior on opacity { Fade { duration: Theme.durationFast } }
                                }

                                Item {
                                    width: tiles.shape.width
                                    height: tiles.shape.height
                                    scale: picture.by
                                    transformOrigin: Item.TopLeft

                                    Rectangle {
                                        anchors.fill: parent
                                        radius: Theme.widgetRadius
                                        color: press.containsMouse ? Theme.islandSurfaceHover : Theme.islandSurface

                                        Behavior on color { ColorAnimation { duration: Theme.durationFast } }
                                    }

                                    Face {
                                        anchors.fill: parent
                                        moduleId: root.moduleId
                                        family: root.family
                                        variant: tile.modelData.id
                                        ink: DesktopService.inkFor(null)
                                        row: root.row
                                        enabled: false
                                    }
                                }
                            }

                            Text {
                                anchors.horizontalCenter: parent.horizontalCenter
                                y: picture.height + 9
                                width: Math.min(implicitWidth, parent.width)
                                textFormat: Text.PlainText
                                text: Tr.t(tile.modelData.label)
                                elide: Text.ElideRight
                                font.family: Theme.fontFamily
                                font.pixelSize: Theme.fontSizeSmall
                                font.weight: tile.current ? Font.DemiBold : Font.Medium
                                color: tile.current ? Theme.accentInk : Theme.textMuted
                            }

                            MouseArea {
                                id: press

                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: DesktopService.setVariant(root.key, tile.modelData.id)
                            }
                        }
                    }
                }
            }

            // The same choice as the corner handle.
            Section {
                order: 1
                visible: !root.deck && !root.strip

                SegmentedControl {
                    width: root.room
                    stretch: true
                    onCard: false
                    options: root.deck || root.strip ? [] : DesktopService.familiesFor(root.moduleId)
                        .map(id => ({ id: id, label: Tr.t(DesktopService.family(id).label) }))
                    current: root.family
                    onSelected: id => DesktopService.setFamily(root.key, id)
                }
            }

            // ── WHERE ───────────────────────────────────────────────────────
            //
            // On the grid, or along an edge: a note joins that edge's deck, a
            // spectrum becomes its bars, one to an edge.
            Section {
                order: 2
                title: Tr.t("Where")
                visible: root.onNote || root.onSpectrum

                Row {
                    spacing: 8

                    Repeater {
                        model: root.onNote || root.onSpectrum ? [
                            { id: "grid", label: Tr.t("Grid"), icon: "widgets" },
                            { id: "left", label: Tr.t("Left"), icon: "arrowleft" },
                            { id: "right", label: Tr.t("Right"), icon: "arrowright" },
                            { id: "bottom", label: Tr.t("Bottom"), icon: "arrowdown" }
                        ] : []

                        Tile {
                            id: place

                            required property var modelData

                            width: (root.room - 3 * 8) / 4
                            height: 62
                            current: place.modelData.id === (root.deck || root.strip ? root.row.edge : "grid")
                            available: place.current || (root.deck ? place.modelData.id !== "grid"
                                : !root.onSpectrum || place.modelData.id === "grid"
                                    || DesktopService.spectrumTakes(DesktopService.nameOf(root.row), place.modelData.id))
                            onChosen: root.moveTo(place.modelData.id)

                            Column {
                                anchors.centerIn: parent
                                spacing: 4

                                Icon {
                                    anchors.horizontalCenter: parent.horizontalCenter
                                    name: place.modelData.icon
                                    size: Theme.iconMedium
                                    active: place.current
                                    color: place.ink
                                }

                                Text {
                                    anchors.horizontalCenter: parent.horizontalCenter
                                    textFormat: Text.PlainText
                                    text: place.modelData.label
                                    font.family: Theme.fontFamily
                                    font.pixelSize: Theme.fontSizeLabel
                                    font.weight: Font.DemiBold
                                    color: place.ink
                                }
                            }
                        }
                    }
                }
            }

            // ── CLOCK ───────────────────────────────────────────────────────

            Section {
                order: 2
                visible: root.onClock

                Column {
                    width: root.room
                    spacing: Theme.joinGap

                    JoinedRow {
                        width: parent.width
                        last: !half.visible
                        visible: root.variant === "digits" || root.variant === "hands"
                        icon: "timer"
                        title: Tr.t("Seconds")
                        onClicked: secondsSwitch.toggled(!secondsSwitch.checked)

                        ToggleSwitch {
                            id: secondsSwitch

                            checked: root.row?.seconds ?? SettingsService.clockShowsSeconds
                            onToggled: checked => DesktopService.update(root.key, { seconds: checked })
                        }
                    }

                    JoinedRow {
                        id: half

                        width: parent.width
                        first: root.variant !== "digits" && root.variant !== "hands"
                        visible: root.variant !== "hands"
                        icon: "clock"
                        title: Tr.t("24-hour clock")
                        onClicked: halfSwitch.toggled(!halfSwitch.checked)

                        ToggleSwitch {
                            id: halfSwitch

                            checked: root.row?.hours24 ?? !SettingsService.clockFormat.includes("AP")
                            onToggled: checked => DesktopService.update(root.key, { hours24: checked })
                        }
                    }
                }
            }

            // Five and the one you are in is what the tallest card lists.
            Section {
                id: world

                readonly property int most: 5
                readonly property var chosen: typeof root.row?.cities?.length === "number"
                    ? root.row.cities : ZonesService.fallback

                order: 3
                title: `${Tr.t("Cities")} · ${world.chosen.length}/${world.most}`
                visible: root.onClock && root.variant === "world"

                Flow {
                    width: root.room
                    spacing: 6

                    Repeater {
                        model: root.onClock && root.variant === "world" ? ZonesService.cities : []

                        PillButton {
                            required property var modelData

                            text: Tr.t(modelData.name)
                            active: world.chosen.indexOf(modelData.zone) >= 0
                            enabled: active || world.chosen.length < world.most
                            onClicked: DesktopService.update(root.key, {
                                cities: active ? world.chosen.filter(zone => zone !== modelData.zone)
                                    : world.chosen.concat([modelData.zone])
                            })
                        }
                    }
                }
            }

            // ── PHOTO ───────────────────────────────────────────────────────

            Section {
                order: 2
                visible: root.onPhoto

                Column {
                    width: root.room
                    spacing: Theme.joinGap

                    JoinedRow {
                        width: parent.width
                        last: false
                        title: Tr.t("Picture")
                        detail: root.onPhoto && typeof root.row.picture === "string" && root.row.picture !== ""
                            ? root.row.picture.split("/").pop() : Tr.t("Choose…")
                        onClicked: DesktopService.picking = root.key

                        media: ClippingRectangle {
                            width: 38
                            height: 38
                            radius: width * Theme.pictureCorner
                            color: Theme.surfaceHoverIn(QsWindow.window)

                            Image {
                                id: thumbnail

                                anchors.fill: parent
                                source: root.onPhoto ? DesktopService.pictureOf(root.row) : ""
                                fillMode: Image.PreserveAspectCrop
                                asynchronous: true
                                sourceSize: Qt.size(96, 96)
                            }

                            Icon {
                                anchors.centerIn: parent
                                visible: thumbnail.status !== Image.Ready
                                name: "image"
                                color: Theme.textMuted
                            }
                        }

                        RoundButton {
                            anchors.verticalCenter: parent.verticalCenter
                            visible: root.onPhoto && DesktopService.pictureOf(root.row) !== ""
                            size: Theme.controlSmall
                            icon: "close"
                            quiet: true
                            onClicked: DesktopService.update(root.key, { picture: null })
                        }

                        Icon {
                            anchors.verticalCenter: parent.verticalCenter
                            name: "right"
                            size: Theme.iconSmall
                            color: Theme.textFaint
                        }
                    }

                    // Typing holds the keyboard until Enter, Escape or a click
                    // anywhere else.
                    JoinedRow {
                        width: parent.width
                        first: false
                        interactive: false
                        title: Tr.t("Caption")

                        TextEntry {
                            id: caption

                            anchors.verticalCenter: parent.verticalCenter
                            width: 270
                            keeps: true
                            text: typeof root.row?.caption === "string" ? root.row.caption : ""
                            placeholder: Tr.t("Written on the picture")
                            maximumLength: 40
                            onEdited: text => DesktopService.update(root.key, { caption: text === "" ? null : text })
                            onAccepted: caption.input.focus = false
                            Keys.onEscapePressed: caption.input.focus = false

                            Connections {
                                target: caption.input
                                function onActiveFocusChanged() { DesktopService.typing = caption.input.activeFocus }
                            }
                        }
                    }
                }
            }

            // ── NOTES ───────────────────────────────────────────────────────

            Section {
                order: 3
                title: Tr.t("Which note")
                visible: root.onNote && !root.deck

                Column {
                    width: root.room
                    spacing: Theme.joinGap

                    Repeater {
                        model: root.onNote && !root.deck ? [{ key: "" }].concat(NotesService.live) : []

                        NoteRow {
                            id: single

                            required property var modelData
                            required property int index

                            first: index === 0
                            last: index === NotesService.live.length
                            note: modelData.key === "" ? null : modelData
                            title: modelData.key === "" ? Tr.t("The newest") : NotesService.titleOf(modelData)
                            active: (root.row?.note ?? "") === modelData.key
                            onClicked: DesktopService.update(root.key, { note: modelData.key || null })

                            Icon {
                                visible: single.active
                                name: "check"
                                size: Theme.iconMedium
                                color: Theme.accentInk
                            }
                        }
                    }
                }
            }

            // Finer than these three is the grip before the deck's first tab.
            Section {
                order: 3
                title: Tr.t("Along the edge")
                visible: root.deck

                SegmentedControl {
                    width: root.room
                    stretch: true
                    onCard: false
                    options: [
                        { id: "0", label: Tr.t("Start") },
                        { id: "0.5", label: Tr.t("Middle") },
                        { id: "1", label: Tr.t("End") }
                    ]
                    current: root.deck ? `${DesktopService.alongOf(root.row)}` : ""
                    onSelected: id => DesktopService.setDeckAlong(root.key, Number(id))
                }
            }

            Section {
                order: 4
                visible: root.deck

                JoinedRow {
                    width: root.room
                    icon: "tray"
                    title: Tr.t("New notes land here")
                    onClicked: DesktopService.setTakesNew(root.key, root.row.takesNew !== true)

                    ToggleSwitch {
                        checked: root.deck && root.row.takesNew === true
                        onToggled: checked => DesktopService.setTakesNew(root.key, checked)
                    }
                }
            }

            // Every note, ticked on or off this edge. Ticking one takes it
            // from wherever it was, which its mark says.
            Section {
                order: 5
                title: Tr.t("Which notes")
                visible: root.deck && NotesService.live.length > 0

                Column {
                    width: root.room
                    spacing: Theme.joinGap

                    Repeater {
                        model: ScriptModel {
                            values: root.deck ? NotesService.live : []
                            objectProp: "key"
                        }

                        NoteRow {
                            id: ticked

                            required property var modelData
                            required property int index

                            readonly property bool on: root.deck
                                && DesktopService.deckNotes(root.row).indexOf(ticked.modelData.key) >= 0
                            readonly property string elsewhere: ticked.on ? ""
                                : DesktopService.placementOf(ticked.modelData.key)

                            first: ticked.index === 0
                            last: ticked.index === NotesService.live.length - 1
                            note: ticked.modelData
                            title: NotesService.titleOf(ticked.modelData)
                            onClicked: DesktopService.toggleDeckNote(root.key, ticked.modelData.key)

                            Icon {
                                anchors.verticalCenter: parent.verticalCenter
                                visible: ticked.elsewhere !== ""
                                name: ticked.elsewhere === "grid" ? "widgets"
                                    : ticked.elsewhere === "bottom" ? "arrowdown" : `arrow${ticked.elsewhere}`
                                size: Theme.iconSmall
                                color: Theme.textFaint
                            }

                            Tick {
                                checked: ticked.on
                                onToggled: DesktopService.toggleDeckNote(root.key, ticked.modelData.key)
                            }
                        }
                    }
                }
            }

            // ── SPECTRUM ────────────────────────────────────────────────────
            //
            // Each tile is this spectrum with that one thing changed, drawn
            // from a fixed sample so it shows in silence too.
            Section {
                order: 3
                title: `${Tr.t("Look")} · ${Tr.t(DesktopService.spectrumLooks.find(entry => entry.id === root.looks.look)?.label ?? "")}`
                visible: root.onSpectrum

                Row {
                    spacing: 8

                    Repeater {
                        model: root.onSpectrum ? DesktopService.spectrumLooks : []

                        Sample {
                            required property var modelData

                            width: (root.room - 4 * 8) / 5
                            current: root.looks.look === modelData.id
                            look: modelData.id
                            onChosen: DesktopService.setSpectrum(root.key, { look: modelData.id })
                        }
                    }
                }
            }

            Section {
                order: 4
                title: `${Tr.t("Fill")} · ${Tr.t(DesktopService.spectrumFills.find(entry => entry.id === root.looks.fill)?.label ?? "")}`
                visible: root.onSpectrum

                Row {
                    spacing: 8

                    Repeater {
                        model: root.onSpectrum ? DesktopService.spectrumFills : []

                        Sample {
                            required property var modelData

                            width: (root.room - 2 * 8) / 3
                            current: root.looks.fill === modelData.id
                            fillStyle: modelData.id
                            onChosen: DesktopService.setSpectrum(root.key, { fill: modelData.id })
                        }
                    }
                }
            }

            Section {
                order: 5
                title: root.looks.fill === "blend" ? Tr.t("From the edge") : Tr.t("Colour")
                visible: root.onSpectrum

                SettingColours {
                    current: root.looks.colorName
                    onChosen: id => DesktopService.setSpectrum(root.key, { color: id })
                }
            }

            Section {
                order: 5
                title: Tr.t("To the tip")
                visible: root.onSpectrum && root.looks.fill === "blend"

                SettingColours {
                    current: root.looks.color2Name
                    onChosen: id => DesktopService.setSpectrum(root.key, { color2: id })
                }
            }

            Section {
                order: 6
                title: Tr.t("Size")
                visible: root.onSpectrum

                Column {
                    width: root.room
                    spacing: 8

                    Measure { visible: root.strip; icon: "stretchv"; label: Tr.t("Height"); field: "reach" }
                    Measure { icon: "bar"; label: Tr.t("Bars"); field: "bar" }
                    Measure { icon: "stretchh"; label: Tr.t("Gap"); field: "gap" }
                }
            }

            Section {
                order: 7
                title: Tr.t("Lows")
                visible: root.onSpectrum

                SegmentedControl {
                    width: root.room
                    stretch: true
                    onCard: false
                    options: [
                        { id: "corners", label: Tr.t("At the corners") },
                        { id: "along", label: Tr.t("Along the edge") }
                    ]
                    current: root.looks.lows
                    onSelected: id => DesktopService.setSpectrum(root.key, { lows: id })
                }
            }

            Section {
                order: 8
                visible: root.onSpectrum

                JoinedRow {
                    width: root.room
                    icon: "chart"
                    title: Tr.t("Peaks")
                    onClicked: DesktopService.setSpectrum(root.key, { peaks: !root.looks.peaks })

                    ToggleSwitch {
                        checked: root.looks.peaks
                        onToggled: checked => DesktopService.setSpectrum(root.key, { peaks: checked })
                    }
                }
            }

            // ── OPACITY ─────────────────────────────────────────────────────
            //
            // The capsule's, following the desk until it is moved; the button
            // hands it back. A spectrum's is its own.
            Section {
                order: 9
                title: Tr.t("Opacity")
                visible: root.onSpectrum || !DesktopService.bare(root.row)

                Item {
                    id: solidity

                    readonly property bool own: typeof root.row?.opacity === "number"

                    width: root.room
                    height: slider.implicitHeight

                    SliderRow {
                        id: slider

                        width: parent.width - (reset.visible ? reset.width + 8 : 0)
                        icon: "contrast"
                        from: root.onSpectrum ? DesktopService.spectrumRanges.opacity.from : 0
                        to: 100
                        value: root.onSpectrum ? root.looks.opacity : DesktopService.opacityOf(root.row)
                        onMoved: value => root.onSpectrum ? DesktopService.setSpectrum(root.key, { opacity: value })
                            : DesktopService.setOpacity(root.key, value)
                    }

                    RoundButton {
                        id: reset

                        visible: !root.onSpectrum
                        anchors.right: parent.right
                        size: slider.implicitHeight
                        iconSize: Theme.iconMedium
                        icon: "restart"
                        available: solidity.own
                        onClicked: DesktopService.setOpacity(root.key, null)
                    }
                }
            }
        }
    }

    // More below than fits.
    Rectangle {
        anchors.bottom: parent.bottom
        width: parent.width
        height: 40
        visible: list.interactive && !list.atYEnd
        gradient: Gradient {
            GradientStop { position: 0; color: Qt.alpha(Theme.island, 0) }
            GradientStop { position: 1; color: Theme.island }
        }
    }

    function moveTo(where: string): void {
        const name = DesktopService.nameOf(root.row)
        if (root.onSpectrum) {
            if (where === "grid")
                DesktopService.spectrumToGrid(root.key, name)
            else if (root.strip)
                DesktopService.setSpectrumEdge(root.key, name, where)
            else
                DesktopService.spectrumToEdge(root.key, name, where)
        } else if (root.deck) {
            DesktopService.setDeckEdge(root.key, name, where)
        } else {
            DesktopService.noteToEdge(root.key, name, where)
        }
    }

    // ── PIECES ──────────────────────────────────────────────────────────────

    component Section: Rise {
        id: section

        property string title: ""
        default property alias inner: holder.data

        shown: root.shown
        width: root.room
        implicitHeight: holder.y + holder.childrenRect.height

        content: [
            Text {
                visible: section.title !== ""
                x: 4
                textFormat: Text.PlainText
                text: section.title
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSizeSmall
                font.weight: Font.DemiBold
                color: Theme.textMuted
            },
            Item {
                id: holder

                y: section.title !== "" ? 25 : 0
                width: section.width
                height: childrenRect.height
            }
        ]
    }

    // One of a few, lit when it is the one.
    component Tile: Rectangle {
        id: option

        property bool current: false
        property bool available: true
        readonly property color ink: option.current ? Theme.accentInk : Theme.textMuted

        signal chosen()

        radius: Theme.radiusMedium
        color: option.current ? Theme.accentTint
            : over.containsMouse && option.available ? Theme.surfaceHoverIn(QsWindow.window)
            : Theme.surfaceIn(QsWindow.window)
        opacity: option.available ? 1 : Theme.disabled
        scale: over.pressed ? Theme.pressed : 1

        Behavior on color { ColorAnimation { duration: Theme.durationFast } }
        Behavior on scale { Move { duration: Theme.durationMedium } }

        MouseArea {
            id: over

            anchors.fill: parent
            enabled: option.available && !option.current
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: option.chosen()
        }
    }

    component Sample: Tile {
        id: tried

        property string look: root.looks.look
        property string fillStyle: root.looks.fill

        height: 60

        SpectrumBars {
            anchors.fill: parent
            anchors.margins: 12
            sample: true
            style: tried.look
            fillStyle: tried.fillStyle
            color: root.looks.color
            color2: root.looks.color2
            barWidth: 4
            gap: 3
            floorLength: 1
            lowsAt: "along"
            peaks: root.looks.peaks
        }
    }

    component NoteRow: JoinedRow {
        id: noted

        property var note: null

        width: root.room

        media: Rectangle {
            width: 14
            height: 14
            radius: 5
            color: noted.note ? NotesService.tintColor(noted.note.tint) : Theme.surfaceRaisedIn(QsWindow.window)
        }
    }

    component Measure: SliderRow {
        id: measure

        property string field: ""
        readonly property var range: DesktopService.spectrumRanges[measure.field]

        width: root.room
        value: root.looks[measure.field]
        from: measure.range.from
        to: measure.range.to
        unit: " px"
        onMoved: value => DesktopService.setSpectrum(root.key, { [measure.field]: value })
    }
}
