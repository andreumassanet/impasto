// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   M O N I T O R S   S E C T I O N                                        │
// │   displays · arrangement, the screen and the lid                         │
// │                                                                          │
// │   github.com/andreumassanet/impasto                                      │
// │                                                                          │
// ╰──────────────────────────────────────────────────────────────────────────╯

import QtQuick
import QtQuick.Layouts
import Quickshell

import "../theme"
import "../services"
import "../components"

// `MonitorService` keeps one arrangement per set of connected screens in the
// shell's settings and applies it with `hyprctl eval`; `monitors.lua` is the
// fallback and is never written.
//
// The canvas picks the screen the group under it is about, so there is one
// group and not one per screen. Changes apply on release and go back
// unless they are kept, except a screen's place; Forget hands the set back to
// Hyprland's `auto` placement. Rows for a disabled screen are locked, not
// hidden.
SettingsSection {
    id: root

    // Unused: this page has no parts, but `SettingsPanel` sets it on all pages.
    property string tab: ""

    Component.onCompleted: MonitorService.load()

    readonly property var monitors: MonitorService.monitors

    // Selection is the description, not an index: an index into a list that a
    // hotplug reorders points at a different screen afterwards.
    property string chosen: ""

    // Defaults to the primary screen rather than the first one enumerated.
    readonly property var current: {
        const found = root.monitors.find(m => m.description === root.chosen)
        if (found)
            return found
        const primary = root.monitors.find(
            m => m.name === MonitorService.effectivePrimaryName)
        return primary ?? root.monitors[0] ?? null
    }

    readonly property bool currentOff: root.current?.disabled ?? false

    // Merges fields into the selected screen's stored rule.
    function change(fields: var): void {
        if (root.current)
            MonitorService.tryOut(() => MonitorService.remember(root.current.description, fields))
    }

    readonly property var screenOptions: root.monitors.map(m => ({
        id: m.description, label: m.name
    }))

    // Refresh rates available at the current resolution.
    readonly property var currentRefreshes: {
        const screen = root.current
        if (!screen)
            return []
        const group = (screen.resolutions ?? []).find(
            r => r.width === screen.width && r.height === screen.height)
        return group ? group.refreshes : []
    }

    // One screen plugged in, lit or not: nothing to arrange or choose between.
    readonly property bool single: root.monitors.length < 2

    readonly property bool lastLit:
        root.monitors.filter(m => !m.disabled).length <= 1
        && !root.currentOff

    readonly property bool mirrored: MonitorService.mirroring

    // Hyprland `transform` 0–3; the flipped transforms (4–7) are left out.
    readonly property var rotations: [
        { id: 0, label: Tr.t("None") },
        { id: 1, label: "90°" },
        { id: 2, label: "180°" },
        { id: 3, label: "270°" }
    ]


    // ── THE SCREENS ─────────────────────────────────────────────────────────

    SettingGroup {
        visible: !root.single

        SettingBlock {
            padding: 6

            MonitorCanvas {
                Layout.fillWidth: true
                Layout.preferredHeight: 260

                monitors: root.monitors
                selected: root.current?.description ?? ""
                enabled: !root.mirrored
                opacity: root.mirrored ? Theme.disabled : 1

                Behavior on opacity { Fade { duration: Theme.durationFast } }

                onPicked: description => root.chosen = description

                onArranged: positions => {
                    for (const description in positions)
                        MonitorService.remember(description, {
                            position: `${positions[description].x}x${positions[description].y}`
                        })
                }
            }

            Text {
                Layout.fillWidth: true
                Layout.bottomMargin: 6
                horizontalAlignment: Text.AlignHCenter
                textFormat: Text.PlainText
                text: root.mirrored ? Tr.t("Every screen shows the main one's")
                    : Tr.t("Drag a screen to move it, or click one to change it below")
                elide: Text.ElideRight
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSizeSmall
                color: Theme.textMuted
            }
        }

        // Disabled screens have no geometry to draw on the canvas, so each
        // gets a row here instead; clicking one picks it.
        Repeater {
            model: root.monitors.filter(m => m.disabled)

            Item {
                id: dark

                required property var modelData
                readonly property bool taken: root.chosen === dark.modelData.description

                Layout.fillWidth: true
                implicitHeight: Theme.rowHeight

                SettingGround { lit: dark.taken }

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: Theme.rowPadding
                    anchors.rightMargin: Theme.rowPadding
                    spacing: Theme.rowGap

                    Icon {
                        name: "monitor"
                        off: true
                        size: Theme.iconMedium
                        color: dark.taken ? Theme.accentInk : Theme.textMuted
                    }

                    Text {
                        Layout.fillWidth: true
                        textFormat: Text.PlainText
                        text: Tr.t("%1 — off, and still plugged in").arg(dark.modelData.name)
                        elide: Text.ElideRight
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontSizeRegular
                        color: Theme.textMuted
                    }
                }

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.chosen = dark.modelData.description
                }
            }
        }
    }

    // Named for the screen, and the monitor's own make and model.
    SettingGroup {
        visible: !!root.current
        title: root.current
            ? [root.current.name, `${root.current.make} ${root.current.model}`.trim()]
                .filter(part => part !== "").join(" · ")
            : ""

        SettingRow {
            label: Tr.t("On")
            // Disabled: out of the layout, workspaces moved off it. DPMS
            // off: still in the layout with its workspaces, just dark.
            reading: {
                if (root.currentOff)
                    return Tr.t("Off — out of the layout, and still plugged in")
                if (root.current && !root.current.dpms)
                    return Tr.t("Dark — the panel is asleep, and the workspaces are still on it")
                return ""
            }
            // The last enabled screen cannot be disabled; there would be
            // no way back.
            locked: root.lastLit
            reason: Tr.t(root.monitors.length > 1 ? "The only screen on" : "The only screen there is")

            ToggleSwitch {
                checked: !root.currentOff
                onToggled: checked => root.change({ disabled: !checked })
            }
        }

        SettingSlider {
            label: Tr.t("Scale")
            value: root.current?.scale ?? 1
            from: 1
            to: 3
            stepSize: 0.05
            decimals: 2
            unit: "×"
            locked: root.currentOff
            reason: Tr.t("The screen is off")
            onMoved: value => root.change({ scale: Math.round(value * 20) / 20 })
        }

        SettingRow {
            label: Tr.t("Rotation")
            locked: root.currentOff
            reason: Tr.t("The screen is off")

            SegmentedControl {
                options: root.rotations.map(entry => ({
                    id: String(entry.id), label: entry.label
                }))
                current: String(root.current?.transform ?? 0)
                onSelected: id => root.change({ transform: Number(id) })
            }
        }

        SettingFold {
            label: Tr.t("Resolution")
            reading: root.current ? `${root.current.width} × ${root.current.height}` : ""
            enabled: !root.currentOff
            opacity: root.currentOff ? Theme.disabled : 1

            // Only the modes the monitor reports, largest first. Choosing one
            // takes its highest refresh rate.
            SettingBlock {
                padding: 6

                ListView {
                    id: resolutions

                    Layout.fillWidth: true
                    Layout.preferredHeight: Math.min(190, contentHeight)
                    clip: true
                    model: root.current?.resolutions ?? []
                    currentIndex: -1
                    boundsBehavior: Flickable.StopAtBounds

                    delegate: Rectangle {
                        id: line

                        required property var modelData

                        readonly property bool active:
                            !!root.current
                            && line.modelData.width === root.current.width
                            && line.modelData.height === root.current.height

                        width: resolutions.width
                        height: 38
                        radius: Theme.radiusMedium - 6
                        color: active ? Theme.accentTint
                            : hover.containsMouse ? Theme.surfaceHoverIn(QsWindow.window)
                            : Qt.alpha(Theme.surfaceHoverIn(QsWindow.window), 0)

                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: 14
                            anchors.rightMargin: 14

                            Text {
                                Layout.fillWidth: true
                                textFormat: Text.PlainText
                                text: `${line.modelData.width} × ${line.modelData.height}`
                                font.family: Theme.fontFamily
                                font.pixelSize: Theme.fontSizeRegular
                                font.weight: line.active ? Font.DemiBold : Font.Normal
                                font.features: ({ "tnum": 1 })
                                color: Theme.text
                            }

                            Text {
                                textFormat: Text.PlainText
                                text: `${line.modelData.refreshes[0]} Hz`
                                font.family: Theme.fontFamily
                                font.pixelSize: Theme.fontSizeSmall
                                font.features: ({ "tnum": 1 })
                                color: line.active ? Theme.accentInk : Theme.textMuted
                            }
                        }

                        MouseArea {
                            id: hover

                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.change({
                                mode: `${line.modelData.width}x${line.modelData.height}@`
                                      + line.modelData.refreshes[0].toFixed(2)
                            })
                        }
                    }
                }
            }
        }

        SettingRow {
            label: Tr.t("Refresh rate")
            locked: root.currentOff || (root.currentRefreshes?.length ?? 0) < 2
            reason: root.currentOff
                ? Tr.t("The screen is off") : Tr.t("The only rate at this resolution")

            SegmentedControl {
                options: root.currentRefreshes.map(rate => ({ id: String(rate), label: `${rate} Hz` }))
                current: String(root.currentRefreshes.find(
                    rate => Math.abs((root.current?.refresh ?? 0) - rate) < 0.05) ?? "")
                onSelected: id => root.change({
                    mode: `${root.current.width}x${root.current.height}@${Number(id).toFixed(2)}`
                })
            }
        }

        SettingRow {
            label: Tr.t("Variable refresh")
            locked: root.currentOff
            reason: Tr.t("The screen is off")

            ToggleSwitch {
                checked: (root.current?.vrr ?? 0) !== 0
                onToggled: checked => root.change({ vrr: checked ? 1 : 0 })
            }
        }
    }

    // ── EVERY SCREEN ────────────────────────────────────────────────────────

    SettingGroup {
        title: Tr.t("Every screen")
        note: Tr.t("An arrangement is kept for each set of screens, by the monitor and not the port it is plugged into.")

        SettingRow {
            label: Tr.t("Arrangement")
            locked: root.single
            reason: Tr.t("Only one screen is plugged in")

            SegmentedControl {
                options: [
                    { id: "extend", label: Tr.t("Extend") },
                    { id: "mirror", label: Tr.t("Mirror") }
                ]
                current: root.mirrored ? "mirror" : "extend"
                onSelected: id => MonitorService.tryOut(() => MonitorService.rememberMirror(id === "mirror"))
            }
        }

        SettingRow {
            label: Tr.t("The main screen")
            reading: Tr.t("What mirroring copies, and where windows go when a screen is unplugged")
            locked: root.single
            reason: Tr.t("Only one screen is plugged in")

            SegmentedControl {
                options: root.screenOptions
                current: MonitorService.primaryScreen
                    ? (root.monitors.find(m => m.name === MonitorService.primaryScreen.name)
                        ?.description ?? "")
                    : ""
                onSelected: id => MonitorService.rememberPrimary(id)
            }
        }

        SettingRow {
            label: Tr.t("Dim below the backlight")

            ToggleSwitch {
                checked: SettingsService.brightnessBelowFloor
                onToggled: checked => SettingsService.set("brightnessBelowFloor", checked)
            }
        }

        SettingRow {
            visible: MonitorService.arranged
            label: Tr.t("Forget this arrangement")
            reading: Tr.t("Hyprland places these screens on its own again")

            PillButton {
                text: Tr.t("Forget")
                confirm: true
                onClicked: {
                    MonitorService.settle()
                    MonitorService.forget()
                }
            }
        }
    }

    // ── LID ─────────────────────────────────────────────────────────────────

    SettingGroup {
        title: Tr.t("When the lid closes")
        note: Tr.t("With another screen connected. Switched off, the laptop's workspaces move to it and come back when the lid opens. With nothing else connected the system decides, which is to suspend.")

        SettingTiles {
            subject: Tr.t("When the lid closes")
            locked: MonitorService.internalName === ""
            reason: Tr.t("No laptop panel on this machine")

            Repeater {
                model: [
                    { id: "off", label: Tr.t("Switch it off"), lit: false, external: true },
                    { id: "keep", label: Tr.t("Leave it on"), lit: true, external: true },
                    { id: "system", label: Tr.t("The system decides"), lit: true, external: false }
                ]

                PreviewTile {
                    id: lidTile

                    required property var modelData

                    stageHeight: 84
                    caption: lidTile.modelData.label
                    selected: SettingsService.lidPolicy === lidTile.modelData.id
                    onPicked: SettingsService.set("lidPolicy", lidTile.modelData.id)

                    LidPreview {
                        anchors.centerIn: parent
                        ink: lidTile.ink
                        lit: lidTile.modelData.lit
                        external: lidTile.modelData.external
                    }
                }
            }
        }
    }
}
