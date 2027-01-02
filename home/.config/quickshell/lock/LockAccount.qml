// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   L O C K   A C C O U N T                                                │
// │   who is locked out, and the password · inside the island                │
// │                                                                          │
// │   github.com/andreumassanet/impasto                                      │
// │                                                                          │
// ╰──────────────────────────────────────────────────────────────────────────╯

import QtQuick

import "../theme"
import "../services"
import "../components"

// What the island opens into: the picture with the ring of the face scan
// round it, the name with the state under it, and the padlock.
Item {
    id: root

    // A face just refused, for the ring and the line under the name.
    property bool missed: false

    readonly property int face: 48
    readonly property int ringWidth: 70

    implicitHeight: root.ringWidth

    // ── WHO ─────────────────────────────────────────────────────────────────

    Item {
        id: portrait

        width: root.ringWidth
        height: root.ringWidth

        Avatar {
            anchors.centerIn: parent
            width: root.face
            height: root.face
            source: AccountService.avatar
            initials: AccountService.initials
        }

        FaceRing {
            anchors.centerIn: parent
            diameter: root.ringWidth - 2 * tick
            tick: 5
            count: 40
            scanning: LockService.faceScanning
            closed: LockService.faceMatched
            hue: LockService.faceMatched ? Theme.indicatorGood
                : root.missed ? Theme.indicatorBad : Theme.text
            shown: LockService.faceScanning || LockService.faceMatched || root.missed ? 1 : 0

            Behavior on shown {
                NumberAnimation { duration: Theme.durationMorph; easing.type: Easing.OutCubic }
            }
        }
    }

    Column {
        anchors.left: portrait.right
        anchors.leftMargin: 10
        anchors.right: padlock.left
        anchors.rightMargin: 10
        anchors.verticalCenter: portrait.verticalCenter
        spacing: 2

        Text {
            width: parent.width
            textFormat: Text.PlainText
            text: AccountService.name
            elide: Text.ElideRight
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSizeLarge
            font.weight: Font.DemiBold
            color: Theme.text
        }

        // Caps Lock comes first: it is the likeliest reason for a refusal.
        // With more than one layout, the one in use when nothing else is said.
        Text {
            readonly property bool wrong: LockService.message !== "" || root.missed

            width: parent.width
            textFormat: Text.PlainText
            text: LockService.capsLock ? Tr.t("Caps Lock is on")
                : LockService.faceMatched ? Tr.t("Recognised")
                : LockService.message !== "" ? LockService.message
                : root.missed ? Tr.t("Not recognised")
                : LockService.faceScanning ? Tr.t("Looking…")
                : LockService.layouts > 1 && LockService.keymap !== "" ? LockService.keymap
                : LockService.faceReady ? Tr.t("Face unlock or password")
                : Tr.t("Enter your password")
            elide: Text.ElideRight
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSizeSmall
            color: LockService.capsLock ? Theme.indicatorWarn
                : LockService.faceMatched ? Theme.indicatorGood
                : wrong ? Theme.indicatorBad : Theme.textMuted
        }
    }

    Padlock {
        id: padlock

        anchors.right: parent.right
        anchors.rightMargin: 14
        anchors.verticalCenter: portrait.verticalCenter
        size: Theme.iconLarge
        opened: LockService.faceMatched || LockService.leaving
        tint: root.missed ? Theme.indicatorBad : Theme.text
    }
}
