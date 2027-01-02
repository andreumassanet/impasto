// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   S E T T I N G   S L I D E R                                            │
// │   a number you drag, with the number on it                               │
// │                                                                          │
// │   github.com/andreumassanet/impasto                                      │
// │                                                                          │
// ╰──────────────────────────────────────────────────────────────────────────╯

import QtQuick
import Quickshell
import QtQuick.Layouts
import QtQuick.Controls

import "../theme"

// A setting row with a continuous value (a height, a radius, a blur): the
// name on the left, the track and its figure on the same line at the right.
//
// Clicking the figure turns it into a field for an exact number: Enter
// commits, Escape cancels, arrows step. The mouse wheel steps too, over the
// track only, so scrolling the page never changes a value.
//
// The track is drawn here; the Controls slider on top is invisible and only
// supplies the drag and the arrow keys.
SettingRow {
    id: root

    property real value: 0
    property real from: 0
    property real to: 100
    property real stepSize: 1
    property int decimals: 0
    property string unit: ""

    // What the figure says. Overridable, e.g. a blur of zero is "Off".
    property string figure: `${root.value.toFixed(root.decimals)}${root.unit}`

    signal moved(real value)

    function clamped(wanted: real): real {
        return Math.min(root.to, Math.max(root.from, wanted))
    }

    Row {
        spacing: 12

        Item {
            id: track

            readonly property real at: slider.visualPosition * track.width
            readonly property int gap: 6
            readonly property int thickness: 14

            width: 262
            height: Theme.controlSmall

            Rectangle {
                anchors.verticalCenter: parent.verticalCenter
                width: Math.max(0, track.at - track.gap)
                height: track.thickness
                radius: height / 2
                topRightRadius: 3
                bottomRightRadius: 3
                color: Theme.accentFill
            }

            Rectangle {
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                width: Math.max(0, track.width - track.at - track.gap)
                height: track.thickness
                radius: height / 2
                topLeftRadius: 3
                bottomLeftRadius: 3
                color: Theme.surfaceRaisedIn(QsWindow.window)
            }

            Rectangle {
                x: track.at - width / 2
                anchors.verticalCenter: parent.verticalCenter
                width: slider.pressed ? 3 : 5
                height: slider.pressed ? 32 : slider.hovered ? 28 : 26
                radius: width / 2
                color: Theme.text

                Behavior on width { Fade { duration: Theme.durationFast } }
                Behavior on height { Fade { duration: Theme.durationFast } }
            }

            Slider {
                id: slider

                anchors.fill: parent
                padding: 0
                handle: Item {}
                background: Item {}
                from: root.from
                to: root.to
                stepSize: root.stepSize
                opacity: 0
                onMoved: root.moved(slider.value)
            }

            // One step per notch, mouse only: a touchpad fling would jump
            // many steps.
            WheelHandler {
                acceptedDevices: PointerDevice.Mouse
                onWheel: event => root.moved(root.clamped(
                    root.value + (event.angleDelta.y > 0 ? 1 : -1) * root.stepSize))
            }

            // Dragging breaks a plain binding on `slider.value`; this keeps
            // the track following external changes such as a reset.
            Binding {
                target: slider
                property: "value"
                value: root.value
                when: !slider.pressed
                restoreMode: Binding.RestoreBindingOrValue
            }
        }

        Item {
            id: readingSlot

            property bool editing: false

            width: Math.max(56, readout.implicitWidth)
            height: Theme.controlSmall

            // Clamped and snapped to the slider's steps.
            function commit(entered: string): void {
                const parsed = parseFloat(entered.replace(",", "."))
                if (isNaN(parsed))
                    return
                let wanted = root.clamped(parsed)
                if (root.stepSize > 0)
                    wanted = root.from + Math.round(
                        (wanted - root.from) / root.stepSize) * root.stepSize
                root.moved(root.clamped(wanted))
            }

            function nudge(direction: int): void {
                const wanted = root.clamped(root.value + direction * root.stepSize)
                root.moved(wanted)
                editor.text = wanted.toFixed(root.decimals)
            }

            Text {
                id: readout

                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                visible: !readingSlot.editing
                textFormat: Text.PlainText
                text: root.figure
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSizeSmall
                font.weight: Font.DemiBold
                font.features: ({ "tnum": 1 })
                color: readingMouse.containsMouse ? Theme.text : Theme.textMuted

                Behavior on color { ColorAnimation { duration: Theme.durationFast } }
            }

            MouseArea {
                id: readingMouse

                anchors.fill: parent
                visible: !readingSlot.editing
                hoverEnabled: true
                cursorShape: Qt.IBeamCursor
                onClicked: {
                    readingSlot.editing = true
                    editor.text = root.value.toFixed(root.decimals)
                    editor.forceActiveFocus()
                    editor.selectAll()
                }
            }

            Rectangle {
                anchors.right: parent.right
                anchors.rightMargin: -6
                anchors.verticalCenter: parent.verticalCenter
                width: 62
                height: 28
                visible: readingSlot.editing
                radius: height / 2
                color: Theme.surfaceRaisedIn(QsWindow.window)

                TextInput {
                    id: editor

                    anchors.fill: parent
                    anchors.leftMargin: 8
                    anchors.rightMargin: 8
                    horizontalAlignment: TextInput.AlignHCenter
                    verticalAlignment: TextInput.AlignVCenter
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSizeSmall
                    font.weight: Font.DemiBold
                    font.features: ({ "tnum": 1 })
                    color: Theme.text
                    selectByMouse: true
                    selectionColor: Theme.accentFill
                    selectedTextColor: Theme.accentOn
                    clip: true
                    validator: RegularExpressionValidator {
                        regularExpression: /-?[0-9]*[.,]?[0-9]*/
                    }

                    Keys.onEscapePressed: readingSlot.editing = false
                    Keys.onUpPressed: readingSlot.nudge(1)
                    Keys.onDownPressed: readingSlot.nudge(-1)

                    // Enter or focus loss. Escape has already cleared
                    // `editing`, so it does not commit.
                    onEditingFinished: {
                        if (!readingSlot.editing)
                            return
                        readingSlot.editing = false
                        readingSlot.commit(editor.text)
                    }
                }
            }
        }
    }
}
