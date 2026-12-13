// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import QtQuick.Shapes
import SnapAndSpell.Lagoon

// The water behind everything (docs/design/lagoon/lagoon.css, .app): a gradient from top to bottom, a soft
// glow from the top left and a faint light at the foot. Nothing in it moves.
Item {
    id: root

    objectName: "lagoonBackground"
    clip: true

    // A soft ellipse: a round radial gradient, stretched to the two radii.
    component Light: Shape {
        id: light

        property real centreX: 0
        property real centreY: 0
        property real radiusX: 0
        property real radiusY: 0
        property color tint: LagoonTheme.glint
        // The radius of the circle that is drawn before it is stretched.
        readonly property real unit: 100

        x: centreX - unit
        y: centreY - unit
        width: 2 * unit
        height: 2 * unit
        preferredRendererType: Shape.CurveRenderer
        transform: Scale {
            origin.x: light.unit
            origin.y: light.unit
            xScale: light.radiusX / light.unit
            yScale: light.radiusY / light.unit
        }

        ShapePath {
            strokeColor: "transparent"
            strokeWidth: -1
            fillGradient: RadialGradient {
                centerX: light.unit
                centerY: light.unit
                focalX: light.unit
                focalY: light.unit
                centerRadius: light.unit

                GradientStop { position: 0; color: light.tint }
                GradientStop { position: 1; color: LagoonTheme.alpha(light.tint, 0) }
            }

            PathAngleArc {
                centerX: light.unit
                centerY: light.unit
                radiusX: light.unit
                radiusY: light.unit
                startAngle: 0
                sweepAngle: 360
            }
        }
    }

    Rectangle {
        anchors.fill: parent
        gradient: Gradient {
            GradientStop { position: 0; color: LagoonTheme.groundTop }
            GradientStop { position: 1; color: LagoonTheme.groundBottom }
        }
    }

    // radial-gradient(130% 80% at 18% -10%, glow, transparent 46%)
    Light {
        centreX: root.width * 0.18
        centreY: root.height * -0.10
        radiusX: root.width * 1.30 * 0.46
        radiusY: root.height * 0.80 * 0.46
        tint: LagoonTheme.groundGlow
    }

    // The light at the foot: 130% wide, 38% high, its lower edge 22% below the screen.
    Light {
        centreX: root.width * 0.5
        centreY: root.height * 1.03
        radiusX: root.width * 0.65
        radiusY: root.height * 0.19
        tint: LagoonTheme.glint
    }
}
