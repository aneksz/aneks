// cards/WorkspacePreview.qml
// Hovering a workspace dot: a small picture of that workspace, with its
// windows where they sit on the monitor, each one a live view of the window
// (Quickshell's ScreencopyView). Under the picture the app's icon and name
// show, so a window that can't be captured still reads.
// Click a window to go to it; click anywhere else to go to the workspace.
import QtQuick
import QtQuick.Window
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland

Item {
    id: root

    property var theme
    property int wsId: -1
    signal done

    // the longer side of the picture
    property real span: 600

    readonly property var ws: {
        for (const w of Hyprland.workspaces.values)
            if (w.id === wsId)
                return w;
        return null;
    }
    readonly property var mon: ws ? ws.monitor : null
    readonly property var windows: ws && ws.toplevels ? ws.toplevels.values : []

    // The monitor in layout coordinates (what window positions use):
    // pixels over scale, sides swapped when it's turned (portrait DP-3)
    readonly property int turn: mon && mon.lastIpcObject ? (mon.lastIpcObject.transform || 0) : 0
    readonly property real monX: mon ? mon.x : 0
    readonly property real monY: mon ? mon.y : 0
    readonly property real monW: mon ? (turn % 2 ? mon.height : mon.width) / (mon.scale || 1) : 1920
    readonly property real monH: mon ? (turn % 2 ? mon.width : mon.height) / (mon.scale || 1) : 1080
    readonly property real k: span / Math.max(monW, monH)
    // the card's screen scale (1.5 on DP-1): textures are made in real
    // pixels, or they'd be stretched up afterwards and look soft
    readonly property real dpr: Screen.devicePixelRatio || 1

    implicitWidth: Math.max(220, monW * k)
    implicitHeight: header.height + 10 + monH * k

    // Window positions come from Hyprland's client list, so ask for it fresh
    Component.onCompleted: Hyprland.refreshToplevels()
    onWsIdChanged: Hyprland.refreshToplevels()

    function go(target) {
        Hyprland.dispatch(`hl.dsp.focus({ workspace = "${target}" })`);
        root.done();
    }
    function focusWindow(t) {
        const a = String(t.address || "");
        if (a === "")
            return go(String(wsId));
        Hyprland.dispatch(`hl.dsp.focus({ window = "address:${a.startsWith("0x") ? a : "0x" + a}" })`);
        root.done();
    }

    Row {
        id: header
        spacing: 8
        Text {
            text: "Workspace " + root.wsId
            color: root.theme.fg
            font {
                family: root.theme.font
                pixelSize: 13
                weight: Font.DemiBold
            }
        }
        Text {
            anchors.baseline: parent.children[0].baseline
            text: root.windows.length === 1 ? "1 window" : root.windows.length + " windows"
            color: root.theme.fg1
            font {
                family: root.theme.font
                pixelSize: 11
            }
        }
    }

    // The monitor
    Rectangle {
        id: screen
        y: header.height + 10
        width: root.monW * root.k
        height: root.monH * root.k
        anchors.horizontalCenter: parent.horizontalCenter
        radius: 10
        color: root.theme.surfaceAlt
        border {
            width: 1
            color: Qt.rgba(root.theme.fg1.r, root.theme.fg1.g, root.theme.fg1.b, 0.18)
        }
        clip: true

        MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            onClicked: root.go(String(root.wsId))
        }

        Repeater {
            // floating windows last, so they sit on top as they do on screen
            model: root.windows.slice().sort((a, b) => (!!(a.lastIpcObject && a.lastIpcObject.floating)) - (!!(b.lastIpcObject && b.lastIpcObject.floating)))

            Rectangle {
                id: win
                required property var modelData
                readonly property var ipc: modelData.lastIpcObject || ({})
                readonly property var at: ipc.at || [root.monX, root.monY]
                readonly property var size: ipc.size || [root.monW, root.monH]
                readonly property string appId: ipc.class || (modelData.wayland ? modelData.wayland.appId : "") || ""
                readonly property var entry: appId !== "" ? DesktopEntries.heuristicLookup(appId) : null

                x: (at[0] - root.monX) * root.k
                y: (at[1] - root.monY) * root.k
                width: Math.max(12, size[0] * root.k)
                height: Math.max(12, size[1] * root.k)
                radius: 5
                color: root.theme.bg
                border {
                    width: winMouse.containsMouse ? 2 : 1
                    color: winMouse.containsMouse ? root.theme.accent : modelData.activated ? Qt.rgba(root.theme.accent.r, root.theme.accent.g, root.theme.accent.b, 0.6) : Qt.rgba(root.theme.fg1.r, root.theme.fg1.g, root.theme.fg1.b, 0.3)
                }
                clip: true

                // icon + name, under the live view
                Column {
                    anchors.centerIn: parent
                    spacing: 3
                    visible: !shot.hasContent
                    Image {
                        anchors.horizontalCenter: parent.horizontalCenter
                        readonly property real side: Math.min(28, win.height * 0.45, win.width * 0.45)
                        width: side
                        height: side
                        sourceSize {
                            width: 56
                            height: 56
                        }
                        source: win.entry && win.entry.icon ? Quickshell.iconPath(win.entry.icon, true) : ""
                        visible: source != ""
                    }
                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        width: Math.min(implicitWidth, win.width - 8)
                        visible: win.height > 44
                        text: win.entry && win.entry.name ? win.entry.name : win.appId
                        color: root.theme.fg1
                        elide: Text.ElideRight
                        font {
                            family: root.theme.font
                            pixelSize: 10
                        }
                    }
                }

                // Sharp rather than smeared: shrinking a whole window straight
                // down to a tile (6× or more) skips most of its pixels, so text
                // and thin lines broke up. Instead it's halved twice, each step
                // averaging every 2×2 pixels, and the last small step is drawn
                // smoothly into the tile.
                ScreencopyView {
                    id: shot
                    width: win.size[0]
                    height: win.size[1]
                    captureSource: win.modelData.wayland
                    live: true
                }
                ShaderEffectSource {
                    id: half
                    width: shot.width / 2
                    height: shot.height / 2
                    sourceItem: shot
                    hideSource: true
                    smooth: true
                    textureSize: Qt.size(Math.ceil(width * root.dpr), Math.ceil(height * root.dpr))
                }
                ShaderEffectSource {
                    anchors.fill: parent
                    anchors.margins: 1
                    visible: shot.hasContent
                    sourceItem: half
                    hideSource: true
                    smooth: true
                    // the tile in real pixels, but never more than half the step before
                    textureSize: Qt.size(Math.ceil(Math.min(width * root.dpr, half.width * root.dpr / 2)), Math.ceil(Math.min(height * root.dpr, half.height * root.dpr / 2)))
                }

                MouseArea {
                    id: winMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.focusWindow(win.modelData)
                }
            }
        }

        Text {
            anchors.centerIn: parent
            visible: root.windows.length === 0
            text: "Empty"
            color: root.theme.fg1
            font {
                family: root.theme.font
                pixelSize: 12
            }
        }
    }
}
