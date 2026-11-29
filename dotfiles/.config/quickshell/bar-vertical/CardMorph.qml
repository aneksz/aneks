// CardMorph.qml
// Cards that grow out of the bar. The card is drawn in the bar's colour,
// joined to it with curved corners, and expands sideways from the icon it
// belongs to, so the bar itself seems to morph into the card.
//
//   Hover an icon  → its card grows out after a short delay and shrinks back
//                    when the pointer leaves both the icon and the card.
//   Click an icon  → the card is pinned: it stays until you click the icon
//                    again, click anywhere else, or press Esc.
import QtQuick
import QtQuick.Shapes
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
    property var repo                    // services/Repo.qml (git + update counts)
    property var timer                   // services/TimerService.qml
    property Item barRect                // the bar's background, for colour and bounds

    // ── State ───────────────────────────────────────────────────
    property string kind: ""             // "calendar", "system", "media", "network", "bluetooth", "volume", "control"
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

    function hoverIn(k, item, tray) {
        closeTimer.stop();
        if (pinned || (kind === k && target === item))
            return;
        pendingKind = k;
        pendingTarget = item;
        pendingTray = tray ?? null;
        if (open)
            openTimer.triggered();       // already showing one: switch straight away
        else
            openTimer.restart();
    }

    function hoverOut() {
        openTimer.stop();
        if (!pinned)
            closeTimer.restart();
    }

    function toggle(k, item, tray) {
        openTimer.stop();
        closeTimer.stop();
        if (pinned && kind === k && (k !== "tray" || trayItem === tray)) {
            close();
            return;
        }
        show(k, item, true, tray);
    }

    function show(k, item, pin, tray) {
        if (tray !== undefined)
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
    readonly property bool showingOsd: kind === "osd"

    function flash(item, data, ms) {
        if (pinned || (open && !showingOsd))
            return;
        osd = data;
        if (!showingOsd || target !== item)
            show("osd", item, false);
        osdTimer.interval = ms || 1400;
        osdTimer.restart();
    }

    Timer {
        id: osdTimer
        onTriggered: if (root.showingOsd && !root.cardHovered) root.close()
    }

    function close() {
        kind = "";
        pinned = false;
    }

    Timer {
        id: openTimer
        interval: 260
        onTriggered: root.show(root.pendingKind, root.pendingTarget, false, root.pendingTray)
    }
    Timer {
        id: closeTimer
        interval: 320
        onTriggered: if (!root.cardHovered && !root.pinned) root.close()
    }

    // ── Geometry ────────────────────────────────────────────────
    readonly property real fillet: 16                     // curve where card meets bar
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
    readonly property real barTop: barRect ? barRect.y : 0
    readonly property real barBottom: barRect ? barRect.y + barRect.height : height
    property real targetTop: 0
    property real targetBottom: 0
    property bool growUp: false

    function measure() {
        if (!target)
            return;
        // The icon sits in the bar's window and this in CardWindow; both
        // start at the screen's top-left, so window coordinates line up
        targetTop = target.mapToItem(null, 0, 0).y;
        targetBottom = targetTop + target.height;
        growUp = (targetTop + targetBottom) / 2 > (minY + maxY) / 2;
    }
    onTargetChanged: measure()

    // ── The card ────────────────────────────────────────────────
    Item {
        id: blob
        // Tuck 4px under the bar's edge: at fractional scaling a 1px overlap
        // can round to a hairline gap between the two windows
        x: root.barRect ? root.barRect.x + root.barRect.width - 4 : 0
        width: root.open ? root.fullW : 0
        height: root.open ? root.fullH : (root.target ? root.target.height : 40)
        y: root.growUp ? Math.max(root.minY, Math.min(root.maxY, root.targetBottom) - height)
                       : Math.min(Math.max(root.minY, root.targetTop), root.maxY - height)
        visible: width > 1
        clip: true

        Behavior on width { NumberAnimation { duration: 280; easing.type: Easing.OutCubic } }
        Behavior on height { NumberAnimation { duration: 280; easing.type: Easing.OutCubic } }

        onWidthChanged: if (width <= 1 && !root.open) root.shownKind = ""

        // Body: rounded on the right, square where it joins the bar
        Rectangle {
            anchors.fill: parent
            radius: 18
            color: root.theme.bg
        }
        Rectangle {
            width: Math.min(parent.width, 20)
            height: parent.height
            color: root.theme.bg
        }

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
                x: 22
                y: 18
                // Fade the content in once the card has mostly grown
                opacity: root.open && blob.width > root.fullW * 0.7 ? 1 : 0
                Behavior on opacity { NumberAnimation { duration: 140 } }
                sourceComponent: ({
                    calendar: calendarCard, system: systemCard, media: mediaCard,
                    network: networkCard, bluetooth: bluetoothCard, volume: volumeCard,
                    control: controlCentre, git: gitPanel, updates: updatesPanel,
                    battery: batteryPanel, display: displayPanel, clipboard: clipboardPanel,
                    launcher: launcherCard, osd: osdCard, tray: trayCard, power: powerPanel, timer: timerPanel
                })[root.shownKind] ?? null
            }
        }

    }

    // Concave curves above and below the join, so the card flows out of the bar

    Fillet {
        r: Math.min(root.fillet, blob.width)
        fill: root.theme.bg
        visible: blob.visible
        x: blob.x + 3            // start at the bar's edge (1px overlap), so the curve meets it smoothly
        y: blob.y - r + 1          // 1px overlap hides the seam
    }
    Fillet {
        flip: true
        r: Math.min(root.fillet, blob.width)
        fill: root.theme.bg
        visible: blob.visible
        x: blob.x + 3            // start at the bar's edge (1px overlap), so the curve meets it smoothly
        y: blob.y + blob.height - 1
    }

    // ── Cards ───────────────────────────────────────────────────
    Component { id: calendarCard; CalendarCard { theme: root.theme } }
    Component { id: systemCard; SystemCard { theme: root.theme; stats: root.stats } }
    Component { id: mediaCard; MediaCard { theme: root.theme; media: root.media } }
    Component { id: networkCard; NetworkModule { theme: root.theme } }
    Component { id: bluetoothCard; BluetoothCard { theme: root.theme } }
    Component { id: volumeCard; VolumeCard { theme: root.theme } }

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
            implicitWidth: 450; implicitHeight: 380
            UpdatesModule {
                anchors.fill: parent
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
            BatteryModule { anchors.fill: parent; theme: root.theme }
        }
    }
    Component {
        id: displayPanel
        Item {
            implicitWidth: 450; implicitHeight: 470
            MonitorModule { anchors.fill: parent; theme: root.theme }
        }
    }
    Component {
        id: clipboardPanel
        Item {
            implicitWidth: 660; implicitHeight: 490
            ClipboardHistory {
                anchors.fill: parent
                theme: root.theme
                // It hides itself after copying or on Esc; close the card instead
                onVisibleChanged: if (!visible) { visible = true; root.close(); }
            }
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
    // bar2's power menu (Lock / Suspend / Log out / Reboot / Power off)
    Component {
        id: powerPanel
        PowerModule {
            theme: root.theme
            onCloseRequested: root.close()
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
            tab: root.controlTab
            onOpenCard: k => root.show(k, root.target, true)
        }
    }

    // For the window's input mask: the card plus its curves
    readonly property Item region: blob
}
