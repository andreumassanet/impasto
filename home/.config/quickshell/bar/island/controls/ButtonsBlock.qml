// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   B U T T O N S   B L O C K                                              │
// │   a block of round buttons · the session's actions, or shortcuts         │
// │                                                                          │
// │   github.com/andreumassanet/impasto                                      │
// │                                                                          │
// ╰──────────────────────────────────────────────────────────────────────────╯

import QtQuick

import "../../../theme"
import "../../../services"
import "../../../components"

// Round buttons on the black, as many as the block's cells hold, centred in
// them. `session` is `SessionService.actions`: one that ends the session arms
// on the first click (red) and runs on the second. `shortcuts` is the doors
// chosen for this block in its inspector (`ControlsService.doorsOf`), each
// opening its panel.
Item {
    id: root

    // "session" or "shortcuts"
    property string kind: "session"
    // The grid row this face draws, for a shortcuts block's own doors.
    property string blockKey: ""

    signal panelRequested(string panel)
    signal settingsRequested()
    // Every session action closes the panel; lock would photograph it.
    signal ran()

    readonly property var entries: root.kind === "session"
        ? SessionService.actions
        : ControlsService.doorsOf(root.blockKey)

    readonly property int button: Theme.centreButton
    readonly property int gap: Theme.centreButtonGap
    readonly property int across: Math.max(1, Math.floor((root.width + root.gap) / (root.button + root.gap)))
    readonly property int down: Math.max(1, Math.floor((root.height + root.gap) / (root.button + root.gap)))
    readonly property var shown: root.entries.slice(0, root.across * root.down)

    property string armed: ""

    Timer {
        id: disarm
        interval: 3000
        onTriggered: root.armed = ""
    }

    function press(entry: var): void {
        if (root.kind !== "session") {
            if (entry.panel === "")
                root.settingsRequested()
            else
                root.panelRequested(entry.panel)
            return
        }
        if (entry.destructive && root.armed !== entry.id) {
            root.armed = entry.id
            disarm.restart()
            return
        }
        root.armed = ""
        disarm.stop()
        SessionService.run(entry.id)
        root.ran()
    }

    Grid {
        anchors.centerIn: parent
        columns: Math.min(root.across, root.shown.length)
        spacing: root.gap

        Repeater {
            model: root.shown

            RoundButton {
                id: round

                required property var modelData

                readonly property bool isArmed: root.armed !== "" && root.armed === round.modelData.id

                size: root.button
                icon: round.modelData.icon
                active: round.isArmed
                fill: Theme.redFill
                // Its label is drawn over the ones after it.
                z: round.hovered || round.isArmed ? 1 : 0
                onClicked: root.press(round.modelData)

                // The label, over the button while pointed at or armed.
                Rectangle {
                    anchors.horizontalCenter: parent.horizontalCenter
                    anchors.bottom: parent.top
                    anchors.bottomMargin: 6
                    visible: round.hovered || round.isArmed
                    width: tip.implicitWidth + 20
                    height: tip.implicitHeight + 10
                    radius: height / 2
                    color: round.isArmed ? Theme.redFill : Theme.islandRaised

                    Text {
                        id: tip

                        anchors.centerIn: parent
                        textFormat: Text.PlainText
                        text: round.isArmed ? Tr.t("%1?").arg(Tr.t(round.modelData.label)) : Tr.t(round.modelData.label)
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontSizeSmall
                        font.weight: Font.DemiBold
                        color: round.isArmed ? Theme.accentOn : Theme.text
                    }
                }
            }
        }
    }
}
