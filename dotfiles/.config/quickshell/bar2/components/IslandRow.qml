// components/IslandRow.qml
// The island's bar row: workspaces, Cava, battery, clipboard, git and theme
// buttons, the clock, timer pill and weather, then monitor, network,
// updates, Spotify, volume and the system tray.
//
// Moved out of shell.qml as is. `root` below is shell.qml's root and the
// other ids (detector, hoverDebounceTimer, globalFocusScope, timerService,
// batteryLoader, ...) are shell.qml's too, found by id like the other
// components do; this file's own root is `row`.
import QtQuick
import Quickshell
import "." as LocalComponents
import "buttons" as Buttons

Row {
    id: row

    // Set by shell.qml
    property var theme

    // What the rest of the shell uses from the row
    readonly property var cavaLevels: cavaWrapper.levels
    readonly property bool cavaPlaying: cavaWrapper.playing
    readonly property alias volumeButton: volumeButton
    readonly property alias workspaceLoader: workspaceLoader

    height: 42
    spacing: 10
    visible: root.osdMode === "" && !root.wallpaperVisible && !root.timerOsdVisible && !root.panelTakesOver

    // ============================
    // LEFT SIDE
    // ============================
    Row {
        id: leftRow

        height: 42
        spacing: 6

        // ========================================================
        // WORKSPACES (HOVER ONLY)
        // ========================================================

        Loader {
            id: workspaceLoader
            active: true
            source: "components/Workspaces.qml"

            visible: detector.activeHover && !root.islandExpanded && !root.weatherVisible && !root.themeVisible

            height: 30
            opacity: visible ? 1 : 0

            anchors.verticalCenter: parent.verticalCenter

            onLoaded: {
                if (item) {
                    item.theme = theme;
                    item.detector = detector;
                }
            }
        }

        // ========================================================
        // CAVA
        // ========================================================

        Item {
            id: cavaWrapper

            // Hidden entirely when not playing, so the Row skips its spacing
            readonly property bool shown: cavaLoader.item && cavaLoader.item.active && !root.islandExpanded && !root.weatherVisible && !root.themeVisible && !root.calendarVisible && !root.hubVisible && !root.updateAuthVisible

            visible: shown
            width: shown ? cavaLoader.width + 8 : 0
            height: 42

            readonly property var levels: cavaLoader.item ? cavaLoader.item.levels : []
            readonly property bool playing: cavaLoader.item ? cavaLoader.item.playing : false

            Loader {
                id: cavaLoader

                active: true
                source: "components/Cava.qml"

                width: cavaWrapper.shown && item ? item.visualWidth : 0
                height: 42

                anchors {
                    verticalCenter: parent.verticalCenter
                    left: parent.left
                    leftMargin: 8
                }

                Behavior on width {
                    NumberAnimation {
                        duration: 250
                    }
                }
            }
        }

        // ========================================================
        // BATTERY BUTTON
        // ========================================================
        Buttons.BatteryButton {
            id: batteryButton
            visible: root.showHoverModules && !root.batteryVisible && !root.mediaVisible
            theme: root.theme
            detector: detector

            // Show the lowest battery of the devices that have reported a level
            batteryPercent: {
                const m = batteryLoader.mousePercent;
                const k = batteryLoader.keyboardPercent;
                if (m > 0 && k > 0)
                    return Math.min(m, k);
                if (m > 0)
                    return m;
                if (k > 0)
                    return k;
                return 1.0;
            }

            onHoverEntered: root.hoverIn("batteryHovered")
            onHoverExited: root.hoverOut("batteryHovered")
            onClicked: root.togglePanel("batteryVisible")
        }

        // ========================================================
        // CLIPBOARD BUTTON
        // ========================================================
        Buttons.ClipboardButton {
            id: clipboardButton
            visible: root.showHoverModules && !root.clipboardVisible && !root.mediaVisible
            theme: root.theme
            detector: detector

            onHoverEntered: root.hoverIn("clipboardHovered")
            onHoverExited: root.hoverOut("clipboardHovered")
            onClicked: root.togglePanel("clipboardVisible")
        }

        // ========================================================
        // GIT BUTTON
        // ========================================================
        Buttons.GitButton {
            id: gitButton
            visible: root.showHoverModules && !root.gitVisible && !root.mediaVisible
            theme: root.theme
            detector: detector
            changes: root.gitChanges
            ahead: root.gitAhead

            onHoverEntered: root.hoverIn("gitHovered")
            onHoverExited: root.hoverOut("gitHovered")
            onClicked: root.togglePanel("gitVisible")
        }

        // ========================================================
        // THEME BUTTON
        // ========================================================

        Buttons.ThemeButton {
            id: themeButton

            visible: root.showHoverModules && !root.mediaVisible
            theme: root.theme
            detector: detector
            osdActive: root.osdMode !== ""
            mediaVisible: root.mediaVisible
            themeVisible: root.themeVisible

            onHoverEntered: root.hoverIn("themeHovered")
            onHoverExited: root.hoverOut("themeHovered")

            onClicked: root.togglePanel("themeVisible")
        }

        // ---------------------------------------------
        // LOAD THEME DATA FIRST
        // ---------------------------------------------

        Component.onCompleted: {
            getThemes.running = true;
            checkCurrent.running = true;
        }

        // ============================
        // CENTER
        // ============================
        Row {
            id: centerRow

            height: 42
            spacing: 6

            // ========================================================
            // CLOCK
            // ========================================================
            LocalComponents.Clock {
                id: clockModule
                theme: root.theme
                visible: root.osdMode === "" && !root.mediaVisible
                anchors.verticalCenter: parent.verticalCenter
                onClicked: {
                    root.spotifyVisible = false;
                    if (root.togglePanel("hubVisible")) {
                        root.hubTab = "today";
                        detector.activeHover = false;
                        detector.childHovered = false;
                    }
                }
            }

            // =======================================================
            // Timer
            // =======================================================

            Loader {
                id: timerLoader
                active: root.timerActive
                sourceComponent: Component {
                    LocalComponents.Timer {
                        theme: root.theme
                        timer: timerService
                    }
                }
                visible: root.timerActive && timerLoader.item
                width: visible && item ? item.implicitWidth : 0
                height: 30
                anchors.verticalCenter: parent.verticalCenter

                Connections {
                    target: timerLoader.item
                    ignoreUnknownSignals: true

                    function onHoveredChanged() {
                        detector.timerHovered = timerLoader.item.hovered;
                        timerLoader.item.hovered ? (detector.activeHover = true, hoverDebounceTimer.stop()) : (!detector.isPinned && hoverDebounceTimer.start());
                    }
                }

                Connections {
                    target: timerLoader.item
                    ignoreUnknownSignals: true

                    function onClicked() {
                        // The bar row hides while the panel is open, so the pill
                        // never sees the mouse leave: clear its hover state here,
                        // or the island stays hover-wide after the panel closes.
                        detector.timerHovered = false;
                        detector.activeHover = false;
                        hoverDebounceTimer.stop();
                        root.timerOsdVisible = true;
                    }
                }
            }
            // =======================================================
            // Weather
            // =======================================================

            LocalComponents.BarWeather {
                id: weather
                theme: root.theme
                visible: root.osdMode === "" && !root.mediaVisible
                icon: root.currentWeatherIcon
                temperature: root.currentTemperature
                anchors.verticalCenter: parent.verticalCenter

                height: 30
            }
        }
        // ============================
        // RIGHT SIDE
        // ============================
        Row {
            id: rightRow
            height: 42
            spacing: 6

            // ========================================================
            // MONITOR BUTTON
            // ========================================================
            Buttons.MonitorButton {
                id: monitorButton
                visible: root.showHoverModules && !root.monitorVisible && !root.mediaVisible
                theme: root.theme
                detector: detector

                onHoverEntered: root.hoverIn("monitorHovered")
                onHoverExited: root.hoverOut("monitorHovered")
                onClicked: root.togglePanel("monitorVisible")
            }

            // ========================================================
            // NETWORK BUTTON
            // ========================================================
            Buttons.NetworkButton {
                id: networkButton
                visible: root.showHoverModules && !root.networkVisible && !root.mediaVisible
                theme: root.theme
                detector: detector

                onHoverEntered: root.hoverIn("networkHovered")
                onHoverExited: root.hoverOut("networkHovered")
                onClicked: root.togglePanel("networkVisible")
            }

            // ========================================================
            // UPDATES
            // ========================================================

            LocalComponents.Updates {
                id: updatesButton

                visible: root.showHoverModules && !root.updatesVisible && !root.mediaVisible

                height: 32
                anchors.verticalCenter: parent.verticalCenter
                updateCount: root.totalUpdateCount
                theme: root.theme

                // ----------------------------------------------------
                // HOVER
                // ----------------------------------------------------

                onHoverEntered: root.hoverIn("updatesHovered")
                onHoverExited: root.hoverOut("updatesHovered")

                // ----------------------------------------------------
                // CLICK
                // ----------------------------------------------------

                onClicked: {
                    root.updateAuthVisible = false;
                    if (root.togglePanel("updatesVisible")) {
                        detector.activeHover = false;
                        hoverDebounceTimer.stop();

                        Qt.callLater(function () {
                            globalFocusScope.forceActiveFocus();
                        });
                    } else {
                        detector.activeHover = false;
                        detector.updatesHovered = false;
                    }
                }
            }
            // ========================================================
            // VOLUME HOVER BRIDGE
            // ========================================================
            Connections {
                target: volumeButton
                function onHoveredChanged() {
                    detector.volumeHovered = volumeButton.hovered;
                }
            }
            Connections {
                target: updatesButton
                function onHoveredChanged() {
                    detector.updatesHovered = updatesButton.hovered;
                    if (updatesButton.hovered) {
                        detector.activeHover = true;
                        hoverDebounceTimer.stop();
                    } else if (!detector.isPinned) {
                        hoverDebounceTimer.start();
                    }
                }
            }

            // ========================================================
            // SPOTIFY
            // ========================================================

            Loader {
                id: spotifyLoader
                active: true
                sourceComponent: Component {
                    LocalComponents.Spotify {
                        theme: root.theme
                        track: root.spotifyTrack
                        icon: root.spotifyIcon
                        artUrl: root.spotifyArtUrl
                    }
                }
                visible: root.spotifyTrack !== "" && !root.anyPanelOpenExcept(["mediaVisible", "wallpaperVisible"])

                width: visible && item ? item.implicitWidth : 0
                height: 42
                anchors.verticalCenter: parent.verticalCenter

                Behavior on width {
                    NumberAnimation {
                        duration: 250
                    }
                }

                // Same name on both sides, so it stays a Binding
                Binding {
                    target: spotifyLoader.item
                    property: "spotifyControl"
                    value: spotifyControl
                    when: spotifyLoader.status === Loader.Ready
                }

                Connections {
                    target: spotifyLoader.item
                    ignoreUnknownSignals: true

                    function onClicked() {
                        root.launcherVisible = false;
                        root.panelVisible = false;
                        root.themeVisible = false;
                        root.weatherVisible = false;
                        !root.mediaVisible ? (root.mediaVisible = true, root.islandState = root.islandStateExpanded) : root.islandState = root.islandStateClosing;
                    }
                    function onHoveredChanged() {
                        detector.spotifyHovered = spotifyLoader.item.hovered;
                        spotifyLoader.item.hovered ? hoverDebounceTimer.stop() : (!detector.isPinned && hoverDebounceTimer.start());
                    }
                }
            }

            // ========================================================
            // VOLUME BUTTON
            // ========================================================

            LocalComponents.Volume {
                id: volumeButton
                visible: root.showHoverModules && !root.volumeVisible && !root.mediaVisible
                height: 30
                anchors.verticalCenter: parent.verticalCenter
                theme: root.theme

                onClicked: {
                    if (root.togglePanel("volumeVisible")) {
                        detector.activeHover = false;
                        hoverDebounceTimer.stop();
                        Qt.callLater(function () {
                            globalFocusScope.forceActiveFocus();
                        });
                    } else {
                        detector.activeHover = false;
                        detector.volumeHovered = false;
                    }
                }
            }

            // ========================================================
            // SYSTEM TRAY (HOVER / EXPANDED ISLAND ONLY)
            // ========================================================

            Loader {
                id: systemTrayLoader
                active: true
                source: "components/SystemTray.qml"
                visible: item && item.implicitWidth > 0 && detector.activeHover && !root.islandExpanded && !root.weatherVisible && !root.launcherVisible && !root.panelVisible && !root.themeVisible

                width: visible && item ? item.implicitWidth : 0
                height: 30
                anchors.verticalCenter: parent.verticalCenter
                onLoaded: {
                    item.theme = theme;
                }

                Connections {
                    target: systemTrayLoader.item
                    function onMenuRequested(item) {
                        root.trayMenuItem = item;
                        root.trayMenuVisible = true;
                    }
                }

                Behavior on width {
                    NumberAnimation {
                        duration: 250
                        easing.type: Easing.OutCubic
                    }
                }
            }
        }
    }
}
