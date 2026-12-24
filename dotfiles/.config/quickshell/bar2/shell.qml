//@ pragma UseQApplication
import QtQuick
import QtQuick.Controls
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import Quickshell.Services.Pipewire
import Quickshell.Io
import Quickshell.Services.Notifications
import Quickshell.Services.Polkit
import Qt5Compat.GraphicalEffects
import QtQuick.Layouts
import QtQuick.Shapes

import "./components" as LocalComponents
import "./components/services" as LocalServices
import "components/buttons" as Buttons
import "./components/system" as SystemModules
import "components/singletons"

PanelWindow {
    id: root

    anchors {
        top: true
        left: true
        right: true
    }

    margins {
        top: 0
    }
    color: "transparent"
    implicitHeight: 900
    exclusiveZone: 50
    WlrLayershell.keyboardFocus: root.timerOsdVisible || root.anyPanelOpenExcept([])
    mask: Region {
        item: clickAwayDismissMask.enabled ? clickAwayDismissMask : island
    }

    // ===========================================================
    // SERVICES (components/services): background data the island shows.
    // Their values are re-exported below under the old root.* names, so
    // components keep using root.cpuTemp, root.archCount and so on.
    // ===========================================================
    LocalServices.NotificationService {
        id: notifService
        onToast: function (n) {
            root.currentNotif = n;
        }
    }
    LocalServices.SystemStats {
        id: systemStats
        fast: detector.activeHover || root.panelVisible || root.systemTabOpen
    }
    LocalServices.UpdatesService {
        id: updatesService
    }
    LocalServices.BarStatus {
        id: barStatus
    }
    LocalComponents.Ipc {
        shell: root
        launcherPanel: launcher
        timer: timerService
    }

    // ===========================================================
    // PERSISTENT BAR STATE: keeps the pin across reloads (e.g. theme changes)
    // ===========================================================
    PersistentProperties {
        id: barState
        reloadableId: "barPinState"

        property bool pinned: false

        onReloaded: {
            if (pinned) {
                detector.isPinned = true;
                detector.activeHover = true;
            }
        }
    }

    // =====================================================
    // POLKIT AGENT
    // =====================================================

    // Audio connection for Bluetooth headphones that reconnect on their own
    LocalComponents.BluetoothAudio {}

    PolkitAgent {
        id: polkitService

        onIsActiveChanged: {
            root.updateAuthVisible = polkitService.isActive;

            if (polkitService.isActive) {
                root.updatesVisible = false;
            }

            if (polkitService.isActive && updateAuthLoader.item && polkitService.flow) {
                updateAuthLoader.item.actionDescription = polkitService.flow.message;
            }
        }
    }

    // =====================================================
    // THEME ENGINE
    // =====================================================

    LocalComponents.ThemeEngine {
        id: themeEngine
    }

    // =====================================================
    // AUTO-DISMISS CLICK AWAY MECHANISM
    // =====================================================
    MouseArea {
        id: clickAwayDismissMask

        anchors.fill: parent

        enabled: root.timerOsdVisible || root.anyPanelOpenExcept(["updateAuthVisible"])

        z: -1

        onClicked: root.closeAllPanels()
    }

    // =====================================================
    // NATIVE SERVICES & TIME MIGRATION
    // =====================================================

    SystemClock {
        id: clock
        precision: SystemClock.Minutes
    }

    property string currentTime: Qt.formatTime(clock.date, "HH:mm")

    // =====================================================
    // CORE SYSTEM MONITORING PROPERTIES
    // =====================================================
    property alias cpuTemp: systemStats.cpuTemp
    property alias cpuUsage: systemStats.cpuUsage
    property alias gpuTemp: systemStats.gpuTemp
    property alias systemUptime: systemStats.systemUptime
    property alias dataUsage: systemStats.dataUsage
    property alias homeUsage: systemStats.homeUsage
    property alias ramUsage: systemStats.ramUsage
    property alias ramTotal: systemStats.ramTotal
    property alias spotifyTrack: barStatus.spotifyTrack
    property alias spotifyArtUrl: barStatus.spotifyArtUrl
    property alias spotifyIcon: barStatus.spotifyIcon
    property bool mediaVisible: false
    property bool volumeVisible: false
    property bool spotifyVisible: false
    property alias spotifyPosition: barStatus.spotifyPosition
    property alias spotifyLength: barStatus.spotifyLength
    property alias spotifyStatus: barStatus.spotifyStatus
    property bool panelVisible: false
    property bool networkVisible: false
    property bool updatesVisible: false
    property bool batteryVisible: false
    property bool clipboardVisible: false
    property bool torrentsVisible: false
    property bool gitVisible: false
    property bool monitorVisible: false
    property bool bluetoothVisible: false
    property bool powerVisible: false
    property bool trayMenuVisible: false
    property var trayMenuItem: null   // tray app whose menu is open
    property alias gitChanges: barStatus.gitChanges   // uncommitted changes in the dotfiles repo
    property alias gitAhead: barStatus.gitAhead       // commits not yet pushed
    property bool dndEnabled: false
    property bool caffeineEnabled: false
    property var currentNotif: null
    property bool themeVisible: false
    property string currentTheme: ""
    property string currentThemeFolder: ""
    property var themeFolders: []
    property var themes: []
    property string osdMode: ""
    property bool osdVisible: root.osdMode !== ""
    property int systemContentWidth: 460
    property bool wallpaperVisible: false
    property var wallpapers: []
    property string currentResolutionFolder: "4K"
    property bool weatherVisible: false
    property bool calendarVisible: false
    property alias isNixOS: updatesService.isNixOS
    property bool mediaLyricsOpen: false

    // Every panel's "open" flag. anyPanelOpenExcept() checks them all,
    // leaving out the ones named; bindings that use it update when any flag
    // changes, like the long `a || b || c ...` lists it replaces.
    readonly property var panelFlags: ["hubVisible", "launcherVisible", "panelVisible", "mediaVisible", "weatherVisible", "themeVisible", "wallpaperVisible", "calendarVisible", "networkVisible", "updatesVisible", "updateAuthVisible", "volumeVisible", "batteryVisible", "clipboardVisible", "torrentsVisible", "gitVisible", "monitorVisible", "bluetoothVisible", "powerVisible", "trayMenuVisible"]
    function anyPanelOpenExcept(except) {
        return panelFlags.some(f => except.indexOf(f) < 0 && root[f]);
    }

    // Hub (tabbed panel opened from the clock)
    property bool hubVisible: false
    property string hubTab: "today"
    readonly property int hubWidth: 940
    readonly property int hubHeight: 612

    // Opening any other panel closes the hub, so buttons don't need to know about it
    readonly property bool otherPanelOpen: anyPanelOpenExcept(["hubVisible", "calendarVisible"])
    onOtherPanelOpenChanged: {
        if (otherPanelOpen)
            hubVisible = false;
    }

    readonly property bool panelTakesOver: anyPanelOpenExcept(["mediaVisible"])

    // Opening any other panel closes the git panel, so other buttons don't need to know about it
    readonly property bool nonGitPanelOpen: anyPanelOpenExcept(["gitVisible"])
    onNonGitPanelOpenChanged: {
        if (nonGitPanelOpen)
            gitVisible = false;
    }

    // Same for the monitor panel: any other panel opening closes it
    readonly property bool nonMonitorPanelOpen: anyPanelOpenExcept(["monitorVisible"])
    onNonMonitorPanelOpenChanged: {
        if (nonMonitorPanelOpen)
            monitorVisible = false;
    }

    readonly property bool systemTabOpen: hubVisible && hubTab === "system"
    onSystemTabOpenChanged: {
        if (systemTabOpen)
            systemStats.refresh();
    }
    property var toast: dynamicToastLoader.item
    property var theme: themeEngine.theme
    property int themeUpdateTrigger: themeEngine.themeUpdateTrigger
    property var notifications: []
    property alias currentWeatherIcon: barStatus.weatherIcon
    property alias currentTemperature: barStatus.temperature
    property string weatherText: "--°C"
    // Timer: logic lives in components/TimerService.qml, the panel in TimerPanel.qml
    readonly property bool timerActive: timerService.active
    property bool timerOsdVisible: false   // the timer panel
    property bool updateAuthVisible: false
    property alias archCount: updatesService.archCount
    property alias aurCount: updatesService.aurCount
    property alias flatpakCount: updatesService.flatpakCount
    property alias archChecked: updatesService.archChecked
    property alias aurChecked: updatesService.aurChecked
    property alias flatpakChecked: updatesService.flatpakChecked
    property alias updatesChecking: updatesService.checking
    readonly property int totalUpdateCount: updatesService.total
    function checkAllUpdates() {
        updatesService.checkAll();
    }
    function updateArch() {
        updatesService.updateArch();
    }
    function updateAur() {
        updatesService.updateAur();
    }
    function updateFlatpak() {
        updatesService.updateFlatpak();
    }

    // Dynamic Island State Controls
    property bool launcherVisible: false
    property string searchText: ""
    property int selectedIndex: 0
    property var apps: []
    property var filteredApps: []
    property var parsedApps: []
    property bool calcMode: false
    property int islandTopMargin: 4
    property int collapsedOpticalOffset: 6
    readonly property int islandStateCollapsed: 0
    readonly property int islandStateExpanded: 1
    readonly property int islandStateClosing: 2

    property int islandState: islandStateCollapsed

    property bool islandExpanded: anyPanelOpenExcept(["hubVisible", "weatherVisible", "themeVisible", "calendarVisible"])

    property bool showHoverModules: detector.activeHover && !anyPanelOpenExcept(["hubVisible", "mediaVisible", "calendarVisible", "updateAuthVisible"])

    property var bar: root
    property var globalClock: clock

    PwObjectTracker {
        objects: [Pipewire.defaultAudioSink]
    }

    // =====================================================
    // ACTIVE CORE UTILITY PROCESSES
    // =====================================================
    // Small processes that components start by name (caffeine toggle,
    // Spotify controls, wallpapers, theme list)
    Process {
        id: caffeineProc
    }
    Process {
        id: spotifyControl
    }
    Process {
        id: wallpaperProc
        stdout: StdioCollector {
            // Theme folders, "@@", then the images (scripts/wallpapers.sh)
            onStreamFinished: {
                const [dirs, files] = text.split("@@");
                root.themeFolders = [""].concat((dirs || "").trim().split("\n").filter(x => x.length > 0));
                root.wallpapers = (files || "").trim().split("\n").filter(path => path.length > 0);
            }
        }
    }
    Process {
        id: applyWallpaper
    }
    Process {
        id: checkCurrent
        command: ["cat", "/home/igor/.config/.current_theme"]
        stdout: StdioCollector {
            onTextChanged: root.currentTheme = text.trim()
        }
    }
    Process {
        id: getThemes
        command: ["sh", "-c", "find -H /home/igor/.config/themes -maxdepth 1 -mindepth 1 -type d ! -name templates -printf '%f\\n' | sort"]
        stdout: StdioCollector {
            onTextChanged: root.themes = text.trim().split("\n").filter(name => name.length > 0)
        }
    }

    Component.onCompleted: scanWallpapers()

    function scanWallpapers() {
        // Theme wallpapers (~/Pictures/Wallpapers/themes/<theme>), landscape
        // ones for DP-1 ("4K") and portrait ones for DP-3 ("HD")
        wallpaperProc.running = false;
        wallpaperProc.command = [Quickshell.env("HOME") + "/.config/quickshell/scripts/wallpapers.sh",
                                 root.currentResolutionFolder === "HD" ? "portrait" : "landscape"];
        wallpaperProc.running = true;
    }

    // Git button: recheck when the git panel closes
    function checkGit() {
        barStatus.checkGit();
    }
    onGitVisibleChanged: if (!gitVisible)
        checkGit()

    // Bar buttons: hovering one keeps the island open (flag: the detector's
    // "<name>Hovered" property); leaving starts the close countdown unless
    // the bar is pinned
    function hoverIn(flag) {
        if (flag)
            detector[flag] = true;
        detector.activeHover = true;
        hoverDebounceTimer.stop();
    }
    function hoverOut(flag) {
        if (flag)
            detector[flag] = false;
        if (!detector.isPinned)
            hoverDebounceTimer.start();
    }

    // Open one panel (closing the rest) or close it if it's open; returns
    // whether it's now open. name: "batteryVisible", "networkVisible", ...
    function togglePanel(name) {
        const open = !root[name];
        closeAllPanels();
        root[name] = open;
        return open;
    }

    // Close every panel (click-away, and the power menu before it opens)
    function closeAllPanels() {
        // every panel but the password prompt, which polkit closes itself
        for (const f of panelFlags)
            if (f !== "updateAuthVisible")
                root[f] = false;
    }

    // ============================================================
    // TIMER
    // ============================================================

    LocalComponents.TimerService {
        id: timerService
    }

    function closeTimerPanel() {
        detector.timerHovered = false;   // see the pill's onClicked
        detector.activeHover = false;
        root.timerOsdVisible = false;
        root.islandState = root.islandStateClosing;
        Qt.callLater(() => root.islandState = root.islandStateCollapsed);
    }

    // =====================================================
    // EVENT-DRIVEN INSTANT PANEL REFRESH HOOK
    // =====================================================
    onPanelVisibleChanged: {
        if (root.panelVisible)
            systemStats.refresh();
    }

    // =====================================================
    // OSD HIDE TIMER
    // =====================================================
    Timer {
        id: capsHideTimer
        interval: 1200
        repeat: false
        onTriggered: {
            if (root.osdMode === "caps") {
                root.islandState = root.islandStateClosing;
                capsCloseTimer.start();
            }
        }
    }
    Timer {
        id: capsCloseTimer
        interval: 300
        repeat: false
        onTriggered: {
            root.osdMode = "";
            root.islandState = root.islandStateCollapsed;
        }
    }
    Timer {
        id: osdHideTimer
        interval: 1500
        repeat: false
        onTriggered: if (root.osdMode === "volume")
            root.osdMode = ""
    }
    Timer {
        id: toastHideTimer
        interval: 5000
        repeat: false
        onTriggered: if (root.osdMode === "toast") {
            root.islandState = root.islandStateClosing;
            toastCloseTimer.start();
        }
    }
    Timer {
        id: toastCloseTimer
        interval: 300
        repeat: false
        onTriggered: {
            root.currentNotif = null;
            root.osdMode = "";
            root.islandState = root.islandStateCollapsed;
        }
    }

    // =====================================================
    // STATIC HOVER & CLICK ZONE
    // =====================================================
    Item {
        id: detector

        anchors {
            top: parent.top
            horizontalCenter: parent.horizontalCenter
            topMargin: 5
        }

        width: Math.max(520, island.width + 20)

        height: root.wallpaperVisible ? 650 : root.weatherVisible ? 650 : root.themeVisible ? 500 : root.networkVisible ? 540 : root.updateAuthVisible ? 300 : root.updatesVisible ? 460 : root.volumeVisible ? 540 : root.launcherVisible || root.panelVisible || root.mediaVisible ? 540 : 42

        // -------------------------------------------------
        // STATE
        // -------------------------------------------------
        property bool isPinned: false
        onIsPinnedChanged: barState.pinned = isPinned
        property bool childHovered: false
        property bool activeHover: false
        property bool volumeHovered: false
        property bool updatesHovered: false
        property bool launcherHovered: false
        property bool themeHovered: false
        property bool networkHovered: false
        property bool spotifyHovered: false
        property bool timerHovered: false
        property bool calendarHovered: false
        property bool authHovered: false
        property bool batteryHovered: false
        property bool clipboardHovered: false
        property bool torrentsHovered: false
        property bool gitHovered: false
        property bool monitorHovered: false

        // -------------------------------------------------
        // PINNED: return to expanded once every panel has closed
        // -------------------------------------------------
        readonly property bool anyPanelOpen: root.anyPanelOpenExcept([])

        onAnyPanelOpenChanged: {
            if (!anyPanelOpen && isPinned) {
                activeHover = true;
                hoverDebounceTimer.stop();
            }
        }

        // -------------------------------------------------
        // EXIT DEBOUNCE - FIXED FOR WORKSPACE HOVER
        // -------------------------------------------------
        Timer {
            id: hoverDebounceTimer

            interval: 200

            onTriggered: {
                if (root.hubVisible || root.calendarVisible || root.updateAuthVisible || root.networkVisible || root.clipboardVisible || root.volumeVisible || root.updatesVisible || root.batteryVisible || root.gitVisible || root.monitorVisible || root.bluetoothVisible || root.powerVisible || root.trayMenuVisible) {
                    if (root.hubVisible || root.calendarVisible || root.updateAuthVisible)
                        detector.activeHover = false;
                    return;
                }
                let workspacesHovered = !!(mainRow.workspaceLoader?.item?.masterWorkspaceMouse?.containsMouse);

                if (!masterHoverHandler.hovered && !workspacesHovered && !detector.volumeHovered && !detector.updatesHovered && !detector.launcherHovered && !detector.themeHovered && !detector.spotifyHovered && !detector.timerHovered && !detector.authHovered && !detector.networkHovered && !detector.batteryHovered && !detector.clipboardHovered && !detector.torrentsHovered && !detector.gitHovered && !detector.monitorHovered && !detector.isPinned) {
                    detector.activeHover = false;
                }
            }
        }

        // -------------------------------------------------
        // KEYBOARD FOCUS
        // -------------------------------------------------
        FocusScope {
            id: globalFocusScope
            anchors.fill: parent

            focus: root.timerOsdVisible || root.anyPanelOpenExcept(["updateAuthVisible"])

            // Closes every panel; used by Escape (both paths below)
            function closeAll() {
                root.hubVisible = false;
                root.launcherVisible = false;
                root.panelVisible = false;
                root.mediaVisible = false;
                root.weatherVisible = false;
                root.themeVisible = false;
                root.wallpaperVisible = false;
                root.calendarVisible = false;
                root.networkVisible = false;
                root.updatesVisible = false;
                root.volumeVisible = false;
                root.batteryVisible = false;
                root.clipboardVisible = false;
                root.torrentsVisible = false;
                root.gitVisible = false;
                root.monitorVisible = false;
                root.bluetoothVisible = false;
                root.powerVisible = false;
                root.trayMenuVisible = false;

                if (root.timerOsdVisible) {
                    detector.timerHovered = false;
                    detector.activeHover = false;
                    root.timerOsdVisible = false;
                    root.islandState = root.islandStateClosing;

                    Qt.callLater(function () {
                        root.islandState = root.islandStateCollapsed;
                    });
                }
            }

            // Escape when focus is inside the scope
            Keys.onEscapePressed: function (event) {
                closeAll();
                event.accepted = true;
            }
        }

        // -------------------------------------------------
        // MASTER HOVER ZONE
        // -------------------------------------------------
        Item {
            id: masterHover

            anchors {
                top: parent.top
                horizontalCenter: parent.horizontalCenter
            }

            width: 760
            height: 80

            HoverHandler {
                id: masterHoverHandler

                onHoveredChanged: {
                    if (root.calendarVisible || root.hubVisible) {
                        detector.activeHover = false;
                        hoverDebounceTimer.stop();
                        return;
                    }

                    if (root.networkVisible) {
                        detector.activeHover = false;
                        hoverDebounceTimer.stop();
                        return;
                    }

                    if (root.torrentsVisible) {
                        detector.activeHover = false;
                        hoverDebounceTimer.stop();
                        return;
                    }

                    if (root.gitVisible) {
                        detector.activeHover = false;
                        hoverDebounceTimer.stop();
                        return;
                    }

                    if (root.monitorVisible) {
                        detector.activeHover = false;
                        hoverDebounceTimer.stop();
                        return;
                    }

                    if (root.bluetoothVisible) {
                        detector.activeHover = false;
                        hoverDebounceTimer.stop();
                        return;
                    }

                    if (root.powerVisible) {
                        detector.activeHover = false;
                        hoverDebounceTimer.stop();
                        return;
                    }

                    if (root.trayMenuVisible) {
                        detector.activeHover = false;
                        hoverDebounceTimer.stop();
                        return;
                    }

                    if (root.volumeVisible) {
                        detector.activeHover = false;
                        hoverDebounceTimer.stop();
                        return;
                    }

                    if (root.clipboardVisible) {
                        detector.activeHover = false;
                        hoverDebounceTimer.stop();
                        return;
                    }

                    if (root.updatesVisible) {
                        detector.activeHover = false;
                        hoverDebounceTimer.stop();
                        return;
                    }

                    if (root.updateAuthVisible) {
                        detector.activeHover = false;
                        hoverDebounceTimer.stop();
                        return;
                    }

                    if (root.batteryVisible) {
                        detector.activeHover = false;
                        hoverDebounceTimer.stop();
                        return;
                    }

                    if (hovered) {
                        detector.activeHover = true;
                        hoverDebounceTimer.stop();
                    } else {
                        hoverDebounceTimer.start();
                    }
                }
            }

            // =====================================================
            // VISUAL ISLAND
            // =====================================================

            Rectangle {
                id: island

                // =================================================
                // BASIC SETUP
                // =================================================

                clip: true
                anchors {
                    horizontalCenter: parent.horizontalCenter
                    top: parent.top
                    topMargin: root.islandTopMargin
                }

                // =====================================================
                // RIGHT CLICK - PIN BAR
                // =====================================================

                MouseArea {
                    id: islandPinMouse

                    anchors.fill: parent
                    acceptedButtons: Qt.RightButton

                    z: -1

                    onClicked: {
                        detector.isPinned = !detector.isPinned;

                        if (detector.isPinned) {
                            detector.activeHover = true;
                            hoverDebounceTimer.stop();
                        } else {
                            hoverDebounceTimer.start();
                        }
                    }
                }

                // =====================================================
                // POLKIT SERVICE ERROR INTERCEPTOR
                // =====================================================
                Connections {
                    target: polkitService.flow
                    enabled: !!polkitService.flow
                    ignoreUnknownSignals: true

                    function onAuthenticationFailed() {
                        if (updateAuthLoader.item) {
                            updateAuthLoader.item.statusText = "Invalid password. Please try again.";
                            updateAuthLoader.item.clearPassword();
                        }
                    }
                }

                // =====================================================
                // PKEXEC AUTH MODULE
                // =====================================================
                Loader {
                    id: updateAuthLoader
                    anchors.fill: parent
                    active: root.updateAuthVisible
                    source: "components/UpdateAuthModule.qml"
                    focus: true
                    visible: active

                    onItemChanged: {
                        if (item) {
                            item.theme = root.theme;

                            if (polkitService.flow) {
                                item.actionDescription = polkitService.flow.message;
                            }

                            Qt.callLater(function () {
                                item.forceInputFocus();
                            });
                        }
                    }

                    Connections {
                        target: updateAuthLoader.item
                        ignoreUnknownSignals: true

                        function onAuthenticated(password) {
                            if (polkitService.flow) {
                                polkitService.flow.submit(password);
                            }
                        }

                        function onCancelled() {
                            if (polkitService.flow) {
                                polkitService.flow.cancelAuthenticationRequest();
                            }
                            root.updateAuthVisible = false;
                        }
                    }
                }

                // =====================================================
                // DYNAMIC ISLAND TOAST OSD
                // =====================================================

                Loader {
                    id: dynamicToastLoader

                    active: true
                    visible: root.osdMode === "toast"

                    anchors.fill: parent

                    sourceComponent: Component {
                        LocalComponents.Toast {
                            theme: root.theme
                            currentNotif: root.currentNotif
                            doNotDisturb: root.dndEnabled
                            spotifyArtUrl: root.spotifyArtUrl
                        }
                    }

                    Connections {
                        target: dynamicToastLoader.item
                        ignoreUnknownSignals: true

                        function onDismiss() {
                            if (root.currentNotif) {
                                let key = String(root.currentNotif.id || (root.currentNotif.summary + root.currentNotif.body));

                                notifService.forget(key);
                            }

                            root.islandState = root.islandStateClosing;

                            toastCloseTimer.start();
                        }

                        function onToastTriggered() {
                            root.hubVisible = false;
                            root.mediaVisible = false;
                            root.panelVisible = false;
                            root.launcherVisible = false;
                            root.weatherVisible = false;
                            root.themeVisible = false;
                            root.wallpaperVisible = false;
                            root.networkVisible = false;
                            root.updatesVisible = false;
                            root.volumeVisible = false;
                            root.batteryVisible = false;
                            root.gitVisible = false;
                            root.monitorVisible = false;
                            root.bluetoothVisible = false;
                            root.powerVisible = false;
                            root.trayMenuVisible = false;
                            root.clipboardVisible = false;

                            root.osdMode = "toast";
                            toastHideTimer.restart();
                        }
                    }
                }

                // =====================================================
                // CAPS LOCK OSD
                // =====================================================

                Loader {
                    id: capsLockOsdLoader
                    active: true
                    visible: root.osdMode === "caps"
                    anchors.fill: parent
                    source: "components/CapsLockOSD.qml"

                    onLoaded: {
                        item.theme = theme;
                        item.osdTriggered.connect(function () {
                            root.osdMode = "caps";
                            capsHideTimer.restart();
                        });
                    }
                }
                // =====================================================
                // VOLUME OSD
                // =====================================================

                Loader {
                    id: volumeOsdLoader
                    active: true
                    visible: root.osdMode === "volume"
                    anchors.fill: parent
                    source: "components/VolumeOSD.qml"

                    onLoaded: {
                        item.theme = theme;
                        item.osdTriggered.connect(function () {
                            root.osdMode = "volume";
                            osdHideTimer.restart();
                        });
                    }
                }
                // =======================================================
                // TIMER PANEL
                // =======================================================

                Loader {
                    id: timerPanelLoader
                    active: root.timerOsdVisible
                    visible: root.timerOsdVisible && item
                    anchors.centerIn: parent
                    sourceComponent: Component {
                        LocalComponents.TimerPanel {
                            theme: root.theme
                            timer: timerService
                        }
                    }

                    width: item ? item.implicitWidth : 0
                    height: item ? item.implicitHeight : 0

                    z: 500

                    Connections {
                        target: timerPanelLoader.item
                        ignoreUnknownSignals: true
                        function onCloseRequested() {
                            root.closeTimerPanel();
                        }
                    }
                }

                // =====================================================
                // THEME SELECTOR
                // =====================================================

                LocalComponents.IslandPanel {
                    open: root.themeVisible
                    Loader {
                        id: themeSelectorLoader
                        anchors.fill: parent
                        active: root.themeVisible
                        sourceComponent: Component {
                            LocalComponents.Themes {
                                theme: root.theme
                                currentTheme: root.currentTheme
                                themeLoader: themeEngine.themeLoader
                                themes: root.themes
                            }
                        }

                        Keys.onEscapePressed: function (event) {
                            globalFocusScope.closeAll();
                            event.accepted = true;
                        }

                        // Same name on both sides, so these stay Bindings (a plain
                        // `checkCurrent: checkCurrent` would point at itself)
                        Binding {
                            target: themeSelectorLoader.item
                            property: "checkCurrent"
                            value: checkCurrent
                            when: themeSelectorLoader.status === Loader.Ready
                        }
                        Binding {
                            target: themeSelectorLoader.item
                            property: "getThemes"
                            value: getThemes
                            when: themeSelectorLoader.status === Loader.Ready
                        }

                        Connections {
                            target: themeSelectorLoader.item
                            ignoreUnknownSignals: true

                            function onThemeSelected(name) {
                                root.currentTheme = name;
                            }
                        }
                    }
                }

                // =====================================================
                // PANELS: each sits in an IslandPanel, which shows it while
                // open and fades it out while a toast / OSD owns the island
                // =====================================================
                LocalComponents.IslandPanel {
                    open: root.updatesVisible
                    margins: 12
                    LocalComponents.UpdatesModule {
                        id: updatesLoader
                        anchors.fill: parent
                        theme: root.theme
                        archCount: root.archCount
                        aurCount: root.aurCount
                        flatpakCount: root.flatpakCount
                        archChecked: root.archChecked
                        aurChecked: root.aurChecked
                        flatpakChecked: root.flatpakChecked
                        checking: root.updatesChecking
                        checkAll: root.checkAllUpdates
                    }
                }

                LocalComponents.IslandPanel {
                    open: root.networkVisible
                    margins: 12
                    LocalComponents.NetworkModule {
                        id: networkLoader
                        anchors.fill: parent
                        theme: root.theme
                    }
                }

                LocalComponents.IslandPanel {
                    open: root.clipboardVisible
                    Loader {
                        id: clipboardLoader
                        anchors.fill: parent
                        active: root.clipboardVisible
                        sourceComponent: Component {
                            LocalComponents.ClipboardHistory {
                                theme: root.theme
                            }
                        }
                    }
                }

                LocalComponents.IslandPanel {
                    open: root.gitVisible
                    LocalComponents.GitModule {
                        id: gitLoader
                        anchors.fill: parent
                        theme: root.theme
                        onRefreshed: root.checkGit()
                        // the message box keeps the keyboard, so Escape bubbles up here, not to globalFocusScope
                        Keys.onEscapePressed: function (event) {
                            globalFocusScope.closeAll();
                            event.accepted = true;
                        }
                    }
                }

                // Monitor brightness etc. (DDC/CI via ddcutil)
                LocalComponents.IslandPanel {
                    open: root.monitorVisible
                    LocalComponents.MonitorModule {
                        id: monitorModule
                        anchors.fill: parent
                        theme: root.theme
                    }
                }

                // Bluetooth (opened over IPC from the hub)
                LocalComponents.IslandPanel {
                    open: root.bluetoothVisible
                    LocalComponents.BluetoothModule {
                        id: bluetoothModule
                        anchors.fill: parent
                        theme: root.theme
                    }
                }

                // Power menu (SUPER+P, no bar button)
                LocalComponents.IslandPanel {
                    open: root.powerVisible
                    LocalComponents.PowerModule {
                        id: powerModule
                        anchors.fill: parent
                        theme: root.theme
                        onCloseRequested: root.powerVisible = false
                    }
                }

                // Tray menu (themed replacement for native tray menus)
                LocalComponents.IslandPanel {
                    open: root.trayMenuVisible
                    LocalComponents.TrayMenu {
                        id: trayMenu
                        anchors.fill: parent
                        theme: root.theme
                        trayItem: root.trayMenuItem
                        onCloseRequested: root.trayMenuVisible = false
                    }
                }

                LocalComponents.IslandPanel {
                    open: root.batteryVisible
                    LocalComponents.BatteryModule {
                        id: batteryLoader
                        anchors.fill: parent
                        theme: root.theme
                    }
                }

                LocalComponents.IslandPanel {
                    open: root.volumeVisible
                    LocalComponents.VolumeModule {
                        id: volumeLoader
                        anchors.fill: parent
                        theme: root.theme
                        volumeButton: mainRow.volumeButton
                    }
                }

                // =====================================================
                // WIDTH
                // =====================================================

                width: root.osdMode === "toast" ? (dynamicToastLoader.item ? dynamicToastLoader.item.implicitWidth : 300) : root.osdMode === "volume" ? 240 : root.osdMode === "caps" ? 210 : root.timerOsdVisible ? 380 : root.hubVisible ? root.hubWidth : root.panelVisible ? 940 : root.launcherVisible ? 530 : root.mediaVisible ? 460 : root.weatherVisible ? 560 : root.calendarVisible ? 440 : root.themeVisible ? 640 : root.wallpaperVisible ? 968 : root.updateAuthVisible ? 540 : root.networkVisible ? 520 : root.updatesVisible ? 480 : root.volumeVisible ? 480 : root.batteryVisible ? 580 : root.clipboardVisible ? 700 : root.torrentsVisible ? 560 : root.gitVisible ? 560 : root.monitorVisible ? 480 : root.bluetoothVisible ? 440 : root.powerVisible ? 380 : root.trayMenuVisible ? 300 : (detector.activeHover || detector.timerHovered || detector.volumeHovered || detector.themeHovered || detector.calendarHovered || detector.networkHovered || detector.authHovered || root.spotifyTrack !== "") ? (topBarHeader.width + 32) : (topBarHeader.width + 20)

                // =================================================
                // HEIGHT
                // =================================================

                height: root.islandState === root.islandStateClosing ? 42 : root.osdMode === "volume" ? 40 : root.osdMode === "caps" ? 60 : root.timerOsdVisible ? 380 : root.osdMode === "toast" ? (dynamicToastLoader.item ? dynamicToastLoader.item.implicitHeight : 80) : root.hubVisible ? root.hubHeight : root.launcherVisible ? 530 : root.mediaVisible ? 235 + (embeddedMediaContent.item ? embeddedMediaContent.item.extraHeight : 0) : root.weatherVisible ? 540 : root.calendarVisible ? 500 : root.themeVisible ? 650 : root.wallpaperVisible ? 680 : root.updateAuthVisible ? 280 : root.networkVisible ? networkLoader.implicitHeight : root.updatesVisible ? 400 : root.batteryVisible ? 400 : root.clipboardVisible ? 520 : root.torrentsVisible ? 480 : root.gitVisible ? 590 : root.monitorVisible ? 500 : root.bluetoothVisible ? 460 : root.powerVisible ? 90 : root.trayMenuVisible ? trayMenu.implicitHeight + 28 : root.volumeVisible ? volumeLoader.requiredHeight : 42

                radius: (root.launcherVisible || root.panelVisible || root.hubVisible) ? 16 : 21

                scale: (detector.activeHover && !root.hubVisible) ? 1.01 : 1.0

                // Frosted glass: light themes need more opacity, or the blurred wallpaper shows through as grey
                readonly property real bgLuminance: 0.2126 * root.theme.bg.r + 0.7152 * root.theme.bg.g + 0.0722 * root.theme.bg.b
                color: Qt.rgba(root.theme.bg.r, root.theme.bg.g, root.theme.bg.b, bgLuminance > 0.5 ? 0.8 : 0.7)

                Connections {
                    target: root
                    function onSpotifyTrackChanged() {
                    }
                }

                // ============================================================
                // ANIMATIONS (Perfect Frame-Rate Synchronization)
                // ============================================================
                Behavior on width {
                    NumberAnimation {
                        duration: 400
                        easing.type: Easing.OutCubic
                    }
                }
                Behavior on height {
                    NumberAnimation {
                        duration: 550
                        easing.type: Easing.OutCubic
                    }
                }
                Behavior on radius {
                    NumberAnimation {
                        duration: 650
                        easing.type: Easing.OutQuad
                    }
                }
                Behavior on scale {
                    NumberAnimation {
                        duration: 250
                        easing.type: Easing.OutCubic
                    }
                }

                // =======================================================
                // Calendar
                // =======================================================
                // =======================================================
                // Hub (tabbed panel)
                // =======================================================
                LocalComponents.IslandPanel {
                    open: root.hubVisible
                    z: 1
                    anchors.fill: undefined
                    anchors {
                        top: topBarHeader.bottom
                        left: parent.left
                        right: parent.right
                        bottom: parent.bottom
                    }
                    LocalComponents.Hub {
                        id: hubModule
                        anchors.fill: parent
                        theme: root.theme
                        notifServer: notifService.server
                        shell: root
                        dndEnabled: root.dndEnabled
                        currentTab: root.hubTab
                        onTabSelected: function (tab) {
                            root.hubTab = tab;
                        }
                        onDndToggleRequested: function (enabled) {
                            root.dndEnabled = enabled;
                        }
                        wallpaperApplier: applyWallpaper
                        mediaControl: spotifyControl
                        cavaValues: mainRow.cavaLevels
                        cavaPlaying: mainRow.cavaPlaying
                        onCloseRequested: root.hubVisible = false
                        onWallpaperResolutionChanged: function (folder) {
                            root.currentResolutionFolder = folder;
                            root.scanWallpapers();
                        }
                    }
                }

                // ============================================================
                // 1. TOP HEADER (DYNAMIC ISLAND CONTENT)
                // ============================================================
                Item {
                    id: topBarHeader

                    anchors {
                        top: parent.top
                        horizontalCenter: parent.horizontalCenter
                    }

                    width: mainRow.width
                    height: root.panelTakesOver ? 0 : 42

                    z: 100

                    // =====================================================
                    // EMBEDDED MEDIA PLAYER
                    // =====================================================

                    Loader {
                        id: embeddedMediaContent

                        active: true
                        visible: root.mediaVisible || root.islandState === root.islandStateClosing
                        // hide while a toast / OSD owns the island
                        opacity: root.osdMode === "" ? 1 : 0
                        enabled: root.osdMode === ""
                        Behavior on opacity {
                            NumberAnimation {
                                duration: 150
                            }
                        }
                        sourceComponent: Component {
                            LocalComponents.MediaPlayer {
                                theme: root.theme
                                track: root.spotifyTrack
                                artUrl: root.spotifyArtUrl
                                position: root.spotifyPosition
                                length: root.spotifyLength
                                status: root.spotifyStatus
                                islandState: root.islandState
                                cavaValues: mainRow.cavaLevels
                                cavaPlaying: mainRow.cavaPlaying
                            }
                        }
                        width: root.mediaVisible ? 440 : 220

                        anchors {
                            top: topBarHeader.bottom
                            horizontalCenter: parent.horizontalCenter
                        }

                        onLoaded: {
                            if (item) {
                                item.anchors.fill = item.parent;
                                item.anchors.margins = 0;
                            }
                        }

                        Connections {
                            target: embeddedMediaContent.item
                            ignoreUnknownSignals: true

                            function onClosingFinished() {
                                root.mediaVisible = false;
                                root.islandState = root.islandStateCollapsed;
                            }
                        }

                        opacity: root.islandState === root.islandStateCollapsed ? 0.0 : 1.0

                        // Same name on both sides, so it stays a Binding
                        Binding {
                            target: embeddedMediaContent.item
                            property: "spotifyControl"
                            value: spotifyControl
                            when: embeddedMediaContent.status === Loader.Ready
                        }
                    }

                    // ============================================================
                    // MAIN ISLAND ROW
                    // WORKSPACES -> CAVA -> LAUNCHER -> CLOCK -> SYSTEM -> SPOTIFY
                    // ============================================================
                    LocalComponents.IslandRow {
                        id: mainRow
                        anchors.centerIn: parent
                        theme: root.theme
                    }
                }

                // ================================================
                // Launcher
                // ================================================
                LocalComponents.IslandPanel {
                    open: root.launcherVisible
                    margins: 0
                    anchors.fill: undefined
                    anchors {
                        top: topBarHeader.bottom
                        left: parent.left
                        right: parent.right
                        bottom: parent.bottom
                    }
                    LocalComponents.Launcher {
                        id: launcher
                        anchors.fill: parent
                        theme: root.theme
                        launcherVisible: root.launcherVisible
                        onCloseRequested: root.launcherVisible = false
                    }
                }
            }
        }
    }
}
