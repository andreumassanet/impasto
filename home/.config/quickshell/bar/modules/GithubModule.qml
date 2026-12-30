// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   G I T H U B   M O D U L E                                              │
// │   github · yearly count, contribution graph when open                    │
// │                                                                          │
// │   github.com/andreumassanet/impasto                                      │
// │                                                                          │
// ╰──────────────────────────────────────────────────────────────────────────╯

import QtQuick

import "../../theme"
import "../../services"
import "../../components"

// Yearly count, streak and the contribution grid, and the reading's age once
// it is an old one. Desktop only (`bar: false` in the catalogue).
Item {
    id: root

    implicitWidth: card.implicitWidth
    implicitHeight: card.implicitHeight

    Component.onCompleted: GithubService.subscribe()
    Component.onDestruction: GithubService.release()

    ModuleCard {
        id: card

        figure: GithubService.totalLabel
        title: card.sentence(Tr.t("contributions this year"))
        subtitle: [GithubService.user,
                   GithubService.streak > 0 ? Tr.t("%1-day streak").arg(GithubService.streak) : "",
                   GithubService.age].filter(part => part !== "").join(" · ")

        mark: Icon {
            anchors.centerIn: parent
            name: "github"
            size: 72
        }

        Rise {
            order: 1
            width: parent.width
            height: GithubService.cardGrid + 32

            Card {
                width: parent.width
                height: parent.height

                // As many recent weeks as fit; the full year is the widget's.
                ContributionGrid {
                    anchors.fill: parent
                    weeks: GithubService.weeks
                    maxWeeks: 36
                    spacing: 3
                }
            }
        }
    }
}
