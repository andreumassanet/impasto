// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   C A M E R A   P A N E L                                                │
// │   camera effects · the picture calls see, its effect and its reactions   │
// │                                                                          │
// │   github.com/andreumassanet/impasto                                      │
// │                                                                          │
// ╰──────────────────────────────────────────────────────────────────────────╯

pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Effects
import QtMultimedia
import Quickshell
import Quickshell.Widgets

import "../../theme"
import "../../services"
import "../../components"

// What the virtual camera sends, read back from it as any call would, so the
// preview is the picture the others get. Beside it the gestures that set off
// a reaction; under it the effects, one at a time.
Item {
    id: root

    signal closed()

    // At the declared size, not the island's, which is still growing.
    readonly property int roomWidth: CameraService.panelWidth - 2 * Theme.panelPadding
    readonly property int headingHeight: 32

    readonly property bool live: CameraService.ready && CameraService.enabled

    Component.onCompleted: {
        CameraService.check()
        root.forceActiveFocus()
    }

    readonly property int chosen: Math.max(0,
        CameraService.effects.findIndex(entry => entry.id === CameraService.effect))

    function pick(index: int): void {
        const entry = CameraService.effects[Math.max(0, Math.min(CameraService.effects.length - 1, index))]
        if (entry.id !== CameraService.effect)
            SettingsService.set("cameraEffect", entry.id)
    }

    Keys.onLeftPressed: root.pick(root.chosen - 1)
    Keys.onRightPressed: root.pick(root.chosen + 1)

    // One effect on the sample portrait, drawn once: the colour ones graded
    // in the palette, the blur behind the cut-out person, centre stage
    // closer in, the marks where the face is.
    component Sample: Item {
        id: sample

        property string effect: "natural"

        readonly property bool graded: ["palette", "mono", "warm"].indexOf(sample.effect) >= 0

        Image {
            id: portrait

            anchors.fill: parent
            anchors.margins: sample.effect === "stage" ? -parent.width * 0.22 : 0
            source: CameraService.sample
            fillMode: Image.PreserveAspectCrop
            sourceSize: Qt.size(256, 256)
            visible: !sample.graded && sample.effect !== "blur"
        }

        MultiEffect {
            anchors.fill: parent
            visible: sample.graded || sample.effect === "blur"
            source: portrait
            saturation: sample.effect === "mono" ? -1 : sample.effect === "palette" ? -0.6 : 0
            contrast: sample.effect === "mono" ? 0.15 : 0
            colorization: sample.effect === "palette" ? 0.45 : sample.effect === "warm" ? 0.25 : 0
            colorizationColor: sample.effect === "warm" ? Theme.yellow : Theme.accentFill
            blurEnabled: sample.effect === "blur"
            blur: 1
            blurMax: 32
        }

        // The person, sharp, over the blurred picture.
        Image {
            id: cutout

            anchors.fill: parent
            source: CameraService.sampleMask
            sourceSize: Qt.size(256, 256)
            visible: false
        }

        MultiEffect {
            anchors.fill: parent
            visible: sample.effect === "blur"
            source: portrait
            maskEnabled: true
            maskSource: cutout
        }

        Text {
            readonly property var mark: ({
                shades: { glyph: "🕶️", at: CameraService.sampleEyes, size: 0.42 },
                crown: { glyph: "👑", at: Qt.point(CameraService.sampleForehead.x,
                                                  CameraService.sampleForehead.y - 0.12), size: 0.4 },
                sparkle: { glyph: "✨", at: Qt.point(0.8, 0.22), size: 0.3 }
            })[sample.effect] ?? null

            visible: mark !== null
            x: (mark?.at.x ?? 0) * sample.width - width / 2
            y: (mark?.at.y ?? 0) * sample.height - height / 2
            textFormat: Text.PlainText
            text: mark?.glyph ?? ""
            font.pixelSize: Math.round((mark?.size ?? 0.3) * sample.width)
        }
    }

    component Pill: Rectangle {
        id: pill

        property string label: ""
        property bool lit: false

        implicitWidth: row.implicitWidth + 24
        implicitHeight: 26
        radius: height / 2
        color: Theme.scrim

        Row {
            id: row

            anchors.centerIn: parent
            spacing: 6

            Rectangle {
                visible: pill.lit
                anchors.verticalCenter: parent.verticalCenter
                width: 7
                height: 7
                radius: 4
                color: Theme.indicatorBad
            }

            Text {
                textFormat: Text.PlainText
                text: pill.label
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSizeSmall
                font.weight: pill.lit ? Font.DemiBold : Font.Medium
                font.features: ({ "tnum": 1 })
                color: Theme.scrimText
            }
        }
    }

    component Heading: Text {
        font.family: Theme.fontFamily
        font.pixelSize: Theme.fontSizeSmall
        font.weight: Font.DemiBold
        color: Theme.textMuted
    }

    // ── HEADING ─────────────────────────────────────────────────────────────

    // Who has it, or how to use it, and the switch for the device itself.
    Rise {
        id: banner

        order: 0
        visible: CameraService.headed
        y: Theme.panelTop - Theme.panelPadding
        width: root.roomWidth
        height: Theme.panelHeader

        PanelNote {
            anchors.fill: parent
            alert: root.live ? CameraService.error : ""
            note: !root.live || CameraService.error !== "" ? ""
                : CameraService.others.length > 0
                  ? `${Tr.t("In use by")} ${CameraService.others.map(name => name.charAt(0).toUpperCase() + name.slice(1)).join(", ")}`
                : `${Tr.t("Pick")} “impasto camera” ${Tr.t("in any call")}`

            Row {
                visible: CameraService.ready
                rightPadding: 6
                spacing: 12

                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: Tr.t("Virtual camera")
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSizeRegular
                    font.weight: Font.Medium
                    color: Theme.text
                }

                ToggleSwitch {
                    anchors.verticalCenter: parent.verticalCenter
                    checked: CameraService.enabled
                    onToggled: checked => SettingsService.set("cameraEnabled", checked)
                }
            }
        }
    }

    // ── PREVIEW ─────────────────────────────────────────────────────────────

    Rise {
        id: middle

        order: 1
        y: banner.y + (banner.visible ? banner.height + Theme.panelGap : 0)
        width: 448
        height: 252

        ClippingRectangle {
            id: preview

            anchors.fill: parent
            radius: Theme.radiusMedium
            color: Theme.surfaceIn(QsWindow.window)

            MediaDevices { id: media }

            // Built only while the server runs, so the panel never holds the
            // device open on its own.
            Loader {
                anchors.fill: parent
                active: root.live && CameraService.serving

                sourceComponent: Item {
                    CaptureSession {
                        // A Camera with no device given takes the default one,
                        // the real webcam: it only runs once its device is
                        // the virtual one.
                        camera: Camera {
                            id: lens

                            readonly property var found: media.videoInputs.find(
                                device => device.description === "impasto camera")

                            Binding on cameraDevice {
                                when: lens.found !== undefined
                                value: lens.found
                                restoreMode: Binding.RestoreNone
                            }

                            active: lens.cameraDevice.description === "impasto camera"
                        }
                        videoOutput: output
                    }

                    // Shown as a mirror, as every call shows you yourself;
                    // what the others get is not flipped.
                    VideoOutput {
                        id: output

                        anchors.fill: parent
                        fillMode: VideoOutput.PreserveAspectCrop
                        transform: Scale {
                            origin.x: output.width / 2
                            xScale: -1
                        }
                    }
                }
            }

            Text {
                anchors.centerIn: parent
                width: parent.width * 0.8
                visible: !root.live || CameraService.state !== "live"
                horizontalAlignment: Text.AlignHCenter
                wrapMode: Text.WordWrap
                textFormat: Text.PlainText
                text: !CameraService.checked ? ""
                    : !CameraService.ready
                      ? (CameraService.missing.indexOf("camera") >= 0
                         ? Tr.t("No camera is plugged in.")
                         : Tr.t("Run ./setup camera once to set the virtual camera up."))
                    : !CameraService.enabled ? Tr.t("The virtual camera is off.")
                    : CameraService.state === "error" ? Tr.t("The camera could not be opened. Another program may be holding it.")
                    : Tr.t("Waking the camera")
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSizeRegular
                color: Theme.textMuted
            }

            Pill {
                anchors { left: parent.left; top: parent.top; margins: 12 }
                visible: root.live && CameraService.state === "live"
                lit: CameraService.others.length > 0
                label: lit ? Tr.t("LIVE") : Tr.t("Preview")
            }

            // The flash of a photo being taken.
            Rectangle {
                id: flash

                anchors.fill: parent
                color: Theme.text
                opacity: 0

                NumberAnimation on opacity {
                    id: flashing

                    running: false
                    from: 0.8
                    to: 0
                    duration: Theme.durationMorph
                    easing.type: Easing.OutCubic
                }
            }

            // The shutter: the picture as the preview shows it, saved and copied.
            RoundButton {
                anchors { right: parent.right; bottom: parent.bottom; margins: 12 }
                visible: root.live && CameraService.state === "live"
                size: 48
                icon: "camera"
                active: true
                fill: Theme.scrimText
                iconColor: Theme.island
                available: !CameraService.snapping
                onClicked: {
                    flashing.restart()
                    CameraService.snap()
                }
            }
        }
    }

    // ── REACTIONS ───────────────────────────────────────────────────────────

    // A tile per gesture, lit while it sets off its reaction.
    Rise {
        order: 2
        x: middle.width + Theme.panelGap
        y: middle.y
        width: root.roomWidth - x
        height: middle.height

        Heading {
            x: 6
            y: 4
            text: Tr.t("Reactions")
        }

        Grid {
            id: reactions

            readonly property int lines: Math.ceil(CameraService.reactions.length / 2)
            readonly property real cellWidth: Math.floor((parent.width - Theme.panelGap) / 2)
            readonly property real cellHeight:
                (parent.height - y - (reactions.lines - 1) * Theme.panelGap) / reactions.lines

            y: root.headingHeight - 6
            columns: 2
            spacing: Theme.panelGap

            Repeater {
                model: CameraService.reactions

                Rectangle {
                    id: reaction

                    required property var modelData

                    readonly property bool on: CameraService.reacting(reaction.modelData.id)

                    width: reactions.cellWidth
                    height: reactions.cellHeight
                    radius: Theme.radiusMedium
                    color: reaction.on ? Theme.accentTint
                        : hover.containsMouse ? Theme.surfaceHoverIn(QsWindow.window)
                        : Theme.surfaceIn(QsWindow.window)

                    Behavior on color { ColorAnimation { duration: Theme.durationFast } }

                    MouseArea {
                        id: hover

                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: CameraService.setReaction(reaction.modelData.id, !reaction.on)
                    }

                    Text {
                        id: gesture

                        x: 12
                        anchors.verticalCenter: parent.verticalCenter
                        textFormat: Text.PlainText
                        text: reaction.modelData.gesture
                        font.pixelSize: Theme.iconMedium
                        opacity: reaction.on ? 1 : Theme.disabled

                        Behavior on opacity { Fade {} }
                    }

                    Text {
                        anchors.left: gesture.right
                        anchors.leftMargin: 8
                        anchors.right: parent.right
                        anchors.rightMargin: 6
                        anchors.verticalCenter: parent.verticalCenter
                        elide: Text.ElideRight
                        textFormat: Text.PlainText
                        text: Tr.t(reaction.modelData.label)
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontSizeSmall
                        font.weight: reaction.on ? Font.DemiBold : Font.Medium
                        color: reaction.on ? Theme.text : Theme.textMuted
                    }
                }
            }
        }
    }

    // ── EFFECTS ─────────────────────────────────────────────────────────────

    // Every effect at once, the one in use ringed.
    Rise {
        order: 3
        y: middle.y + middle.height + Theme.panelGap
        width: root.roomWidth
        height: root.headingHeight + strip.height

        Heading {
            x: 6
            y: 4
            text: Tr.t("Effects")
        }

        Row {
            id: strip

            readonly property real tile: Math.floor(
                (parent.width - (CameraService.effects.length - 1) * spacing) / CameraService.effects.length)

            y: root.headingHeight - 4
            spacing: Theme.panelGap

            Repeater {
                model: CameraService.effects

                Column {
                    id: effect

                    required property var modelData
                    required property int index

                    readonly property bool on: effect.index === root.chosen

                    width: strip.tile
                    spacing: 7

                    Item {
                        width: strip.tile
                        height: strip.tile
                        scale: hold.pressed ? Theme.pressed : 1

                        Behavior on scale { Move { duration: Theme.durationMedium } }

                        // The picture steps in from the ring round it.
                        ClippingRectangle {
                            anchors.fill: parent
                            anchors.margins: effect.on ? 4 : 0
                            radius: Theme.radiusMedium - anchors.margins
                            color: Theme.surfaceIn(QsWindow.window)

                            Behavior on anchors.margins { Move { duration: Theme.durationMedium } }

                            Sample {
                                anchors.fill: parent
                                effect: effect.modelData.id
                            }
                        }

                        Rectangle {
                            anchors.fill: parent
                            radius: Theme.radiusMedium
                            color: "transparent"
                            border.width: 2
                            border.color: Theme.accentInk
                            opacity: effect.on ? 1 : 0

                            Behavior on opacity { Fade { duration: Theme.durationFast } }
                        }

                        MouseArea {
                            id: hold

                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.pick(effect.index)
                        }
                    }

                    Text {
                        width: parent.width
                        horizontalAlignment: Text.AlignHCenter
                        textFormat: Text.PlainText
                        text: Tr.t(effect.modelData.label)
                        elide: Text.ElideRight
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontSizeLabel
                        font.weight: effect.on ? Font.DemiBold : Font.Medium
                        color: effect.on ? Theme.accentInk : Theme.textMuted
                    }
                }
            }
        }
    }
}
