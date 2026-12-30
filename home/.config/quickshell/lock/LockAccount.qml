// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   L O C K   A C C O U N T                                                │
// │   the account pill · picture and name, then the password field           │
// │                                                                          │
// │   github.com/andreumassanet/impasto                                      │
// │                                                                          │
// ╰──────────────────────────────────────────────────────────────────────────╯

import QtQuick
import QtQuick.Effects

import "../theme"
import "../services"
import "../components"

// One black pill: the picture, the name and how to get in; from the first
// character, the same pill stretched into the field with the dots and a
// button to send them. The field holds the keyboard all along, invisible
// until there is something in it.
Item {
    id: root

    signal submitted(string password)

    function claim(): void {
        field.forceActiveFocus()
    }

    function clear(): void {
        field.clear()
    }

    readonly property bool typing: field.text !== ""
        || LockService.authenticating
        || LockService.failed

    readonly property int pillHeight: 60
    readonly property int face: 48
    readonly property int inset: 6
    readonly property int fieldWidth: 380
    readonly property real refusalTint: 0.3

    implicitWidth: pill.width
    implicitHeight: root.pillHeight + 40

    // ── PILL ────────────────────────────────────────────────────────────────

    Item {
        id: holder

        anchors.horizontalCenter: parent.horizontalCenter
        width: pill.width
        height: pill.height

        layer.enabled: true
        layer.effect: MultiEffect {
            shadowEnabled: true
            shadowBlur: 1
            shadowOpacity: 0.5
            shadowVerticalOffset: 4
            shadowColor: Theme.island
        }

        // Shakes on a wrong password; the shake is seen before the text below.
        SequentialAnimation {
            id: refusal

            loops: 2
            NumberAnimation { target: holder; property: "anchors.horizontalCenterOffset"
                to: -9; duration: 55; easing.type: Easing.OutCubic }
            NumberAnimation { target: holder; property: "anchors.horizontalCenterOffset"
                to: 9; duration: 55; easing.type: Easing.OutCubic }
            NumberAnimation { target: holder; property: "anchors.horizontalCenterOffset"
                to: 0; duration: 55; easing.type: Easing.OutCubic }
        }

        Connections {
            target: LockService
            function onFailedChanged(): void {
                if (LockService.failed)
                    refusal.restart()
            }
        }

        Rectangle {
            id: pill

            width: root.typing
                ? root.fieldWidth
                : root.inset + root.face + 14 + resting.implicitWidth + 26
            height: root.pillHeight
            radius: Theme.radiusPill
            // Pure black, like the island: over a photograph only an opaque
            // capsule reads as a surface. A refusal warms it.
            color: LockService.failed
                ? Qt.tint(Theme.island, Qt.alpha(Theme.indicatorBad, root.refusalTint)) : Theme.island

            Behavior on width { Move {} }
            Behavior on color { ColorAnimation { duration: Theme.durationFast } }

            // Anywhere on the pill wakes the screen and puts the keyboard back
            // in the field.
            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.IBeamCursor
                onClicked: {
                    LockService.rouse()
                    field.forceActiveFocus()
                }
            }

            Avatar {
                id: picture

                x: root.inset
                anchors.verticalCenter: parent.verticalCenter
                width: root.face
                height: root.face
                source: AccountService.avatar
                initials: AccountService.initials
                ring: "transparent"
            }

            // ── AT REST ─────────────────────────────────────────────────────

            Column {
                id: resting

                anchors.left: picture.right
                anchors.leftMargin: 14
                anchors.verticalCenter: parent.verticalCenter
                spacing: 2
                opacity: root.typing ? 0 : 1
                visible: opacity > 0

                Behavior on opacity { Fade { duration: Theme.durationFast } }

                Text {
                    text: AccountService.name
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSizeLarge
                    font.weight: Font.DemiBold
                    color: Theme.text
                }

                Text {
                    text: LockService.faceReady ? Tr.t("Face unlock or password")
                                                : Tr.t("Enter your password")
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSizeSmall
                    color: Theme.textMuted
                }
            }

            // ── TYPING ──────────────────────────────────────────────────────

            TextInput {
                id: field

                anchors.left: picture.right
                anchors.leftMargin: 18
                anchors.right: reveal.left
                anchors.rightMargin: 8
                anchors.verticalCenter: parent.verticalCenter
                opacity: root.typing ? 1 : 0

                echoMode: reveal.shown ? TextInput.Normal : TextInput.Password
                passwordCharacter: "●"
                passwordMaskDelay: 0
                enabled: !LockService.authenticating && !LockService.leaving
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSizeSmall
                font.letterSpacing: 3
                color: Theme.text
                selectionColor: Theme.islandRaised
                selectedTextColor: Theme.text
                clip: true

                Behavior on opacity { Fade { duration: Theme.durationFast } }

                Connections {
                    target: LockService
                    function onTypedChanged(): void {
                        if (field.text !== LockService.typed)
                            field.text = LockService.typed
                    }
                }

                onAccepted: {
                    root.submitted(field.text)
                    field.clear()
                }

                // Typing clears the error, and reaches every screen.
                onTextChanged: {
                    if (field.text === "")
                        reveal.shown = false
                    if (field.text !== LockService.typed)
                        LockService.typed = field.text
                    if (LockService.failed && field.text !== "")
                        LockService.failed = false
                }

                // Escape takes the password off the screen and the screen back
                // to its clock.
                Keys.onEscapePressed: {
                    field.clear()
                    LockService.rest()
                }

                // Any other key is somebody there and wakes the screen, bar
                // Shift and Caps Lock on their own. The key that wakes it only
                // opens it and types nothing; once awake, keys reach the field.
                Keys.onPressed: event => {
                    if (event.key === Qt.Key_Shift || event.key === Qt.Key_CapsLock
                            || event.key === Qt.Key_Escape)
                        return
                    event.accepted = !LockService.awake
                    LockService.rouse()
                }
            }

            // Shows what is typed, or hides it again; hidden again whenever
            // the field empties.
            RoundButton {
                id: reveal

                property bool shown: false

                anchors.right: send.left
                anchors.rightMargin: 4
                anchors.verticalCenter: parent.verticalCenter
                size: Theme.controlHeight
                iconSize: Theme.iconMedium
                quiet: true
                icon: "eye"
                off: reveal.shown
                iconColor: Theme.textMuted
                opacity: root.typing ? 1 : 0
                visible: opacity > 0
                onClicked: {
                    reveal.shown = !reveal.shown
                    field.forceActiveFocus()
                }

                Behavior on opacity { Fade { duration: Theme.durationFast } }
            }

            // Sends what is typed; a spinner while PAM checks it.
            Rectangle {
                id: send

                anchors.right: parent.right
                anchors.rightMargin: 8
                anchors.verticalCenter: parent.verticalCenter
                width: 44
                height: 44
                radius: width / 2
                color: LockService.authenticating ? "transparent"
                    : (press.containsMouse ? Theme.textMuted : Theme.text)
                opacity: root.typing ? 1 : 0
                scale: root.typing ? (press.pressed ? Theme.pressed : 1) : 0.6
                visible: opacity > 0

                Behavior on opacity { Fade {} }
                Behavior on scale { Move { duration: Theme.durationMedium } }
                Behavior on color { ColorAnimation { duration: Theme.durationFast } }

                Icon {
                    anchors.centerIn: parent
                    visible: !LockService.authenticating
                    name: "arrowright"
                    size: Theme.iconLarge
                    color: Theme.island
                }

                RingIndicator {
                    id: spinner

                    anchors.centerIn: parent
                    width: 22
                    height: 22
                    visible: LockService.authenticating
                    thickness: 2
                    progress: 0.28
                    trackColor: "transparent"
                    fillColor: Theme.text

                    RotationAnimator {
                        target: spinner
                        running: LockService.authenticating
                        from: 0
                        to: 360
                        duration: 900
                        loops: Animation.Infinite
                    }
                }

                MouseArea {
                    id: press

                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    enabled: !LockService.authenticating
                    onClicked: {
                        root.submitted(field.text)
                        field.clear()
                    }
                }
            }
        }
    }

    // ── MESSAGE ─────────────────────────────────────────────────────────────
    //
    // Caps Lock takes priority over the PAM message, as on the login screen.
    // With more than one layout, the one in use is said under it.

    Column {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: holder.bottom
        anchors.topMargin: 14
        spacing: 4

        layer.enabled: true
        layer.effect: MultiEffect {
            shadowEnabled: true
            shadowBlur: 0.8
            shadowOpacity: 0.7
            shadowColor: Theme.island
        }

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: LockService.capsLock ? Tr.t("Caps Lock is on") : LockService.message
            visible: text !== ""
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSizeSmall
            font.weight: Font.DemiBold
            color: LockService.capsLock ? Theme.indicatorWarn : Theme.indicatorBad
        }

        Row {
            anchors.horizontalCenter: parent.horizontalCenter
            visible: LockService.layouts > 1 && LockService.keymap !== ""
            spacing: 6

            Icon {
                anchors.verticalCenter: parent.verticalCenter
                name: "keyboard"
                size: Theme.iconSmall
            }

            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: LockService.keymap
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSizeSmall
                color: Theme.text
            }
        }
    }
}
