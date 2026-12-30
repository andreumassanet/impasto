// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   C O D E X   M O D U L E                                                │
// │   codex usage · the plan's limits, from its own logs                     │
// │                                                                          │
// │   github.com/andreumassanet/impasto                                      │
// │                                                                          │
// ╰──────────────────────────────────────────────────────────────────────────╯

import QtQuick

import "../../theme"
import "../../services"
import "../../components"

// Each window the plan limits, as Codex last wrote it down; the ring is the
// fullest one still running. A window past its reset shows no share until
// Codex runs again.
Item {
    id: root

    property bool compact: false

    implicitWidth: holder.implicitWidth
    implicitHeight: holder.implicitHeight

    Component.onCompleted: CodexService.subscribe()
    Component.onDestruction: CodexService.release()

    function tintOf(used: real): color {
        return used >= 0.85 ? Theme.indicatorBad : used >= 0.6 ? Theme.indicatorWarn : Theme.accentInk
    }

    Loader {
        id: holder
        anchors.fill: parent
        sourceComponent: root.compact ? chip : detail
    }

    Component {
        id: chip

        Item {
            RingIndicator {
                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
                width: Theme.capsuleHeight
                height: Theme.capsuleHeight
                thickness: 2.5
                progress: CodexService.gauge
                trackColor: Theme.indicatorDim
                fillColor: CodexService.tint

                CodexMark {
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
            figure: CodexService.figure
            title: CodexService.fullest ? Tr.t(CodexService.fullest.name) : "Codex"
            subtitle: [CodexService.plan, CodexService.age].filter(part => part !== "").join(" · ")

            mark: RingIndicator {
                anchors.fill: parent
                thickness: Theme.cardGaugeLine
                progress: CodexService.gauge
                fillColor: root.tintOf(CodexService.gauge)

                CodexMark {
                    anchors.centerIn: parent
                    width: 36
                    height: width
                    color: Theme.indicator
                }
            }

            CardRows {
                Repeater {
                    model: CodexService.limits

                    CardLimit {
                        required property var modelData

                        glyph: "hourglass"
                        name: Tr.t(modelData.name)
                        fraction: modelData.used
                        known: CodexService.current(modelData)
                        resets: modelData.resets
                        tint: root.tintOf(modelData.used)
                    }
                }
            }
        }
    }
}
