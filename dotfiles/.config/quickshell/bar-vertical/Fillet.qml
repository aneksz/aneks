// Fillet.qml
// Concave curve where a card meets the bar, so the card seems to flow out
// of it. Used above (flip: false) and below (flip: true) every card.
import QtQuick
import QtQuick.Shapes

Shape {
    property bool flip: false           // false = above the card, true = below
    property color fill
    property real r: 16
    width: r
    height: r
    preferredRendererType: Shape.CurveRenderer
    transform: Scale { origin.y: r / 2; yScale: flip ? -1 : 1 }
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
