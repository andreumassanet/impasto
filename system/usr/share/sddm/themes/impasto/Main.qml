// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   M A I N                                                                │
// │   sddm login screen                                                      │
// │                                                                          │
// │   github.com/andreumassanet/impasto                                      │
// │                                                                          │
// ╰──────────────────────────────────────────────────────────────────────────╯

import QtQuick

import "components"

// No `import SDDM`: that is the Qt5 module, and under Qt6 the theme fails to
// load. `sddm`, `userModel`, `sessionModel` and `keyboard` are context
// properties.

// The lock screen before there is a desktop: the time over one of the
// wallpapers brought to life, as the boot splash left it, and the island. A
// key or a click wakes it: the island opens for the account, and the password,
// the power and the session come in at the foot. Escape or a while untouched
// sends them away again.
Rectangle {
    id: root

    color: Theme.island

    // ── STATE ───────────────────────────────────────────────────────────────

    property bool authenticating: false
    property bool failed: false
    property string message: ""
    // The password was right: the painting settles while the session starts.
    property bool opened: false

    function attempt(password: string): void {
        if (root.authenticating)
            return
        root.authenticating = true
        root.failed = false
        root.message = ""
        sddm.login(account.userName, password, session.currentIndex)
    }

    Connections {
        target: sddm

        function onLoginSucceeded(): void {
            root.authenticating = false
            root.message = ""
            root.opened = true
        }

        // The field clears itself; clearing it here would fight its shake.
        function onLoginFailed(): void {
            root.authenticating = false
            root.failed = true
            root.message = qsTr("Wrong password")
        }

        function onInformationMessage(message: string): void {
            root.message = message
        }
    }

    // ── STAGES ──────────────────────────────────────────────────────────────

    // 0 at rest, 1 awake.
    property bool awake: false
    property real stage: root.awake ? 1 : 0

    Behavior on stage { Move {} }

    // 1 while the screen stands, 0 once the password is right.
    property real held: root.opened ? 0 : 1

    Behavior on held {
        NumberAnimation { duration: Math.round(2.4 * Theme.durationMorph); easing.type: Easing.InOutCubic }
    }

    // What is written goes before the painting has settled.
    readonly property real said: Math.max(0, (root.held - 0.55) / 0.45)

    function rouse(): void {
        root.awake = true
        drowse.restart()
    }

    function rest(): void {
        drowse.stop()
        account.expanded = false
        session.expanded = false
        field.clear()
        root.failed = false
        root.message = ""
        root.awake = false
    }

    // A screen left untouched goes back to its clock, unless a password is
    // being checked.
    Timer {
        id: drowse

        interval: 30000
        onTriggered: root.authenticating ? drowse.restart() : root.rest()
    }

    TapHandler {
        onTapped: {
            root.rouse()
            field.claim()
        }
    }

    // ── GROUND AND CLOCK ────────────────────────────────────────────────────
    //
    // The lock screen's numbers. Which ground and which clock come from the
    // desk of whoever chose last, in one line the shell has a helper write.

    property string ground: "paint"
    property string clockStyle: "inline"

    function readLook(): void {
        const request = new XMLHttpRequest()
        try {
            request.open("GET", "file:///var/lib/impasto/greeter", false)
            request.send()
        } catch (error) {
            return
        }
        const look = String(request.responseText).trim().split(" ")
        if (look[0] === "reeded")
            root.ground = "reeded"
        if (look[1] === "stacked")
            root.clockStyle = "stacked"
    }

    property date now: new Date()

    Timer {
        interval: 1000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: root.now = new Date()
    }

    // The boot splash leaves the painting whole, and it takes its style here.
    property real risen: 0

    Behavior on risen {
        NumberAnimation { duration: 4 * Theme.durationMorph; easing.type: Easing.InOutCubic }
    }

    Component.onCompleted: {
        root.readLook()
        root.risen = 1
    }

    // It moves while the screen is awake, and for a while after it comes up.
    Timer {
        id: fresh

        interval: 20000
        running: true
    }

    Ground {
        id: canvas

        anchors.fill: parent
        source: Qt.resolvedUrl("painting.jpg")
        style: root.ground
        open: 1 - Math.min(root.risen, root.held)
        awake: root.stage
        moving: root.awake || fresh.running
        figures: clock.figures
        frame: Qt.rect(-clock.x, -clock.y, root.width, root.height)
    }

    Clock {
        id: clock

        // The figures in the middle of the screen, and the date never under
        // the open island.
        anchors.horizontalCenter: parent.horizontalCenter
        y: Math.max(island.openBottom + 14, root.height / 2 - middle)
        // A narrow screen takes smaller figures.
        unit: Math.min(root.height / 1080, root.width / 1400)
        style: root.clockStyle
        now: root.now
        opacity: Math.min(root.said, Math.max(0, 2 * root.risen - 1))
    }

    // ── BATTERY ─────────────────────────────────────────────────────────────
    //
    // Top right, where the lock screen shows it.

    BatteryPill {
        anchors.right: parent.right
        anchors.rightMargin: Theme.barTopMargin + 6
        anchors.top: parent.top
        anchors.topMargin: Theme.barTopMargin
        opacity: root.said
    }

    // ── ISLAND ──────────────────────────────────────────────────────────────

    Island {
        id: island

        z: 2
        open: root.awake && !root.opened
        held: root.said
        holds: account.implicitHeight

        Account {
            id: account

            anchors.fill: parent
            users: userModel
            currentIndex: userModel.lastIndex
            failed: root.failed
            opened: root.opened
            message: root.message
            capsLock: keyboard.capsLock

            onWoke: root.rouse()

            // Switching account discards the half-typed password.
            onChosen: {
                field.clear()
                root.failed = false
                root.message = ""
                field.claim()
            }
        }
    }

    // ── PASSWORD ────────────────────────────────────────────────────────────

    Field {
        id: field

        anchors.horizontalCenter: parent.horizontalCenter
        y: root.height - Math.max(Theme.barTopMargin + 6, 64 * root.height / 1080) - height + 16 * (1 - root.stage)
        most: Math.min(640, root.width - 40)
        // By opacity, never `visible`: it holds the keyboard from the start.
        opacity: root.stage * root.said
        authenticating: root.authenticating || root.opened
        failed: root.failed
        awake: root.awake

        onSubmitted: password => root.attempt(password)
        onWoke: root.rouse()

        // `failed` is bound from here, so the field only signals; assigning
        // it inside would break the binding.
        onDismissed: {
            root.failed = false
            root.message = ""
        }

        // A list open closes first; otherwise the screen goes to rest.
        onEscaped: {
            if (account.expanded || session.expanded) {
                account.expanded = false
                session.expanded = false
                return
            }
            root.rest()
        }

        // Focused from the start: the first key press is the first character.
        Component.onCompleted: field.claim()
    }

    // ── POWER AND SESSION ───────────────────────────────────────────────────
    //
    // Power bottom left, as on the lock screen; session bottom right. Only
    // while awake.

    PowerRow {
        anchors.left: parent.left
        anchors.leftMargin: Theme.barTopMargin + 6
        anchors.bottom: parent.bottom
        anchors.bottomMargin: Theme.barTopMargin + 6
        opacity: root.stage * root.said
        visible: opacity > 0

        canReboot: sddm.canReboot
        canPowerOff: sddm.canPowerOff

        onRebootRequested: sddm.reboot()
        onPowerOffRequested: sddm.powerOff()
    }

    SessionPicker {
        id: session

        anchors.right: parent.right
        anchors.rightMargin: Theme.barTopMargin + 6
        anchors.bottom: parent.bottom
        anchors.bottomMargin: Theme.barTopMargin + 6
        opacity: root.stage * root.said
        visible: opacity > 0

        sessions: sessionModel
        currentIndex: sessionModel.lastIndex
    }
}
