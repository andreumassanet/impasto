// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   S E S S I O N   S E C T I O N                                          │
// │   session · account, lock screen and idle                                │
// │                                                                          │
// │   github.com/andreumassanet/impasto                                      │
// │                                                                          │
// ╰──────────────────────────────────────────────────────────────────────────╯

import QtQuick
import QtQuick.Dialogs
import QtQuick.Effects
import QtQuick.Layouts
import Quickshell

import "../theme"
import "../services"
import "../components"
import "../lock"
import "stage"

// The lock screen, face unlock and the idle policy, a part each. The shell
// locks through ext-session-lock and shows a ground of its own behind the
// lock. The stage pictures the lock from the wallpaper, since the lock's own
// capture of the screen only exists once locked.
SettingsSection {
    id: root

    // The visible part; set by `SettingsPanel`.
    property string tab: ""

    // One line on face unlock: what is missing, what is happening, or where
    // it works.
    readonly property string faceReading: {
        if (!FaceService.known)
            return Tr.t("Checking…")
        if (!FaceService.camera)
            return ""
        if (!FaceService.installed)
            return Tr.t("Not set up")
        if (!FaceService.wired)
            return Tr.t("Half set up")
        if (FaceService.busy === "adding")
            return Tr.t("Adding a face…")
        if (FaceService.busy === "removing")
            return Tr.t("Removing…")
        switch (FaceService.outcome) {
        case "added": return Tr.t("Face added")
        case "no face": return Tr.t("No face seen — try with more light")
        case "several faces": return Tr.t("More than one face in view")
        case "too dark": return Tr.t("Too dark for the camera")
        case "failed": return Tr.t("The face was not added")
        }
        if (!FaceService.listed)
            return ""
        return FaceService.faces.length === 0 ? Tr.t("No face yet")
            : Tr.t("On the lock screen; everywhere else asks for the password")
    }

    FileDialog {
        id: picker

        title: Tr.t("Choose a picture")
        nameFilters: [`${Tr.t("Images")} (*.png *.jpg *.jpeg *.webp *.bmp)`]
        onAccepted: {
            const url = String(picker.selectedFile)
            AccountService.setPicture(url.startsWith("file://") ? url.slice(7) : url)
        }
    }


    // ── LOCK SCREEN ─────────────────────────────────────────────────────────

    ColumnLayout {
        Layout.fillWidth: true
        visible: root.tab === "lock"
        spacing: root.spacing

        SettingGroup {
            SettingTiles {
                subject: Tr.t("Background")

                Repeater {
                    model: [
                        { id: "paint", label: "Liquid paint" },
                        { id: "reeded", label: "Reeded glass" },
                        { id: "desktop", label: "The desktop" },
                        { id: "wallpaper", label: "The wallpaper" }
                    ]

                    PreviewTile {
                        id: groundTile

                        required property var modelData

                        stageHeight: 100
                        caption: Tr.t(groundTile.modelData.label)
                        selected: SettingsService.lockGround === groundTile.modelData.id
                        onPicked: SettingsService.set("lockGround", groundTile.modelData.id)

                        LockGround {
                            anchors.fill: parent
                            ground: groundTile.modelData.id
                        }
                    }
                }
            }

            SettingSlider {
                visible: !LockService.live
                label: Tr.t("Blur")
                value: SettingsService.lockBlur
                from: 8
                to: 64
                unit: " px"
                onMoved: value => SettingsService.set("lockBlur", Math.round(value))
            }
        }

        // Each tile is the lock's own clock, drawn small on the ground chosen.
        SettingGroup {
            SettingTiles {
                subject: Tr.t("Clock")

                Repeater {
                    model: [
                        { id: "inline", label: "Inline" },
                        { id: "stacked", label: "Stacked" }
                    ]

                    PreviewTile {
                        id: clockTile

                        required property var modelData

                        stageHeight: 100
                        caption: Tr.t(clockTile.modelData.label)
                        selected: SettingsService.lockClock === clockTile.modelData.id
                        onPicked: SettingsService.set("lockClock", clockTile.modelData.id)

                        LockGround {
                            anchors.fill: parent
                            clock: clockTile.modelData.id
                            at: new Date(2026, 0, 1, 9, 41)
                        }
                    }
                }
            }
        }

        // What plays, and what of it is shown.
        SettingGroup {
            SettingRow {
                label: Tr.t("Music")
                reading: SettingsService.lockMusic === "lyrics" && !SettingsService.lyrics
                    ? Tr.t("Looking up lyrics is off, on Modules") : ""

                SegmentedControl {
                    options: [
                        { id: "off", label: Tr.t("Nothing") },
                        { id: "player", label: Tr.t("The player") },
                        { id: "lyrics", label: Tr.t("With lyrics") }
                    ]
                    current: SettingsService.lockMusic
                    onSelected: id => SettingsService.set("lockMusic", id)
                }
            }

            SettingRow {
                visible: SettingsService.lockMusic !== "off"
                label: Tr.t("Its cover as the background")

                ToggleSwitch {
                    checked: SettingsService.lockCover
                    onToggled: checked => SettingsService.set("lockCover", checked)
                }
            }
        }

        SettingGroup {
            title: Tr.t("You")

            // Click the picture to choose a file, or drop an image on the row.
            Item {
                id: portrait

                readonly property string subject: Tr.t("Picture")
                property bool found: false

                Layout.fillWidth: true
                implicitHeight: 76

                SettingGround { lit: portrait.found || drop.containsDrag }

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: Theme.rowPadding
                    anchors.rightMargin: Theme.rowPadding
                    spacing: 16

                    Item {
                        Layout.preferredWidth: 48
                        Layout.preferredHeight: 48
                        Layout.alignment: Qt.AlignVCenter

                        Avatar {
                            anchors.fill: parent
                            source: AccountService.avatar
                            initials: AccountService.initials
                        }

                        // Camera overlay on hover.
                        Rectangle {
                            anchors.fill: parent
                            radius: width / 2
                            color: Theme.scrim
                            opacity: faceMouse.containsMouse ? 1 : 0

                            Behavior on opacity {
                                Fade { duration: Theme.durationFast }
                            }

                            Icon {
                                anchors.centerIn: parent
                                name: "camera"
                                color: Theme.scrimText
                            }
                        }

                        MouseArea {
                            id: faceMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: picker.open()
                        }
                    }

                    // The chosen path, the account's avatar, or a prompt.
                    SettingLabel {
                        Layout.fillWidth: true
                        Layout.alignment: Qt.AlignVCenter
                        label: Tr.t("Picture")
                        reading: {
                            if (AccountService.busy === "picture")
                                return Tr.t("Saving…")
                            if (AccountService.failedKind === "picture")
                                return Tr.t("The picture was not changed")
                            if (AccountService.avatar === "")
                                return Tr.t("Click it, or drop an image here")
                            if (SettingsService.userAvatar !== "" || !AccountService.shared)
                                return Tr.t("The lock screen only, until ./setup system")
                            return Tr.t("On the lock and login screens")
                        }
                        alarm: AccountService.failedKind === "picture"
                    }

                    PillButton {
                        Layout.alignment: Qt.AlignVCenter
                        text: Tr.t("Choose…")
                        enabled: AccountService.busy === ""
                        onClicked: picker.open()
                    }

                    PillButton {
                        Layout.alignment: Qt.AlignVCenter
                        text: Tr.t("Clear")
                        icon: "trash"
                        visible: SettingsService.userAvatar !== ""
                            || (AccountService.shared && AccountService.systemAvatar !== "")
                        enabled: AccountService.busy === ""
                        onClicked: AccountService.clearPicture()
                    }
                }

                DropArea {
                    id: drop

                    anchors.fill: parent
                    // Stored as a path, not a file:// URL.
                    onDropped: event => {
                        if (event.urls.length === 0)
                            return
                        const url = String(event.urls[0])
                        AccountService.setPicture(url.startsWith("file://") ? url.slice(7) : url)
                    }
                }
            }

            // The account's full name where AccountsService can change it;
            // otherwise a name for the lock screen alone.
            SettingField {
                label: Tr.t("Name")
                placeholder: AccountService.user
                // While it is written, what was typed, so the field never
                // jumps back to the old name under the hand.
                value: AccountService.busy === "name" || AccountService.namePause.running
                    ? AccountService.pendingName
                    : SettingsService.userName !== "" || !AccountService.accounts
                    ? SettingsService.userName : AccountService.fullName
                onEdited: text => AccountService.setName(text)
            }
        }
    }

    // ── FACE UNLOCK ─────────────────────────────────────────────────────────

    ColumnLayout {
        Layout.fillWidth: true
        spacing: root.spacing
        visible: root.tab === "face"

        onVisibleChanged: if (visible) FaceService.refresh()

        // Face unlock: what the machine has, the faces howdy keeps, and trying
        // one the way the lock does. Everything that needs root goes through
        // FaceService's helper, which asks for the password itself.
        SettingGroup {
            SettingRow {
                label: Tr.t("Face unlock")
                reading: root.faceReading
                alarm: FaceService.outcome !== "" && FaceService.outcome !== "added"
                locked: FaceService.known && !FaceService.camera
                reason: Tr.t("Needs an infrared camera")

                PillButton {
                    visible: FaceService.known && FaceService.camera
                    text: !FaceService.installed ? Tr.t("Set up")
                        : !FaceService.wired ? Tr.t("Finish setting up")
                        : Tr.t("Add a face")
                    icon: "scan"
                    active: true
                    enabled: FaceService.busy === "" && !FaceService.installer.running
                    onClicked: {
                        if (!FaceService.installed)
                            FaceService.install("face")
                        else if (!FaceService.wired)
                            FaceService.install("system")
                        else
                            FaceService.add()
                    }
                }
            }

            // The scan, the lock's own ring. The password dialog comes first,
            // and the camera only once it is answered.
            SettingBlock {
                visible: FaceService.busy === "adding"

                Item {
                    Layout.fillWidth: true
                    implicitHeight: 176

                    FaceRing {
                        id: scanRing

                        anchors.horizontalCenter: parent.horizontalCenter
                        anchors.top: parent.top
                        anchors.topMargin: 8
                        diameter: 108
                        scanning: FaceService.busy === "adding"
                        shown: 1
                    }

                    Padlock {
                        anchors.centerIn: scanRing
                        scale: 1.5
                    }

                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        anchors.bottom: parent.bottom
                        text: Tr.t("Confirm with your password, then look at the camera")
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontSizeMedium
                        color: Theme.text
                    }
                }
            }

            // howdy names an unlabelled model "Model #n"; the page counts them
            // instead.
            Repeater {
                model: ScriptModel {
                    values: FaceService.ready && FaceService.busy !== "adding" ? FaceService.faces : []
                    objectProp: "id"
                }

                SettingRow {
                    id: kept

                    required property var modelData
                    required property int index

                    label: /^Model #\d+$/.test(kept.modelData.label)
                        ? Tr.t("Face %1").arg(kept.index + 1) : kept.modelData.label
                    reading: Tr.date(new Date(kept.modelData.added.replace(" ", "T")), "d MMM yyyy")

                    RoundButton {
                        icon: "trash"
                        size: Theme.controlSmall
                        quiet: true
                        available: FaceService.busy === ""
                        onClicked: FaceService.remove(kept.modelData.id)
                    }
                }
            }

            // The lock's own conversation, so a match here is a match there.
            SettingRow {
                visible: FaceService.ready && FaceService.faces.length > 0
                    && FaceService.busy !== "adding"
                label: Tr.t("Test it")
                reading: FaceService.trial === "looking" ? Tr.t("Looking…")
                    : FaceService.trial === "matched" ? Tr.t("Recognised")
                    : FaceService.trial === "missed" ? Tr.t("Not recognised") : ""
                alarm: FaceService.trial === "missed"

                PillButton {
                    text: Tr.t("Try")
                    icon: "camera"
                    enabled: FaceService.trial !== "looking" && FaceService.busy === ""
                    onClicked: FaceService.tryFace()
                }
            }
        }
    }

    readonly property bool idleApart: SettingsService.idleLockBattery >= 0
        || SettingsService.idleScreenBattery >= 0 || SettingsService.idleSuspendBattery >= 0

    // ── WHEN YOU LEAVE ──────────────────────────────────────────────────────

    SettingGroup {
        visible: root.tab === "idle"

        SettingSlider {
            label: Tr.t("Lock after")
            value: SettingsService.idleLock
            from: 0
            to: 60
            unit: " min"
            figure: SettingsService.idleLock === 0
                ? Tr.t("Never") : `${SettingsService.idleLock} min`
            onMoved: value => SettingsService.set("idleLock", Math.round(value))
        }

        // Warns when the screen would turn off before the lock: the lock
        // captures the desktop as it goes up and cannot capture a screen that
        // is already off.
        SettingSlider {
            label: Tr.t("Screen off after")
            value: SettingsService.idleScreen
            from: 0
            to: 60
            unit: " min"
            figure: SettingsService.idleScreen === 0
                ? Tr.t("Never") : `${SettingsService.idleScreen} min`
            alarm: SettingsService.idleScreen > 0 && SettingsService.idleLock > 0
                && SettingsService.idleScreen < SettingsService.idleLock
            reading: alarm ? Tr.t("Before the lock, which cannot picture a dark screen") : ""
            onMoved: value => SettingsService.set("idleScreen", Math.round(value))
        }

        SettingSlider {
            label: Tr.t("Suspend after")
            value: SettingsService.idleSuspend
            from: 0
            to: 60
            unit: " min"
            figure: SettingsService.idleSuspend === 0
                ? Tr.t("Never") : `${SettingsService.idleSuspend} min`
            onMoved: value => SettingsService.set("idleSuspend", Math.round(value))
        }

        SettingRow {
            visible: BatteryService.available
            label: Tr.t("Other times on battery")

            ToggleSwitch {
                checked: root.idleApart
                onToggled: {
                    const apart = root.idleApart
                    for (const key of ["idleLock", "idleScreen", "idleSuspend"])
                        SettingsService.set(`${key}Battery`, apart ? -1 : SettingsService[key])
                }
            }
        }

        Repeater {
            model: BatteryService.available && root.idleApart ? [
                { key: "idleLockBattery", label: Tr.t("Lock after, on battery") },
                { key: "idleScreenBattery", label: Tr.t("Screen off after, on battery") },
                { key: "idleSuspendBattery", label: Tr.t("Suspend after, on battery") }
            ] : []

            SettingSlider {
                required property var modelData
                readonly property int minutes: Math.max(0, SettingsService[modelData.key])

                label: modelData.label
                value: minutes
                from: 0
                to: 60
                unit: " min"
                figure: minutes === 0 ? Tr.t("Never") : `${minutes} min`
                onMoved: value => SettingsService.set(modelData.key, Math.round(value))
            }
        }
    }
}
