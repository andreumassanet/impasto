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
// a row in `ControlsService.catalogue` and one here.
Item {
    id: root

    property string blockId: ""
    property string size: "2x2"

    // The grid row this face draws, for the blocks that carry a list.
    property string blockKey: ""

    // Nothing is built for a block that is not on the grid.
    property bool active: true

    signal panelRequested(string panel)
    signal settingsRequested()
    signal dismissed()

    readonly property var shape: ControlsService.parse(root.size)

    readonly property var components: ({
        connectivity: connectivityBlock,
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

    Loader {
        anchors.fill: parent
        active: root.active
        sourceComponent: root.components[root.blockId] ?? null
    }

    Component {
        id: connectivityBlock
        ConnectivityBlock { onPanelRequested: panel => root.panelRequested(panel) }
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

    Component {
        id: volumeBlock
        SliderRow {
            icon: AudioService.icon
            value: AudioService.volume
            to: AudioService.ceiling
            available: AudioService.ready
            dimmed: AudioService.muted
            expandable: true
            onMoved: value => AudioService.setVolume(value)
            iconActs: true
            dimmedText: Tr.t("Muted")
            onIconClicked: AudioService.toggleMute()
            onExpandClicked: root.panelRequested("sound")
        }
    }

    Component {
        id: brightnessBlock
        SliderRow {
            onVisibleChanged: if (visible) BrightnessService.refresh()
            Component.onCompleted: if (visible) BrightnessService.refresh()

            icon: BrightnessService.icon
            value: BrightnessService.slider
            from: BrightnessService.sliderMinimum
            available: BrightnessService.available
            expandable: true
            onMoved: value => BrightnessService.setSlider(value)
            onExpandClicked: root.panelRequested("brightness")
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
        Loader {
            sourceComponent: root.shape.cols === 1 ? mediaTile : mediaCard
        }
    }

    Component {
        id: mediaTile
        MediaTile { onPanelRequested: panel => root.panelRequested(panel) }
    }

    Component {
        id: mediaCard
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
