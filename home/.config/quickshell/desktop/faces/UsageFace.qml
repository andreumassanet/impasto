// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   U S A G E   F A C E                                                    │
// │   Claude and Codex · what is left of the plan's windows                  │
// │                                                                          │
// │   github.com/andreumassanet/impasto                                      │
// │                                                                          │
// ╰──────────────────────────────────────────────────────────────────────────╯

import QtQuick

import "../../theme"
import "../../services"
import "../../components"

// One face for both, over `limits`: [{ name, used, figure, note, tint }], the
// one to lead with first. Without the account's figures Claude counts tokens
// against its own busiest, and the figure is the count.
WidgetFace {
    id: root

    property string service: "claude"

    readonly property bool claude: root.service === "claude"
    readonly property bool available: root.claude ? ClaudeService.available : CodexService.available

    function tintOf(used: real): color {
        return used >= 0.85 ? Theme.indicatorBad : used >= 0.6 ? Theme.indicatorWarn : Theme.indicator
    }

    readonly property var limits: {
        if (!root.available)
            return []
        const percent = used => `${Math.round(used * 100)}%`
        if (root.claude) {
            const block = ClaudeService.sessionMeasured
            const week = ClaudeService.weeklyMeasured ? ClaudeService.weeklyFraction
                : ClaudeService.peakWeekTokens > 0 ? ClaudeService.weekTokens / ClaudeService.peakWeekTokens : 0
            return [{
                name: Tr.t("Session"), used: block ? ClaudeService.sessionFraction : ClaudeService.gauge,
                tint: block ? root.tintOf(ClaudeService.sessionFraction) : ClaudeService.tint,
                figure: block ? percent(ClaudeService.sessionFraction) : ClaudeService.compact(ClaudeService.blockTokens),
                note: ClaudeService.resetsIn
            }, {
                name: Tr.t("Week"), used: week,
                tint: ClaudeService.weeklyMeasured ? root.tintOf(week) : Theme.indicator,
                figure: ClaudeService.weeklyMeasured ? percent(week) : ClaudeService.compact(ClaudeService.weekTokens),
                note: ClaudeService.weeklyMeasured ? "" : Tr.t("tokens")
            }].concat((block ? ClaudeService.models : []).map(model => ({
                name: model.name, used: model.used, tint: root.tintOf(model.used), figure: percent(model.used), note: ""
            })))
        }
        const order = CodexService.limits.slice()
        order.sort((a, b) => (b === CodexService.fullest) - (a === CodexService.fullest))
        return order.map(limit => {
            const live = CodexService.current(limit)
            return {
                name: limit.name, used: live ? limit.used : 0, tint: root.tintOf(live ? limit.used : 0),
                figure: live ? percent(limit.used) : "—", note: CodexService.windowLine(limit).split(" · ")[1] ?? ""
            }
        })
    }
    readonly property var lead: root.limits[0] ?? null
    readonly property string name: root.claude ? "Claude" : "Codex"
    // The mark's own colour, not the level's.
    readonly property color brand: root.claude ? Theme.indicator : root.ink.text

    title: !root.available || root.small && root.variant !== "limits" ? "" : root.name
    mark: root.title !== "" ? markOf : null
    aside: root.small ? "" : root.plan.charAt(0).toUpperCase() + root.plan.slice(1)

    readonly property string plan: root.claude ? ClaudeService.plan : CodexService.plan

    Component {
        id: markOf

        Item {
            ClaudeMark {
                anchors.fill: parent
                visible: root.claude
                color: root.brand
            }

            CodexMark {
                anchors.fill: parent
                visible: !root.claude
                color: root.brand
            }
        }
    }

    Loader {
        anchors.fill: parent
        sourceComponent: !root.available || root.lead === null ? none
            : root.variant === "limits" ? bars : figures
    }

    Component {
        id: none

        Empty {
            ink: root.ink
            mark: markOf
            title: root.name
            note: Tr.t("no usage found")
        }
    }

    component Middle: Item {
        id: middle

        property bool named: false

        Loader {
            id: brand

            anchors.horizontalCenter: parent.horizontalCenter
            y: (parent.height - height - (figure.visible ? figure.height + 2 : 0)) / 2
            width: Math.round(parent.width * (figure.visible ? 0.3 : 0.5))
            height: width
            sourceComponent: markOf
        }

        Reading {
            id: figure

            // Written beside the ring on a tall card.
            visible: !root.large
            anchors.horizontalCenter: parent.horizontalCenter
            width: Math.min(implicitWidth, parent.width)
            y: brand.y + brand.height + 1
            size: Math.round(middle.width * 0.28)
            text: root.lead?.figure ?? ""
            color: root.ink.text
        }
    }

    // ── RINGS, OR A GAUGE ───────────────────────────────────────────────────

    Component {
        id: figures

        Item {
            Item {
                id: picture

                x: root.small ? 14 : root.pad
                y: root.small ? 14 : root.body + (root.large ? 4 : 0)
                width: root.small ? parent.height - 28
                    : root.large ? root.side - root.scaled(24) : parent.height - y - 14
                height: width

                Loader {
                    anchors.fill: parent
                    sourceComponent: root.variant === "gauge" ? gauge : rings
                }

                Component {
                    id: rings

                    Rings {
                        ink: root.ink
                        levels: root.limits.slice(0, 2).map((limit, at) => ({
                            value: limit.used, color: at === 0 ? limit.tint : Qt.alpha(limit.tint, 0.55)
                        }))

                        Middle { anchors.fill: parent }
                    }
                }

                Component {
                    id: gauge

                    Gauge {
                        id: needle

                        ink: root.ink
                        value: root.lead.used
                        tint: root.lead.tint

                        Loader {
                            active: root.large
                            anchors.horizontalCenter: parent.horizontalCenter
                            y: parent.height * 0.74
                            width: Math.round(parent.width * 0.16)
                            height: width
                            sourceComponent: markOf
                        }

                        Reading {
                            visible: !root.large
                            anchors.horizontalCenter: parent.horizontalCenter
                            y: parent.height * 0.71
                            size: Math.round(needle.width * 0.17)
                            text: root.lead.figure
                            color: root.ink.text
                        }
                    }
                }
            }

            // Beside it on the wide, what the numbers are; beside and under it
            // on the large, every window the plan has.
            Column {
                visible: root.wide
                x: picture.x + picture.width + 22
                y: picture.y + (picture.height - height) / 2
                width: parent.width - x - root.pad
                spacing: 10

                Repeater {
                    model: root.wide ? root.limits.slice(0, root.side > 190 ? 3 : 2) : []

                    Limit {
                        required property var modelData

                        width: parent.width
                        ink: root.ink
                        name: modelData.name
                        figure: modelData.figure
                        value: modelData.used
                        tint: modelData.tint
                    }
                }
            }

            Column {
                visible: root.large
                x: picture.x + picture.width + 26
                y: picture.y + (picture.height - height) / 2
                width: parent.width - x - root.pad
                spacing: 2

                Words {
                    width: parent.width
                    text: root.lead.name
                    font.pixelSize: Theme.fontSizeMedium
                    color: root.ink.muted
                }

                Reading {
                    width: parent.width
                    size: root.scaled(52)
                    text: root.lead.figure
                    color: root.ink.text
                }

                Words {
                    width: parent.width
                    wrapMode: Text.WordWrap
                    maximumLineCount: 2
                    text: root.lead.note
                    color: root.ink.muted
                }

                Words {
                    visible: root.claude
                    width: parent.width
                    text: Tr.t("%1 tokens").arg(ClaudeService.compact(ClaudeService.blockTokens))
                    color: root.ink.faint
                }
            }

            Tall {
                visible: root.large
                x: root.pad
                y: picture.y + picture.height + 14
                width: parent.width - 2 * root.pad
                height: parent.height - y - 10
                limits: root.large ? root.limits.slice(1, 4) : []
            }
        }
    }

    // ── LIMITS ──────────────────────────────────────────────────────────────

    // A tall card's rows share its height, each with its figure at a size to
    // be read from across the room.
    component Tall: Column {
        id: tall

        property var limits: []

        Repeater {
            model: tall.limits

            Item {
                id: row

                required property var modelData

                readonly property bool roomy: tall.height / tall.limits.length > 74

                width: tall.width
                height: tall.height / tall.limits.length

                Item {
                    anchors.verticalCenter: parent.verticalCenter
                    width: parent.width
                    height: bar.y + bar.height

                    Column {
                        width: parent.width - figure.width - 12
                        anchors.bottom: bar.top
                        anchors.bottomMargin: 9

                        Words {
                            width: parent.width
                            text: row.modelData.name
                            font.pixelSize: row.roomy ? Theme.fontSizeMedium : Theme.fontSizeSmall
                            font.weight: Font.DemiBold
                            color: root.ink.text
                        }

                        Words {
                            visible: row.modelData.note !== "" && row.roomy
                            width: parent.width
                            text: row.modelData.note
                            color: root.ink.muted
                        }
                    }

                    Reading {
                        id: figure

                        anchors.right: parent.right
                        size: row.roomy ? Theme.fontSizeFigure : Theme.fontSizeTitle
                        text: row.modelData.figure
                        color: root.ink.text
                    }

                    Bar {
                        id: bar

                        y: figure.height + 4
                        width: parent.width
                        height: row.roomy ? 10 : 6
                        ink: root.ink
                        fillColor: row.modelData.tint
                        progress: row.modelData.used
                    }
                }
            }
        }
    }

    Component {
        id: bars

        Item {
            Tall {
                visible: root.large
                x: root.pad
                y: root.body + 2
                width: parent.width - 2 * root.pad
                height: parent.height - y - 10
                limits: root.large ? root.limits.slice(0, 4) : []
            }

            Column {
                id: rows

                readonly property var shown: root.large ? [] : root.limits.slice(0, 3)
                readonly property int free: root.height - y - root.pad + 6 - rows.shown.length * 32

                x: root.pad
                y: root.body + 4
                width: parent.width - 2 * root.pad
                spacing: Math.min(24, Math.max(4, rows.free / Math.max(1, rows.shown.length - 1)))

                Repeater {
                    model: rows.shown

                    Limit {
                        required property var modelData

                        width: rows.width
                        ink: root.ink
                        name: modelData.name
                        figure: modelData.figure
                        value: modelData.used
                        tint: modelData.tint
                    }
                }
            }
        }
    }
}
