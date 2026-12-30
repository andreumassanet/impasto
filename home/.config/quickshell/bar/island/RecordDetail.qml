// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   R E C O R D   D E T A I L                                              │
// │   the record tile opened out · the newest takes and their folder         │
// │                                                                          │
// │   github.com/andreumassanet/impasto                                      │
// │                                                                          │
// ╰──────────────────────────────────────────────────────────────────────────╯

import QtQuick

import "../../theme"
import "../../services"
import "../../components"

// Opened from the record tile, whose press starts or stops a take: here the
// four newest takes, a click playing one, and the folder they are kept in.
// Stopping is the island's, which shows the running take wherever you are.
// Sizes are `RecorderService`'s.
DetailPage {
    id: root

    // A take or the folder opened, so the island gets out of its way.
    signal done()

    title: Tr.t("Record")
    detail: RecorderService.recording
        ? `${Tr.t("Recording")} · ${RecorderService.display}`
        : Tr.t(RecorderService.subject)

    Rise {
        order: 1
        width: parent.width

        DetailSection {
            title: Tr.t("Recent")

            JoinedRow {
                width: parent.width
                height: Theme.rowTall
                visible: RecorderService.recentShown === 0
                interactive: false
                icon: "video"
                title: Tr.t("Nothing recorded yet")
            }

            Repeater {
                model: RecorderService.recentShown

                JoinedRow {
                    required property int index

                    // `get` notifies nothing; the count does, when a take lands.
                    readonly property int landed: RecorderService.takes.count

                    width: parent.width
                    first: index === 0
                    last: index === RecorderService.recentShown - 1
                    icon: "video"
                    title: (landed, Tr.date(RecorderService.takes.get(index, "fileModified"), "d MMM · HH:mm"))
                    detail: (landed, StatsService.bytes(RecorderService.takes.get(index, "fileSize")))
                    onClicked: {
                        RecorderService.openTake(index)
                        root.done()
                    }

                    Icon {
                        anchors.verticalCenter: parent.verticalCenter
                        name: "play"
                        size: Theme.iconSmall
                        color: Theme.textFaint
                    }
                }
            }
        }
    }

    Item { width: parent.width; height: Theme.panelGap }

    Rise {
        order: 2
        width: parent.width

        JoinedRow {
            width: parent.width
            icon: "folder"
            title: Tr.t("Open the folder")
            onClicked: {
                RecorderService.openFolder()
                root.done()
            }

            Icon {
                anchors.verticalCenter: parent.verticalCenter
                name: "right"
                size: Theme.iconSmall
                color: Theme.textFaint
            }
        }
    }
}
