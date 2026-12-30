// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   M O D U L E S   S E C T I O N                                          │
// │   modules · what they know, wherever they are shown                      │
// │                                                                          │
// │   github.com/andreumassanet/impasto                                      │
// │                                                                          │
// ╰──────────────────────────────────────────────────────────────────────────╯

import QtQuick
import QtQuick.Layouts
import Quickshell

import "../theme"
import "../services"
import "../components"

// The modules' own settings: read by a chip on the bar, a widget on the
// desktop and a panel alike, so they belong to none of those pages.
SettingsSection {
    id: root

    // Unused: this page has no parts, but `SettingsPanel` sets it on all pages.
    property string tab: ""

    // The calendar links' rows say how each read, so the page reads them.
    Component.onCompleted: AgendaService.subscribe()
    Component.onDestruction: AgendaService.release()

    SettingGroup {
        title: Tr.t("Weather")

        // wttr.in answers an unknown place with prose and the widget
        // keeps its last reading, so the error is shown here.
        SettingField {
            label: Tr.t("Location")
            reading: WeatherService.placeUnknown
                ? Tr.t("No such place — the last reading is still showing") : ""
            alarm: WeatherService.placeUnknown
            placeholder: Tr.t("City, postcode or airport")
            value: SettingsService.weatherPlace
            onEdited: value => SettingsService.set("weatherPlace", value.trim())
        }

        SettingRow {
            label: Tr.t("Units")

            SegmentedControl {
                options: [
                    { id: "m", label: "°C" },
                    { id: "u", label: "°F" }
                ]
                current: SettingsService.weatherUnits
                onSelected: id => SettingsService.set("weatherUnits", id)
            }
        }
    }

    // The calendars the calendar card reads, by their iCalendar link.
    SettingGroup {
        title: Tr.t("Calendar")
        note: Tr.t("Google: Settings › your calendar › Secret address in iCal format. Outlook: Settings › Calendar › Shared calendars › Publish a calendar, then the ICS link. The link is private: anyone who has it can read the calendar. Events are read-only here and refreshed every fifteen minutes; calendars set up in khal show too.")

        Repeater {
            model: ScriptModel {
                values: SettingsService.calendarLinks ?? []
                objectProp: "url"
            }

            SettingRow {
                id: linkRow

                required property var modelData
                readonly property var report: AgendaService.links[linkRow.modelData.url] ?? null

                label: linkRow.modelData.name || Tr.t("Calendar")
                reading: !linkRow.report ? Tr.t("Reading…")
                    : linkRow.report.ok ? Tr.t("%1 events ahead").arg(linkRow.report.count)
                    : `${Tr.t("Could not be read")} · ${linkRow.report.error}`
                alarm: linkRow.report !== null && !linkRow.report.ok

                RoundButton {
                    icon: "trash"
                    size: Theme.controlSmall
                    quiet: true
                    iconColor: Theme.textMuted
                    onClicked: AgendaService.removeLink(linkRow.modelData.url)
                }
            }
        }

        SettingBlock {
            RowLayout {
                Layout.fillWidth: true
                spacing: 8

                TextEntry {
                    id: linkName

                    Layout.preferredWidth: 180
                    placeholder: Tr.t("Name")
                }

                TextEntry {
                    id: linkUrl

                    Layout.fillWidth: true
                    placeholder: Tr.t("https://… .ics")
                    onAccepted: linkAdd.add()
                }

                PillButton {
                    id: linkAdd

                    function add(): void {
                        const url = linkUrl.text.trim()
                        if (!/^(https?|webcal):\/\//.test(url))
                            return
                        AgendaService.addLink(linkName.text.trim() || Tr.t("Calendar"), url)
                        linkName.clear()
                        linkUrl.clear()
                    }

                    text: Tr.t("Add")
                    icon: "plus"
                    active: enabled
                    implicitHeight: Theme.segmentHeight
                    enabled: /^(https?|webcal):\/\//.test(linkUrl.text.trim())
                    onClicked: linkAdd.add()
                }
            }
        }
    }

    // What is read from somewhere else, by a name or a list.
    SettingGroup {
        title: Tr.t("Online")
        note: Tr.t("A coin alone is priced in US dollars and BTC/EUR in euros; two currencies, such as EUR/USD, follow the European Central Bank's daily rate. The bar shows the first one. Prices come from CoinGecko and Frankfurter, the graph from the public GitHub profile and the lyrics from lrclib.net, none of which needs an account.")

        // An unknown user returns a page with no calendar and the widget
        // keeps its last grid, so the error is shown here.
        SettingField {
            label: Tr.t("GitHub username")
            reading: GithubService.userUnknown
                ? Tr.t("No such profile — the last grid is still showing") : ""
            alarm: GithubService.userUnknown
            placeholder: Tr.t("Nobody yet")
            value: SettingsService.githubUser
            onEdited: value => SettingsService.set(
                "githubUser", value.trim().replace(/^@/, ""))
        }

        // A symbol neither source knows is dropped from the widget, so
        // it is named here.
        SettingField {
            label: Tr.t("Markets")
            reading: MarketsService.unknown.length > 0
                ? `${Tr.t("Not found:")} ${MarketsService.unknown.join(", ")}` : ""
            alarm: MarketsService.unknown.length > 0
            placeholder: "BTC, ETH, EUR/USD"
            value: SettingsService.markets
            onEdited: value => SettingsService.set("markets", value.trim())
        }

        SettingRow {
            label: Tr.t("Look up lyrics")

            ToggleSwitch {
                checked: SettingsService.lyrics
                onToggled: checked => SettingsService.set("lyrics", checked)
            }
        }
    }

    // A second account of either program lives in a folder of its own.
    SettingGroup {
        title: Tr.t("Claude and Codex")
        note: Tr.t("The folder each one keeps its account in, for a second account or one kept elsewhere. Empty uses the usual one.")

        SettingField {
            label: Tr.t("Claude folder")
            reading: SettingsService.claudeFolder.trim() !== "" && ClaudeService.missing
                ? Tr.t("Nothing to read there") : ""
            alarm: true
            placeholder: "~/.claude"
            value: SettingsService.claudeFolder
            onEdited: value => SettingsService.set("claudeFolder", value.trim())
        }

        SettingField {
            label: Tr.t("Codex folder")
            reading: SettingsService.codexFolder.trim() !== "" && CodexService.missing
                ? Tr.t("Nothing to read there") : ""
            alarm: true
            placeholder: "~/.codex"
            value: SettingsService.codexFolder
            onEdited: value => SettingsService.set("codexFolder", value.trim())
        }
    }

    // The tiles draw the pet itself, one in each style, and blink while
    // the pointer is on them.
    SettingGroup {
        title: Tr.t("Pet")

        SettingTiles {
            subject: Tr.t("Pet")

            Repeater {
                model: PetService.styles

                PreviewTile {
                    id: petTile

                    required property var modelData

                    stageHeight: 78
                    caption: Tr.t(petTile.modelData.label)
                    selected: SettingsService.petStyle === petTile.modelData.id
                    onPicked: SettingsService.set("petStyle", petTile.modelData.id)

                    // An egg is an egg in three of the four styles, so
                    // the tiles draw the creature inside it.
                    PetFace {
                        anchors.centerIn: parent
                        size: 58
                        style: petTile.modelData.id
                        record: Object.assign({}, PetService.pet, { hatchedAt: 1 })
                        lively: petTile.hovered
                    }
                }
            }
        }
    }

    SettingGroup {
        title: Tr.t("Media, notes and captures")

        SettingRow {
            label: Tr.t("Media cover")

            SegmentedControl {
                options: [
                    { id: "rectangle", label: Tr.t("Rectangle") },
                    { id: "circle", label: Tr.t("Circle") }
                ]
                current: SettingsService.mediaCover
                onSelected: id => SettingsService.set("mediaCover", id)
            }
        }

        SettingRow {
            label: Tr.t("Notes in handwriting")

            ToggleSwitch {
                checked: SettingsService.notesHandwriting
                onToggled: checked => SettingsService.set("notesHandwriting", checked)
            }
        }

        SettingRow {
            label: Tr.t("Capture file names")
            reading: SettingsService.captureNames === "time"
                ? "2026-11-08-125800.png" : "2026-11-08-125800_impasto.png"

            SegmentedControl {
                options: [
                    { id: "impasto", label: Tr.t("Time and impasto") },
                    { id: "time", label: Tr.t("Time alone") }
                ]
                current: SettingsService.captureNames
                onSelected: id => SettingsService.set("captureNames", id)
            }
        }
    }
}
