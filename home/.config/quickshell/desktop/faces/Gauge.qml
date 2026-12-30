// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   G A U G E                                                              │
// │   a needle on an arc                                                     │
// │                                                                          │
// │   github.com/andreumassanet/impasto                                      │
// │                                                                          │
// ╰──────────────────────────────────────────────────────────────────────────╯

import QtQuick
import QtQuick.Shapes

import "../../theme"
import "../../services"
import "../../components"

// Three quarters of a turn, filled up to the needle. Children are drawn in
// the gap at the foot.
Item {
    id: root

    property var ink: DesktopService.inkFor(null)
    property real value: 0
    property color tint: root.ink.accent
    // Ticks round the outside, and a needle; without them it is an open ring.
    property bool needle: true
    property real thickness: root.width * 0.075

    readonly property real level: Math.max(0, Math.min(1, root.value))
    readonly property real start: 135
    readonly property real sweep: 270
    readonly property real reach: root.width / 2 - root.thickness / 2

    property real shown: root.level
    Behavior on shown { Fade { duration: Theme.durationMorph } }

    height: root.width

    component Arc: ShapePath {
        id: arc

        property real share: 1

        strokeWidth: root.thickness
        fillColor: "transparent"
        capStyle: ShapePath.RoundCap

        PathAngleArc {
            centerX: root.width / 2
            centerY: root.width / 2
            radiusX: root.reach
            radiusY: root.reach
            startAngle: root.start
            sweepAngle: root.sweep * arc.share
        }
    }

    Shape {
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer

        Arc { strokeColor: root.ink.raised }
        Arc { strokeColor: root.shown > 0 ? root.tint : "transparent"; share: Math.max(0.002, root.shown) }
    }

    Repeater {
        model: root.needle ? 11 : 0

        Item {
            required property int index

            anchors.fill: parent
            rotation: root.start + 90 + root.sweep * index / 10

            Rectangle {
                anchors.horizontalCenter: parent.horizontalCenter
                y: root.thickness + root.width * 0.045
                width: Math.max(1.5, root.width * 0.012)
                height: root.width * (index % 5 === 0 ? 0.06 : 0.035)
                radius: width / 2
                color: index % 5 === 0 ? root.ink.muted : root.ink.lifted
                antialiasing: true
            }
        }
    }

    Item {
        anchors.centerIn: parent
        visible: root.needle
        rotation: root.start + 90 + root.sweep * root.shown

        Rectangle {
            x: -width / 2
            y: -root.width * 0.27
            width: Math.max(3, root.width * 0.032)
            height: root.width * 0.3
            radius: width / 2
            color: root.ink.text
            antialiasing: true
        }
    }

    Rectangle {
        anchors.centerIn: parent
        visible: root.needle
        width: root.width * 0.1
        height: width
        radius: width / 2
        color: root.ink.text

        Rectangle {
            anchors.centerIn: parent
            width: parent.width * 0.4
            height: width
            radius: width / 2
            color: root.ink.ground
        }
    }
}
