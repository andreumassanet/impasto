// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   S H O R T C U T   R O W                                                │
// │   one key, and how it is changed                                         │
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

// Modifiers are toggled as chips and only the key itself is captured.
//
// Capturing the whole combination is not possible: Hyprland binds are global,
// so SUPER + T fires its bind and never reaches this window. An empty submap
// entered during capture would avoid that, but Hyprland cannot register one at
// runtime (`hl.submap` is nil and `dispatch submap` rejects undeclared names),
// and declaring one in keybinds.lua would strand the keyboard if the shell
// died mid-capture. A bare key is safe because nothing is bound to one.
//
// The row is one line at rest; clicking the combination opens the editor
// under it. Sits in a `SettingGroup`.
//
// A bind of the profile's by default. A key kept somewhere else gives
// `current` and takes `applied` itself; `own` is that case.
Item {
    id: root

    // The bind's description, which is how the profile keys it.
    property string description: ""
    property string label: ""

    property bool own: false
    property string current: ShortcutService.current(root.description)

    signal applied(string combination)

    function apply(combination: string): void {
        root.editing = false
        if (!root.own)
            ShortcutService.rebind(root.description, combination)
        root.applied(combination)
    }

    // Shown, and not opened: a mouse button, or a bind of the user's own file,
    // which keeps its key there. The shell's are all "Category · Action".
    readonly property bool fixed: !root.own
        && (ShortcutService.fixed(root.description) || !root.description.includes(" · "))

    property bool editing: false

    // What is being built while the row is open, seeded from what is on it.
    property var mods: []
    property string key: ""

    readonly property string draft: root.mods.concat([root.key]).join(" + ")

    readonly property string clash:
        root.key === "" ? "" : ShortcutService.clash(root.draft, root.description)

    function begin(): void {
        const known = HyprlandService.modifierNames.map(entry => entry.name)
        const parts = root.current.split("+")
            .map(part => part.trim())
            .filter(part => part !== "")
        root.mods = parts.filter(part => known.indexOf(part.toUpperCase()) >= 0)
                         .map(part => part.toUpperCase())
        root.key = parts.filter(part => known.indexOf(part.toUpperCase()) < 0)[0] ?? ""
        root.editing = true
    }

    function toggleMod(mod: string): void {
        // Kept in the compositor's modifier order, so a combination is always
        // spelled the same way for the clash check.
        const has = root.mods.indexOf(mod) >= 0
        root.mods = HyprlandService.modifierNames
            .map(entry => entry.name)
            .filter(entry => entry === mod ? !has : root.mods.indexOf(entry) >= 0)
    }

    property bool found: false

    Layout.fillWidth: true
    implicitHeight: Math.max(Theme.rowHeight, body.implicitHeight + (root.editing ? 2 * Theme.rowPadding : 12))

    SettingGround { lit: root.found }

    ColumnLayout {
        id: body

        anchors.left: parent.left
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        anchors.leftMargin: Theme.rowPadding
        anchors.rightMargin: Theme.rowPadding - 6
        spacing: 12

        RowLayout {
            Layout.fillWidth: true
            spacing: 10

            Text {
                Layout.fillWidth: true
                textFormat: Text.PlainText
                text: Tr.t(root.label)
                elide: Text.ElideRight
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSizeRegular
                font.weight: Font.Medium
                color: Theme.text
            }

            // The combination doubles as the edit button.
            Rectangle {
                id: combination

                readonly property bool lit:
                    root.editing || (comboMouse.containsMouse && !root.fixed)

                implicitWidth: shown.width + 12
                implicitHeight: 36
                radius: height / 2
                color: combination.lit ? Theme.surfaceHoverIn(QsWindow.window)
                    : Qt.alpha(Theme.surfaceHoverIn(QsWindow.window), 0)

                Behavior on color { ColorAnimation { duration: Theme.durationFast } }

                Row {
                    id: shown

                    anchors.centerIn: parent
                    spacing: 4

                    Repeater {
                        model: root.current.split("+").map(part => part.trim()).filter(part => part !== "")

                        KeyCap {
                            required property string modelData

                            label: modelData
                            ground: combination.lit ? Theme.surfaceRaisedIn(QsWindow.window)
                                : Theme.surfaceHoverIn(QsWindow.window)
                        }
                    }

                    Text {
                        visible: root.current === ""
                        leftPadding: 8
                        rightPadding: 8
                        text: Tr.t("unbound")
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontSizeSmall
                        color: Theme.textFaint
                    }
                }

                MouseArea {
                    id: comboMouse

                    anchors.fill: parent
                    hoverEnabled: true
                    enabled: !root.fixed
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        if (root.editing)
                            root.editing = false
                        else
                            root.begin()
                    }
                }
            }
        }

        // ── THE EDITOR ──────────────────────────────────────────────────────

        ColumnLayout {
            Layout.fillWidth: true
            visible: root.editing
            spacing: 8

            RowLayout {
                Layout.fillWidth: true
                spacing: 6

                Repeater {
                    model: HyprlandService.modifierNames

                    PillButton {
                        required property var modelData

                        text: modelData.name
                        active: root.mods.indexOf(modelData.name) >= 0
                        onClicked: root.toggleMod(modelData.name)
                    }
                }

                Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: Theme.controlSmall
                    radius: height / 2
                    color: keyInput.activeFocus ? Theme.accentTint : Theme.surfaceHoverIn(QsWindow.window)

                    Behavior on color { ColorAnimation { duration: Theme.durationFast } }

                    Text {
                        anchors.centerIn: parent
                        textFormat: Text.PlainText
                        text: {
                            if (keyInput.activeFocus)
                                return Tr.t("Press a key…")
                            return root.key !== "" ? root.key
                                : Tr.t("Click, then press a key")
                        }
                        font.family: root.key !== "" && !keyInput.activeFocus
                            ? Theme.fontMono : Theme.fontFamily
                        font.pixelSize: Theme.fontSizeSmall
                        color: keyInput.activeFocus ? Theme.accentInk
                            : (root.key !== "" ? Theme.text : Theme.textMuted)
                    }

                    Item {
                        id: keyInput

                        anchors.fill: parent

                        // `keyName` returns "" for modifiers, so holding Shift
                        // to reach a character does not end the capture.
                        Keys.onPressed: event => {
                            const named = ShortcutService.keyName(event.key)
                            if (named === "")
                                return
                            root.key = named
                            event.accepted = true
                            keyInput.focus = false
                        }
                    }

                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: keyInput.forceActiveFocus()
                    }
                }
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: 10

                Text {
                    Layout.fillWidth: true
                    textFormat: Text.PlainText
                    text: {
                        if (root.key === "")
                            return Tr.t("Pick the key, and any modifiers to hold with it.")
                        if (root.clash !== "")
                            return `${root.draft} ${Tr.t("is already")} ${root.clash}. `
                                + (root.own ? Tr.t("This one takes its place.") : Tr.t("Both would fire."))
                        return root.draft
                    }
                    wrapMode: Text.WordWrap
                    font.family: root.key === "" || root.clash !== ""
                        ? Theme.fontFamily : Theme.fontMono
                    font.pixelSize: Theme.fontSizeSmall
                    color: root.clash !== "" ? Theme.yellow : Theme.textMuted
                }

                PillButton {
                    visible: root.own && root.current !== ""
                    text: Tr.t("No key")
                    onClicked: root.apply("")
                }

                PillButton {
                    text: Tr.t("Cancel")
                    onClicked: root.editing = false
                }

                PillButton {
                    text: Tr.t("Apply")
                    icon: "check"
                    active: true
                    enabled: root.key !== "" && root.draft !== root.current
                    onClicked: root.apply(root.draft)
                }
            }
        }
    }
}
