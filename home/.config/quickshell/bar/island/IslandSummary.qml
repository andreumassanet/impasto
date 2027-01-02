// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   I S L A N D   S U M M A R Y                                            │
// │   hover summary · one face, and a strip for the rest                     │
// │                                                                          │
// │   github.com/andreumassanet/impasto                                      │
// │                                                                          │
// ╰──────────────────────────────────────────────────────────────────────────╯

pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Widgets

import "../../theme"
import "../../services"
import "../../components"

// The glance is always one face: a square at the near end, what it is beside
// it with its controls, and the time large at the far end with the day and
// the date under it. The face is the running thing with the most to press
// (`ModuleService.glanceFace`); everything else running is a chip on a strip
// under it. With nothing running the weather is the face, and without the
// weather five days of the week. The square is a slot, not a box: a cover fills
// it, and every other mark is drawn to fill it on the black.
//
// The square, the controls and the chips are the only things on it to
// press; a click anywhere else is the control centre.
Item {
    id: root

    SystemClock {
        id: clock
        precision: SystemClock.Minutes
    }

    Component.onCompleted: LyricsService.subscribe()
    Component.onDestruction: LyricsService.release()

    readonly property string face: ModuleService.glanceFace
    readonly property int margin: ModuleService.glanceMargin
    readonly property int square: ModuleService.glanceFaceHeight - 2 * root.margin

    // What is in use, each in its fixed colour, as the island marks it.
    readonly property var privacyMarks: [
        { on: PrivacyService.microphone, icon: "mic", tint: Theme.privacyMicrophone },
        { on: PrivacyService.cameraOn,   icon: "camera", tint: Theme.privacyCamera },
        { on: PrivacyService.screen,     icon: "monitor", tint: Theme.privacyScreen }
    ].filter(mark => mark.on)
    // The first machine running, and what it is doing.
    readonly property var machine: VmService.running[0] ?? null
    readonly property string machineState: !root.machine ? ""
        : root.machine.paused ? Tr.t("Paused")
        : [Tr.t("Running"), VmService.uptime(root.machine.started),
           VmService.running.length > 1 ? `${VmService.running.length} ${Tr.t("running")}` : ""]
            .filter(part => part !== "").join(" · ")

    readonly property string privacyName: Tr.t(PrivacyService.microphone ? "Microphone"
        : PrivacyService.cameraOn ? "Camera" : "Screen")

    // The line being sung, once the lyrics have a first one; a gap between
    // verses is a note rather than the artist coming back.
    readonly property bool singing: LyricsService.available && LyricsService.synced
        && LyricsService.current >= 0
    readonly property string lyric: root.singing
        ? (LyricsService.currentText !== "" ? LyricsService.currentText : "♪") : ""

    // What a mark does at rest, for the square and the chips alike: the
    // take stops, the machine opens its panel, the rest open their detail,
    // the music its player.
    function press(id: string): void {
        if (id === "recorder")
            RecorderService.stop()
        else if (id === "machine")
            ModuleService.togglePanel("machines")
        else
            ModuleService.activate(id)
    }

    function title(id: string): string {
        switch (id) {
        case "media":
            return MediaService.title || MediaService.identity
        case "timer":
            return TimerService.label || Tr.t("Timer")
        case "recorder":
            return Tr.t("Recording")
        case "machine":
            return root.machine?.title ?? ""
        case "privacy":
            return root.privacyName
        case "weather":
            return [`${WeatherService.temperature}°`, WeatherService.description]
                .filter(part => part !== "").join(" · ")
        }
        return ""
    }

    function value(id: string): string {
        switch (id) {
        case "media":
            return MediaService.artist
        case "timer":
            return TimerService.display
        case "recorder":
            return `${Tr.t(RecorderService.subject)} · ${RecorderService.display}`
        case "machine":
            return root.machineState
        case "privacy":
            return PrivacyService.who
        case "weather":
            return [WeatherService.place, `${WeatherService.high}° / ${WeatherService.low}°`]
                .filter(part => part !== "").join(" · ")
        }
        return ""
    }

    // ── FACE ────────────────────────────────────────────────────────────────

    Item {
        id: slot

        x: root.margin
        y: root.margin
        width: root.square
        height: root.square
        visible: root.face !== "clock"

        MouseArea {
            anchors.fill: parent
            enabled: root.face !== "privacy"
            cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
            onClicked: root.press(root.face)
        }

        // Drawn once loaded: a parent hidden on its own `visible` would never
        // show the picture that decides it.
        readonly property bool cover: mediaCover.ready

        CoverArt {
            id: mediaCover

            anchors.fill: parent
            visible: root.face === "media" && slot.cover
        }

        Icon {
            anchors.centerIn: parent
            visible: root.face === "media" && !slot.cover
            name: "music"
            size: Math.round(slot.width * 0.66)
            active: true
        }

        RingIndicator {
            anchors.fill: parent
            visible: root.face === "timer"
            thickness: 10
            progress: TimerService.progress
            trackColor: Theme.indicatorDim
            fillColor: TimerService.tint
        }

        // The dot, on a faint disc of its own colour.
        Rectangle {
            anchors.centerIn: parent
            visible: root.face === "recorder"
            width: Math.round(slot.width * 0.86)
            height: width
            radius: width / 2
            color: Theme.indicatorBad
            opacity: 0.22
        }

        Rectangle {
            anchors.centerIn: parent
            visible: root.face === "recorder"
            width: Math.round(slot.width * 0.5)
            height: width
            radius: width / 2
            color: Theme.indicatorBad
        }

        Icon {
            anchors.centerIn: parent
            visible: root.face === "machine"
            name: VmService.mark(root.machine?.os ?? "")
            size: Math.round(slot.width * 0.7)
        }

        WeatherArt {
            visible: root.face === "weather"
            size: Math.round(slot.width * 0.8)
            name: WeatherService.icon !== "" ? WeatherService.icon : "overcast"
        }

        Row {
            anchors.centerIn: parent
            visible: root.face === "privacy"
            spacing: 4

            Repeater {
                model: root.privacyMarks

                Icon {
                    required property var modelData

                    name: modelData.icon
                    size: Math.round(slot.width
                        * (root.privacyMarks.length > 2 ? 0.3 : root.privacyMarks.length > 1 ? 0.44 : 0.64))
                    active: true
                    color: modelData.tint
                }
            }
        }
    }

    Column {
        anchors.left: slot.right
        anchors.leftMargin: 16
        anchors.right: time.left
        anchors.rightMargin: 28
        anchors.verticalCenter: slot.verticalCenter
        visible: root.face !== "clock"
        spacing: 4

        Text {
            width: parent.width
            textFormat: Text.PlainText
            text: root.title(root.face)
            elide: Text.ElideRight
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSizeLarge
            font.weight: Font.DemiBold
            color: Theme.text
        }

        // Under the music's title, the line being sung once there is one.
        Text {
            id: line

            width: parent.width
            visible: text !== ""
            textFormat: Text.PlainText
            text: root.lyric !== "" ? root.lyric : root.value(root.face)
            elide: Text.ElideRight
            wrapMode: root.lyric !== "" ? Text.Wrap : Text.NoWrap
            maximumLineCount: 2
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSizeRegular
            font.features: ({ "tnum": 1 })
            color: root.lyric !== "" ? Theme.text : Theme.textMuted

            onTextChanged: {
                if (root.lyric !== "")
                    turn.restart()
            }

            Fade {
                id: turn
                target: line
                property: "opacity"
                from: 0
                to: 1
            }
        }

        Item {
            width: 1
            height: 10
            visible: controls.visible
        }

        Row {
            id: controls

            visible: ["media", "timer", "machine", "recorder"].includes(root.face)
            spacing: 8

            RoundButton {
                size: 36
                visible: root.face === "media"
                icon: "prev"
                available: MediaService.canPrevious
                onClicked: MediaService.previous()
            }

            RoundButton {
                size: 36
                visible: root.face === "media"
                icon: MediaService.playing ? "pause" : "play"
                active: true
                available: MediaService.canToggle
                onClicked: MediaService.toggle()
            }

            RoundButton {
                size: 36
                visible: root.face === "media"
                icon: "next"
                available: MediaService.canNext
                onClicked: MediaService.next()
            }

            RoundButton {
                size: 36
                visible: root.face === "timer"
                icon: "restart"
                onClicked: TimerService.restart()
            }

            RoundButton {
                size: 36
                visible: root.face === "timer"
                icon: TimerService.paused ? "play" : "pause"
                active: true
                onClicked: TimerService.toggle()
            }

            RoundButton {
                size: 36
                visible: root.face === "timer"
                icon: "close"
                onClicked: TimerService.cancel()
            }

            RoundButton {
                size: 36
                visible: root.face === "machine"
                icon: "monitor"
                onClicked: VmService.open(root.machine?.name ?? "")
            }

            RoundButton {
                size: 36
                visible: root.face === "machine"
                icon: root.machine?.paused ? "play" : "pause"
                active: true
                onClicked: root.machine?.paused ? VmService.resume(root.machine.name)
                                                : VmService.pause(root.machine?.name ?? "")
            }

            RoundButton {
                size: 36
                visible: root.face === "machine"
                icon: "power"
                onClicked: VmService.stop(root.machine?.name ?? "")
            }

            RoundButton {
                size: 36
                visible: root.face === "recorder"
                icon: "stop"
                active: true
                fill: Theme.indicatorBad
                onClicked: RecorderService.stop()
            }
        }
    }

    // The same block, in the same place, in every face; beside the five days
    // the time alone, since they say the date.
    Clock {
        id: time

        dated: root.face !== "clock"
        x: root.width - width - root.margin - 4
        anchors.verticalCenter: slot.verticalCenter
    }

    // Nothing running and no weather: five days where the square and its
    // words would be, today in the middle, its short name over its date and
    // lit, the others a letter over a date, dim.
    // Spread from the face's margin to the time, so the first day's ink
    // starts as far from the edge as the time's ends; and set a little low,
    // since the figures have no descenders and the box's room is below them.
    Row {
        id: week

        readonly property real used: {
            let total = 0
            for (const child of week.children)
                total += child.width
            return total
        }

        anchors.left: parent.left
        anchors.leftMargin: root.margin + 4
        anchors.right: time.left
        anchors.rightMargin: 28
        anchors.verticalCenter: slot.verticalCenter
        anchors.verticalCenterOffset: 3
        spacing: Math.max(0, (week.width - week.used) / 4)
        visible: root.face === "clock"

        Repeater {
            model: 5

            Column {
                id: day

                required property int index

                readonly property date date: {
                    const shown = new Date(clock.date)
                    shown.setDate(shown.getDate() + day.index - 2)
                    return shown
                }
                readonly property bool today: day.index === 2
                readonly property string name: Tr.date(day.date, "ddd")
                    .replace(".", "")

                spacing: 4

                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    textFormat: Text.PlainText
                    text: day.today ? day.name.charAt(0).toUpperCase() + day.name.slice(1)
                        : day.name.charAt(0).toUpperCase()
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSizeSmall
                    font.weight: Font.DemiBold
                    color: day.today ? Theme.accentInk : Theme.textFaint
                }

                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    textFormat: Text.PlainText
                    text: day.date.getDate()
                    font.family: Theme.fontDisplay
                    font.pixelSize: day.today ? Theme.fontSizeFigure : Theme.fontSizeTitle
                    font.weight: Font.DemiBold
                    color: day.today ? Theme.text : Theme.textFaint
                }
            }
        }
    }

    // ── STRIP ───────────────────────────────────────────────────────────────

    // Everything else running, one chip each: the island's mark, the name
    // and a reading. A chip does what that thing's mark does at rest.
    Row {
        x: root.margin + 4
        y: ModuleService.glanceFaceHeight - root.margin + 14
        height: 24
        spacing: 22

        Repeater {
            model: ModuleService.glanceStrip

            Item {
                id: chip

                required property string modelData

                width: content.width
                height: 24

                MouseArea {
                    anchors.fill: parent
                    enabled: chip.modelData !== "privacy"
                    cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                    onClicked: root.press(chip.modelData)
                }

                Row {
                    id: content

                    height: 24
                    spacing: 8

                    Item {
                        anchors.verticalCenter: parent.verticalCenter
                        width: chip.modelData === "privacy" ? privacyChip.width : 24
                        height: 24

                        Rectangle {
                            anchors.centerIn: parent
                            visible: chip.modelData === "recorder"
                            width: 10
                            height: 10
                            radius: 5
                            color: Theme.indicatorBad
                        }

                        Row {
                            id: privacyChip

                            anchors.centerIn: parent
                            visible: chip.modelData === "privacy"
                            spacing: 2

                            Repeater {
                                model: root.privacyMarks

                                Icon {
                                    required property var modelData

                                    name: modelData.icon
                                    size: Theme.iconBar
                                    active: true
                                    color: modelData.tint
                                }
                            }
                        }

                        RingIndicator {
                            anchors.centerIn: parent
                            visible: chip.modelData === "timer"
                            width: Theme.iconBar
                            height: Theme.iconBar
                            thickness: 2.5
                            progress: TimerService.progress
                            trackColor: Theme.indicatorDim
                            fillColor: TimerService.tint
                        }

                        Icon {
                            anchors.centerIn: parent
                            visible: chip.modelData === "machine"
                            name: VmService.mark(root.machine?.os ?? "")
                            size: Theme.iconBar
                        }
                    }

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        width: Math.min(implicitWidth, 150)
                        elide: Text.ElideRight
                        textFormat: Text.PlainText
                        text: root.title(chip.modelData)
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontSizeRegular
                        font.weight: Font.DemiBold
                        color: Theme.text
                    }

                    // Three or more, the readings that are words give way.
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        visible: ModuleService.glanceStrip.length < 3
                            || chip.modelData === "recorder" || chip.modelData === "timer"
                        width: Math.min(implicitWidth, 110)
                        elide: Text.ElideRight
                        textFormat: Text.PlainText
                        text: chip.modelData === "recorder" ? RecorderService.display
                            : root.value(chip.modelData)
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontSizeRegular
                        font.features: ({ "tnum": 1 })
                        color: Theme.textMuted
                    }
                }
            }
        }
    }

    // ── PIECES ──────────────────────────────────────────────────────────────

    // The time large, the day and the date under it.
    component Clock: Column {
        id: face

        // Off beside the five days, which already say the day and the date.
        property bool dated: true

        // Its own width, since its lines hang from its right edge.
        width: Math.max(hour.implicitWidth, face.dated ? date.implicitWidth : 0)
        spacing: -4

        Text {
            id: hour
            anchors.right: parent.right
            textFormat: Text.PlainText
            text: Tr.date(clock.date, SettingsService.clockFormat)
            font.family: Theme.fontDisplay
            font.pixelSize: Theme.fontSizeDisplay
            font.weight: Font.DemiBold
            color: Theme.text
        }

        Text {
            id: date

            readonly property string words: Tr.date(clock.date, "dddd d MMMM")

            visible: face.dated
            anchors.right: parent.right
            textFormat: Text.PlainText
            text: date.words.charAt(0).toUpperCase() + date.words.slice(1)
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSizeMedium
            font.weight: Font.Medium
            color: Theme.textMuted
        }
    }
}
