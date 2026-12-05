// cards/DisplayPage.qml
// Control centre "Display" tab: monitor brightness, contrast, picture mode
// and colour preset over DDC/CI, laid out in tiles like the other pages.
//
// The ddcutil work (detecting monitors, reading and writing values) is done
// by the ported MonitorModule, kept here hidden as an engine, so the logic
// stays in step with bar2's copy.
import QtQuick
import QtQuick.Layouts
import "ported"

ColumnLayout {
    id: root
    property var theme
    property int pageHeight: 520

    height: pageHeight
    spacing: 12

    MonitorModule {
        id: ddc
        theme: root.theme
        visible: false
        Layout.preferredWidth: 0
        Layout.preferredHeight: 0
        Component.onCompleted: refresh()
    }

    readonly property var mon: ddc.mon
    readonly property var modes: mon && mon.modes ? mon.modes : []
    readonly property var presets: mon && mon.presets ? mon.presets : []

    Header {
        theme: root.theme
        Layout.fillWidth: true
        icon: "brightness_6"
        title: "Display"
        subtitle: ddc.error ? ddc.error
                : !root.mon ? "Detecting monitors…"
                : root.mon.model + "  ·  " + root.mon.connector + (ddc.reading ? "  ·  reading…" : "")
    }

    // ── Monitor switcher ──
    RowLayout {
        Layout.fillWidth: true
        visible: ddc.monitors.length > 1
        spacing: 8
        Repeater {
            model: ddc.monitors
            Rectangle {
                required property var modelData
                required property int index
                readonly property bool current: ddc.current === index
                Layout.fillWidth: true
                implicitHeight: 48
                radius: 14
                color: current ? root.theme.accent
                     : monMouse.containsMouse ? Qt.lighter(root.theme.surfaceAlt, 1.15) : root.theme.surfaceAlt
                Behavior on color { ColorAnimation { duration: 120 } }

                RowLayout {
                    anchors { fill: parent; leftMargin: 14; rightMargin: 14 }
                    spacing: 10
                    Text {
                        text: "desktop_windows"
                        color: parent.parent.current ? root.theme.bg : root.theme.fg1
                        font { family: "Material Symbols Outlined"; pixelSize: 22 }
                    }
                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 0
                        Text {
                            Layout.fillWidth: true
                            text: modelData.model.replace(/^DELL\s+/i, "")
                            elide: Text.ElideRight
                            color: parent.parent.parent.current ? root.theme.bg : root.theme.fg
                            font { family: root.theme.font; pixelSize: 13; weight: Font.DemiBold }
                        }
                        Text {
                            text: modelData.connector
                            color: parent.parent.parent.current ? root.theme.bg : root.theme.fg1
                            font { family: root.theme.font; pixelSize: 11 }
                        }
                    }
                }
                MouseArea {
                    id: monMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: ddc.current = index
                }
            }
        }
    }

    // ── Brightness and contrast ──
    LevelTile {
        Layout.fillWidth: true
        Layout.fillHeight: true
        icon: "brightness_6"
        label: "Brightness"
        level: ddc.brightness
        onCommitted: v => { ddc.brightness = v; ddc.setVcp("10", v); }
    }
    LevelTile {
        Layout.fillWidth: true
        Layout.fillHeight: true
        icon: "contrast"
        label: "Contrast"
        level: ddc.contrast
        onCommitted: v => { ddc.contrast = v; ddc.setVcp("12", v); }
    }

    // ── Picture mode ──
    Tile {
        Layout.fillWidth: true
        visible: root.modes.length > 0
        icon: "tv_options_edit_channels"
        label: "Picture mode"
        RowLayout {
            Layout.fillWidth: true
            spacing: 6
            Repeater {
                model: root.modes
                Choice {
                    required property var modelData
                    Layout.fillWidth: true
                    text: modelData.label
                    selected: ddc.mode === modelData.code
                    onClicked: { ddc.mode = modelData.code; ddc.setVcp("DC", "0x" + modelData.code); }
                }
            }
        }
    }

    // ── Colour preset ──
    Tile {
        Layout.fillWidth: true
        visible: root.presets.length > 0
        icon: "palette"
        label: "Colour preset"
        GridLayout {
            Layout.fillWidth: true
            columns: 4
            rowSpacing: 6
            columnSpacing: 6
            Repeater {
                model: root.presets
                Choice {
                    required property var modelData
                    Layout.fillWidth: true
                    text: modelData.label
                    selected: ddc.preset === modelData.code
                    onClicked: { ddc.preset = modelData.code; ddc.setVcp("14", "0x" + modelData.code); }
                }
            }
        }
    }

    // ============================================================
    // PIECES
    // ============================================================

    // Rounded tile with an icon + title row, content below
    component Tile: Rectangle {
        id: tile
        property string icon
        property string label
        property string value: ""
        default property alias content: body.data
        implicitHeight: body.implicitHeight + 24
        radius: 14
        color: root.theme.surfaceAlt

        ColumnLayout {
            id: body
            anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter; margins: 12 }
            spacing: 8
            RowLayout {
                Layout.fillWidth: true
                spacing: 8
                Text {
                    text: tile.icon
                    color: root.theme.fg1
                    font { family: "Material Symbols Outlined"; pixelSize: 18 }
                }
                Text {
                    Layout.fillWidth: true
                    text: tile.label
                    color: root.theme.fg
                    font { family: root.theme.font; pixelSize: 13; weight: Font.DemiBold }
                }
                Text {
                    visible: tile.value !== ""
                    text: tile.value
                    color: root.theme.accent
                    font { family: root.theme.font; pixelSize: 15; weight: Font.DemiBold; features: { "tnum": 1 } }
                }
            }
        }
    }

    // Percentage tile: value top right, slider below (applied on release,
    // since DDC is slow; the wheel steps by 5)
    component LevelTile: Tile {
        id: lt
        property int level: -1                  // -1 = not read yet
        property int dragValue: -1
        readonly property int shown: dragValue >= 0 ? dragValue : level
        signal committed(int v)
        // Tile's `value` is the text top right: the current percentage
        value: shown >= 0 ? shown + "%" : "—"

        Item {
            Layout.fillWidth: true
            Layout.preferredHeight: 22
            opacity: lt.level >= 0 ? 1 : 0.4
            Rectangle {
                anchors.verticalCenter: parent.verticalCenter
                width: parent.width
                height: 8
                radius: 4
                color: Qt.rgba(root.theme.fg.r, root.theme.fg.g, root.theme.fg.b, 0.12)
                Rectangle {
                    width: Math.max(0, lt.shown) / 100 * parent.width
                    height: parent.height
                    radius: 4
                    color: root.theme.accent
                }
            }
            Rectangle {
                width: 18; height: 18; radius: 9
                anchors.verticalCenter: parent.verticalCenter
                x: Math.max(0, lt.shown) / 100 * (parent.width - width)
                color: root.theme.accent
                scale: slideMouse.pressed || slideMouse.containsMouse ? 1.15 : 1.0
                Behavior on scale { NumberAnimation { duration: 120; easing.type: Easing.OutCubic } }
            }
            MouseArea {
                id: slideMouse
                anchors.fill: parent
                hoverEnabled: true
                enabled: lt.level >= 0
                cursorShape: Qt.PointingHandCursor
                function pick(mx) { return Math.round(Math.max(0, Math.min(1, mx / width)) * 100); }
                onPressed: mouse => lt.dragValue = pick(mouse.x)
                onPositionChanged: mouse => { if (pressed) lt.dragValue = pick(mouse.x); }
                onReleased: { lt.committed(lt.dragValue); lt.dragValue = -1; }
                onWheel: wheel => {
                    const v = Math.max(0, Math.min(100, lt.level + (wheel.angleDelta.y > 0 ? 5 : -5)));
                    if (v !== lt.level) lt.committed(v);
                }
            }
        }
    }

    // Small selectable button inside a tile
    component Choice: Rectangle {
        id: ch
        property string text
        property bool selected: false
        signal clicked()
        implicitHeight: 32
        implicitWidth: chText.implicitWidth + 20
        radius: 9
        opacity: enabled ? 1 : 0.5
        color: selected ? root.theme.accent
             : chMouse.containsMouse ? Qt.rgba(root.theme.fg.r, root.theme.fg.g, root.theme.fg.b, 0.12)
             : Qt.rgba(root.theme.fg.r, root.theme.fg.g, root.theme.fg.b, 0.06)
        Behavior on color { ColorAnimation { duration: 120 } }
        Text {
            id: chText
            anchors.centerIn: parent
            text: ch.text
            color: ch.selected ? root.theme.bg : root.theme.fg
            font { family: root.theme.font; pixelSize: 12; weight: ch.selected ? Font.DemiBold : Font.Normal }
        }
        MouseArea {
            id: chMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: ch.clicked()
        }
    }
}
