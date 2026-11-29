// modules/Line.qml
// A column on the side bar, a row on the top bar: everything on the bar is
// laid out with these, so one `horizontal` switch flips the whole layout.
import QtQuick

Grid {
    property bool horizontal: false
    columns: horizontal ? 64 : 1
    horizontalItemAlignment: Grid.AlignHCenter
    verticalItemAlignment: Grid.AlignVCenter
}
