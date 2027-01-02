// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   L O C K   S U R F A C E                                                │
// │   one screen of the lock · the time over the horizon of a world          │
// │                                                                          │
// │   github.com/andreumassanet/impasto                                      │
// │                                                                          │
// ╰──────────────────────────────────────────────────────────────────────────╯

import QtQuick
import QtQuick.Effects

import "../theme"
import "../services"
import "../components"

// One screen of the lock: the time over the wallpaper brought to life, or over
// the cover while music plays, the island where the bar has it and the battery
// in its corner. The desktop or the wallpaper can be the ground instead,
// blurred until nothing on it reads. A key or a click wakes it: the island
// opens for the account, and the password and the power buttons come in at the
// foot; Escape or a while untouched sends them away again. Unlocking puts the
// picture back as it was painted, and then the desktop.
Item {
    id: root

    signal submitted(string password)

    // The output this surface covers, whose own picture it shows.
    property string output: ""

    // Focus lands here and stays.
    function claim(): void {
        field.claim()
    }

    // One pixel of a 1080-line screen.
    readonly property real unit: root.height / 1080

    // The same, on a screen too narrow for the figures at that size.
    readonly property real type: Math.min(root.unit, root.width / 1400)

    readonly property bool live: LockService.live

    // 1 while the lock holds, 0 once it is answered: everything on it goes, so
    // the desktop is what is left when the lock falls.
    property real held: LockService.leaving ? 0 : 1

    Behavior on held {
        NumberAnimation { duration: LockService.leaveFor; easing.type: Easing.InOutCubic }
    }

    // 1 while what is written on the lock shows: over a living ground it goes
    // before the picture has settled.
    readonly property real said: root.live ? Math.max(0, (root.held - 0.55) / 0.45) : root.held

    // 0 at rest, 1 awake: what only an awake screen shows fades and rises
    // with it.
    property real awake: LockService.awake ? 1 : 0

    Behavior on awake { Move {} }

    readonly property bool music: SettingsService.lockMusic !== "off" && MediaService.available
    // Any video has the player; only a song gives its cover to the ground.
    readonly property bool covered: root.music && SettingsService.lockCover
        && LyricsService.song && MediaService.artUrl !== ""

    // Asks for the lyrics just long enough to know whether it is one.
    Presence {
        service: LyricsService
        visible: root.music && SettingsService.lockCover && LyricsService.unsure
    }

    // A screen put back to rest takes its half-typed password with it.
    Connections {
        target: LockService
        function onAwakeChanged(): void {
            if (!LockService.awake)
                field.clear()
        }
    }

    // The pointer moving on an awake screen is a reason to look for a face
    // again; a click wakes the screen as a key does. Qt sends a hover at the resting
    // position whenever the scene repaints, so only a pointer that has moved
    // counts.
    HoverHandler {
        property point last: Qt.point(-1, -1)

        onPointChanged: {
            const at = point.position
            const moved = last.x >= 0 && Math.abs(at.x - last.x) + Math.abs(at.y - last.y)
                > Qt.styleHints.startDragDistance
            if (last.x < 0 || moved)
                last = at
            if (moved)
                LockService.wake()
        }
    }

    TapHandler {
        onTapped: {
            LockService.rouse()
            field.claim()
        }
    }

    // ── DESKTOP ─────────────────────────────────────────────────────────────
    //
    // The screenshot, or the wallpaper in its place. Under a living ground it
    // is seen only as the lock comes and goes, and sharp.

    Rectangle {
        anchors.fill: parent
        color: Theme.island
    }

    Image {
        id: shot

        anchors.fill: parent
        source: LockService.shotSource(root.output)
        visible: false
        fillMode: Image.PreserveAspectCrop
        // The screenshot is a small JPEG and must be there when the lock
        // shows; a wallpaper is a large painting, decoded off the thread at
        // the screen's size while the island's black stands in.
        asynchronous: LockService.wallpaperSource !== ""
        sourceSize: LockService.wallpaperSource !== "" ? Qt.size(root.width, root.height) : undefined
        cache: false
    }

    MultiEffect {
        anchors.fill: parent
        source: shot
        visible: shot.status === Image.Ready && canvas.opacity < 1
        blurEnabled: !root.live
        blur: root.held
        // Enough to make text unreadable while the desktop stays recognisable.
        blurMax: SettingsService.lockBlur
        // Barely darkened: a dark desktop dimmed further looks broken. The text
        // has its own shadow and every capsule is opaque, so the background
        // only needs to be blurred.
        brightness: root.live ? 0 : -0.05 * root.held
        saturation: 0
    }

    // ── LIVING GROUND ───────────────────────────────────────────────────────
    //
    // Locking, the wallpaper comes in whole over the desktop and then takes its
    // style; unlocking runs the same back.

    property real risen: root.live && !patience.running ? 1 : 0

    Behavior on risen {
        NumberAnimation { duration: 3 * Theme.durationMorph; easing.type: Easing.InOutCubic }
    }

    readonly property real settled: Math.min(root.risen, root.held)

    // A wallpaper that does not load leaves the black, and does not hold the
    // lock up.
    Timer {
        id: patience

        interval: 600
        running: root.live && !canvas.ready
    }

    // It moves while the screen is awake, and for a while after it locks.
    Timer {
        id: fresh

        interval: 20000
        running: true
    }

    LiveGround {
        id: canvas

        anchors.fill: parent
        visible: root.live && wash.opacity < 1
        style: SettingsService.lockGround
        source: root.live ? LockService.liveSource : ""
        opacity: Math.min(1, root.settled / 0.3)
        open: 1 - Math.max(0, (root.settled - 0.3) / 0.7)
        awake: root.awake
        dim: 0.4 * middle.lyrical
        moving: (LockService.awake || fresh.running) && wash.opacity < 1
        figures: root.live ? middle.figures : null
        frame: middle.frame
    }

    // ── COVER ───────────────────────────────────────────────────────────────

    // The cover over any of the grounds, blurred to a wash of its colours and
    // darkened enough for white type. Drawn at a tenth of the screen,
    // blurred there and stretched, so the blur reaches ten times as far.
    Item {
        id: wash

        width: Math.ceil(root.width / 10)
        height: Math.ceil(root.height / 10)
        scale: 10
        transformOrigin: Item.TopLeft
        visible: opacity > 0
        opacity: wash.shown * (root.live ? root.settled : root.held)
        layer.enabled: true
        layer.smooth: true

        property real shown: root.covered && cover.status === Image.Ready ? 1 : 0

        Behavior on shown {
            NumberAnimation { duration: Theme.durationMorph; easing.type: Theme.easing }
        }

        Image {
            id: cover

            anchors.fill: parent
            source: root.covered ? MediaService.artUrl : ""
            visible: false
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
            sourceSize.width: 96
            sourceSize.height: 96
        }

        // A cover's printed border falls outside the screen.
        MultiEffect {
            anchors.fill: parent
            scale: 1.45
            source: cover
            blurEnabled: true
            blur: 1
            blurMax: 24
            brightness: -0.28
            saturation: 0.25
            autoPaddingEnabled: false
        }
    }

    // The lightest of washes, for separation rather than contrast, and more
    // under lines of text.
    Rectangle {
        anchors.fill: parent
        color: Theme.scrim
        opacity: (0.18 + 0.22 * middle.lyrical) * (root.live ? wash.opacity : root.held)
    }

    // ── TIME AND WORDS ──────────────────────────────────────────────────────
    //
    // On a blurred ground both have a shadow of their own.

    Item {
        id: scene

        anchors.fill: parent
        opacity: root.live ? Math.min(root.said, Math.max(0, 2 * root.risen - 1)) : root.held
        layer.enabled: !root.live
        layer.effect: MultiEffect {
            shadowEnabled: true
            shadowBlur: 1
            shadowOpacity: 0.45
            shadowVerticalOffset: 3
            shadowColor: Theme.island
        }

        LockMiddle {
            id: middle

            anchors.fill: parent
            unit: root.unit
            type: root.type
            shaded: root.live
            // The date never goes under the open island, nor the words under
            // the field.
            ceiling: island.openBottom + 14
            floor: field.centre - 38 - 20
            lined: root.music && (middle.item?.lined ?? false)
            words: root.music && SettingsService.lockMusic === "lyrics" && SettingsService.lyrics ? lyrics : null
        }

        Component {
            id: lyrics

            LockLyrics {
                unit: root.type
                aside: middle.aside
            }
        }
    }

    readonly property int margin: Theme.barTopMargin + 6

    // ── STATUS ──────────────────────────────────────────────────────────────

    // The charge, on a black pill in the bar's corner. The login screen draws
    // the same one.
    Rectangle {
        anchors.right: parent.right
        anchors.rightMargin: Theme.barTopMargin + 6
        anchors.top: parent.top
        anchors.topMargin: Theme.barTopMargin
        width: charge.width + 24
        height: Theme.capsuleHeight
        radius: height / 2
        color: Theme.island
        visible: BatteryService.available
        opacity: root.said

        Row {
            id: charge

            anchors.centerIn: parent
            spacing: 8

            Icon {
                anchors.verticalCenter: parent.verticalCenter
                name: "battery"
                size: Theme.iconBar
                level: BatteryService.percent / 100
                charging: BatteryService.charging
                color: BatteryService.tint
            }

            Text {
                anchors.verticalCenter: parent.verticalCenter
                textFormat: Text.PlainText
                text: `${BatteryService.percent}%`
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSizeSmall
                font.weight: Font.DemiBold
                font.features: ({ "tnum": 1 })
                color: Theme.text
            }
        }
    }

    LockIsland {
        id: island

        held: root.said
    }

    // ── FOOT ────────────────────────────────────────────────────────────────
    //
    // One island, over one middle: what plays at rest, the password awake.

    property real rise: root.music ? 1 : 0

    Behavior on rise { Move {} }

    LockField {
        id: field

        readonly property real centre: root.height - Math.max(root.margin, 64 * root.unit) - 29

        anchors.horizontalCenter: parent.horizontalCenter
        y: field.centre - height / 2 + 16 * (1 - Math.max(root.awake, root.rise))
        most: Math.min(640, root.width - 2 * root.margin)
        music: root.music || root.rise > 0
        holding: field.music ? 1 - root.awake : 0
        // By opacity, never `visible`: it holds the keyboard from the start.
        opacity: Math.max(root.awake, root.rise) * root.said
        onSubmitted: password => root.submitted(password)
    }

    // ── POWER ───────────────────────────────────────────────────────────────
    //
    // Bottom left at the bar's margin, where the login screen has the same
    // buttons, and only while awake.

    LockPower {
        opacity: root.awake * root.said
        visible: opacity > 0
        anchors.left: parent.left
        anchors.leftMargin: Theme.barTopMargin + 6
        anchors.bottom: parent.bottom
        anchors.bottomMargin: Theme.barTopMargin + 6
    }
}
