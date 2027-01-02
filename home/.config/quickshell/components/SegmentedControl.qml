// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   S E G M E N T E D   C O N T R O L                                      │
// │   pick one of a few, with all of them visible                            │
// │                                                                          │
// │   github.com/andreumassanet/impasto                                      │
// │                                                                          │
// ╰──────────────────────────────────────────────────────────────────────────╯

import QtQuick
import Quickshell
import QtQuick.Layouts

import "../theme"

// For two to five options, all visible at once, every segment as wide as the
// widest one needs.
Rectangle {
    id: root

    // Entries of { id, label }, or { id, label, icon }: an entry with an icon
    // shows only the glyph, and its label appears above the control on hover,
    // unless `labelled` writes the label beside the glyph.
    property var options: []
    property string current: ""
    property int iconSize: Theme.iconSmall
    property bool labelled: false
    // As wide as it is given, for a control that spans its card.
    property bool stretch: false
    // Distance from the control's top edge to the hovered label.
    property int tipGap: 6

    signal selected(string id)

    // What the widest segment needs, and whether every one can have as much:
    // stretched and short of room, they are as wide as their words.
    readonly property real widest: {
        let most = 0
        for (let index = 0; index < layout.children.length; index++)
            most = Math.max(most, layout.children[index].wanted ?? 0)
        return most
    }
    readonly property real share:
        (root.width - 6 - layout.spacing * (root.options.length - 1)) / Math.max(1, root.options.length)
    readonly property bool even: !root.stretch || root.widest <= root.share + 0.5

    // The segment under the pointer.
    property Item hovered: null

    implicitWidth: layout.implicitWidth + 6
    implicitHeight: Theme.segmentHeight
    radius: height / 2
    opacity: root.enabled ? 1 : Theme.disabled

    Behavior on opacity { Fade { duration: Theme.durationFast } }
    // A step up from what it sits on, so it reads on a card and on the ground.
    property bool onCard: true
    color: root.onCard ? Theme.surfaceHoverIn(QsWindow.window) : Theme.surfaceIn(QsWindow.window)

    // The pill, sliding to what was chosen.
    property Item chosen: null

    Rectangle {
        visible: root.chosen !== null
        x: layout.x + (root.chosen?.x ?? 0)
        y: layout.y + (root.chosen?.y ?? 0)
        width: root.chosen?.width ?? 0
        height: root.chosen?.height ?? 0
        radius: height / 2
        color: Theme.surfaceRaisedIn(QsWindow.window)

        Behavior on x { enabled: root.settled; Move {} }
        Behavior on width { enabled: root.settled; Move {} }
    }

    // Slides only for a choice made while on screen: laid out for the first
    // time, or resized, the pill is simply there.
    property bool built: false
    property bool settled: false
    Component.onCompleted: root.built = true
    onCurrentChanged: if (root.built && root.visible) {
        root.settled = true
        rest.restart()
    }
    Timer { id: rest; interval: Theme.durationMorph + 50; onTriggered: root.settled = false }

    RowLayout {
        id: layout
        anchors.centerIn: parent
        width: root.stretch ? root.width - 6 : implicitWidth
        spacing: 2

        Repeater {
            model: root.options

            Rectangle {
                id: segment

                required property var modelData
                readonly property bool active: segment.modelData.id === root.current
                readonly property bool glyph: (segment.modelData.icon ?? "") !== ""
                // A glyph on its own: the label is shown on hover instead.
                readonly property bool iconOnly: segment.glyph && !root.labelled

                readonly property real wanted: segment.iconOnly
                    ? root.implicitHeight - 6
                    : Math.max(64, content.implicitWidth + 20)

                Layout.preferredHeight: root.implicitHeight - 6
                Layout.fillWidth: root.stretch
                Layout.preferredWidth: !root.even ? segment.wanted
                    : root.stretch ? root.share : root.widest
                color: "transparent"

                Binding { target: root; property: "chosen"; value: segment; when: segment.active; restoreMode: Binding.RestoreNone }

                Row {
                    id: content

                    readonly property color ink: segment.active || segmentMouse.containsMouse
                        ? Theme.text : Theme.textMuted

                    anchors.centerIn: parent
                    spacing: 6

                    Icon {
                        anchors.verticalCenter: parent.verticalCenter
                        visible: segment.glyph
                        name: segment.modelData.icon ?? ""
                        size: root.iconSize
                        active: segment.active
                        color: content.ink
                    }

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        visible: !segment.iconOnly
                        textFormat: Text.PlainText
                        text: segment.modelData.label ?? ""
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontSizeSmall
                        font.weight: segment.active ? Font.DemiBold : Font.Medium
                        color: content.ink
                    }
                }

                MouseArea {
                    id: segmentMouse
                    anchors.fill: parent
                    enabled: root.enabled
                    hoverEnabled: true
                    cursorShape: root.enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                    onClicked: root.selected(segment.modelData.id)
                    onContainsMouseChanged: {
                        if (containsMouse)
                            root.hovered = segment
                        else if (root.hovered === segment)
                            root.hovered = null
                    }
                }
            }
        }
    }

    // ── LABEL ───────────────────────────────────────────────────────────────
    //
    // The hovered glyph's name, centred over it. It keeps the last segment
    // through the fade-out, so the name does not blank before it is gone.

    Rectangle {
        id: tip

        property Item target: null

        Binding on target {
            when: root.hovered !== null && root.hovered.iconOnly
            value: root.hovered
            restoreMode: Binding.RestoreNone
        }

        visible: opacity > 0
        opacity: root.hovered !== null && root.hovered.iconOnly ? 1 : 0
        x: tip.target === null ? 0
            : layout.x + tip.target.x + (tip.target.width - tip.width) / 2
        y: -tip.height - root.tipGap
        width: tipText.implicitWidth + 20
        height: 26
        radius: height / 2
        color: Theme.island

        Behavior on opacity { Fade { duration: Theme.durationFast } }
        Behavior on x {
            enabled: tip.opacity > 0
            NumberAnimation { duration: Theme.durationFast; easing.type: Theme.easing }
        }

        Text {
            id: tipText
            anchors.centerIn: parent
            textFormat: Text.PlainText
            text: tip.target === null ? "" : tip.target.modelData.label
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSizeSmall
            font.weight: Font.DemiBold
            color: Theme.text
        }
    }
}
