// cards/BarPage.qml
// Control centre "Bar" tab: the bar's size, shape and look, and which
// modules it shows. Changes apply live and are saved by BarSettings
// (~/.config/aneks/bar.json), for both the side and the top layout.
import QtQuick
import QtQuick.Layouts

ColumnLayout {
    id: root
    property var theme
    property var settings                  // services/BarSettings.qml
    property int pageHeight: 520

    height: pageHeight
    spacing: 12

    readonly property color faint: Qt.rgba(theme.fg.r, theme.fg.g, theme.fg.b, 0.06)
    readonly property int shownCount: settings ? settings.modules.filter(m => settings.shows(m.id)).length : 0

    Header {
        theme: root.theme
        Layout.fillWidth: true
        icon: "dock_to_right"
        title: "Bar"
        subtitle: root.settings ? root.shownCount + " of " + root.settings.modules.length + " modules showing" : ""
        extras: [
            Rectangle {
                implicitWidth: resetText.implicitWidth + 24
                implicitHeight: 32
                radius: 16
                color: resetMouse.containsMouse ? Qt.rgba(root.theme.fg.r, root.theme.fg.g, root.theme.fg.b, 0.12) : root.faint
                Behavior on color { ColorAnimation { duration: 120 } }
                Text {
                    id: resetText
                    anchors.centerIn: parent
                    text: "Reset"
                    color: root.theme.fg1
                    font { family: root.theme.font; pixelSize: 12 }
                }
                MouseArea {
                    id: resetMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.settings.reset()
                }
            }
        ]
    }

    Flickable {
        Layout.fillWidth: true
        Layout.fillHeight: true
        contentHeight: content.implicitHeight
        clip: true
        boundsBehavior: Flickable.StopAtBounds

        ColumnLayout {
            id: content
            width: parent.width
            spacing: 12

            // ── Size and shape ──
            Tile {
                icon: "straighten"
                label: "Size and shape"
                Layout.fillWidth: true

                SliderRow {
                    label: "Thickness"
                    from: 40; to: 56
                    value: root.settings ? root.settings.thickness : 42
                    text: value + " px"
                    onMoved: v => root.settings.thickness = v
                }
                SliderRow {
                    label: "Gap from the screen edge"
                    from: 0; to: 24
                    value: root.settings ? root.settings.gap : 10
                    text: value + " px"
                    onMoved: v => root.settings.gap = v
                }
                SliderRow {
                    label: "Roundness"
                    from: 0; to: 28
                    value: root.settings ? root.settings.radius : 16
                    text: value + " px"
                    onMoved: v => root.settings.radius = v
                }
                SliderRow {
                    label: "Background opacity (bar and cards)"
                    from: 30; to: 100; step: 5
                    value: root.settings ? Math.round(root.settings.bgOpacity * 100) : 100
                    text: value + "%"
                    onMoved: v => root.settings.bgOpacity = v / 100
                }
            }

            // ── Look ──
            Tile {
                icon: "tune"
                label: "Look and behaviour"
                Layout.fillWidth: true

                ToggleRow {
                    label: "Outline"
                    hint: "A thin accent border around the bar"
                    checked: !!root.settings && root.settings.outline
                    onToggled: root.settings.outline = !root.settings.outline
                }
                ToggleRow {
                    label: "Keep windows clear"
                    hint: "Off: windows go right up to the edge, under the bar"
                    checked: !!root.settings && root.settings.reserve
                    onToggled: root.settings.reserve = !root.settings.reserve
                }
                ToggleRow {
                    label: "Music visualiser"
                    hint: "The moving bars beside the song"
                    checked: !!root.settings && root.settings.visualiser
                    onToggled: root.settings.visualiser = !root.settings.visualiser
                }
            }

            // ── Modules ──
            Tile {
                icon: "widgets"
                label: "Modules"
                value: ""
                Layout.fillWidth: true

                Text {
                    Layout.fillWidth: true
                    text: "Click to show or hide. The control centre button always stays."
                    color: root.theme.fg1
                    wrapMode: Text.WordWrap
                    font { family: root.theme.font; pixelSize: 11 }
                }

                Repeater {
                    model: ["Start", "Middle", "Stats", "Tools", "Status"]
                    ColumnLayout {
                        id: group
                        required property string modelData
                        Layout.fillWidth: true
                        spacing: 6
                        Text {
                            text: group.modelData.toUpperCase()
                            color: root.theme.fg1
                            font { family: root.theme.font; pixelSize: 10; weight: Font.DemiBold; letterSpacing: 1 }
                        }
                        Flow {
                            Layout.fillWidth: true
                            spacing: 6
                            Repeater {
                                model: root.settings ? root.settings.modules.filter(m => m.group === group.modelData) : []
                                Chip {
                                    required property var modelData
                                    icon: modelData.icon
                                    text: modelData.label
                                    selected: !!root.settings && root.settings.hidden.indexOf(modelData.id) < 0
                                    onClicked: root.settings.setShown(modelData.id, !selected)
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    // ── Pieces ─────────────────────────────────────────────────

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
            spacing: 10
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
            }
        }
    }

    // Label and value on one line, slider under; applies as you drag,
    // the wheel steps
    component SliderRow: ColumnLayout {
        id: sr
        property string label
        property string text
        property int from: 0
        property int to: 100
        property int step: 1
        property int value: 0
        signal moved(int v)
        readonly property real frac: (value - from) / Math.max(1, to - from)
        Layout.fillWidth: true
        spacing: 4

        RowLayout {
            Layout.fillWidth: true
            Text {
                Layout.fillWidth: true
                text: sr.label
                color: root.theme.fg
                font { family: root.theme.font; pixelSize: 12 }
            }
            Text {
                text: sr.text
                color: root.theme.accent
                font { family: root.theme.font; pixelSize: 12; weight: Font.DemiBold; features: { "tnum": 1 } }
            }
        }
        Item {
            Layout.fillWidth: true
            Layout.preferredHeight: 20
            Rectangle {
                anchors.verticalCenter: parent.verticalCenter
                width: parent.width
                height: 6
                radius: 3
                color: Qt.rgba(root.theme.fg.r, root.theme.fg.g, root.theme.fg.b, 0.12)
                Rectangle {
                    width: Math.max(parent.height, sr.frac * parent.width)
                    height: parent.height
                    radius: 3
                    color: root.theme.accent
                }
            }
            Rectangle {
                width: 16; height: 16; radius: 8
                anchors.verticalCenter: parent.verticalCenter
                x: sr.frac * (parent.width - width)
                color: root.theme.accent
                scale: srMouse.pressed || srMouse.containsMouse ? 1.15 : 1.0
                Behavior on scale { NumberAnimation { duration: 120; easing.type: Easing.OutCubic } }
            }
            MouseArea {
                id: srMouse
                anchors.fill: parent
                anchors.topMargin: -4
                anchors.bottomMargin: -4
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                function pick(mx) {
                    const raw = sr.from + Math.max(0, Math.min(1, mx / width)) * (sr.to - sr.from);
                    return Math.round(raw / sr.step) * sr.step;
                }
                function set(v) { if (v !== sr.value) sr.moved(Math.max(sr.from, Math.min(sr.to, v))); }
                onPressed: mouse => set(pick(mouse.x))
                onPositionChanged: mouse => { if (pressed) set(pick(mouse.x)); }
                onWheel: wheel => set(sr.value + (wheel.angleDelta.y > 0 ? sr.step : -sr.step))
            }
        }
    }

    // Label, a hint underneath, switch on the right
    component ToggleRow: RowLayout {
        id: tr
        property string label
        property string hint: ""
        property bool checked: false
        signal toggled()
        Layout.fillWidth: true
        spacing: 10
        ColumnLayout {
            Layout.fillWidth: true
            spacing: 1
            Text {
                text: tr.label
                color: root.theme.fg
                font { family: root.theme.font; pixelSize: 12 }
            }
            Text {
                Layout.fillWidth: true
                visible: tr.hint !== ""
                text: tr.hint
                color: root.theme.fg1
                wrapMode: Text.WordWrap
                font { family: root.theme.font; pixelSize: 10 }
            }
        }
        Toggle {
            theme: root.theme
            checked: tr.checked
            onToggled: tr.toggled()
        }
    }

    // A module: accent when it's showing
    component Chip: Rectangle {
        id: ch
        property string icon
        property string text
        property bool selected: true
        signal clicked()
        implicitHeight: 30
        implicitWidth: chRow.implicitWidth + 20
        radius: 15
        color: selected ? root.theme.accent
             : chMouse.containsMouse ? Qt.rgba(root.theme.fg.r, root.theme.fg.g, root.theme.fg.b, 0.12)
             : root.faint
        Behavior on color { ColorAnimation { duration: 120 } }
        Row {
            id: chRow
            anchors.centerIn: parent
            spacing: 5
            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: ch.icon
                color: ch.selected ? root.theme.bg : root.theme.fg1
                font { family: "Material Symbols Outlined"; pixelSize: 15 }
            }
            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: ch.text
                color: ch.selected ? root.theme.bg : root.theme.fg1
                font { family: root.theme.font; pixelSize: 12; weight: ch.selected ? Font.DemiBold : Font.Normal }
            }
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
