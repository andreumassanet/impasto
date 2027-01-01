// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   F I E L D                                                              │
// │   the password · one of the shell's drawings for every character         │
// │                                                                          │
// │   github.com/andreumassanet/impasto                                      │
// │                                                                          │
// ╰──────────────────────────────────────────────────────────────────────────╯

import QtQuick

import "."

// A black field at the foot of the screen. It holds the keyboard all along,
// seen or not, so the first key always lands, and draws no character: each is
// an icon picked at random. A refusal turns them red
// and shakes them off.
Item {
    id: root

    property bool authenticating: false
    property bool failed: false
    property bool awake: false

    signal submitted(string password)
    // A failure is bound from outside, so this only asks for it to go.
    signal dismissed()
    // Any key but a lone Shift or Caps Lock, and any click here.
    signal woke()
    signal escaped()

    // The widest it may grow.
    property real most: 640

    function claim(): void {
        input.forceActiveFocus()
    }

    function clear(): void {
        input.clear()
        root.drop()
    }

    // A drawing for every character typed, never twice in a row. They stay
    // until the password that was sent is answered.
    readonly property var drawings: ["palette", "brush", "drop", "star", "moon",
        "leaf", "bolt", "cloud", "paw", "music"]
    property bool held: false

    ListModel { id: signs }

    function drop(): void {
        fade.stop()
        root.held = false
        signs.clear()
    }

    function fit(length: int): void {
        if (root.held) {
            if (length === 0)
                return
            root.drop()
        }
        while (signs.count > length)
            signs.remove(signs.count - 1)
        while (signs.count < length) {
            const last = signs.count > 0 ? signs.get(signs.count - 1).drawing : ""
            const rest = root.drawings.filter(name => name !== last)
            signs.append({ drawing: rest[Math.floor(Math.random() * rest.length)] })
        }
    }

    // Long enough to be seen refused.
    Timer {
        id: fade

        interval: 600
        onTriggered: root.drop()
    }

    onFailedChanged: {
        if (root.failed) {
            refusal.restart()
            fade.restart()
        }
    }

    readonly property int count: signs.count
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

    width: Math.max(300, reveal.shown ? Math.min(root.most, input.contentWidth + 2 * root.edge)
        : root.count * root.step + 2 * root.edge)
    height: 58

    Behavior on width { Move {} }

    SequentialAnimation {
        id: refusal

        loops: 2
        NumberAnimation { target: root; property: "shake"; to: -10; duration: 55; easing.type: Easing.OutCubic }
        NumberAnimation { target: root; property: "shake"; to: 10; duration: 55; easing.type: Easing.OutCubic }
        NumberAnimation { target: root; property: "shake"; to: 0; duration: 55; easing.type: Easing.OutCubic }
    }

    Rectangle {
        x: root.shake
        width: parent.width
        height: parent.height
        radius: Theme.radiusMedium
        color: Theme.island

        MouseArea {
            anchors.fill: parent
            cursorShape: Qt.IBeamCursor
            onClicked: {
                root.woke()
                root.claim()
            }
        }

        Text {
            anchors.centerIn: parent
            text: qsTr("Password")
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSizeLarge
            font.weight: Font.Medium
            color: Theme.textMuted
            opacity: root.count === 0 && !root.authenticating ? 1 : 0

            Behavior on opacity { NumberAnimation { duration: Theme.durationFast; easing.type: Theme.easing } }
        }

        Repeater {
            model: signs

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
                color: root.failed ? Theme.indicatorBad : Theme.text
                scale: 0.7 + 0.3 * sign.born
                opacity: reveal.shown ? 0 : sign.born * (root.authenticating ? 0.5 : 1)

                Component.onCompleted: sign.born = 1

                Behavior on born { NumberAnimation { duration: Theme.durationMedium; easing.type: Theme.easing } }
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
            enabled: !root.authenticating
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSizeLarge
            color: Theme.text
            selectionColor: Theme.islandRaised
            selectedTextColor: Theme.text
            clip: true

            onAccepted: {
                if (input.text === "")
                    return
                const password = input.text
                root.held = true
                input.clear()
                root.submitted(password)
            }

            // Typing again clears the failure state.
            onTextChanged: {
                if (input.text === "")
                    reveal.shown = false
                if (root.failed && input.text !== "")
                    root.dismissed()
                root.fit(input.length)
            }

            // Escape is the screen's to answer: a list closes first, then the
            // field clears and the screen goes back to its clock.
            Keys.onEscapePressed: root.escaped()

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
                event.accepted = !root.awake
                root.woke()
            }
        }

        // Shows what is typed, or hides it again; hidden again whenever
        // the field empties.
        Rectangle {
            id: reveal

            property bool shown: false

            anchors.right: parent.right
            anchors.rightMargin: 8
            anchors.verticalCenter: parent.verticalCenter
            width: 36
            height: width
            radius: width / 2
            color: revealMouse.containsMouse ? Theme.islandSurfaceHover
                : Qt.alpha(Theme.islandSurface, 0)
            scale: revealMouse.pressed ? Theme.pressed : 1
            opacity: input.text !== "" ? 1 : 0
            visible: opacity > 0

            Behavior on opacity { NumberAnimation { duration: Theme.durationFast; easing.type: Theme.easing } }
            Behavior on color { ColorAnimation { duration: Theme.durationFast } }
            Behavior on scale { Move { duration: Theme.durationMedium } }

            Icon {
                anchors.centerIn: parent
                name: "eye"
                off: reveal.shown
                color: Theme.textMuted
            }

            MouseArea {
                id: revealMouse

                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: {
                    reveal.shown = !reveal.shown
                    root.claim()
                }
            }
        }

        // PAM is thinking.
        RingSpinner {
            anchors.right: parent.right
            anchors.rightMargin: 16
            anchors.verticalCenter: parent.verticalCenter
            width: 20
            height: 20
            fillColor: Theme.text
            visible: root.authenticating
            running: root.authenticating
        }
    }
}
