// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   G I T H U B   F A C E                                                  │
// │   the year's contributions · the wall, or the count                      │
// │                                                                          │
// │   github.com/andreumassanet/impasto                                      │
// │                                                                          │
// ╰──────────────────────────────────────────────────────────────────────────╯

import QtQuick

import "../../theme"
import "../../services"
import "../../components"

// The wall runs edge to edge at a fixed cell, so a wider widget shows more
// weeks and never smaller squares. Green in every palette, as on the site.
WidgetFace {
    id: root

    title: GithubService.available && root.variant === "count" ? "GitHub" : ""
    icon: "github"
    tint: root.ink.text
    aside: root.title !== "" && !root.small ? GithubService.user : ""

    Loader {
        anchors.fill: parent
        sourceComponent: !GithubService.available ? none : root.variant === "count" ? count : wall
    }

    Component {
        id: none

        Empty {
            ink: root.ink
            icon: "github"
            title: "GitHub"
            note: SettingsService.githubUser.trim() === "" ? Tr.t("No GitHub user set") : Tr.t("GitHub is out of reach")
        }
    }

    Component {
        id: wall

        ContributionGrid {
            anchors.fill: parent
            anchors.margins: root.pad - 2
            weeks: GithubService.weeks
            spacing: 4
            radius: 5
            maxCell: 26
        }
    }

    component Fact: Row {
        id: fact

        property string figure: ""
        property string name: ""

        spacing: 6

        Words {
            text: fact.figure
            font.weight: Font.DemiBold
            color: root.ink.text
        }

        Words {
            text: fact.name
            color: root.ink.muted
        }
    }

    Component {
        id: count

        Item {
            Reading {
                id: total

                x: root.pad - 1
                y: root.body - 2
                width: Math.min(implicitWidth, root.side - 2 * root.pad)
                size: root.scaled(46)
                text: GithubService.totalLabel
                color: root.ink.text
            }

            Words {
                x: root.pad
                y: total.y + total.height - 4
                text: Tr.t("this year")
                color: root.ink.muted
            }

            Column {
                x: root.pad
                y: parent.height - height - root.pad + 2
                spacing: 2

                Fact {
                    figure: `${GithubService.today}`
                    name: Tr.t("today")
                }

                Fact {
                    figure: `${GithubService.streak}`
                    name: Tr.t("days in a row")
                }
            }

            ContributionGrid {
                visible: !root.small
                x: root.half - 6
                y: root.body + 4
                width: parent.width - x - root.pad
                height: parent.height - y - root.pad
                weeks: GithubService.weeks
                spacing: 4
                radius: 4
                maxCell: 26
            }
        }
    }
}
