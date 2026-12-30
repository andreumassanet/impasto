// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   P E T   P A R T                                                        │
// │   one cut of a pet · a filled path on a 100 grid                         │
// │                                                                          │
// │   github.com/andreumassanet/impasto                                      │
// │                                                                          │
// ╰──────────────────────────────────────────────────────────────────────────╯

import QtQuick
import QtQuick.Shapes

// `part` is a row of a style's table:
//
//   d     the path, on a 100 × 100 grid
//   c     its tone, a name in `PetCoat`
//   to    the tone it runs down into, from `y1` to `y2`; flat without one
//   via   a tone on the way there
//   glow  the same run, spreading from the upper left instead
//   o     opacity
//   both  drawn again on the other side
//   from  the least detail it is drawn at: 0 always, 1 in a list, 2 large
Shape {
    id: root

    property var part: ({ d: "", c: "coat" })
    property PetCoat tones
    property bool flipped: false

    width: 100
    height: 100
    opacity: root.part.o ?? 1
    preferredRendererType: Shape.CurveRenderer
    transform: Scale { origin.x: 50; xScale: root.flipped ? -1 : 1 }

    ShapePath {
        strokeWidth: -1
        fillColor: root.tones.tone(root.part.c)
        fillGradient: root.part.to === undefined ? null : root.part.glow ? glow : down

        PathSvg { path: root.part.d }
    }

    LinearGradient {
        id: down

        x1: 0; y1: root.part.y1 ?? 10
        x2: 0; y2: root.part.y2 ?? 95

        GradientStop { position: 0; color: root.tones.tone(root.part.c) }
        GradientStop {
            position: 0.5
            color: root.part.via ? root.tones.tone(root.part.via)
                : root.tones.between(root.part.c, root.part.to ?? root.part.c)
        }
        GradientStop { position: 1; color: root.tones.tone(root.part.to ?? root.part.c) }
    }

    RadialGradient {
        id: glow

        centerX: 40; centerY: 34
        focalX: 40; focalY: 34
        centerRadius: 68

        GradientStop { position: 0; color: root.tones.tone(root.part.c) }
        GradientStop { position: 0.55; color: root.tones.coat }
        GradientStop { position: 1; color: root.tones.tone(root.part.to ?? root.part.c) }
    }
}
