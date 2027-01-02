// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   L O C K   I S L A N D                                                  │
// │   the island on the lock · the padlock, and the face scan under it       │
// │                                                                          │
// │   github.com/andreumassanet/impasto                                      │
// │                                                                          │
// ╰──────────────────────────────────────────────────────────────────────────╯

import QtQuick
import Quickshell

import "../theme"
import "../services"
import "../components"

// The bar's island, where the bar has it and at its resting size, holding a
// padlock. Awake, it opens into the account; a face not recognised shakes it. As the lock lets go it closes and the padlock gives way
// to the bar's own time, so the island left on screen is the bar's.
Item {
    id: root

    // For the surface to fade the padlock with the rest of the type while the
    // island itself stays.
    property real held: 1

    readonly property bool attached: SettingsService.notched
    readonly property int notchPad: root.attached ? Theme.barTopMargin : 0

    property bool missed: false

    // Back to rest as the lock lets go, so the island left is the bar's.
    readonly property bool open: !LockService.leaving && LockService.awake

    readonly property int restWidth: ModuleService.restWidth
    readonly property int restHeight: Theme.capsuleHeight + root.notchPad
    readonly property int openWidth: 360
    readonly property int openHeight: account.implicitHeight + 2 * Theme.panelPadding + root.notchPad
    // Where it ends when open, for the clock to stay under.
    readonly property int openBottom: root.y + root.openHeight

    property real shake: 0

    anchors.horizontalCenter: parent.horizontalCenter
    anchors.horizontalCenterOffset: root.shake
    y: root.attached ? 0 : Theme.barTopMargin
    width: root.open ? root.openWidth : root.restWidth
    height: root.open ? root.openHeight : root.restHeight

    Behavior on width { Move {} }
    Behavior on height { Move {} }

    // Red for as long as the island shakes, then back to rest.
    Timer {
        id: missHold

        interval: Theme.durationMorph * 2
        onTriggered: root.missed = false
    }

    SequentialAnimation {
        id: refusal

        loops: 2
        NumberAnimation { target: root; property: "shake"; to: -10; duration: 55; easing.type: Easing.OutCubic }
        NumberAnimation { target: root; property: "shake"; to: 10; duration: 55; easing.type: Easing.OutCubic }
        NumberAnimation { target: root; property: "shake"; to: 0; duration: 55; easing.type: Easing.OutCubic }
    }

    Connections {
        target: LockService
        function onFaceMissed(): void {
            root.missed = true
            missHold.restart()
            refusal.restart()
        }
    }

    // ── SHAPE ───────────────────────────────────────────────────────────────

    NotchFillet {
        anchors.right: body.left
        anchors.top: parent.top
        visible: root.attached
        color: Theme.island
        mirrored: true
    }

    NotchFillet {
        anchors.left: body.right
        anchors.top: parent.top
        visible: root.attached
        color: Theme.island
    }

    Rectangle {
        id: body

        anchors.fill: parent
        color: Theme.island
        // The bar's own corner, closed and open.
        radius: Math.min(root.restHeight / 2 + (Theme.radiusLarge - root.restHeight / 2) * body.grown, height / 2)
        topLeftRadius: root.attached ? 0 : body.radius
        topRightRadius: root.attached ? 0 : body.radius

        property real grown: root.open ? 1 : 0
        Behavior on grown { Move {} }
    }

    // ── CONTENT ─────────────────────────────────────────────────────────────
    //
    // Centred as the bar centres its own: half the notch's pad above, half
    // below.

    Item {
        id: content

        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        anchors.bottomMargin: root.notchPad / 2
        anchors.top: parent.top
        anchors.topMargin: root.notchPad / 2

        Padlock {
            anchors.centerIn: parent
            opened: LockService.leaving
            opacity: root.held * Math.max(0, 1 - 3 * body.grown)
        }

        // The bar's time, drawn as the bar's clock draws it, arriving as the
        // padlock goes.
        SystemClock {
            id: clock
            precision: SystemClock.Minutes
        }

        Row {
            anchors.centerIn: parent
            spacing: 8
            opacity: (1 - root.held) * Math.max(0, 1 - 3 * body.grown)

            Text {
                anchors.verticalCenter: parent.verticalCenter
                textFormat: Text.PlainText
                text: Tr.date(clock.date, SettingsService.clockShowsSeconds
                    ? SettingsService.clockFormat.replace("mm", "mm:ss")
                    : SettingsService.clockFormat)
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSizeRegular
                font.weight: Font.DemiBold
                color: Theme.text
            }

            Text {
                anchors.verticalCenter: parent.verticalCenter
                visible: SettingsService.clockShowsDate
                textFormat: Text.PlainText
                text: Tr.date(clock.date, "ddd d MMM")
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSizeSmall
                color: Theme.textMuted
            }
        }
    }

    // Laid out at the open size and shown as the island reaches it.
    Item {
        anchors.fill: parent
        clip: true

        LockAccount {
            id: account

            anchors.horizontalCenter: parent.horizontalCenter
            y: Theme.panelPadding + root.notchPad
            width: root.openWidth - 2 * Theme.panelPadding
            opacity: root.held * Math.max(0, 2 * body.grown - 1)
            missed: root.missed
        }
    }
}
