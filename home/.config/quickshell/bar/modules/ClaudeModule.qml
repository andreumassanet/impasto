// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   C L A U D E   M O D U L E                                              │
// │   claude code usage · the plan's limits and the current session          │
// │                                                                          │
// │   github.com/andreumassanet/impasto                                      │
// │                                                                          │
// ╰──────────────────────────────────────────────────────────────────────────╯

import QtQuick

import "../../theme"
import "../../services"
import "../../components"

// The account's limits: the session, the week and a week per model. The rings
// are the session and, inside it, the week. Without the limits, the tokens
// counted from the local transcripts and the time elapsed in the block.
Item {
    id: root

    property bool compact: false

    implicitWidth: holder.implicitWidth
    implicitHeight: holder.implicitHeight

    Component.onCompleted: ClaudeService.subscribe()
    Component.onDestruction: ClaudeService.release()

    // Coloured only past the thresholds.
    function tintOf(used: real): color {
        return used >= 0.85 ? Theme.indicatorBad : used >= 0.6 ? Theme.indicatorWarn : Theme.accentInk
    }

    Loader {
        id: holder
        anchors.fill: parent
        sourceComponent: root.compact ? chip : detail
    }

    // Ring face: the block's clock. `ChipFace` draws the figure.
    Component {
        id: chip

        Item {
            RingIndicator {
                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
                width: Theme.capsuleHeight
                height: Theme.capsuleHeight
                thickness: 2.5
                progress: ClaudeService.gauge
                trackColor: Theme.indicatorDim
                fillColor: ClaudeService.tint

                Behavior on fillColor { ColorAnimation { duration: Theme.durationMedium } }

                ClaudeMark {
                    anchors.centerIn: parent
                    width: Math.round(Theme.capsuleHeight * 0.5)
                    height: width
                    color: Theme.indicator
                }
            }
        }
    }

    Component {
        id: detail

        ModuleCard {
            id: card

            readonly property bool known: ClaudeService.limitsKnown

            figure: known ? `${Math.round(ClaudeService.sessionFraction * 100)}%`
                : ClaudeService.available ? ClaudeService.compact(ClaudeService.blockTokens) : "—"
            title: known ? Tr.t("Of this session")
                : ClaudeService.available ? Tr.t("Tokens this session") : Tr.t("No sessions on disk")
            subtitle: [card.sentence(ClaudeService.resetsIn), ClaudeService.plan]
                .filter(part => part !== "").join(" · ")

            mark: RingIndicator {
                anchors.fill: parent
                thickness: Theme.cardGaugeLine
                progress: ClaudeService.limitsKnown ? ClaudeService.sessionFraction : ClaudeService.gauge
                fillColor: ClaudeService.limitsKnown ? root.tintOf(ClaudeService.sessionFraction) : Theme.accentInk

                RingIndicator {
                    readonly property color base: root.tintOf(ClaudeService.weeklyFraction)

                    anchors.fill: parent
                    anchors.margins: Theme.cardGaugeLine + 3
                    visible: ClaudeService.limitsKnown
                    thickness: Theme.cardGaugeLine
                    progress: ClaudeService.weeklyFraction
                    fillColor: Qt.alpha(base, 0.55)
                }

                ClaudeMark {
                    anchors.centerIn: parent
                    width: Theme.iconHuge
                    height: width
                    color: Theme.indicator
                }
            }

            CardRows {
                CardLimit {
                    visible: ClaudeService.limitsKnown
                    glyph: "calendar"
                    name: Tr.t("Week")
                    fraction: ClaudeService.weeklyFraction
                    resets: ClaudeService.weekResets
                    tint: root.tintOf(ClaudeService.weeklyFraction)
                }

                // A week of its own for each model the plan limits apart.
                Repeater {
                    model: ClaudeService.limitsKnown ? ClaudeService.models : []

                    CardLimit {
                        required property var modelData

                        glyph: "layers"
                        name: Tr.t("%1 · week").arg(modelData.name)
                        fraction: modelData.used
                        resets: modelData.resets
                        tint: root.tintOf(modelData.used)
                    }
                }

                // Without the account's figures the week is counted too.
                CardFact {
                    visible: !ClaudeService.limitsKnown
                    icon: "calendar"
                    name: Tr.t("This week")
                    value: Tr.t("%1 tokens · %2").arg(ClaudeService.compact(ClaudeService.weekTokens))
                        .arg(ClaudeService.messages(ClaudeService.weekMessages))
                }
            }
        }
    }
}
