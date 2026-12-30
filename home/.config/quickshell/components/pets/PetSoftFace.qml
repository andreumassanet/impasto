// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   P E T   S O F T   F A C E                                              │
// │   a pet's face · eyes, cheeks and one mouth per mood                     │
// │                                                                          │
// │   github.com/andreumassanet/impasto                                      │
// │                                                                          │
// ╰──────────────────────────────────────────────────────────────────────────╯

import QtQuick
import QtQuick.Shapes

import "../../theme"

// The face the drawn styles share, on the same 100 grid as their cuts.
//
// `place` is where a body wants it: `eyes`, `mouth` and `cheeks` are heights,
// `gap` and `wide` half the distance between the eyes and between the cheeks,
// `eye` an eye's width, `round` a bead for one, `nose` whether it has one, and
// `star` where the star of level fifteen is pinned.
Item {
    id: root

    property PetCoat tones
    property var place: ({})
    property string mood: "content"
    // 1 open, 0 shut.
    property real blink: 1
    // 0 shut, 1 as wide as a mouthful.
    property real chew: 0
    property bool starred: false
    property int detail: 2
    property real pen: 4

    readonly property bool asleep: root.mood === "asleep"
    readonly property real eyes: root.place.eyes ?? 50
    readonly property real gap: root.place.gap ?? 18
    readonly property real eye: (root.place.eye ?? 11) * (root.detail === 0 ? 1.16 : 1)
    readonly property real mouth: root.place.mouth ?? 66
    readonly property bool nose: root.place.nose ?? false
    readonly property string shown: root.chew > 0 ? "eating" : root.mood

    width: 100
    height: 100

    component Line: Shape {
        id: line

        property string path: ""

        width: 100
        height: 100
        preferredRendererType: Shape.CurveRenderer

        ShapePath {
            strokeColor: root.tones.ink
            strokeWidth: root.pen
            capStyle: ShapePath.RoundCap
            joinStyle: ShapePath.RoundJoin
            fillColor: "transparent"

            PathSvg { path: line.path }
        }
    }

    component Fill: Shape {
        id: fill

        property string path: ""
        property color color: root.tones.ink

        width: 100
        height: 100
        preferredRendererType: Shape.CurveRenderer

        ShapePath {
            strokeWidth: -1
            fillColor: fill.color

            PathSvg { path: fill.path }
        }
    }

    // ── STAR ────────────────────────────────────────────────────────────────

    Shape {
        visible: root.starred
        x: (root.place.star?.[0] ?? 74) - 12
        y: (root.place.star?.[1] ?? 20) - 12
        width: 24
        height: 24
        rotation: 12
        scale: root.detail === 0 ? 1.5 : 1.12
        preferredRendererType: Shape.CurveRenderer

        ShapePath {
            strokeWidth: 3.4
            strokeColor: Theme.indicatorWarn
            joinStyle: ShapePath.RoundJoin
            fillColor: Theme.indicatorWarn

            PathSvg { path: "M12 4.5L14.2 9.6L19.7 10.1L15.6 13.8L16.8 19.2L12 16.3L7.2 19.2L8.4 13.8L4.3 10.1L9.8 9.6z" }
        }
    }

    // ── EYES ────────────────────────────────────────────────────────────────

    Repeater {
        model: root.asleep ? [] : [-1, 1]

        Item {
            id: eye

            required property int modelData

            x: 50 + eye.modelData * root.gap - width / 2
            y: root.eyes - height / 2
            width: root.eye
            height: root.eye * (root.place.round ? 1.04 : 1.3)

            transform: Scale {
                origin.y: eye.height / 2
                yScale: root.blink
            }

            Shape {
                width: eye.width
                height: eye.height
                preferredRendererType: Shape.CurveRenderer

                ShapePath {
                    strokeWidth: -1
                    fillColor: root.tones.ink

                    PathSvg {
                        path: `M0 ${eye.height / 2}a${eye.width / 2} ${eye.height / 2} 0 1 0 ${eye.width} 0`
                            + `a${eye.width / 2} ${eye.height / 2} 0 1 0 ${-eye.width} 0z`
                    }
                }
            }

            Rectangle {
                visible: root.detail > 0
                x: parent.width * 0.16
                y: parent.height * (root.mood === "lonely" ? 0.08 : 0.13)
                width: parent.width * (root.mood === "beaming" || root.mood === "lonely" ? 0.46 : 0.38)
                height: width
                radius: width / 2
                antialiasing: true
                color: root.tones.white
            }

            Rectangle {
                visible: root.detail > 1
                x: parent.width * 0.54
                y: parent.height * 0.62
                width: parent.width * 0.22
                height: width
                radius: width / 2
                antialiasing: true
                opacity: 0.6
                color: root.tones.white
            }
        }
    }

    Repeater {
        model: root.asleep ? [-1, 1] : []

        Line {
            required property int modelData

            path: `M${50 + modelData * root.gap - 6.5} ${root.eyes}q6.5 6.4 13 0`
        }
    }

    // Brows drawn up in the middle.
    Repeater {
        model: root.mood === "lonely" && root.detail > 0 ? [-1, 1] : []

        Line {
            required property int modelData

            opacity: 0.75
            path: `M${50 + modelData * (root.gap - 5)} ${root.eyes - root.eye * 1.16}`
                + `l${modelData * 8} 3.4`
        }
    }

    // ── CHEEKS ──────────────────────────────────────────────────────────────

    Repeater {
        model: root.detail > 0 ? [-1, 1] : []

        Rectangle {
            required property int modelData

            x: 50 + modelData * (root.place.wide ?? 29) - width / 2
            y: (root.place.cheeks ?? root.mouth - 3) - height / 2
            width: 11 + 2 * root.chew
            height: 7 + 2 * root.chew
            radius: height / 2
            antialiasing: true
            opacity: root.mood === "beaming" ? 0.9 : 0.7
            color: root.tones.blush
        }
    }

    // ── MOUTH ───────────────────────────────────────────────────────────────

    Fill {
        visible: root.nose && root.detail > 0
        color: root.tones.deep
        path: `M46.4 ${root.mouth - 6.4}q3.6 -1.8 7.2 0q0.6 2.2 -3.6 4.6q-4.2 -2.4 -3.6 -4.6z`
    }

    Loader {
        width: 100
        height: 100
        sourceComponent: ({
            beaming: beaming,
            peckish: peckish,
            lonely: lonely,
            asleep: asleep,
            eating: eating
        })[root.shown] ?? content
    }

    Component {
        id: content

        Line {
            path: root.nose && root.detail > 0
                ? `M42 ${root.mouth - 0.6}q4 5 8 0q4 5 8 0`
                : `M43.5 ${root.mouth - 1}q6.5 7 13 0`
        }
    }

    Component {
        id: beaming

        Item {
            Fill {
                path: `M40 ${root.mouth - 1.5}q10 2.4 20 0q1 13.5 -10 13.5q-11 0 -10 -13.5z`
            }

            Fill {
                visible: root.detail > 0
                color: root.tones.blush
                path: `M43.6 ${root.mouth + 9.4}q6.4 -6 12.8 0q-2.2 2.6 -6.4 2.6q-4.2 0 -6.4 -2.6z`
            }
        }
    }

    // The tongue out over the lip.
    Component {
        id: peckish

        Item {
            Fill {
                color: root.tones.blush
                path: `M50.5 ${root.mouth + 1}h8.5v4a4.25 4.25 0 0 1 -8.5 0z`
            }

            Line { path: `M41 ${root.mouth}q9 3.6 18 0` }
        }
    }

    Component {
        id: lonely

        Line { path: `M44.5 ${root.mouth + 3.4}q5.5 -5.6 11 0` }
    }

    Component {
        id: asleep

        Line { path: `M46.4 ${root.mouth}q3.6 3.6 7.2 0` }
    }

    // Inside an Item, since the loader sizes whatever it loads to the grid.
    Component {
        id: eating

        Item {
            Rectangle {
                x: 50 - width / 2
                y: root.mouth + 2 - height / 2
                width: 13 - 3 * root.chew
                height: Math.max(root.pen, 13 * root.chew)
                radius: Math.min(width, height) / 2
                antialiasing: true
                color: root.tones.ink
            }
        }
    }
}
