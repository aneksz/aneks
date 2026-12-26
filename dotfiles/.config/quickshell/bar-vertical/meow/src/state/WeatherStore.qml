pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import "../core/Weather.js" as Weather

// Matches Omarchy's Weather panel: reads ~/.local/state/omarchy/settings/weather.json,
// resolves missing coordinates via Open-Meteo geocoding or geo.omarchy.org, fetches current
// conditions from Open-Meteo, and falls back to omarchy-weather-icon / omarchy-weather-status
// when Open-Meteo cannot be reached or location lookup fails.
Singleton {
  id: store

  readonly property string stateHome: Quickshell.env("XDG_STATE_HOME") || Quickshell.env("HOME") + "/.local/state"
  // aneks: the bar's own weather location (config/weather.json), not Omarchy's settings
  readonly property string locationPath: decodeURIComponent(Qt.resolvedUrl("../../config/weather.json").toString().replace(/^file:\/\//, ""))
  readonly property string geoUrl: "https://geo.omarchy.org/"
  readonly property string userAgent: "meowarchy (+https://github.com/19Naveen/Meowarchy)"
  readonly property string unitLocale: Quickshell.env("LC_ALL") || Quickshell.env("LC_MEASUREMENT") || Quickshell.env("LANG") || Qt.locale().name

  property var data: Weather.parseWeatherOutput("")
  property var configuredLocation: Weather.parseLocationFile("")
  property string activeCountry: ""
  property bool ready: false
  property bool deferredReady: false
  property bool locationLoaded: false
  property string lastLocationText: ""
  property var autoConsumers: []
  readonly property bool wanted: autoConsumers.length > 0
  property int fetchCount: 0
  property int requestId: 0
  // aneks: no Quickshell.Networking dependency; failed fetches retry on their own timer
  readonly property bool online: true
  // Wall-clock stamps, because monotonic timers stand still through a suspend: a resume after a
  // night asleep would otherwise keep the last reading (the moon) until a full timer interval.
  property double lastAttemptAt: 0
  property double lastSuccessAt: 0
  // Match Omarchy Weather panel's 15-minute refresh and Open-Meteo's 900s update interval.
  readonly property int refreshMs: 15 * 60 * 1000
  readonly property int retryMs: 10 * 60 * 1000

  function setAuto(owner, enabled) {
    if (!owner) return
    const idx = autoConsumers.indexOf(owner)
    if (enabled && idx < 0) autoConsumers = autoConsumers.concat([owner])
    else if (!enabled && idx >= 0) autoConsumers = autoConsumers.filter(function(item) { return item !== owner })
  }

  function stopRequests() {
    requestId++
    geoProc.running = false
    geocodeProc.running = false
    forecastProc.running = false
    fallbackProc.running = false
  }

  function curlCommand(url) {
    return [
      "sh", "-c",
      "command -v curl >/dev/null 2>&1 || exit 0; exec curl -fsS --max-time 5 -A \"$1\" \"$2\"",
      "sh", store.userAgent, url
    ]
  }

  function applyReading(parsed) {
    if (!Weather.hasWeatherData(parsed)) return false
    store.data = parsed
    store.ready = true
    store.lastSuccessAt = Date.now()
    return true
  }

  function startForecast(lat, lon, country) {
    if (!wanted) return
    store.activeCountry = country || ""
    forecastProc.reqId = store.requestId
    forecastProc.command = curlCommand(Weather.openMeteoUrl(lat, lon))
    forecastProc.running = true
  }

  function startFallback() {
    if (!wanted || fallbackProc.running) return
    fallbackProc.reqId = store.requestId
    fallbackProc.running = true
  }

  function isBusy() {
    return geoProc.running || geocodeProc.running || forecastProc.running || fallbackProc.running
  }

  function refresh(force) {
    if (!wanted || !locationLoaded) return
    if (force === true) {
      stopRequests()
    } else {
      if (isBusy()) return
      const now = Date.now()
      if (!Weather.refreshDue(now, lastSuccessAt, ready, refreshMs)) return
      if (!Weather.retryAllowed(now, lastAttemptAt, retryMs)) return
    }
    lastAttemptAt = Date.now()
    fetchCount++
    const loc = store.configuredLocation
    if (Weather.hasCoordinates(loc)) {
      startForecast(loc.latitude, loc.longitude, loc.country)
    } else if (loc.name !== "") {
      geocodeProc.reqId = store.requestId
      geocodeProc.command = curlCommand(Weather.geocodingUrl(loc.name))
      geocodeProc.running = true
    } else {
      geoProc.reqId = store.requestId
      geoProc.command = curlCommand(store.geoUrl)
      geoProc.running = true
    }
  }

  onWantedChanged: {
    if (!wanted) stopRequests()
    // Re-arming (a bar rebuild, a pinned season back to auto) must not keep stale data.
    else if (deferredReady && locationLoaded) refresh()
  }
  // A resume can beat the network back: the failed attempt then blocks retries for retryMs, so a
  // reconnect must force a lookup whenever the reading is stale, not only when there is none.
  onOnlineChanged: if (wanted && online && locationLoaded
      && Weather.refreshDue(Date.now(), lastSuccessAt, ready, refreshMs)) refresh(true)

  FileView {
    id: locationFile
    path: store.locationPath
    watchChanges: true
    printErrors: false
    onFileChanged: reload()
    onLoaded: {
      const next = text()
      const wasLoaded = store.locationLoaded
      const changed = wasLoaded && next !== store.lastLocationText
      store.lastLocationText = next
      store.configuredLocation = Weather.parseLocationFile(next)
      store.locationLoaded = true
      if (store.wanted && (changed || (!wasLoaded && store.deferredReady))) store.refresh(changed)
    }
    onLoadFailed: {
      const wasLoaded = store.locationLoaded
      const changed = wasLoaded && store.lastLocationText !== ""
      store.lastLocationText = ""
      store.configuredLocation = Weather.parseLocationFile("")
      store.locationLoaded = true
      if (store.wanted && (changed || (!wasLoaded && store.deferredReady))) store.refresh(changed)
    }
  }

  Process {
    id: geoProc
    property int reqId: 0
    stdout: StdioCollector {
      waitForEnd: true
      onStreamFinished: {
        if (!store.wanted || geoProc.reqId !== store.requestId) return
        const detected = Weather.parseLocationFile(text)
        if (Weather.hasCoordinates(detected)) {
          store.startForecast(detected.latitude, detected.longitude, detected.country)
        } else {
          store.startFallback()
        }
      }
    }
  }

  Process {
    id: geocodeProc
    property int reqId: 0
    stdout: StdioCollector {
      waitForEnd: true
      onStreamFinished: {
        if (!store.wanted || geocodeProc.reqId !== store.requestId) return
        const hit = Weather.parseGeocodingResult(text)
        if (hit && Weather.hasCoordinates(hit)) {
          const country = store.configuredLocation.country || hit.country
          store.startForecast(hit.latitude, hit.longitude, country)
        } else {
          store.startFallback()
        }
      }
    }
  }

  Process {
    id: forecastProc
    property int reqId: 0
    stdout: StdioCollector {
      waitForEnd: true
      onStreamFinished: {
        if (!store.wanted || forecastProc.reqId !== store.requestId) return
        const useImperial = Weather.shouldUseImperial(store.unitLocale, store.activeCountry)
        const parsed = Weather.parseOpenMeteoForecast(text, useImperial)
        if (!store.applyReading(parsed)) {
          store.startFallback()
        }
      }
    }
  }

  Process {
    id: fallbackProc
    property int reqId: 0
    command: [
      "sh", "-c",
      "icon=\"\"; status=\"\"; command -v omarchy-weather-icon >/dev/null 2>&1 && icon=$(omarchy-weather-icon 2>/dev/null || true); command -v omarchy-weather-status >/dev/null 2>&1 && status=$(omarchy-weather-status 2>/dev/null || true); printf '%s\\n%s\\n' \"$icon\" \"$status\""
    ]
    stdout: StdioCollector {
      waitForEnd: true
      onStreamFinished: {
        if (!store.wanted || fallbackProc.reqId !== store.requestId) return
        store.applyReading(Weather.parseWeatherOutput(text))
      }
    }
  }

  // Defer the initial fetch slightly so shell startup stays crisp and short tests don't spawn curl.
  Timer {
    interval: 1500
    running: store.wanted && !store.deferredReady
    onTriggered: {
      store.deferredReady = true
      store.refresh()
    }
  }

  // Heartbeat rather than a bare timer: it ticks once a minute, but only spawns the lookup
  // when the wall-clock age says the reading is due, so a resume after a suspend refetches at once
  // and the steady state stays at most once per refreshMs.
  Timer {
    interval: 60 * 1000
    repeat: true
    running: store.wanted
    onTriggered: store.refresh()
  }

  Component.onDestruction: stopRequests()
}
