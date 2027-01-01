// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   A C C O U N T                                                          │
// │   who is signing in, and the password · inside the island                │
// │                                                                          │
// │   github.com/andreumassanet/impasto                                      │
// │                                                                          │
// ╰──────────────────────────────────────────────────────────────────────────╯

import QtQuick

import "."

// What the island opens into, as on the lock screen: the picture, the name
// with the state under it, and the padlock. With more than one account the
// name opens the list, and the island grows for it.
Item {
    id: root

    property var users: null
    property int currentIndex: 0
    property bool expanded: false

    property bool failed: false
    property bool opened: false
    property string message: ""
    property bool capsLock: false

    signal chosen()
    signal woke()

    readonly property int face: 48
    readonly property int ringWidth: 70

    implicitHeight: root.ringWidth
        + (root.expanded ? list.height + 10 : 0)

    // ── ACCOUNTS ────────────────────────────────────────────────────────────
    //
    // userModel is a C++ model with no get() (bindings silently evaluate to
    // undefined). An Instantiator exposes one object per row, and objectAt()
    // keeps the bindings below in sync with the selection.

    Instantiator {
        id: rows

        model: root.users

        delegate: QtObject {
            required property string name
            required property string realName
            required property url icon
        }
    }

    readonly property bool many: rows.count > 1

    readonly property var current: rows.count > 0
        ? rows.objectAt(Math.max(0, Math.min(root.currentIndex, rows.count - 1)))
        : null

    readonly property string userName: root.current !== null ? root.current.name : ""
    readonly property string displayName: {
        if (root.current === null)
            return ""
        const real = root.current.realName
        return real !== undefined && real !== "" ? real : root.current.name
    }

    // First and last initials, as in the shell's AccountService.
    function initialsOf(label: string): string {
        const words = String(label).trim().split(/\s+/).filter(w => w.length > 0)
        if (words.length === 0)
            return "?"
        if (words.length === 1)
            return words[0].charAt(0).toUpperCase()
        return (words[0].charAt(0) + words[words.length - 1].charAt(0)).toUpperCase()
    }

    // ── WHO ─────────────────────────────────────────────────────────────────

    // The room the lock's face scan takes round the picture is kept, so the
    // two screens agree.
    Item {
        id: portrait

        width: root.ringWidth
        height: root.ringWidth

        Avatar {
            anchors.centerIn: parent
            width: root.face
            height: root.face
            source: root.current !== null ? String(root.current.icon) : ""
            initials: root.initialsOf(root.displayName)
            hovered: pick.containsMouse && root.many
        }
    }

    Column {
        anchors.left: portrait.right
        anchors.leftMargin: 10
        anchors.right: padlock.left
        anchors.rightMargin: 10
        anchors.verticalCenter: portrait.verticalCenter
        spacing: 2

        Row {
            width: parent.width
            spacing: 6

            Text {
                anchors.verticalCenter: parent.verticalCenter
                width: Math.min(implicitWidth, parent.width - 22)
                text: root.displayName
                elide: Text.ElideRight
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSizeLarge
                font.weight: Font.DemiBold
                color: Theme.text
            }

            Icon {
                anchors.verticalCenter: parent.verticalCenter
                visible: root.many
                name: "down"
                size: Theme.iconSmall
                color: Theme.textMuted
                rotation: root.expanded ? 180 : 0

                Behavior on rotation { Move {} }
            }
        }

        // Caps Lock comes first: it is the likeliest reason for a refusal.
        Text {
            width: parent.width
            text: root.capsLock ? qsTr("Caps Lock is on")
                : root.message !== "" ? root.message : qsTr("Enter your password")
            elide: Text.ElideRight
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSizeSmall
            color: root.capsLock ? Theme.indicatorWarn
                : root.message !== "" ? Theme.indicatorBad : Theme.textMuted
        }
    }

    MouseArea {
        id: pick

        anchors.fill: portrait
        anchors.rightMargin: -160
        hoverEnabled: true
        enabled: root.many
        cursorShape: Qt.PointingHandCursor
        onClicked: {
            root.woke()
            root.expanded = !root.expanded
        }
    }

    Padlock {
        id: padlock

        anchors.right: parent.right
        anchors.rightMargin: 14
        anchors.verticalCenter: portrait.verticalCenter
        size: Theme.iconLarge
        opened: root.opened
        tint: root.failed ? Theme.indicatorBad : Theme.text
    }

    // ── ACCOUNT LIST ────────────────────────────────────────────────────────

    Column {
        id: list

        anchors.top: portrait.bottom
        anchors.topMargin: 10
        width: parent.width
        spacing: Theme.joinGap
        visible: opacity > 0
        opacity: root.expanded ? 1 : 0

        Behavior on opacity {
            NumberAnimation { duration: Theme.durationMedium; easing.type: Theme.easing }
        }

        Repeater {
            model: root.users

            ListRow {
                id: entry

                required property int index
                required property string name
                required property string realName
                required property url icon

                width: list.width
                first: entry.index === 0
                last: entry.index === rows.count - 1
                active: entry.index === root.currentIndex
                title: entry.realName !== "" ? entry.realName : entry.name
                onClicked: {
                    root.currentIndex = entry.index
                    root.expanded = false
                    root.chosen()
                }

                Avatar {
                    width: 32
                    height: 32
                    ground: Theme.islandSurfaceHover
                    source: String(entry.icon)
                    initials: root.initialsOf(entry.title)
                }
            }
        }
    }
}
