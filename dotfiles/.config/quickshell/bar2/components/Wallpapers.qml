import QtQuick
import QtQuick.Layouts
import Qt5Compat.GraphicalEffects
import Quickshell

Item {
    id: root

    // ── Interface (unchanged, shell.qml keeps working) ──────────────
    property var theme
    property var themeFolders: []
    property var wallpapers: []
    property var applyWallpaper
    property var wallpaperProc

    property string currentMonitor: "DP-1"
    property string currentResolutionFolder: "4K"
    property string currentThemeFolder: ""

    // Thumbnails made by scripts/wallpapers.sh: ~/.cache/wallpaper-thumbs/<theme>/<file>.jpg
    readonly property string thumbDir: Quickshell.env("HOME") + "/.cache/wallpaper-thumbs/"
    function thumbFor(path) {
        const i = path.lastIndexOf("/themes/")
        return i < 0 ? path : thumbDir + path.slice(i + 8) + ".jpg"
    }

    signal closeRequested()
    signal folderChanged(string folder)
    signal resolutionChanged(string folder)

    // Search: every word typed must appear in the file's name or its theme
    // folder ("tmnt leo" finds tmnt/leonardo-rooftop.png); - _ . count as spaces
    property string query: ""
    function matches(path, q) {
        const words = q.toLowerCase().split(/\s+/).filter(w => w !== "");
        if (words.length === 0) return true;
        const i = path.lastIndexOf("/themes/");
        const hay = (i < 0 ? path.slice(path.lastIndexOf("/") + 1) : path.slice(i + 8))
            .replace(/\.[a-z0-9]+$/i, "").replace(/[\/_.\-]+/g, " ").toLowerCase();
        return words.every(w => hay.includes(w));
    }
    readonly property var filteredWallpapers: {
        const all = root.wallpapers || []
        const needle = "/" + root.currentThemeFolder + "/"
        return all.filter(p => (root.currentThemeFolder === "" || p.includes(needle)) && root.matches(p, root.query))
    }

    // Typing anywhere in the panel goes into the search box
    Keys.onPressed: e => {
        if (e.text !== "" && e.text.trim() !== "" && !(e.modifiers & (Qt.ControlModifier | Qt.AltModifier | Qt.MetaModifier))) {
            searchInput.forceActiveFocus()
            searchInput.insert(searchInput.cursorPosition, e.text)
            e.accepted = true
        }
    }

    implicitWidth: 920
    implicitHeight: 640
    focus: true

    Keys.onEscapePressed: root.closeRequested()
    onVisibleChanged: if (visible) forceActiveFocus()

    function tint(a) { return Qt.rgba(theme.accent.r, theme.accent.g, theme.accent.b, a) }

    Rectangle {
        anchors.fill: parent
        radius: 24
        color: "transparent"
      

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 0
            spacing: 12

            // ── Header ──────────────────────────────────────────────
            RowLayout {
                Layout.fillWidth: true
                spacing: 14

                Rectangle {
                    Layout.preferredWidth: 44
                    Layout.preferredHeight: 44
                    radius: 12
                    color: "transparent"
                    Text {
                        anchors.centerIn: parent
                        text: "󰸉"
                        font.pixelSize: 22
                        font.family: theme.font
                        color: theme.accent
                    }
                }

                ColumnLayout {
                    spacing: 2
                    Text {
                        text: "Wallpapers"
                        font.family: theme.font
                        font.pixelSize: 20
                        font.bold: true
                        color: theme.fg0
                    }
                    Text {
                        text: root.filteredWallpapers.length + (root.filteredWallpapers.length === 1 ? " image" : " images") + " · click one to apply it to " + root.currentMonitor
                        font.family: theme.font
                        font.pixelSize: 13
                        color: theme.fg1
                    }
                }

                Item { Layout.fillWidth: true }

                // Search
                Rectangle {
                    Layout.preferredHeight: 32
                    Layout.preferredWidth: 240
                    radius: 16
                    color: theme.surface
                    border.width: 1
                    border.color: searchInput.activeFocus ? theme.accent : theme.border
                    Text {
                        id: searchIcon
                        anchors { left: parent.left; leftMargin: 12; verticalCenter: parent.verticalCenter }
                        text: "search"
                        color: theme.fg1
                        font { family: "Material Symbols Outlined"; pixelSize: 16 }
                    }
                    TextInput {
                        id: searchInput
                        anchors { left: searchIcon.right; leftMargin: 8; right: parent.right; rightMargin: 12; verticalCenter: parent.verticalCenter }
                        color: theme.fg
                        selectionColor: theme.accent
                        selectedTextColor: theme.bg
                        clip: true
                        font { family: theme.font; pixelSize: 13 }
                        onTextChanged: root.query = text
                        // Escape: clear the search first, then close
                        Keys.onEscapePressed: e => { if (text !== "") { text = ""; e.accepted = true } else root.closeRequested() }
                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            visible: searchInput.text === ""
                            text: "Search"
                            color: theme.fg1
                            opacity: 0.7
                            font: searchInput.font
                        }
                    }
                    MouseArea {
                        anchors.fill: parent
                        z: -1
                        cursorShape: Qt.IBeamCursor
                        onClicked: searchInput.forceActiveFocus()
                    }
                }

                // Resolution / monitor toggle
                Rectangle {
                    id: resPill
                    Layout.preferredHeight: 32
                    Layout.preferredWidth: resRow.implicitWidth + 28
                    radius: 16
                    color: resMouse.containsMouse ? root.tint(0.22) : root.tint(0.12)
                    border.width: 1
                    border.color: theme.accent
                    Behavior on color { ColorAnimation { duration: 120 } }

                    Row {
                        id: resRow
                        anchors.centerIn: parent
                        spacing: 6
                        Text {
                            text: "󰍹"
                            font.pixelSize: 14
                            font.family: theme.font
                            color: theme.accent
                            anchors.verticalCenter: parent.verticalCenter
                        }
                        Text {
                            text: root.currentResolutionFolder === "HD" ? "Portrait" : "Landscape"
                            font.family: theme.font
                            font.pixelSize: 13
                            font.bold: true
                            color: theme.accent
                            anchors.verticalCenter: parent.verticalCenter
                        }
                    }

                    MouseArea {
                        id: resMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            if (root.currentResolutionFolder === "4K") {
                                root.currentResolutionFolder = "HD"
                                root.currentMonitor = "DP-3"
                            } else {
                                root.currentResolutionFolder = "4K"
                                root.currentMonitor = "DP-1"
                            }
                            root.currentThemeFolder = ""
                            root.resolutionChanged(root.currentResolutionFolder)
                        }
                    }
                }

            }

            // ── Theme folder chips ──────────────────────────────────
            Flow {
                Layout.fillWidth: true
                spacing: 8
                visible: (root.themeFolders || []).length > 1

                Repeater {
                    model: {
    const folders = Array.from(root.themeFolders || [])
    folders.sort((a, b) => {
        if (a === "") return -1        // keep "All" first
        if (b === "") return 1
        return a.localeCompare(b, undefined, { sensitivity: "base" })
    })
    return folders
}
                    Rectangle {
                        required property var modelData
                        readonly property bool active: root.currentThemeFolder === modelData

                        height: 32
                        width: chipText.implicitWidth + 28
                        radius: 16
                        color: active ? root.tint(0.22)
                             : chipMouse.containsMouse ? theme.surfaceAlt : theme.surface
                        border.width: 1
                        border.color: active ? theme.accent : theme.border
                        Behavior on color { ColorAnimation { duration: 120 } }

                        Text {
                            id: chipText
                            anchors.centerIn: parent
                            text: modelData === "" ? "All" : modelData
                            font.family: theme.font
                            font.pixelSize: 13
                            font.bold: parent.active
                            color: parent.active ? theme.accent : theme.fg
                        }
                        MouseArea {
                            id: chipMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                root.currentThemeFolder = modelData
                                root.folderChanged(modelData)
                            }
                        }
                    }
                }
            }

            // ── Grid ────────────────────────────────────────────────
            Item {
                Layout.fillWidth: true
                Layout.fillHeight: true

                GridView {
                    id: grid
                    anchors.fill: parent
                    clip: true
                    boundsBehavior: Flickable.StopAtBounds
                    model: root.filteredWallpapers

                    readonly property int columns: Math.max(2, Math.floor(width / 180))
                    cellWidth: Math.floor(width / columns)
                    cellHeight: Math.round(cellWidth * 0.58)

                    delegate: Item {
                        id: cell
                        required property var modelData
                        width: grid.cellWidth
                        height: grid.cellHeight

                        Rectangle {
                            id: tile
                            anchors.fill: parent
                            anchors.margins: 6
                            radius: 12
                            color: theme.surface
                            scale: tileMouse.containsMouse ? 1.03 : 1.0
                            Behavior on scale { NumberAnimation { duration: 120; easing.type: Easing.OutCubic } }

                            Image {
                                id: img
                                anchors.fill: parent
                                // the small cached thumbnail; the full image until it exists
                                property bool full: false
                                source: "file://" + (full ? cell.modelData : root.thumbFor(cell.modelData))
                                onStatusChanged: if (status === Image.Error && !full) full = true
                                fillMode: Image.PreserveAspectCrop
                                asynchronous: true
                                cache: true
                                sourceSize.width: 400
                                visible: false
                            }
                            Rectangle {
                                id: mask
                                anchors.fill: parent
                                radius: 12
                                visible: false
                            }
                            OpacityMask {
                                anchors.fill: parent
                                source: img
                                maskSource: mask
                                opacity: img.status === Image.Ready ? 1 : 0
                                Behavior on opacity { NumberAnimation { duration: 150 } }
                            }

                            // hover border
                            Rectangle {
                                anchors.fill: parent
                                radius: 12
                                color: "transparent"
                                border.width: tileMouse.containsMouse ? 2 : 1
                                border.color: tileMouse.containsMouse ? theme.accent : theme.border
                            }

                            MouseArea {
                                id: tileMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    // Apply the wallpaper, and when it is for the primary monitor
                                    // (DP-1) also repoint the lock screen's current.png at it.
                                    root.applyWallpaper.command = [
                                        "sh", "-c",
                                        'awww img "$1" --outputs "$2" --transition-type any && ' +
                                        '{ [ "$2" != "DP-1" ] || { ln -sf "$1" "$HOME/.config/hypr/background/current.png"; ' +
                                        // remember it as this theme's wallpaper (theme switcher thumbnail + restore)
                                        't=$(cat "$HOME/.config/.current_theme" 2>/dev/null); d="${XDG_STATE_HOME:-$HOME/.local/state}/aneks/theme-wallpapers"; ' +
                                        '[ -z "$t" ] || { mkdir -p "$d" && printf "%s\\n" "$1" > "$d/$t"; }; }; }',
                                        "sh", cell.modelData, root.currentMonitor
                                    ]
                                    root.applyWallpaper.running = true
                                    root.closeRequested()
                                }
                            }
                        }
                    }
                }

                Text {
                    anchors.centerIn: parent
                    visible: root.filteredWallpapers.length === 0
                    text: root.query.trim() !== "" ? "Nothing matches \u201c" + root.query.trim() + "\u201d" : "No wallpapers found"
                    font.family: theme.font
                    font.pixelSize: 14
                    color: theme.textMuted
                    opacity: 0.5
                }
            }

        }
    }
}
