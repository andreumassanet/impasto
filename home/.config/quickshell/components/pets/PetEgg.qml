// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   P E T   E G G                                                          │
// │   the egg before there is a pet                                          │
// │                                                                          │
// │   github.com/andreumassanet/impasto                                      │
// │                                                                          │
// ╰──────────────────────────────────────────────────────────────────────────╯

import QtQuick

import "../../theme"

// A shell spotted in the coat the species inside will wear. `flat` cuts its
// shade as paper instead of running it.
Item {
    id: root

    property real size: 40
    property color coat: Theme.petDot
    property bool flat: false

    readonly property string shell: "M50 7C68 7 84 36 84 60C84 80 70 94 50 94C30 94 16 80 16 60C16 36 32 7 50 7z"

    PetCoat {
        id: dye
        coat: root.coat
    }

    Item {
        width: 100
        height: 100
        scale: root.size / 100
        transformOrigin: Item.TopLeft

        Repeater {
            model: [
                root.flat ? { d: root.shell, c: "pale" }
                    : { d: root.shell, c: "white", to: "light", y1: 30, y2: 112 },
                { d: "M28 40a8 8 0 1 0 16 0a8 8 0 1 0 -16 0z", c: "coat" },
                { d: "M56 28a5.5 5.5 0 1 0 11 0a5.5 5.5 0 1 0 -11 0z", c: "coat" },
                { d: "M56 57a10 10 0 1 0 20 0a10 10 0 1 0 -20 0z", c: "coat" },
                { d: "M27 66a6 6 0 1 0 12 0a6 6 0 1 0 -12 0z", c: "coat" },
                { d: "M46 81a5 5 0 1 0 10 0a5 5 0 1 0 -10 0z", c: "coat" }
            ].concat(root.flat ? [{
                d: "M16 60C16 80 30 94 50 94C70 94 84 80 84 60C82 77 68 86 50 86C32 86 18 77 16 60z",
                c: "coat", o: 0.55 }] : [])

            PetPart {
                required property var modelData

                part: modelData
                tones: dye
            }
        }
    }
}
