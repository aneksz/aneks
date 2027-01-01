// cards/WallpapersCard.qml
// Wallpaper picker, same list as bar2's: the theme folders in
// ~/Pictures/Wallpapers/themes/<theme>/ (the ones apply-theme.sh uses),
// via ~/.config/quickshell/scripts/wallpapers.sh. Landscape images go to
// DP-1 (which also sets the lock screen picture), portrait ones to DP-3.
//
// "Recolour" switches to ~/Pictures/Wallpapers/free: any picture, and setting
// one on DP-1 makes the "wallpaper" theme from its colours (matugen, via
// ~/.config/themes/wallpaper-theme.py) and applies it. DP-3 just changes picture.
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
        { shape: "landscape", output: "DP-1", label: "Landscape", icon: "desktop_windows" },
        { shape: "portrait", output: "DP-3", label: "Portrait", icon: "stay_current_portrait" }
    ]
    property int screenIndex: 0
    readonly property var screen: screens[screenIndex]

    property var wallpapers: []          // full paths
    property var folders: []
    property string folder: ""           // "" = all
    property string applied: ""          // last one set from here
    property bool free: false            // the free folder + recolour, not the theme sets
    readonly property string source: free ? "free" : "themes"
    readonly property string marker: "/Wallpapers/" + source + "/"

    // Search: every word typed must appear in the file's name or its theme
    // folder ("tmnt leo" finds tmnt/leonardo-rooftop.png); - _ . count as spaces
    property string query: ""
    function matches(path, q) {
        const words = q.toLowerCase().split(/\s+/).filter(w => w !== "");
        if (words.length === 0) return true;
        const i = path.lastIndexOf(marker);
        const hay = (i < 0 ? path.slice(path.lastIndexOf("/") + 1) : path.slice(i + marker.length))
            .replace(/\.[a-z0-9]+$/i, "").replace(/[\/_.\-]+/g, " ").toLowerCase();
        return words.every(w => hay.includes(w));
    }
    readonly property var shown: wallpapers.filter(p => (folder === "" || p.includes("/" + folder + "/")) && matches(p, query))

    // Typing anywhere on the page goes into the search box
    Keys.onPressed: e => {
        if (e.text !== "" && e.text.trim() !== "" && !(e.modifiers & (Qt.ControlModifier | Qt.AltModifier | Qt.MetaModifier))) {
            search.focusInput();
            search.input.insert(search.input.cursorPosition, e.text);
            e.accepted = true;
        }
    }

    // The command is set here rather than bound: when the screen changes,
    // this handler can run before a binding has caught up, which listed the
    // previous screen's folder (Portrait showed the 4K files). Likewise the
    // folder is worked out from free here, not read from `source`.
    // A list still being made (the first run in a folder measures every
    // picture) is stopped first and the new one started once it has exited;
    // restarting straight away left nothing running, so the grid stayed empty.
    property bool pending: false
    function load() {
        pending = true;
        if (listProc.running) listProc.running = false;
        else startList();
    }
    function startList() {
        pending = false;
        listProc.command = [Quickshell.env("HOME") + "/.config/quickshell/scripts/wallpapers.sh", screens[screenIndex].shape, free ? "free" : "themes"];
        listProc.running = true;
    }
    onScreenIndexChanged: { folder = ""; pickingFolder = false; load(); }
    onFreeChanged: { folder = ""; pickingFolder = false; wallpapers = []; load(); }
    focus: true
    Component.onCompleted: load()

    // Thumbnails made by scripts/wallpapers.sh: ~/.cache/wallpaper-thumbs/<theme>/<file>.jpg
    // (wallpaper-thumbs-free/<file>.jpg for the free folder)
    readonly property string thumbDir: Quickshell.env("HOME") + "/.cache/wallpaper-thumbs" + (free ? "-free/" : "/")
    function thumbFor(path) {
        const i = path.lastIndexOf(marker);
        return i < 0 ? path : thumbDir + path.slice(i + marker.length) + ".jpg";
    }

    function apply(path) {
        applied = path;
        if (free) {
            // DP-1: new colours from this picture; DP-3: just the picture
            const script = Quickshell.env("HOME") + "/.config/themes/wallpaper-theme.py";
            Quickshell.execDetached(screen.output === "DP-1" ? ["python3", script, path] : ["python3", script, "--dp3", path]);
            return;
        }
        Quickshell.execDetached(["sh", "-c",
            'awww img "$1" --outputs "$2" --transition-type any && ' +
            '{ [ "$2" != "DP-1" ] || { ln -sf "$1" "$HOME/.config/hypr/background/current.png"; ' +
            // remember it as this theme's wallpaper (theme switcher thumbnail + restore)
            't=$(cat "$HOME/.config/.current_theme" 2>/dev/null); d="${XDG_STATE_HOME:-$HOME/.local/state}/aneks/theme-wallpapers"; ' +
            '[ -z "$t" ] || { mkdir -p "$d" && printf "%s\\n" "$1" > "$d/$t"; }; }; }',
            "sh", path, screen.output]);
    }

    Process {
        id: listProc
        onRunningChanged: if (!running && root.pending) root.startList()
        stdout: StdioCollector {
            onStreamFinished: {
                if (root.pending || !text.includes("@@")) return;   // a stopped run's partial list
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
        subtitle: root.shown.length + (root.shown.length === 1 ? " image · " : " images · ") + root.screen.label + " (" + root.screen.output + ")"
    }

    // Search box
    Rectangle {
        id: search
        Layout.fillWidth: true
        implicitHeight: 34
        radius: 17
        color: root.theme.surfaceAlt
        border.width: input.activeFocus ? 1 : 0
        border.color: Qt.alpha(root.theme.accent, 0.7)
        readonly property alias input: input
        function focusInput() { input.forceActiveFocus(); }

        Text {
            id: searchIcon
            anchors { left: parent.left; leftMargin: 12; verticalCenter: parent.verticalCenter }
            text: "search"
            color: root.theme.fg1
            font { family: "Material Symbols Outlined"; pixelSize: 17 }
        }
        TextInput {
            id: input
            anchors { left: searchIcon.right; leftMargin: 8; right: clearBtn.left; rightMargin: 6; verticalCenter: parent.verticalCenter }
            color: root.theme.fg
            selectionColor: root.theme.accent
            selectedTextColor: root.theme.bg
            clip: true
            font { family: root.theme.font; pixelSize: 13 }
            onTextChanged: root.query = text
            // Escape: clear the search first; with nothing typed it closes as usual
            Keys.onEscapePressed: e => { if (text !== "") { text = ""; e.accepted = true; } else e.accepted = false; }
            // Enter: apply the first match
            Keys.onReturnPressed: if (root.shown.length > 0) root.apply(root.shown[0])
            Text {
                anchors.verticalCenter: parent.verticalCenter
                visible: input.text === ""
                text: "Search wallpapers"
                color: root.theme.fg1
                opacity: 0.7
                font: input.font
            }
        }
        Text {
            id: clearBtn
            anchors { right: parent.right; rightMargin: 10; verticalCenter: parent.verticalCenter }
            visible: input.text !== ""
            text: "close"
            color: clearMouse.containsMouse ? root.theme.fg : root.theme.fg1
            font { family: "Material Symbols Outlined"; pixelSize: 16 }
            MouseArea {
                id: clearMouse
                anchors { fill: parent; margins: -6 }
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: input.text = ""
            }
        }
        MouseArea {
            anchors.fill: parent
            z: -1
            cursorShape: Qt.IBeamCursor
            onClicked: input.forceActiveFocus()
        }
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
                visible: chip.label !== ""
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

    // Which monitor, and which pictures
    RowLayout {
        Layout.fillWidth: true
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
        Item { Layout.fillWidth: true }
        Chip {
            visible: root.free && root.shown.length > 0
            theme: root.theme
            icon: "shuffle"
            label: ""
            onClicked: root.apply(root.shown[Math.floor(Math.random() * root.shown.length)])
        }
        Chip {
            theme: root.theme
            icon: "palette"
            label: "Recolour"
            selected: root.free
            onClicked: root.free = !root.free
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
                    // the small cached thumbnail; the full image until it exists
                    property bool full: false
                    source: "file://" + (full ? modelData : root.thumbFor(modelData))
                    onStatusChanged: if (status === Image.Error && !full) full = true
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
        text: listProc.running || root.pending ? "Looking for wallpapers\u2026"
            : root.query.trim() !== "" ? "Nothing matches \u201c" + root.query.trim() + "\u201d"
            : "No " + root.screen.shape + " wallpapers in ~/Pictures/Wallpapers/" + root.source + (root.folder !== "" ? "/" + root.folder : "")
        color: root.theme.fg1
        font { family: root.theme.font; pixelSize: 12 }
    }
}
