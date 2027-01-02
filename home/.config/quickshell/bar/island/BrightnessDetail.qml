// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   B R I G H T N E S S   D E T A I L                                      │
// │   every screen's brightness, one bar each                                │
// │                                                                          │
// │   github.com/andreumassanet/impasto                                      │
// │                                                                          │
// ╰──────────────────────────────────────────────────────────────────────────╯

import QtQuick

import "../../theme"
import "../../services"
import "../../components"

// The screen's page, from the control centre's brightness and night light or
// the bar's module: a level for each screen that can be dimmed, named when
// there are several, then the night light with its switch, its warmth and four
// warmths to pick with one press. Sizes are `BrightnessService`'s.
DetailPage {
    title: Tr.t("Screen")
    detail: BrightnessService.several
        ? Tr.t("%1 screens").arg(BrightnessService.dimmable.length) : ""

    Component.onCompleted: BrightnessService.refresh()

    Rise {
        order: 1
        width: parent.width
        visible: BrightnessService.dimmable.length > 0

        Column {
            width: parent.width
            spacing: Theme.panelGap

            Repeater {
                model: BrightnessService.dimmable

                SliderRow {
                    id: screen

                    required property var modelData

                    width: parent.width
                    height: Theme.centreLevel
                    icon: screen.modelData.icon
                    label: BrightnessService.several ? screen.modelData.title : ""
                    value: screen.modelData.slider
                    from: BrightnessService.sliderMinimum
                    onMoved: value => screen.modelData.setSlider(value)
                }
            }
        }
    }

    // The warmest at the left, nearly daylight at the right.
    Rise {
        order: 2
        width: parent.width
        visible: SunsetService.available

        DetailSection {
            title: Tr.t("Night light")
            levels: true

            aside: ToggleSwitch {
                checked: SunsetService.on
                onToggled: SunsetService.toggle()
            }

            SliderRow {
                width: parent.width
                height: Theme.centreLevel
                icon: SunsetService.icon
                label: Tr.t("Warmth")
                unit: " K"
                from: SunsetService.warmest
                to: SunsetService.coolest
                value: SunsetService.temperature
                dimmed: !SunsetService.on
                onMoved: value => SunsetService.setTemperature(value)
                iconActs: true
                onIconClicked: SunsetService.toggle()
            }

            SegmentedControl {
                width: parent.width
                stretch: true
                onCard: false
                options: SunsetService.presets.map(preset =>
                    ({ id: String(preset.kelvin), label: Tr.t(preset.label) }))
                current: String(SunsetService.temperature)
                onSelected: id => SunsetService.setTemperature(Number(id))
            }

            // On and off by itself: from the first hour to the second.
            DetailSection {
                title: Tr.t("Every night")

                aside: [
                    Stepper {
                        anchors.verticalCenter: parent.verticalCenter
                        visible: SettingsService.nightSchedule
                        maximum: 23
                        unit: "h"
                        value: SettingsService.nightFrom
                        onChanged: value => SettingsService.set("nightFrom", value)
                    },
                    Icon {
                        anchors.verticalCenter: parent.verticalCenter
                        visible: SettingsService.nightSchedule
                        name: "right"
                        size: Theme.iconSmall
                        color: Theme.textMuted
                    },
                    Stepper {
                        anchors.verticalCenter: parent.verticalCenter
                        visible: SettingsService.nightSchedule
                        maximum: 23
                        unit: "h"
                        value: SettingsService.nightTo
                        onChanged: value => SettingsService.set("nightTo", value)
                    },
                    ToggleSwitch {
                        anchors.verticalCenter: parent.verticalCenter
                        checked: SettingsService.nightSchedule
                        onToggled: SettingsService.set("nightSchedule", !SettingsService.nightSchedule)
                    }
                ]
            }
        }
    }
}
