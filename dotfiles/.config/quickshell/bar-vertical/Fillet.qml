// Fillet.qml
// Concave curve where a card meets the bar, so the card seems to flow out
// of it. Side bar: above (flip: false) and below (flip: true) every card.
// Top bar: left of the card (flip + mirror) and right of it (flip).
import QtQuick
import QtQuick.Shapes

Shape {
    property bool flip: false           // false = above the card, true = below
    property bool mirror: false         // turn it left-right
    property color fill
    property real r: 16
    width: r
    height: r
    preferredRendererType: Shape.CurveRenderer
    transform: Scale { origin.x: r / 2; origin.y: r / 2; xScale: mirror ? -1 : 1; yScale: flip ? -1 : 1 }
    ShapePath {
        fillColor: fill
        strokeWidth: -1
        // Corner at bottom-left, curve bulging towards the top-right
        startX: 0; startY: 0
        PathLine { x: 0; y: r }
        PathLine { x: r; y: r }
        PathArc { x: 0; y: 0; radiusX: r; radiusY: r; direction: PathArc.Clockwise }
    }
}
