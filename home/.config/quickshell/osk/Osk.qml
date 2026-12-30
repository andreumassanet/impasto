// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   O S K                                                                  │
// │   on-screen keyboard · a full keyboard along the bottom edge             │
// │                                                                          │
// │   github.com/andreumassanet/impasto                                      │
// │                                                                          │
// ╰──────────────────────────────────────────────────────────────────────────╯

pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland

import "../theme"
import "../services"
import "../components"

// The rows are physical keys by evdev keycode, so they are the same for every
// layout but one: ISO keyboards have a key beside left Shift and the one
// beside Enter moves down a row. What each key says comes from the layout.
// Pinned, it keeps its space from the windows; it never takes the focus.
PanelWindow {
    id: root

    readonly property bool glassy: true
    readonly property string groundStyle: Theme.surfaceStyle

    readonly property bool iso: OskService.keymap?.iso ?? true

    // { code, w (in keys), kind: key | shift | latch | gap, icon, text,
    // repeat }; a w of 0 takes what the row has left.
    readonly property var rows: [
        [{ code: 1, text: "Esc", fn: true }].concat(
            [59, 60, 61, 62, 63, 64, 65, 66, 67, 68, 87, 88].map((code, i) => ({ code: code, text: `F${i + 1}`, fn: true })),
            [{ code: 111, text: Tr.t("Del"), fn: true }]),
        [41, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13].map(code => ({ code: code })).concat(
            [{ code: 14, w: 2, icon: "backspace", repeat: true }]),
        [{ code: 15, w: 1.5, icon: "tab" }].concat(
            [16, 17, 18, 19, 20, 21, 22, 23, 24, 25, 26, 27].map(code => ({ code: code })),
            root.iso ? [{ code: 28, w: 0, icon: "return" }] : [{ code: 43, w: 1.5 }]),
        [{ kind: "gap", w: 1.75 }].concat(
            [30, 31, 32, 33, 34, 35, 36, 37, 38, 39, 40].map(code => ({ code: code })),
            root.iso ? [{ code: 43 }, { kind: "gap", w: 0 }] : [{ code: 28, w: 0, icon: "return" }]),
        [{ code: 42, w: root.iso ? 1.25 : 2.25, kind: "shift", icon: "shift" }].concat(
            root.iso ? [{ code: 86 }] : [],
            [44, 45, 46, 47, 48, 49, 50, 51, 52, 53].map(code => ({ code: code })),
            [{ code: 54, w: 0, kind: "shift", icon: "shift" }]),
        [
            { code: 29, w: 1.5, kind: "latch", text: "Ctrl" },
            { code: 56, w: 1.25, kind: "latch", text: "Alt" },
            { code: 57, w: 0, repeat: true },
            { code: 100, w: 1.25, kind: "latch", text: root.iso ? "AltGr" : "Alt" },
            { code: 105, icon: "arrowleft", repeat: true },
            { code: 103, icon: "arrowup", repeat: true },
            { code: 108, icon: "arrowdown", repeat: true },
            { code: 106, icon: "arrowright", repeat: true }
        ]
    ]

    readonly property int rowWidth: 15 * Theme.oskKey + 14 * Theme.oskGap

    visible: SettingsService.osk && OskService.open && !LockService.locked
    anchors { bottom: true; left: true; right: true }
    implicitHeight: board.height + 2 * Theme.desktopGutter
    exclusiveZone: OskService.pinned ? board.height + Theme.desktopGutter : 0
    color: "transparent"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "impasto-osk"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
    mask: Region { item: board }

    Rectangle {
        id: board

        anchors.centerIn: parent
        width: content.implicitWidth + 2 * Theme.oskPadding
        height: content.implicitHeight + 2 * Theme.oskPadding
        radius: Theme.radiusLarge
        color: Theme.islandGround
        border.color: Theme.islandRim
        border.width: Theme.glass ? 1 : 0

        // Rises into place each time it is opened.
        property bool shown: root.visible

        opacity: board.shown ? 1 : 0
        transform: Translate {
            y: board.shown ? 0 : Theme.riseBy

            Behavior on y { Move {} }
        }

        Behavior on opacity { Fade {} }

        GlassSheen {
            shape: board
        }

        RowLayout {
            id: content

            anchors.centerIn: parent
            spacing: Theme.oskPadding

            ColumnLayout {
                Layout.alignment: Qt.AlignTop
                spacing: Theme.oskGap

                RoundButton {
                    size: Theme.oskButton
                    icon: "pin"
                    active: OskService.pinned
                    onClicked: OskService.pinned = !OskService.pinned
                }

                RoundButton {
                    size: Theme.oskButton
                    icon: "keyboard"
                    off: true
                    onClicked: OskService.open = false
                }
            }

            ColumnLayout {
                spacing: Theme.oskGap

                Repeater {
                    model: root.rows

                    RowLayout {
                        required property var modelData

                        Layout.preferredWidth: root.rowWidth
                        spacing: Theme.oskGap

                        Repeater {
                            model: parent.modelData

                            OskKey {
                                required property var modelData

                                keyData: modelData
                            }
                        }
                    }
                }
            }
        }
    }
}
