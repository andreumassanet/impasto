// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   C R E A T U R E   F A C E                                              │
// │   the pet · its portrait, or looking after it                            │
// │                                                                          │
// │   github.com/andreumassanet/impasto                                      │
// │                                                                          │
// ╰──────────────────────────────────────────────────────────────────────────╯

import QtQuick

import "../../theme"
import "../../services"
import "../../components"

WidgetFace {
    id: root

    readonly property string name: PetService.titleOf(PetService.pet)
    readonly property string rank: Tr.t("Lv %1").arg(PetService.level)
    readonly property bool care: root.variant === "care"

    component Ringed: RingIndicator {
        id: ringed

        height: width
        thickness: Math.round(width * 0.07)
        progress: PetService.progress
        trackColor: root.ink.raised
        fillColor: root.ink.accent

        PetFace {
            anchors.centerIn: parent
            size: Math.round(ringed.width * 0.56)
            lively: true
        }
    }

    component Treat: Rectangle {
        id: treat

        property string icon: ""
        property string label: ""
        property bool ready: true

        signal given()

        height: root.scaled(44)
        radius: Theme.radiusMedium
        color: press.containsMouse && treat.ready ? root.ink.lifted : root.ink.raised
        scale: press.pressed ? Theme.pressed : 1

        Behavior on color { ColorAnimation { duration: Theme.durationFast } }
        Behavior on scale { Move { duration: Theme.durationMedium } }

        Row {
            anchors.centerIn: parent
            spacing: 7
            opacity: treat.ready ? 1 : Theme.disabled

            Icon {
                anchors.verticalCenter: parent.verticalCenter
                name: treat.ready ? treat.icon : "check"
                size: Theme.iconBar
                active: true
                color: treat.ready ? root.ink.accent : root.ink.muted
            }

            Words {
                visible: treat.label !== ""
                anchors.verticalCenter: parent.verticalCenter
                text: treat.label
                font.weight: Font.DemiBold
                color: root.ink.text
            }
        }

        MouseArea {
            id: press

            anchors.fill: parent
            enabled: treat.ready
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: treat.given()
        }
    }

    component Treats: Row {
        id: treats

        property bool labelled: false

        spacing: 8

        Treat {
            width: (treats.width - 8) / 2
            icon: "bowl"
            label: !treats.labelled ? "" : PetService.canFeed ? Tr.t("Feed") : Tr.t("Fed")
            ready: PetService.canFeed
            onGiven: PetService.feed()
        }

        Treat {
            width: (treats.width - 8) / 2
            icon: "ball"
            label: !treats.labelled ? "" : PetService.canPlay ? Tr.t("Play") : Tr.t("Played")
            ready: PetService.canPlay
            onGiven: PetService.play()
        }
    }

    // ── SQUARE ──────────────────────────────────────────────────────────────

    Loader {
        anchors.fill: parent
        sourceComponent: root.wide ? broad : root.care ? tended : portrait
    }

    Component {
        id: portrait

        Item {
            PetFace {
                id: pet

                anchors.horizontalCenter: parent.horizontalCenter
                y: root.scaled(18)
                size: root.scaled(108)
                lively: true
            }

            Words {
                id: called

                x: root.pad
                y: parent.height - height - root.pad - 12
                width: parent.width - 2 * root.pad - level.width - 8
                text: root.name
                font.pixelSize: Theme.fontSizeMedium
                font.weight: Font.DemiBold
                color: root.ink.text
            }

            Words {
                id: level

                anchors.right: parent.right
                anchors.rightMargin: root.pad
                anchors.baseline: called.baseline
                visible: PetService.hatched
                text: root.rank
                color: root.ink.muted
            }

            Bar {
                visible: PetService.hatched
                x: root.pad
                y: parent.height - height - root.pad + 2
                width: parent.width - 2 * root.pad
                ink: root.ink
                progress: PetService.progress
            }
        }
    }

    Component {
        id: tended

        Item {
            Ringed {
                anchors.horizontalCenter: parent.horizontalCenter
                y: 14
                width: parent.height - 28 - root.scaled(44) - 12
            }

            Treats {
                x: 14
                y: parent.height - height - 14
                width: parent.width - 28
            }
        }
    }

    // ── WIDE ────────────────────────────────────────────────────────────────

    Component {
        id: broad

        Item {
            Loader {
                x: 14
                y: 14
                width: parent.height - 28
                height: width
                sourceComponent: root.care ? ring : large
            }

            Component {
                id: ring
                Ringed { width: parent?.width ?? 0 }
            }

            Component {
                id: large

                Item {
                    PetFace {
                        anchors.centerIn: parent
                        size: Math.round(parent.width * 0.84)
                        lively: true
                    }
                }
            }

            Column {
                x: root.half + 4
                anchors.verticalCenter: parent.verticalCenter
                width: parent.width - x - root.pad
                spacing: 0

                Words {
                    width: parent.width
                    text: root.name
                    font.pixelSize: Theme.fontSizeTitle
                    font.weight: Font.DemiBold
                    color: root.ink.text
                }

                Words {
                    width: parent.width
                    text: root.care ? PetService.statusLine : PetService.moodLine
                    wrapMode: Text.WordWrap
                    maximumLineCount: 2
                    color: root.ink.muted
                }

                Item { width: 1; height: root.scaled(18) }

                Treats {
                    visible: root.care
                    width: parent.width
                    labelled: true
                }

                Limit {
                    visible: !root.care && PetService.hatched
                    width: parent.width
                    ink: root.ink
                    name: root.rank
                    value: PetService.progress
                }
            }
        }
    }
}
