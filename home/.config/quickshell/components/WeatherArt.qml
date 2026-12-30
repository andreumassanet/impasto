// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   W E A T H E R   A R T                                                  │
// │   the sky's icon in its own colours · sun, moon, rain                    │
// │                                                                          │
// │   github.com/andreumassanet/impasto                                      │
// │                                                                          │
// ╰──────────────────────────────────────────────────────────────────────────╯

import QtQuick

import "../theme"

// The sky by the name `WeatherService` gives it ("few-clouds",
// "showers-night"…), in the shell's own icons: the sun warm, the moon in the
// accent, water blue, a cloud in the text's colour.
Item {
    id: root

    property string name: ""
    property real size: Theme.iconLarge
    // A widget's own ink.
    property color ink: Theme.text

    readonly property bool shown: root.name !== ""
    readonly property bool night: root.name.endsWith("night")

    readonly property string drawing: {
        const name = root.name
        if (name.startsWith("clear"))
            return root.night ? "moon" : "sun"
        if (name.startsWith("few-clouds"))
            return root.night ? "nightpartly" : "partly"
        if (name.includes("storm"))
            return "storm"
        if (name.startsWith("snow"))
            return "snow"
        if (name.startsWith("showers") || name.startsWith("freezing"))
            return "rain"
        return name === "mist" || name === "fog" ? "fog" : "cloud"
    }

    readonly property color tint: {
        switch (root.drawing) {
        case "sun":
        case "partly":
        case "storm":
            return Theme.skySun
        case "moon":
        case "nightpartly":
            return Theme.skyMoon
        case "rain":
        case "snow":
            return Theme.skyRain
        }
        return root.ink
    }

    anchors.centerIn: parent
    implicitWidth: root.size
    implicitHeight: root.size
    width: root.size
    height: root.size
    visible: root.shown

    Icon {
        name: root.drawing
        size: root.size
        active: true
        color: root.tint
    }
}
