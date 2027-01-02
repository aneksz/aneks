// CardMorph.qml
// Cards that grow out of the bar. The card is drawn in the bar's colour,
// joined to it with curved corners, and expands out of the bar from the icon
// it belongs to (sideways from the side bar, downwards from the top bar), so
// the bar itself seems to morph into the card.
//
//   Hover an icon  → its card grows out after a short delay and shrinks back
//                    when the pointer leaves both the icon and the card.
//   Click an icon  → the card is pinned: it stays until you click the icon
//                    again, click anywhere else, or press Esc.
import QtQuick
import QtQuick.Shapes
import Quickshell
import "cards"
import "cards/ported"

Item {
    id: root

    property var theme
    property var stats
    property var network
    property var media
    property var weather
    property var notifications
    property var toggles
    property var barSettings             // the Bar tab's settings
    readonly property real bgOpacity: barSettings ? barSettings.bgOpacity : 1
    property var repo                    // services/Repo.qml (git + update counts)
    property var timer                   // services/TimerService.qml
    property var capture                 // services/Capture.qml
    property var polkit: null            // Bar's PolkitAgent, while it asks for a password
    property Item petPanel: null         // the cat's card content (meow/src/omarchy/KeyboardPanel.qml)
    property Item barRect                // the bar's background, for colour and bounds
    property string edge: "left"         // which edge the bar is on: "left", "right", "top" or "bottom"
    readonly property bool horizontal: edge === "top" || edge === "bottom"
    readonly property bool farSide: edge === "right" || edge === "bottom"   // cards grow left / up out of the bar
    // where the bar's window starts on screen (CardWindow): not the top-left
    // on the right or bottom edge, so icon positions are shifted by it
    property real barOriginX: 0
    property real barOriginY: 0

    // ── State ───────────────────────────────────────────────────
    property string kind: ""             // "calendar", "weather", "system", "media", "network", "bluetooth", "volume", "control"
    property Item target: null           // bar icon the card grows from
    property bool pinned: false
    readonly property bool open: kind !== ""
    readonly property bool cardHovered: hover.hovered

    // Last card shown, kept while the card shrinks away
    property string shownKind: ""

    property string pendingKind: ""
    property Item pendingTarget: null

    signal pinnedOpened()                // Bar gives the window keyboard focus

    // `tray` (optional): the SystemTrayItem whose menu the "tray" card shows
    property var trayItem: null
    property var pendingTray: null
    // "workspace" card: which workspace it shows (passed where tray goes)
    property int previewWs: -1

    function hoverIn(k, item, tray) {
        closeTimer.stop();
        if (pinned || (kind === k && target === item))
            return;
        pendingKind = k;
        pendingTarget = item;
        pendingTray = tray ?? null;
        // Already showing one: switch straight away. (Not via openTimer: its
        // "still hovered?" check can run before a tray icon's `hovered` has
        // caught up, which left the card on the previous app.)
        if (open) {
            openTimer.stop();
            show(k, item, false, tray);
        } else {
            openTimer.restart();
        }
    }

    // `item`: the icon the pointer left. Leaving an icon that isn't the one
    // showing (or about to show) is ignored: moving from one icon to the next
    // can report "entered the next" before "left the last", and that late
    // exit used to close the new card.
    function hoverOut(item) {
        if (item && item !== target && item !== pendingTarget)
            return;
        openTimer.stop();
        if (!pinned)
            closeTimer.restart();
    }

    // Is the pointer on this icon right now? (bar cells, clock, media and
    // tray icons all have `hovered`)
    function isHovered(item) { return !!(item && item.hovered); }

    function toggle(k, item, tray) {
        openTimer.stop();
        closeTimer.stop();
        if (pinned && kind === k && (k !== "tray" || trayItem === tray)) {
            close();
            return;
        }
        show(k, item, true, tray);
    }

    // True while one card turns into another (no fade-out/fade-in between)
    property bool switching: false
    Timer { id: switchTimer; interval: 300; onTriggered: root.switching = false }

    function show(k, item, pin, tray) {
        if (open && k !== kind) {
            switching = true;
            switchTimer.restart();
        }
        // Tray: moving to another app's icon rebuilds the menu from scratch.
        // A menu is fetched from the app when it opens, so reusing the open one
        // could keep showing the previous app's items (or none).
        if (k === "tray" && shownKind === "tray" && tray !== undefined && tray !== trayItem)
            shownKind = "";
        if (k === "workspace")
            previewWs = tray;
        else if (tray !== undefined)
            trayItem = tray;
        target = item;
        measure();
        kind = k;
        shownKind = k;
        pinned = pin;
        if (pin)
            pinnedOpened();
    }

    // The control centre, opened on a given tab. Clicking another icon for
    // it while it's open just switches tab.
    property string controlTab: "home"
    function openControl(tab, item) {
        if (pinned && kind === "control" && loader.item && loader.item.tab !== tab) {
            loader.item.tab = tab;
            controlTab = tab;
            return;
        }
        controlTab = tab;
        toggle("control", item);
    }

    // ── Pop-ups (volume, Caps Lock) ─────────────────────────────
    // A quick card that shrinks back by itself. Skipped while a pinned card
    // is open, or while a real card is showing, so they never interrupt.
    property var osd: ({ icon: "", label: "", level: -1, lit: true })
    readonly property bool showingOsd: kind === "osd" || kind === "nowplaying"

    // k: which card ("osd" by default; "nowplaying" for song changes)
    function flash(item, data, ms, k) {
        const want = k || "osd";
        if (pinned || (open && !showingOsd))
            return;
        osd = data;
        if (kind !== want || target !== item)
            show(want, item, false);
        osdTimer.interval = ms || 1400;
        osdTimer.restart();
    }

    Timer {
        id: osdTimer
        onTriggered: if (root.showingOsd && !root.cardHovered) root.close()
    }

    function close() {
        // Closing the password card (Esc, click away) cancels the request
        if (kind === "auth" && polkit && polkit.flow)
            polkit.flow.cancelAuthenticationRequest();
        kind = "";
        pinned = false;
    }

    Timer {
        id: openTimer
        interval: 200
        // pointer already gone from the icon: don't open
        onTriggered: if (root.isHovered(root.pendingTarget)) root.show(root.pendingKind, root.pendingTarget, false, root.pendingTray)
    }
    Timer {
        id: closeTimer
        interval: 320
        // Never close under the pointer: not while it's on the card or on the
        // icon the card belongs to, whatever order the hover events came in
        onTriggered: if (!root.cardHovered && !root.pinned && !root.isHovered(root.target)) root.close()
    }

    // ── Geometry ────────────────────────────────────────────────
    readonly property real fillet: 16                     // curve where card meets bar
    // Material 3 expressive spatial curve (as in Caelestia's tokens.hpp)
    readonly property var expressiveCurve: [0.38, 1.21, 0.22, 1, 1, 1]
    // How far the card has grown out of the bar (0 → closed), for fading content in
    readonly property real grown: horizontal ? (fullH > 0 ? blob.height / fullH : 0)
                                             : (fullW > 0 ? blob.width / fullW : 0)
    readonly property real contentW: loader.item ? loader.width : 0
    readonly property real contentH: loader.item ? loader.height : 0
    readonly property real fullW: contentW + 40
    readonly property real fullH: contentH + 36

    // The card stays put at its icon: icons in the top half of the bar grow
    // the card downwards from the icon's top edge, icons in the bottom half
    // grow it upwards from the icon's bottom edge. It never leaves the bar.
    // Keep clear of the bar's rounded ends: its corner curve, then a straight
    // stretch, then the curve into the card, so the join always flows
    readonly property real barRadius: barRect ? barRect.radius : 16
    readonly property real minY: barRect ? barRect.y + barRadius + fillet : 0
    readonly property real maxY: barRect ? barRect.y + barRect.height - barRadius - fillet : height
    readonly property real minX: barRect ? barRect.x + barRadius + fillet : 0
    readonly property real maxX: barRect ? barRect.x + barRect.width - barRadius - fillet : width
    readonly property real barTop: barRect ? barRect.y : 0
    readonly property real barBottom: barRect ? barRect.y + barRect.height : height
    property real targetTop: 0
    property real targetBottom: 0
    property real targetLeft: 0
    property real targetRight: 0
    property bool growUp: false          // side bar: card grows up from the icon
    property bool growLeft: false        // top bar: card grows left from the icon
    // A long cell (media, window title): the card is centred on it instead
    readonly property bool centred: target !== null
        && (horizontal ? targetRight - targetLeft > 120 : targetBottom - targetTop > 80)

    function measure() {
        if (!target)
            return;
        // The icon sits in the bar's window and this in CardWindow; both
        // start at the screen's top-left, so window coordinates line up
        const w = target.mapToItem(null, 0, 0);
        const p = Qt.point(w.x + barOriginX, w.y + barOriginY);
        targetTop = p.y;
        targetBottom = targetTop + target.height;
        targetLeft = p.x;
        targetRight = targetLeft + target.width;
        growUp = (targetTop + targetBottom) / 2 > (minY + maxY) / 2;
        growLeft = (targetLeft + targetRight) / 2 > (minX + maxX) / 2;
    }
    onTargetChanged: measure()

    // ── The card ────────────────────────────────────────────────
    Item {
        id: blob
        // Tuck 4px under the bar's edge: at fractional scaling a 1px overlap
        // can round to a hairline gap between the two windows.
        // Side bar: grows sideways, keeps to the icon's height.
        // Top bar: grows downwards, keeps to the icon's width.
        // Long cells (media, window title) get their card centred on them
        // rather than lined up with one end
        x: !root.horizontal ? (!root.barRect ? 0 : root.farSide ? root.barRect.x - width + 4 : root.barRect.x + root.barRect.width - 4)
         : root.centred ? Math.min(Math.max(root.minX, (root.targetLeft + root.targetRight - width) / 2), root.maxX - width)
         : root.growLeft ? Math.max(root.minX, Math.min(root.maxX, root.targetRight) - width)
                         : Math.min(Math.max(root.minX, root.targetLeft), root.maxX - width)
        y: root.horizontal ? (!root.barRect ? 0 : root.farSide ? root.barRect.y - height + 4 : root.barRect.y + root.barRect.height - 4)
         : root.centred ? Math.min(Math.max(root.minY, (root.targetTop + root.targetBottom - height) / 2), root.maxY - height)
         : root.growUp ? Math.max(root.minY, Math.min(root.maxY, root.targetBottom) - height)
                       : Math.min(Math.max(root.minY, root.targetTop), root.maxY - height)
        width: root.open ? root.fullW : root.horizontal ? (root.target ? root.target.width : 40) : 0
        height: root.open ? root.fullH : root.horizontal ? 0 : (root.target ? root.target.height : 40)
        visible: root.horizontal ? height > 1 : width > 1
        clip: true

        // Opening (and switching cards): Caelestia's Material 3 "expressive
        // default spatial" curve, 500 ms. It grows a touch past its size and
        // settles back, like a soft spring.
        // Closing: slower and eased at both ends, so it doesn't snap shut.
        Behavior on width { NumberAnimation { duration: root.open ? 500 : 420; easing.type: root.open ? Easing.BezierSpline : Easing.InOutCubic; easing.bezierCurve: root.expressiveCurve } }
        Behavior on height { NumberAnimation { duration: root.open ? 500 : 420; easing.type: root.open ? Easing.BezierSpline : Easing.InOutCubic; easing.bezierCurve: root.expressiveCurve } }

        onWidthChanged: if (!root.horizontal && width <= 1 && !root.open) root.shownKind = ""
        onHeightChanged: if (root.horizontal && height <= 1 && !root.open) root.shownKind = ""


        HoverHandler {
            id: hover
            onHoveredChanged: hovered ? closeTimer.stop() : root.hoverOut()
        }

        FocusScope {
            id: keys
            anchors.fill: parent
            focus: root.pinned
            Keys.onEscapePressed: root.close()

            Loader {
                id: loader
                focus: true                  // pass keyboard focus to the card (launcher, git, clipboard)
                // on the right / bottom bar, pinned to the card's far side so the
                // content stays put while the card grows out towards it
                x: root.edge === "right" ? parent.width - width - 18 : 22
                y: root.edge === "bottom" ? parent.height - height - 18 : 18
                // Fade the content in once the card has mostly grown
                // Fade in once the card has mostly grown; when switching from
                // one card to another it's already open, so show it right away
                opacity: root.open && (root.grown > 0.7 || root.switching) ? 1 : 0
                Behavior on opacity { NumberAnimation { duration: root.open ? 140 : 200 } }
                sourceComponent: ({
                    calendar: calendarCard, weather: weatherCard, system: systemCard, media: mediaCard,
                    network: networkCard, bluetooth: bluetoothCard, volume: volumeCard,
                    control: controlCentre, git: gitPanel, updates: updatesPanel,
                    battery: batteryPanel,
                    launcher: launcherCard, osd: osdCard, nowplaying: nowPlayingCard, tray: trayCard, power: powerPanel, timer: timerPanel, auth: authPanel,
                    pet: petCard, workspace: workspaceCard, capture: captureCard
                })[root.shownKind] ?? null
            }
        }

    }

    // The card's shape: body plus the curves into the bar, drawn under the
    // content. It follows the bar's background opacity (Bar tab), drawn as
    // one layer so the overlapping pieces don't show as darker stripes, and
    // while see-through it meets the bar edge to edge instead of tucking under.
    Item {
        id: shell
        // just the card and its curves (a small layer, not the whole screen)
        readonly property real pad: root.fillet + 2
        x: blob.x - pad
        y: blob.y - pad
        width: blob.width + pad * 2
        height: blob.height + pad * 2
        z: -1
        visible: blob.visible
        opacity: root.bgOpacity
        layer.enabled: opacity < 1
        // see-through: start exactly at the bar's edge (any overlap doubles
        // up as a darker line); solid: tuck 4px under it as before
        readonly property real tuck: opacity < 1 ? 4 : 0
        // (the bar's side: the card's left on the left bar, its right on the
        // right bar, its top on the top bar, its bottom on the bottom bar)
        readonly property real bx: blob.x + (root.edge === "left" ? tuck : 0)
        readonly property real by: blob.y + (root.edge === "top" ? tuck : 0)
        readonly property real bw: Math.max(0, blob.width - (root.horizontal ? 0 : tuck))
        readonly property real bh: Math.max(0, blob.height - (root.horizontal ? tuck : 0))

        Item {
            x: -shell.x
            y: -shell.y
            // children placed in the morph's coordinates

            // Body: rounded away from the bar, square where it joins the bar
            Rectangle {
                x: shell.bx
                y: shell.by
                width: shell.bw
                height: shell.bh
                radius: 18
                color: root.theme.bg
            }
            // square on the bar's side
            Rectangle {
                width: root.horizontal ? shell.bw : Math.min(shell.bw, 20)
                height: root.horizontal ? Math.min(shell.bh, 20) : shell.bh
                x: root.edge === "right" ? shell.bx + shell.bw - width : shell.bx
                y: root.edge === "bottom" ? shell.by + shell.bh - height : shell.by
                color: root.theme.bg
            }

            // Concave curves either side of the join, so the card flows out of the bar
            // (above and below it on the side bar, left and right of it on the top bar)
            // (on the right / bottom bar the same curves, turned to face it)
            Fillet {
                flip: root.horizontal && !root.farSide
                mirror: root.horizontal || root.farSide
                r: Math.min(root.fillet, root.horizontal ? blob.height : blob.width)
                fill: root.theme.bg
                visible: blob.visible
                // start at the bar's edge (1px overlap), so the curve meets it smoothly
                x: root.horizontal ? blob.x - r + 1
                 : root.farSide ? blob.x + blob.width - r - Math.max(3, shell.tuck) : blob.x + Math.max(3, shell.tuck)
                y: !root.horizontal ? blob.y - r + 1
                 : root.farSide ? blob.y + blob.height - r - Math.max(3, shell.tuck) : blob.y + Math.max(3, shell.tuck)
            }
            Fillet {
                flip: !root.horizontal || !root.farSide
                mirror: !root.horizontal && root.farSide
                r: Math.min(root.fillet, root.horizontal ? blob.height : blob.width)
                fill: root.theme.bg
                visible: blob.visible
                x: root.horizontal ? blob.x + blob.width - 1
                 : root.farSide ? blob.x + blob.width - r - Math.max(3, shell.tuck) : blob.x + Math.max(3, shell.tuck)
                y: !root.horizontal ? blob.y + blob.height - 1
                 : root.farSide ? blob.y + blob.height - r - Math.max(3, shell.tuck) : blob.y + Math.max(3, shell.tuck)
            }
        }
    }

    // ── Cards ───────────────────────────────────────────────────
    Component { id: calendarCard; CalendarCard { theme: root.theme; pinned: root.pinned } }
    Component { id: weatherCard; WeatherCard { theme: root.theme; weather: root.weather } }
    Component { id: systemCard; SystemCard { theme: root.theme; stats: root.stats } }
    Component { id: mediaCard; MediaCard { theme: root.theme; media: root.media } }
    Component { id: networkCard; NetworkModule { theme: root.theme } }
    Component { id: bluetoothCard; BluetoothCard { theme: root.theme } }
    Component { id: volumeCard; VolumeCard { theme: root.theme } }

    Component { id: nowPlayingCard; NowPlayingCard { theme: root.theme; media: root.media } }
    Component { id: osdCard; OsdCard { theme: root.theme; icon: root.osd.icon; label: root.osd.label; level: root.osd.level; lit: root.osd.lit } }
    // A tray app's own menu, drawn in the theme (bar2's TrayMenu)
    Component {
        id: trayCard
        Item {
            implicitWidth: 300
            implicitHeight: trayMenu.implicitHeight
            TrayMenu {
                id: trayMenu
                anchors.fill: parent
                theme: root.theme
                trayItem: root.trayItem
                onCloseRequested: root.close()
            }
        }
    }
    Component {
        id: captureCard
        CaptureCard { theme: root.theme; capture: root.capture; onCloseRequested: root.close() }
    }
    Component {
        id: workspaceCard
        WorkspacePreview { theme: root.theme; wsId: root.previewWs; onDone: root.close() }
    }
    Component { id: launcherCard; LauncherCard { theme: root.theme; onDone: root.close() } }

    // ── Panels ported from bar2 (cards/ported) ──────────────────
    // They fill whatever box they're given, so each gets bar2's size for it.
    Component {
        id: gitPanel
        Item {
            implicitWidth: 520; implicitHeight: 560
            GitModule {
                anchors.fill: parent
                theme: root.theme
                onRefreshed: root.repo.checkGit()
            }
        }
    }
    Component {
        id: updatesPanel
        Item {
            id: upd
            readonly property bool reboot: root.repo.rebootNeeded
            // "kernel 7.3.8 → 7.3.9 · NVIDIA 615.10 → 615.20"
            readonly property string why: root.repo.rebootReasons.map(r =>
                r.what === "kernel" ? "kernel " + r.from + " → " + r.to
                : r.what === "nvidia" ? "NVIDIA " + r.from + " → " + r.to
                : "new kernel modules").join(" · ")
            property bool asking: false
            implicitWidth: 450; implicitHeight: 380 + (reboot ? 70 : 0)

            // A rebuild changed the kernel or the NVIDIA driver: reboot to finish
            Rectangle {
                id: rebootBanner
                visible: upd.reboot
                width: parent.width
                height: 58
                radius: 14
                color: Qt.rgba(root.theme.warning.r, root.theme.warning.g, root.theme.warning.b, 0.14)
                border.width: 1
                border.color: Qt.rgba(root.theme.warning.r, root.theme.warning.g, root.theme.warning.b, 0.35)
                Row {
                    anchors { left: parent.left; leftMargin: 14; verticalCenter: parent.verticalCenter }
                    spacing: 12
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: "restart_alt"
                        color: root.theme.warning
                        font { family: "Material Symbols Outlined"; pixelSize: 22 }
                    }
                    Column {
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 2
                        Text {
                            text: "Restart to finish updating"
                            color: root.theme.fg
                            font { family: root.theme.font; pixelSize: 13; weight: Font.DemiBold }
                        }
                        Text {
                            width: rebootBanner.width - 200
                            text: upd.why
                            color: root.theme.fg1
                            elide: Text.ElideRight
                            font { family: root.theme.font; pixelSize: 11 }
                        }
                    }
                }
                // first click asks, second restarts
                Rectangle {
                    anchors { right: parent.right; rightMargin: 12; verticalCenter: parent.verticalCenter }
                    implicitWidth: restartText.implicitWidth + 28
                    implicitHeight: 32
                    radius: 16
                    color: upd.asking ? root.theme.error : root.theme.warning
                    Behavior on color { ColorAnimation { duration: 120 } }
                    Text {
                        id: restartText
                        anchors.centerIn: parent
                        text: upd.asking ? "Restart now?" : "Restart"
                        color: root.theme.bg
                        font { family: root.theme.font; pixelSize: 12; weight: Font.DemiBold }
                    }
                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            if (!upd.asking) { upd.asking = true; askReset.restart(); return; }
                            Quickshell.execDetached(["systemctl", "reboot"]);
                        }
                    }
                    Timer { id: askReset; interval: 4000; onTriggered: upd.asking = false }
                }
            }

            UpdatesModule {
                anchors {
                    left: parent.left
                    right: parent.right
                    bottom: parent.bottom
                    top: upd.reboot ? rebootBanner.bottom : parent.top
                    topMargin: upd.reboot ? 12 : 0
                }
                theme: root.theme
                checkAll: root.repo.checkUpdates
                onClosePanel: root.close()
                onUpdatesFinished: root.repo.checkUpdates()
            }
        }
    }
    Component {
        id: batteryPanel
        Item {
            implicitWidth: 540; implicitHeight: 370
            BatteryModule { anchors.fill: parent; theme: root.theme; notify: false }
        }
    }
    // The cat's pet card (Meowarchy, meow/): her own card content, borrowed
    // from the cat while this is open and handed back when it closes
    Component {
        id: petCard
        Item {
            id: pet
            readonly property Item panel: root.petPanel
            implicitWidth: panel ? panel.contentWidth : 0
            implicitHeight: panel ? panel.contentHeight : 0
            property Item borrowed: null
            function take() {
                if (!panel || borrowed === panel.body)
                    return;
                borrowed = panel.body;
                borrowed.parent = pet;
                borrowed.x = 0;
                borrowed.y = 0;
                if (panel.focusTarget)
                    Qt.callLater(() => { if (pet.panel && pet.panel.focusTarget) pet.panel.focusTarget.forceActiveFocus(); });
            }
            onPanelChanged: take()
            Component.onCompleted: take()
            Component.onDestruction: if (borrowed && panel) borrowed.parent = panel
        }
    }
    // bar2's timer panel: set, run, pause, snooze
    Component {
        id: timerPanel
        TimerPanel {
            theme: root.theme
            timer: root.timer
            onCloseRequested: root.close()
        }
    }
    // bar2's password prompt for polkit / pkexec
    Component {
        id: authPanel
        Item {
            implicitWidth: 420
            implicitHeight: 262
            clip: true
            UpdateAuthModule {
                id: auth
                // bar2's layout starts 42px down (room for the island's top);
                // the card has its own padding, so shift it up
                y: -24
                width: parent.width
                height: parent.height + 24
                theme: root.theme
                actionDescription: root.polkit && root.polkit.flow ? root.polkit.flow.message : ""
                onAuthenticated: password => { if (root.polkit && root.polkit.flow) root.polkit.flow.submit(password); }
                onCancelled: root.close()
                Component.onCompleted: Qt.callLater(() => auth.forceInputFocus())
            }
            Connections {
                target: root.polkit ? root.polkit.flow : null
                ignoreUnknownSignals: true
                function onAuthenticationFailed() {
                    auth.statusText = "Invalid password. Please try again.";
                    auth.clearPassword();
                }
            }
        }
    }
    // bar2's power menu (Lock / Suspend / Log out / Reboot / Power off)
    Component {
        id: powerPanel
        // A narrow column of buttons beside the bar (vertical: false for
        // bar2's row with the action name under it; that one pads itself for
        // the island, so it's trimmed 8px each side and 18px top and bottom)
        Item {
            implicitWidth: power.vertical ? power.implicitWidth : power.implicitWidth - 16
            implicitHeight: power.vertical ? power.implicitHeight : power.implicitHeight - 36
            PowerModule {
                id: power
                vertical: true
                anchors.centerIn: parent
                width: implicitWidth
                height: implicitHeight
                theme: root.theme
                onCloseRequested: root.close()
            }
        }
    }
    Component {
        id: controlCentre
        ControlCentre {
            theme: root.theme
            stats: root.stats
            network: root.network
            media: root.media
            weather: root.weather
            notifications: root.notifications
            toggles: root.toggles
            barSettings: root.barSettings
            tab: root.controlTab
            edge: root.edge
            onOpenCard: k => root.show(k, root.target, true)
            onCloseRequested: root.close()
        }
    }

    // For the window's input mask: the card plus its curves
    readonly property Item region: blob
}
