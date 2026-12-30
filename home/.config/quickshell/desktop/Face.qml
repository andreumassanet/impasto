// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   F   A   C   E                                                          │
// │   picks a widget face by module, shape and variant                       │
// │                                                                          │
// │   github.com/andreumassanet/impasto                                      │
// │                                                                          │
// ╰──────────────────────────────────────────────────────────────────────────╯

import QtQuick

import "../services"
import "./faces"

// One module at one shape and in one variant (`DesktopService.variants`), as
// its face. Each face lays itself out at every shape its module offers, and
// reads its colours from the widget's resolved `ink`.
Item {
    id: root

    property string moduleId: ""
    property string family: "4x2"
    // "" is the module's first.
    property string variant: ""
    property var ink: DesktopService.inkFor(null)

    // The desktop row, for faces that draw something the row names (a note,
    // a picture, a city). Null for tray tiles, which show the front of the
    // deck or an empty frame.
    property var row: null

    readonly property string drawn: root.variant !== "" ? root.variant
        : DesktopService.variantsFor(root.moduleId, root.family)[0]?.id ?? ""

    Loader {
        anchors.fill: parent
        sourceComponent: ({
            clock: clock, media: media, timer: timer, claude: claude, codex: codex, battery: battery,
            volume: volume, brightness: brightness, network: network, bluetooth: bluetooth,
            devices: devices, weather: weather, stats: stats, github: github, markets: markets,
            screentime: screentime, updates: updates, pet: pet, games: games, calendar: calendar,
            tasks: tasks, photo: photo, notes: notes, lyrics: lyrics, spectrum: spectrum
        })[root.moduleId] ?? null
    }

    Component {
        id: clock
        ClockFace { family: root.family; variant: root.drawn; ink: root.ink; row: root.row }
    }

    Component {
        id: media
        MediaFace { family: root.family; variant: root.drawn; ink: root.ink; row: root.row }
    }

    Component {
        id: timer
        TimerFace { family: root.family; variant: root.drawn; ink: root.ink; row: root.row }
    }

    Component {
        id: claude
        UsageFace { family: root.family; variant: root.drawn; ink: root.ink; row: root.row }
    }

    Component {
        id: codex
        UsageFace { service: "codex"; family: root.family; variant: root.drawn; ink: root.ink; row: root.row }
    }

    Component {
        id: battery
        BatteryFace { family: root.family; variant: root.drawn; ink: root.ink; row: root.row }
    }

    Component {
        id: volume
        LevelFace { family: root.family; variant: root.drawn; ink: root.ink; row: root.row }
    }

    Component {
        id: brightness
        LevelFace { service: "brightness"; family: root.family; variant: root.drawn; ink: root.ink; row: root.row }
    }

    Component {
        id: network
        NetworkFace { family: root.family; variant: root.drawn; ink: root.ink; row: root.row }
    }

    Component {
        id: bluetooth
        BluetoothFace { family: root.family; variant: root.drawn; ink: root.ink; row: root.row }
    }

    Component {
        id: devices
        DevicesFace { family: root.family; variant: root.drawn; ink: root.ink; row: root.row }
    }

    Component {
        id: weather
        WeatherFace { family: root.family; variant: root.drawn; ink: root.ink; row: root.row }
    }

    Component {
        id: stats
        StatsFace { family: root.family; variant: root.drawn; ink: root.ink; row: root.row }
    }

    Component {
        id: github
        GithubFace { family: root.family; variant: root.drawn; ink: root.ink; row: root.row }
    }

    Component {
        id: markets
        MarketsFace { family: root.family; variant: root.drawn; ink: root.ink; row: root.row }
    }

    Component {
        id: screentime
        ScreenTimeFace { family: root.family; variant: root.drawn; ink: root.ink; row: root.row }
    }

    Component {
        id: updates
        UpdatesFace { family: root.family; variant: root.drawn; ink: root.ink; row: root.row }
    }

    Component {
        id: pet
        CreatureFace { family: root.family; variant: root.drawn; ink: root.ink; row: root.row }
    }

    Component {
        id: games
        GamesFace { family: root.family; variant: root.drawn; ink: root.ink; row: root.row }
    }

    Component {
        id: calendar
        CalendarFace { family: root.family; variant: root.drawn; ink: root.ink; row: root.row }
    }

    Component {
        id: tasks
        TasksFace { family: root.family; variant: root.drawn; ink: root.ink; row: root.row }
    }

    Component {
        id: photo
        PhotoFace { family: root.family; variant: root.drawn; ink: root.ink; row: root.row }
    }

    Component {
        id: notes
        NoteFace { family: root.family; ink: root.ink; row: root.row }
    }

    Component {
        id: lyrics
        LyricsFace { family: root.family; ink: root.ink }
    }

    Component {
        id: spectrum
        SpectrumFace { family: root.family; ink: root.ink; row: root.row }
    }
}
