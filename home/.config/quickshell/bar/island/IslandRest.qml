// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   I S L A N D   R E S T                                                  │
// │   resting island · the clock and running activities                      │
// │                                                                          │
// │   github.com/andreumassanet/impasto                                      │
// │                                                                          │
// ╰──────────────────────────────────────────────────────────────────────────╯

import QtQuick
import Quickshell

import "../../theme"
import "../../services"
import "../../components"
import "../modules"

// The island at rest: the clock in the middle, with a recording, countdown or
// track either side while one is running (one item split across both sides,
// mark leading and figure trailing, or one item per side).
//
// A recording stops with one click here, since nothing else on screen can stop
// it; the dot squares off under the pointer to show that. A countdown or a
// track opens its detail.
Item {
    id: root

    readonly property var activities: ModuleService.activities
    readonly property bool split: root.activities.length === 1

    // A side under the pointer holds the glance off, so a click on the dot
    // never lands on a summary that opened under it.
    readonly property bool busy: leading.hovered || trailing.hovered

    // What did not fit takes a slot at the trailing end; the time keeps
    // the middle of the rest.
    readonly property int spare: ModuleService.overflow > 0 ? ModuleService.overflowWidth : 0

    ClockModule {
        anchors.centerIn: parent
        anchors.horizontalCenterOffset: -root.spare / 2
        width: root.activities.length > 0 ? ModuleService.clockCore : parent.width
        height: Theme.capsuleHeight
    }

    Segment {
        id: leading

        anchors.left: parent.left
        width: ModuleService.activitySide
        height: parent.height
        visible: root.activities.length > 0
        activityId: root.activities[0] ?? ""
        part: root.split ? "mark" : "both"
    }

    Segment {
        id: trailing

        anchors.right: parent.right
        anchors.rightMargin: root.spare
        width: ModuleService.activitySide
        height: parent.height
        visible: root.activities.length > 0
        activityId: root.split ? (root.activities[0] ?? "") : (root.activities[1] ?? "")
        part: root.split ? "figure" : "both"
    }

    // How many more are running than fit; the glance lists them.
    Rectangle {
        anchors.right: parent.right
        anchors.rightMargin: 8
        anchors.verticalCenter: parent.verticalCenter
        visible: ModuleService.overflow > 0
        width: ModuleService.overflowWidth - 6
        height: 18
        radius: height / 2
        color: Theme.islandSurfaceHover

        Text {
            anchors.centerIn: parent
            textFormat: Text.PlainText
            text: `+${ModuleService.overflow}`
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSizeLabel
            font.weight: Font.DemiBold
            color: Theme.textMuted
        }
    }

    component Segment: Item {
        id: segment

        property string activityId: ""

        // "mark", "figure", or "both".
        property string part: "both"

        readonly property alias hovered: mouse.containsMouse

        readonly property var marks: ({
            recorder: recorderMark, privacy: privacyMark, timer: timerMark, media: mediaMark,
            machine: machineMark, workspace: workspaceMark
        })
        readonly property var figures: ({
            recorder: recorderFigure, privacy: privacyFigure, timer: timerFigure, media: mediaFigure,
            machine: machineFigure, workspace: workspaceFigure
        })

        // Centred on its side, except the privacy mark split across both:
        // its glyphs and the program's name each keep to their outer edge,
        // by the same margin, so the pair is symmetric about the time.
        readonly property bool hugs: segment.activityId === "privacy" && segment.part !== "both"

        Row {
            anchors.verticalCenter: parent.verticalCenter
            x: !segment.hugs ? (parent.width - width) / 2
                : segment.part === "mark" ? ModuleService.activityInset
                : parent.width - width - ModuleService.activityInset
            spacing: 7

            Loader {
                anchors.verticalCenter: parent.verticalCenter
                active: segment.part !== "figure" && segment.activityId !== ""
                visible: active
                sourceComponent: segment.marks[segment.activityId] ?? null
            }

            // Sharing the island, the privacy mark is its glyphs alone: a
            // side of two activities has no room for a program's name.
            Loader {
                anchors.verticalCenter: parent.verticalCenter
                active: segment.part !== "mark" && segment.activityId !== ""
                    && !(segment.activityId === "privacy" && segment.part === "both")
                visible: active
                sourceComponent: segment.figures[segment.activityId] ?? null
            }
        }

        // The privacy mark has nothing to open, so its sides take neither the
        // pointer nor a click: over them the island does what it does over
        // the time, the glance and then the control centre.
        MouseArea {
            id: mouse

            anchors.fill: parent
            enabled: segment.activityId !== "privacy"
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: {
                if (segment.activityId === "recorder")
                    RecorderService.toggle()
                else if (segment.activityId === "workspace")
                    ModuleService.togglePanel("overview")
                else if (segment.activityId === "machine")
                    ModuleService.togglePanel("machines")
                else
                    ModuleService.activate(segment.activityId)
            }
        }

        // ── RECORDING ───────────────────────────────────────────────────────
        //
        // `indicatorBad`, not the palette's red: warnings do not follow the
        // palette. It breathes rather than blinks, and under the pointer it
        // stops and squares off into a stop button.
        Component {
            id: recorderMark

            Rectangle {
                width: segment.hovered ? 9 : 8
                height: width
                radius: segment.hovered ? 2 : width / 2
                color: Theme.indicatorBad

                Behavior on radius { NumberAnimation { duration: Theme.durationFast } }

                SequentialAnimation on opacity {
                    running: !segment.hovered && Theme.lively
                    loops: Animation.Infinite
                    onRunningChanged: if (!running) parent.opacity = 1
                    NumberAnimation { to: 0.4; duration: 900; easing.type: Theme.easing }
                    NumberAnimation { to: 1;   duration: 900; easing.type: Theme.easing }
                }
            }
        }

        Component {
            id: recorderFigure

            Text {
                textFormat: Text.PlainText
                text: RecorderService.display
                font.family: Theme.fontFamily
                font.features: ({ "tnum": 1 })
                font.pixelSize: Theme.fontSizeSmall
                font.weight: Font.DemiBold
                color: Theme.text
            }
        }

        // ── PRIVACY ─────────────────────────────────────────────────────────
        //
        // What is in use, each in its fixed colour, and who is using it.
        Component {
            id: privacyMark

            Row {
                spacing: 6

                Repeater {
                    model: [
                        { on: PrivacyService.microphone, icon: "mic", tint: Theme.privacyMicrophone },
                        { on: PrivacyService.cameraOn,   icon: "camera", tint: Theme.privacyCamera },
                        { on: PrivacyService.screen,     icon: "monitor", tint: Theme.privacyScreen }
                    ].filter(kind => kind.on)

                    Icon {
                        required property var modelData

                        name: modelData.icon
                        size: Theme.iconBar
                        active: true
                        color: modelData.tint
                    }
                }
            }
        }

        Component {
            id: privacyFigure

            Text {
                width: Math.min(implicitWidth, ModuleService.privacyNameLimit,
                                ModuleService.activitySide - 2 * ModuleService.activityInset)
                textFormat: Text.PlainText
                text: PrivacyService.who
                elide: Text.ElideRight
                // The time's type, muted: the name is the lesser of the two.
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSizeRegular
                font.weight: Font.DemiBold
                color: Theme.textMuted
            }
        }

        // ── COUNTDOWN ───────────────────────────────────────────────────────
        Component {
            id: timerMark

            RingIndicator {
                width: Theme.iconBar
                height: Theme.iconBar
                thickness: 2.5
                progress: TimerService.progress
                trackColor: Theme.indicatorDim
                fillColor: TimerService.tint
            }
        }

        Component {
            id: timerFigure

            Text {
                textFormat: Text.PlainText
                text: TimerService.display
                font.family: Theme.fontFamily
                font.features: ({ "tnum": 1 })
                font.pixelSize: Theme.fontSizeSmall
                font.weight: Font.DemiBold
                color: TimerService.paused ? Theme.textMuted : Theme.text
            }
        }

        // ── TRACK ───────────────────────────────────────────────────────────
        //
        // The artwork, and the real spectrum: bars animated on a timer keep
        // moving through silence.
        Component {
            id: mediaMark

            CoverArt {
                width: 20
                height: 20
            }
        }

        Component {
            id: mediaFigure

            Loader {
                sourceComponent: SettingsService.islandSpectrum ? mediaBars : mediaNote
            }
        }

        Component {
            id: mediaBars

            Spectrum {
                height: 14
                barWidth: 2
                minimum: 2
                active: MediaService.playing
                barColor: Theme.indicator

                Component.onCompleted: CavaService.subscribe()
                Component.onDestruction: CavaService.release()
            }
        }

        // A still glyph: no analyser runs for it.
        Component {
            id: mediaNote

            Icon {
                name: MediaService.playing ? "music" : "pause"
                size: Theme.iconBar
                color: Theme.indicator
            }
        }

        // ── A VIRTUAL MACHINE ───────────────────────────────────────────────
        //
        // The system's mark, and how long it has run; with more than one
        // running, how many.
        Component {
            id: machineMark

            Icon {
                name: VmService.mark(VmService.running[0]?.os ?? "")
                size: Theme.iconBar
                color: VmService.running[0]?.paused ? Theme.textMuted : Theme.text
            }
        }

        Component {
            id: machineFigure

            Text {
                width: Math.min(implicitWidth, ModuleService.activitySide - 2 * ModuleService.activityInset)
                elide: Text.ElideRight
                textFormat: Text.PlainText
                text: VmService.running.length > 1 ? VmService.running.length
                    : VmService.clock(VmService.running[0]?.started ?? 0)
                font.family: Theme.fontFamily
                font.features: ({ "tnum": 1 })
                font.pixelSize: Theme.fontSizeSmall
                font.weight: Font.DemiBold
                color: Theme.text
            }
        }

        // ── WORKSPACE ───────────────────────────────────────────────────────
        //
        // The one this screen shows, for a bar without the workspaces strip:
        // its number, or its name when it has one, in the privacy name's type.
        // A click opens the overview.
        Component {
            id: workspaceMark

            Icon {
                name: "grid"
                size: Theme.iconBar
                color: Theme.textMuted
            }
        }

        Component {
            id: workspaceFigure

            // A new label slides in from below when the workspace is further
            // along and from above when it is back, and the old one out the
            // other way.
            Item {
                id: shown

                readonly property string screenName: QsWindow.window && QsWindow.window.screen
                    ? QsWindow.window.screen.name : ""
                readonly property int number: HyprlandService.activeOn(shown.screenName)
                    || HyprlandService.activeId
                readonly property string label: shown.labelOf(shown.number)

                property int was: 0
                property string leaving: ""
                property real travel: 0

                width: Math.min(Math.max(incoming.implicitWidth, outgoing.visible ? outgoing.implicitWidth : 0),
                                ModuleService.activitySide - 2 * ModuleService.activityInset)
                height: incoming.implicitHeight
                clip: true

                function labelOf(number: int): string {
                    const found = HyprlandService.named.find(workspace => workspace.id === number)
                    const name = found && typeof found.name === "string" ? found.name : ""
                    return name !== "" && name !== `${number}` ? name
                        : `${HyprlandService.numberOn(number, shown.screenName)}`
                }

                // `label` has not caught up with `number` here, so the old one
                // is asked for by its number.
                onNumberChanged: {
                    const forward = shown.number > shown.was
                    shown.leaving = shown.was > 0 ? shown.labelOf(shown.was) : ""
                    shown.was = shown.number
                    slide.stop()
                    shown.travel = forward ? 1 : -1
                    slide.start()
                }

                Component.onCompleted: shown.was = shown.number

                Move {
                    id: slide

                    target: shown
                    property: "travel"
                    to: 0
                    duration: Theme.durationMedium
                }

                Text {
                    id: outgoing

                    visible: shown.travel !== 0
                    y: (shown.travel - Math.sign(shown.travel)) * shown.height
                    width: shown.width
                    textFormat: Text.PlainText
                    text: shown.leaving
                    elide: Text.ElideRight
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSizeRegular
                    font.weight: Font.DemiBold
                    color: Theme.textMuted
                }

                Text {
                    id: incoming

                    y: shown.travel * shown.height
                    width: shown.width
                    textFormat: Text.PlainText
                    text: shown.label
                    elide: Text.ElideRight
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSizeRegular
                    font.weight: Font.DemiBold
                    color: Theme.textMuted
                }
            }
        }
    }
}
