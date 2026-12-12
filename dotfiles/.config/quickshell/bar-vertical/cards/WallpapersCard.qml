// cards/WallpapersCard.qml
// Wallpaper picker, same folders and command as bar2's:
// ~/Pictures/Wallpapers/<4K|HD>/<folder>/..., applied with awww. 4K goes to
// the landscape monitor (DP-1, which also sets the lock screen picture),
// HD to the portrait one (DP-3).
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Widgets

ColumnLayout {
    id: root
    property var theme
    property int listHeight: 400

    readonly property var screens: [
        { folder: "4K", output: "DP-1", label: "Landscape", icon: "desktop_windows" },
        { folder: "HD", output: "DP-3", label: "Portrait", icon: "stay_current_portrait" }
    ]
    property int screenIndex: 0
    readonly property var screen: screens[screenIndex]

    property var wallpapers: []          // full paths
    property var folders: []
    property string folder: ""           // "" = all
    property string applied: ""          // last one set from here

    readonly property var shown: folder === "" ? wallpapers : wallpapers.filter(p => p.includes("/" + folder + "/"))

    // The command is set here rather than bound: when the screen changes,
    // this handler can run before a binding has caught up, which listed the
    // previous screen's folder (Portrait showed the 4K files).
    function load() {
        listProc.running = false;
        listProc.command = ["sh", "-c", listScript, "sh", screens[screenIndex].folder];
        listProc.running = true;
    }
    onScreenIndexChanged: { folder = ""; pickingFolder = false; load(); }
    Component.onCompleted: load()

    function apply(path) {
        applied = path;
        Quickshell.execDetached(["sh", "-c",
            'awww img "$1" --outputs "$2" --transition-type any && ' +
            '{ [ "$2" != "DP-1" ] || { ln -sf "$1" "$HOME/.config/hypr/background/current.png"; ' +
            // remember it as this theme's wallpaper (theme switcher thumbnail + restore)
            't=$(cat "$HOME/.config/.current_theme" 2>/dev/null); d="${XDG_STATE_HOME:-$HOME/.local/state}/aneks/theme-wallpapers"; ' +
            '[ -z "$t" ] || { mkdir -p "$d" && printf "%s\\n" "$1" > "$d/$t"; }; }; }',
            "sh", path, screen.output]);
    }

    // Folders, then "@@", then every image under ~/Pictures/Wallpapers/<4K|HD>
    readonly property string listScript:
        'base="$HOME/Pictures/Wallpapers/$1"; ' +
        'find "$base" -mindepth 1 -maxdepth 1 -type d -printf "%f\\n" | sort; echo @@; ' +
        'find "$base" -type f \\( -iname "*.jpg" -o -iname "*.jpeg" -o -iname "*.png" -o -iname "*.webp" \\) | sort'

    Process {
        id: listProc
        stdout: StdioCollector {
            onStreamFinished: {
                const [dirs, files] = text.split("@@");
                root.folders = (dirs || "").trim().split("\n").filter(s => s !== "");
                root.wallpapers = (files || "").trim().split("\n").filter(s => s !== "");
            }
        }
    }

    spacing: 12
    width: 400

    Header {
        theme: root.theme
        Layout.fillWidth: true
        icon: "wallpaper"
        title: "Wallpapers"
        subtitle: root.shown.length + " images · " + root.screen.label + " (" + root.screen.output + ")"
    }

    component Chip: Rectangle {
        id: chip
        property var theme
        property string label
        property string icon: ""
        property bool selected: false
        signal clicked()
        implicitWidth: chipRow.implicitWidth + 22
        implicitHeight: 30
        radius: 15
        color: selected ? theme.accent : chipMouse.containsMouse ? Qt.lighter(theme.surfaceAlt, 1.3) : theme.surfaceAlt
        Behavior on color { ColorAnimation { duration: 120 } }
        Row {
            id: chipRow
            anchors.centerIn: parent
            spacing: 5
            Text {
                visible: chip.icon !== ""
                text: chip.icon
                color: chip.selected ? chip.theme.bg : chip.theme.fg1
                font { family: "Material Symbols Outlined"; pixelSize: 15 }
                anchors.verticalCenter: parent.verticalCenter
            }
            Text {
                text: chip.label
                color: chip.selected ? chip.theme.bg : chip.theme.fg
                font { family: chip.theme.font; pixelSize: 12; weight: Font.DemiBold }
                anchors.verticalCenter: parent.verticalCenter
            }
        }
        MouseArea {
            id: chipMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: chip.clicked()
        }
    }

    // Which monitor
    Row {
        spacing: 6
        Repeater {
            model: root.screens
            Chip {
                required property var modelData
                required property int index
                theme: root.theme
                icon: modelData.icon
                label: modelData.label
                selected: root.screenIndex === index
                onClicked: root.screenIndex = index
            }
        }
    }

    // Folder filter: one button showing the current folder; click it to see
    // every folder as wrapping chips, pick one and the list folds away again
    property bool pickingFolder: false

    RowLayout {
        Layout.fillWidth: true
        visible: root.folders.length > 0
        spacing: 8
        Chip {
            theme: root.theme
            icon: "folder"
            label: (root.folder === "" ? "All folders" : root.folder) + (root.pickingFolder ? "  ▴" : "  ▾")
            selected: root.pickingFolder
            onClicked: root.pickingFolder = !root.pickingFolder
        }
        Item { Layout.fillWidth: true }
        Text {
            visible: root.folder !== "" && !root.pickingFolder
            text: "Show all"
            color: showAllMouse.containsMouse ? root.theme.accent : root.theme.fg1
            font { family: root.theme.font; pixelSize: 12 }
            MouseArea {
                id: showAllMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: root.folder = ""
            }
        }
    }

    Flow {
        Layout.fillWidth: true
        visible: root.pickingFolder
        spacing: 6
        Chip {
            theme: root.theme
            label: "All"
            selected: root.folder === ""
            onClicked: { root.folder = ""; root.pickingFolder = false; }
        }
        Repeater {
            model: root.folders
            Chip {
                required property var modelData
                theme: root.theme
                label: modelData
                selected: root.folder === modelData
                onClicked: { root.folder = modelData; root.pickingFolder = false; }
            }
        }
    }

    GridView {
        id: grid
        Layout.fillWidth: true
        Layout.preferredHeight: root.listHeight
        Layout.fillHeight: true
        visible: !root.pickingFolder
        clip: true
        cellWidth: width / 3
        cellHeight: cellWidth * (root.screenIndex === 0 ? 0.6 : 1.5)
        model: root.shown
        boundsBehavior: Flickable.StopAtBounds
        cacheBuffer: 400

        delegate: Item {
            required property string modelData
            width: grid.cellWidth
            height: grid.cellHeight

            ClippingRectangle {
                anchors { fill: parent; margins: 4 }
                radius: 10
                color: root.theme.surfaceAlt
                border.width: root.applied === modelData ? 2 : 0
                border.color: root.theme.accent
                scale: wallMouse.pressed ? 0.96 : wallMouse.containsMouse ? 1.03 : 1.0
                Behavior on scale { NumberAnimation { duration: 120 } }

                Image {
                    anchors.fill: parent
                    source: "file://" + modelData
                    fillMode: Image.PreserveAspectCrop
                    asynchronous: true
                    cache: true
                    sourceSize: Qt.size(260, 260)   // decode small: these are 4K files
                }
                MouseArea {
                    id: wallMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.apply(modelData)
                }
            }
        }
    }

    Text {
        visible: root.shown.length === 0 && !root.pickingFolder
        text: "No wallpapers in ~/Pictures/Wallpapers/" + root.screen.folder + (root.folder !== "" ? "/" + root.folder : "")
        color: root.theme.fg1
        font { family: root.theme.font; pixelSize: 12 }
    }
}
