// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   L O C K   F I E L D                                                    │
// │   the password · one of the shell's drawings for every character         │
// │                                                                          │
// │   github.com/andreumassanet/impasto                                      │
// │                                                                          │
// ╰──────────────────────────────────────────────────────────────────────────╯

import QtQuick

import "../theme"
import "../services"
import "../components"

// The island at the foot of the lock: the password while awake, and what
// plays while it rests, one shape for both. The field holds the keyboard all along,
// seen or not, so the first key always lands, and draws no character: each is
// an icon picked at random, the same on every screen. A refusal turns them red
// and shakes them off.
Item {
    id: root

    signal submitted(string password)

    // 1 while it holds the player, 0 the password.
    property real holding: 0
    property bool music: false

    // The widest it may grow.
    property real most: 640

    function claim(): void {
        input.forceActiveFocus()
    }

    function clear(): void {
        input.clear()
    }

    readonly property int count: LockService.signs.count
    readonly property int edge: 50
    readonly property real step: Math.min(38, (root.most - 2 * root.edge) / Math.max(1, root.count))

    // The middle of the row, in characters. It moves as one, so two drawings
    // never touch.
    property real middle: (root.count - 1) / 2

    Behavior on middle {
        enabled: root.count > 1
        Move { duration: Theme.durationMedium }
    }

    property real shake: 0

    property real span: Math.max(300, reveal.shown ? Math.min(root.most, input.contentWidth + 2 * root.edge)
        : root.count * root.step + 2 * root.edge)

    Behavior on span { Move {} }

    width: root.span + (player.width - root.span) * root.holding
    height: 58 + (player.height - 58) * root.holding

    SequentialAnimation {
        id: refusal

        loops: 2
        NumberAnimation { target: root; property: "shake"; to: -10; duration: 55; easing.type: Easing.OutCubic }
        NumberAnimation { target: root; property: "shake"; to: 10; duration: 55; easing.type: Easing.OutCubic }
        NumberAnimation { target: root; property: "shake"; to: 0; duration: 55; easing.type: Easing.OutCubic }
    }

    Connections {
        target: LockService
        function onFailedChanged(): void {
            if (LockService.failed)
                refusal.restart()
        }
        function onTypedChanged(): void {
            if (input.text !== LockService.typed)
                input.text = LockService.typed
        }
    }

    Rectangle {
        x: root.shake
        width: parent.width
        height: parent.height
        radius: Theme.radiusMedium
        color: Theme.island
    }

    Item {
        x: root.shake
        width: parent.width
        height: parent.height
        opacity: Math.max(0, 1 - 2 * root.holding)

        MouseArea {
            enabled: root.holding < 0.5
            anchors.fill: parent
            cursorShape: Qt.IBeamCursor
            onClicked: {
                LockService.rouse()
                root.claim()
            }
        }

        Text {
            anchors.centerIn: parent
            text: Tr.t("Password")
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSizeLarge
            font.weight: Font.Medium
            color: Theme.textMuted
            opacity: root.count === 0 && !LockService.authenticating ? 1 : 0

            Behavior on opacity { Fade { duration: Theme.durationFast } }
        }

        Repeater {
            model: LockService.signs

            Icon {
                id: sign

                required property int index
                required property string drawing

                property real born: 0

                x: parent.width / 2 + (sign.index - root.middle) * root.step - width / 2
                anchors.verticalCenter: parent.verticalCenter
                name: sign.drawing
                active: true
                size: Math.min(27, root.step * 0.8)
                stroke: 2.1
                color: LockService.failed ? Theme.indicatorBad : Theme.text
                scale: 0.7 + 0.3 * sign.born
                opacity: reveal.shown ? 0 : sign.born * (LockService.authenticating ? 0.5 : 1)

                Component.onCompleted: sign.born = 1

                Behavior on born { Fade { duration: Theme.durationMedium } }
                Behavior on color { ColorAnimation { duration: Theme.durationFast } }
            }
        }

        TextInput {
            id: input

            anchors.fill: parent
            anchors.leftMargin: root.edge
            anchors.rightMargin: root.edge
            horizontalAlignment: TextInput.AlignHCenter
            verticalAlignment: TextInput.AlignVCenter
            // By opacity, never `visible`, which would let go of the keyboard.
            opacity: reveal.shown ? 1 : 0
            echoMode: reveal.shown ? TextInput.Normal : TextInput.Password
            passwordMaskDelay: 0
            enabled: !LockService.authenticating && !LockService.leaving
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSizeLarge
            color: Theme.text
            selectionColor: Theme.islandRaised
            selectedTextColor: Theme.text
            clip: true

            onAccepted: {
                root.submitted(input.text)
                input.clear()
            }

            // Typing clears the error, and reaches every screen.
            onTextChanged: {
                if (input.text === "")
                    reveal.shown = false
                if (LockService.failed && input.text !== "") {
                    LockService.failed = false
                    LockService.message = ""
                }
                if (input.text !== LockService.typed)
                    LockService.typed = input.text
            }

            // Escape takes the password off the screen and the screen back
            // to its clock.
            Keys.onEscapePressed: {
                input.clear()
                LockService.rest()
            }

            // Any other key is somebody there and wakes the screen, bar
            // Shift and Caps Lock on their own. The key that wakes it only
            // opens it and types nothing; once awake, keys reach the field.
            Keys.onPressed: event => {
                // Characters go in and out at the end: the row shows no caret.
                if (!reveal.shown)
                    input.cursorPosition = input.length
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

            anchors.right: parent.right
            anchors.rightMargin: 8
            anchors.verticalCenter: parent.verticalCenter
            size: 36
            iconSize: Theme.iconMedium
            quiet: true
            icon: "eye"
            off: reveal.shown
            iconColor: Theme.textMuted
            opacity: input.text !== "" ? 1 : 0
            visible: opacity > 0
            onClicked: {
                reveal.shown = !reveal.shown
                root.claim()
            }

            Behavior on opacity { Fade { duration: Theme.durationFast } }
        }

        // PAM is thinking.
        RingIndicator {
            id: spinner

            anchors.right: parent.right
            anchors.rightMargin: 16
            anchors.verticalCenter: parent.verticalCenter
            width: 20
            height: 20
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
    }

    // The field takes clicks even unseen: at rest this has them first, and
    // the player's buttons before it.
    MouseArea {
        anchors.fill: parent
        enabled: !LockService.awake
        onClicked: {
            LockService.rouse()
            root.claim()
        }
    }

    Loader {
        id: player

        anchors.centerIn: parent
        width: 400
        height: 76
        active: root.music
        opacity: Math.max(0, 2 * root.holding - 1)
        visible: opacity > 0
        sourceComponent: LockPlayer {}
    }
}
