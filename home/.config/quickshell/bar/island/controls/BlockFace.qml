// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   B L O C K   F A C E                                                    │
// │   maps a block id and size to its card                                   │
// │                                                                          │
// │   github.com/andreumassanet/impasto                                      │
// │                                                                          │
// ╰──────────────────────────────────────────────────────────────────────────╯

import QtQuick

import "../../../theme"
import "../../../services"
import "../../../components"

// Registry of control centre blocks: an id in, a card out. The card is told
// its cell count so blocks with several faces can pick one. A new block needs
// a row in `ControlsService.catalogue` and one here. A block the user
// registered (`CustomService.blocks`) is built from its own component, which
// declares `blockId`, `size` and `shape` to get them and may emit
// `panelRequested(panel)`.
Item {
    id: root

    property string blockId: ""
    property string size: "2x2"

    // The grid row this face draws; only the toggles block needs it.
    property string blockKey: ""

    // Nothing is built for a block that is not on the grid.
    property bool active: true

    signal panelRequested(string panel)
    signal settingsRequested()
    signal dismissed()

    readonly property var shape: ControlsService.parse(root.size)

    readonly property var components: ({
        toggles: togglesBlock,
        volume: volumeBlock,
        brightness: brightnessBlock,
        appearance: appearanceBlock,
        media: mediaBlock,
        weather: weatherBlock,
        calendar: calendarBlock,
        notifications: notificationsBlock,
        impasto: impastoBlock,
        pet: petBlock,
        clock: clockBlock,
        games: gamesBlock,
        notes: notesBlock,
        tasks: tasksBlock,
        session: sessionBlock,
        shortcuts: shortcutsBlock
    })

    CustomLoader {
        id: face
        anchors.fill: parent
        active: root.active
        sourceComponent: root.components[root.blockId] ?? CustomService.blocks[root.blockId]?.component ?? null
        inputs: root.components[root.blockId] ? ({})
            : ({ blockId: root.blockId, size: root.size, shape: root.shape })
    }

    Connections {
        target: root.components[root.blockId] ? null : face.item
        ignoreUnknownSignals: true

        function onPanelRequested(panel: string): void {
            root.panelRequested(panel)
        }
    }

    Component {
        id: togglesBlock
        TogglesBlock {
            blockKey: root.blockKey
            cols: root.shape.cols
            rows: root.shape.rows
            onPanelRequested: panel => root.panelRequested(panel)
            onDismissed: root.dismissed()
        }
    }

    // Sliders are shorter than a cell and centred in it.
    Component {
        id: volumeBlock
        Item {
            SliderRow {
                anchors.centerIn: parent
                width: parent.width
                height: Math.min(parent.height, 48)
                icon: AudioService.icon
                value: AudioService.volume
                to: AudioService.ceiling
                available: AudioService.ready
                dimmed: AudioService.muted
                expandable: true
                onMoved: value => AudioService.setVolume(value)
                onIconClicked: AudioService.toggleMute()
                onExpandClicked: root.panelRequested("sound")
            }
        }
    }

    Component {
        id: brightnessBlock
        Item {
            Component.onCompleted: BrightnessService.refresh()

            SliderRow {
                anchors.centerIn: parent
                width: parent.width
                height: Math.min(parent.height, 48)
                icon: BrightnessService.icon
                value: BrightnessService.slider
                from: BrightnessService.sliderMinimum
                available: BrightnessService.available
                // A page only when there is more than one screen to set.
                expandable: BrightnessService.several
                onMoved: value => BrightnessService.setSlider(value)
                onExpandClicked: root.panelRequested("brightness")
            }
        }
    }

    Component {
        id: sessionBlock
        ButtonsBlock {
            kind: "session"
            onRan: root.dismissed()
        }
    }

    Component {
        id: shortcutsBlock
        ButtonsBlock {
            kind: "shortcuts"
            blockKey: root.blockKey
            onPanelRequested: panel => root.panelRequested(panel)
            onSettingsRequested: root.settingsRequested()
        }
    }

    Component {
        id: appearanceBlock
        AppearanceCard { onRequested: root.panelRequested("appearance") }
    }

    Component {
        id: mediaBlock
        MediaCard { onPanelRequested: panel => root.panelRequested(panel) }
    }

    Component {
        id: weatherBlock
        WeatherCard {
            cols: root.shape.cols
            rows: root.shape.rows
            onPanelRequested: panel => root.panelRequested(panel)
        }
    }

    Component {
        id: calendarBlock
        CalendarCard { onPanelRequested: panel => root.panelRequested(panel) }
    }

    Component {
        id: notificationsBlock
        NotificationList {}
    }

    Component {
        id: impastoBlock
        ImpastoBlock {
            cols: root.shape.cols
            rows: root.shape.rows
        }
    }

    Component {
        id: petBlock
        PetBlock {
            rows: root.shape.rows
            onPanelRequested: panel => root.panelRequested(panel)
        }
    }

    Component {
        id: gamesBlock
        GamesBlock {
            rows: root.shape.rows
            onPanelRequested: panel => root.panelRequested(panel)
        }
    }

    Component {
        id: clockBlock
        ClockBlock {
            cols: root.shape.cols
            rows: root.shape.rows
        }
    }

    // A note with no card around it. Clicking opens it for editing.
    Component {
        id: notesBlock
        Item {
            readonly property var note: NotesService.noteFor(null)

            Sticky {
                anchors.fill: parent
                note: parent.note
                placeholder: Tr.t("No notes yet")
                padding: root.shape.cols === 1 ? 12 : 14
                titleSize: root.shape.rows >= 4 ? Theme.fontSizeRegular : Theme.fontSizeSmall
                bodySize: root.shape.rows >= 4 ? 20 : 16
            }

            HoverHandler { cursorShape: Qt.PointingHandCursor }

            TapHandler {
                gesturePolicy: TapHandler.ReleaseWithinBounds
                onTapped: {
                    NotesService.open(parent.note ? parent.note.key : "")
                    root.panelRequested("notes")
                }
            }
        }
    }

    Component {
        id: tasksBlock
        TasksBlock {
            cols: root.shape.cols
            rows: root.shape.rows
            onPanelRequested: panel => root.panelRequested(panel)
        }
    }
}
