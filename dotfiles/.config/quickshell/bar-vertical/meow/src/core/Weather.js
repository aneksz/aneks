.pragma library

var SEASON_ALIASES = {
  "": "auto",
  "auto": "auto",
  "off": "off",
  "none": "off",
  "false": "off",
  "rain": "rain",
  "rainy": "rain",
  "drizzle": "rain",
  "monsoon": "rain",
  "storm": "storm",
  "stormy": "storm",
  "thunder": "storm",
  "thunderstorm": "storm",
  "wind": "windy",
  "windy": "windy",
  "breeze": "windy",
  "breezy": "windy",
  "autumn": "autumn",
  "fall": "autumn",
  "snow": "snow",
  "snowy": "snow",
  "winter": "snow",
  "frost": "snow",
  "spring": "spring",
  "blossom": "spring",
  "petals": "spring",
  "summer": "summer",
  "sunny": "summer",
  "clear": "summer",
  "fog": "fog",
  "foggy": "fog",
  "mist": "fog",
  "misty": "fog",
  "cloudy": "fog",
  "overcast": "fog",
  "night": "starry",
  "starry": "starry",
  "stars": "starry"
}

var VALID_THEMES = ["rain", "storm", "windy", "autumn", "snow", "spring", "summer", "fog", "starry"]

var ICON_MAP = {
  "\ue30d": { condition: "clear", isNight: false },
  "\ue32b": { condition: "clear", isNight: true },
  "\ue302": { condition: "partlyCloudy", isNight: false },
  "\ue32e": { condition: "partlyCloudy", isNight: true },
  "\ue33d": { condition: "cloudy", isNight: false },
  "\ue313": { condition: "fog", isNight: false },
  "\ue346": { condition: "fog", isNight: true },
  "\ue308": { condition: "lightRain", isNight: false },
  "\ue333": { condition: "lightRain", isNight: true },
  "\ue318": { condition: "rain", isNight: false },
  "\ue31d": { condition: "storm", isNight: false },
  "\ue30a": { condition: "lightSnow", isNight: false },
  "\ue327": { condition: "lightSnow", isNight: true },
  "\ue31a": { condition: "snow", isNight: false },
  "\ue3ad": { condition: "sleet", isNight: false }
}

var WMO_CONDITIONS = {
  0: "clear",
  1: "partlyCloudy",
  2: "partlyCloudy",
  3: "cloudy",
  45: "fog",
  48: "fog",
  51: "lightRain",
  53: "lightRain",
  55: "lightRain",
  56: "lightRain",
  57: "lightRain",
  61: "lightRain",
  63: "rain",
  65: "rain",
  66: "rain",
  67: "rain",
  71: "snow",
  73: "snow",
  75: "snow",
  77: "snow",
  80: "rain",
  81: "rain",
  82: "rain",
  85: "snow",
  86: "snow",
  95: "storm",
  96: "storm",
  99: "storm"
}

function parseFiniteCoord(value, limit) {
  if (typeof value !== "number" && typeof value !== "string") return null
  var s = String(value).trim()
  if (!s) return null
  var n = parseFloat(s)
  return isFinite(n) && Math.abs(n) <= limit ? n : null
}

function normalizeCountryCode(value) {
  var code = typeof value === "string" ? value.trim().toUpperCase() : ""
  return /^[A-Z]{2}$/.test(code) ? code : ""
}

// Parse Omarchy's ~/.local/state/omarchy/settings/weather.json or geo.omarchy.org JSON.
function parseLocationFile(raw) {
  var unset = { name: "", latitude: null, longitude: null, country: "" }
  try {
    var data = JSON.parse(String(raw || ""))
    if (!data || typeof data !== "object" || Array.isArray(data)) return unset
    var lat = parseFiniteCoord(data.latitude, 90)
    var lon = parseFiniteCoord(data.longitude, 180)
    var hasCoords = lat !== null && lon !== null
    return {
      name: typeof data.name === "string" ? data.name.trim() : "",
      latitude: hasCoords ? lat : null,
      longitude: hasCoords ? lon : null,
      country: normalizeCountryCode(data.country)
    }
  } catch (e) {
    return unset
  }
}

function hasCoordinates(loc) {
  return !!loc && loc.latitude !== null && loc.longitude !== null
    && isFinite(loc.latitude) && isFinite(loc.longitude)
    && Math.abs(loc.latitude) <= 90 && Math.abs(loc.longitude) <= 180
}

function openMeteoUrl(latitude, longitude) {
  return "https://api.open-meteo.com/v1/forecast"
    + "?latitude=" + encodeURIComponent(String(latitude))
    + "&longitude=" + encodeURIComponent(String(longitude))
    + "&current=temperature_2m,wind_speed_10m,wind_direction_10m,weather_code,is_day"
    + "&timezone=auto"
}

function geocodingUrl(name) {
  return "https://geocoding-api.open-meteo.com/v1/search"
    + "?name=" + encodeURIComponent(String(name || "").trim())
    + "&count=1&language=en&format=json"
}

// Extract coordinates and optional country code from Open-Meteo geocoding JSON.
function parseGeocodingResult(raw) {
  try {
    var data = JSON.parse(String(raw || ""))
    var results = data && Array.isArray(data.results) ? data.results : []
    if (!results.length || !results[0] || typeof results[0] !== "object") return null
    var first = results[0]
    var lat = parseFiniteCoord(first.latitude, 90)
    var lon = parseFiniteCoord(first.longitude, 180)
    if (lat === null || lon === null) return null
    return {
      name: typeof first.name === "string" ? first.name.trim() : "",
      latitude: lat,
      longitude: lon,
      country: normalizeCountryCode(first.country_code)
    }
  } catch (e) {
    return null
  }
}

// Match Omarchy's unit choice: US/LR/MM country code first, then locale.
function shouldUseImperial(localeName, countryCode) {
  var country = normalizeCountryCode(countryCode)
  if (country === "US" || country === "LR" || country === "MM") return true
  if (country) return false
  var name = String(localeName || "").trim().replace(".", "_")
  return /^[a-z]{2,3}[_-](US|LR|MM)($|[_.-])/i.test(name) || /^my($|[_.-])/i.test(name)
}

function hasWeatherData(parsed) {
  return !!parsed && (parsed.condition !== "unknown" || parsed.tempC !== null || parsed.windKmh !== null)
}

// Map Open-Meteo WMO weather codes to Meowarchy conditions (matching Omarchy's Model.js).
function conditionFromWmoCode(code) {
  if (code === null || code === undefined || code === "" || typeof code === "boolean") return "unknown"
  var n = Number(code)
  if (!isFinite(n)) return "unknown"
  var k = Math.floor(n)
  return Object.prototype.hasOwnProperty.call(WMO_CONDITIONS, k) ? WMO_CONDITIONS[k] : "cloudy"
}

// Convert meteorological wind direction (degrees the wind blows FROM) to widget flow (-1 left, 1 right).
function windDirFromDegrees(deg) {
  if (deg === null || deg === undefined || deg === "" || typeof deg === "boolean") return -1
  var n = Number(deg)
  if (!isFinite(n)) return -1
  var norm = ((n % 360) + 360) % 360
  return norm > 180 && norm < 360 ? 1 : -1
}

// Parse Open-Meteo `current` JSON into the same shape as parseWeatherOutput().
function parseOpenMeteoForecast(raw, useImperial) {
  try {
    var data = JSON.parse(String(raw || ""))
    var current = data && data.current && typeof data.current === "object" ? data.current : null
    if (!current) return null

    var condition = conditionFromWmoCode(current.weather_code)
    var isNight = current.is_day !== null && current.is_day !== undefined && Number(current.is_day) === 0

    var tempRaw = current.temperature_2m
    var tempNum = tempRaw !== null && tempRaw !== undefined && tempRaw !== "" && typeof tempRaw !== "boolean"
      ? Number(tempRaw) : NaN
    var tempC = isFinite(tempNum) ? Math.round(tempNum * 10) / 10 : null
    var tempText = ""
    if (tempC !== null) {
      if (useImperial) tempText = Math.round((tempNum * 9 / 5) + 32) + "°F"
      else tempText = Math.round(tempNum) + "°C"
    }

    var windRaw = current.wind_speed_10m
    var windNum = windRaw !== null && windRaw !== undefined && windRaw !== "" && typeof windRaw !== "boolean"
      ? Number(windRaw) : NaN
    var windKmh = isFinite(windNum) && windNum >= 0 ? Math.round(windNum * 10) / 10 : null
    var windDir = windDirFromDegrees(current.wind_direction_10m)

    var parsed = {
      iconGlyph: "",
      condition: condition,
      isNight: isNight,
      tempC: tempC,
      tempText: tempText,
      windKmh: windKmh,
      windDir: windDir
    }
    return hasWeatherData(parsed) ? parsed : null
  } catch (e) {
    return null
  }
}

// Normalize a user season/theme setting or alias; invalid values return "".
function normalizeSeason(value) {
  if (value === false) return "off"
  if (typeof value !== "string") return ""
  var key = value.trim().toLowerCase()
  return Object.prototype.hasOwnProperty.call(SEASON_ALIASES, key) ? SEASON_ALIASES[key] : ""
}

// Map an omarchy-weather-icon Nerd Font glyph to a normalized condition and day/night flag.
function parseWeatherIcon(glyph) {
  var key = typeof glyph === "string" ? glyph.trim() : ""
  if (!key) return { condition: "unknown", isNight: false }
  var entry = ICON_MAP[key]
  return entry ? { condition: entry.condition, isNight: entry.isNight } : { condition: "unknown", isNight: false }
}

// Parse temperature and wind from omarchy-weather-status output regardless of locale wording.
function parseWeatherStatus(text) {
  var raw = typeof text === "string" ? text.trim() : ""
  var result = { tempC: null, tempText: "", windKmh: null, windDir: -1 }
  if (!raw) return result

  var tempMatch = /([+-]?\d+(?:\.\d+)?)\s*°\s*([CF])/i.exec(raw)
  if (tempMatch) {
    var tempVal = parseFloat(tempMatch[1])
    var unit = tempMatch[2].toUpperCase()
    if (isFinite(tempVal)) {
      result.tempC = unit === "F" ? Math.round(((tempVal - 32) * 5 / 9) * 10) / 10 : Math.round(tempVal * 10) / 10
      result.tempText = (tempVal < 0 ? "-" + Math.abs(tempVal) : String(tempVal)) + "°" + unit
    }
  }

  var windMatch = /([↑↗→↘↓↙←↖])?\s*(\d+(?:\.\d+)?)\s*(km\/h|kmh|mph|m\/s)/i.exec(raw)
  if (windMatch) {
    var arrow = windMatch[1] || ""
    var speedVal = parseFloat(windMatch[2])
    var windUnit = windMatch[3].toLowerCase()
    if (isFinite(speedVal)) {
      var kmh = windUnit === "mph" ? speedVal * 1.60934 : windUnit === "m/s" ? speedVal * 3.6 : speedVal
      result.windKmh = Math.round(kmh * 10) / 10
    }
    if ("→↗↘".indexOf(arrow) >= 0) result.windDir = 1
    else if ("←↖↙".indexOf(arrow) >= 0) result.windDir = -1
  }
  return result
}

// Parse combined two-line stdout from `omarchy-weather-icon` and `omarchy-weather-status`.
function parseWeatherOutput(output) {
  var lines = typeof output === "string" ? output.split(/\r?\n/) : []
  var glyph = (lines[0] || "").trim()
  var statusLine = lines.slice(1).join(" ").trim()
  var icon = parseWeatherIcon(glyph)
  var status = parseWeatherStatus(statusLine)
  return {
    iconGlyph: glyph,
    condition: icon.condition,
    isNight: icon.isNight,
    tempC: status.tempC,
    tempText: status.tempText,
    windKmh: status.windKmh,
    windDir: status.windDir
  }
}

function seasonFromMonth(monthIndex) {
  var m = typeof monthIndex === "number" && isFinite(monthIndex) ? ((Math.floor(monthIndex) % 12) + 12) % 12 : 3
  if (m === 11 || m <= 1) return "snow"
  if (m <= 4) return "spring"
  if (m <= 7) return "summer"
  return "autumn"
}

function windStrength(windKmh) {
  if (windKmh === null || windKmh === undefined || !isFinite(windKmh)) return 0
  if (windKmh >= 30) return 1.0
  if (windKmh >= 20) return 0.75
  if (windKmh >= 12) return 0.4
  return 0.15
}

// Night sky on the bar: the moon (and the summer sun) sits at the very edge on the side away from
// the bowl — leftmost when the bowl is on the right, rightmost when it is on the left — and Kitty
// comes next to it. Her lane starts just clear of it in both layouts (PetWidget.laneX), so the
// order reads moon/sun, Kitty, stars, bowl and she never covers it at rest. The stars and night
// motes spread over eight even slots between her resting spot and the bowl. Positions are
// fractions of the widget's width and height. Kitty rests at the start of her lane: one moon-width
// in with the bowl on the right, or just right of a left bowl (bowl 24 of 138 units wide, cat
// about 22, moon inset 13 of 138).
var SKY_STAR_SLOTS = [0, 2, 4, 5, 7]
var SKY_MOTE_SLOTS = [1, 3, 6]

function skyHash(index, salt) {
  var x = Math.sin((index + 1) * 12.9898 + salt * 78.233) * 43758.5453
  return x - Math.floor(x)
}

function skyLayout(bowlLeft) {
  var from = bowlLeft ? 0.37 : 0.27
  var to = bowlLeft ? 0.89 : 0.82
  var slotU = function (slot) {
    return from + (slot + 0.5 + (skyHash(slot, 53) - 0.5) * 0.15) / 8 * (to - from)
  }
  return {
    moonU: bowlLeft ? 0.945 : 0.055,
    stars: SKY_STAR_SLOTS.map(function (slot, k) {
      return { u: slotU(slot), v: (k % 2 === 0 ? 0.12 : 0.30) + skyHash(k, 52) * 0.14 }
    }),
    motes: SKY_MOTE_SLOTS.map(function (slot, k) {
      return { u: slotU(slot), v: 0.56 + skyHash(k, 54) * 0.24 }
    })
  }
}

// Derive the active visual theme from live weather, optional user/test override, and calendar month.
function resolveTheme(weather, overrideSeason, monthIndex) {
  var override = normalizeSeason(overrideSeason)
  if (override === "off") {
    return { theme: "none", intensity: 0, windLevel: 0, windDir: -1, isNight: false }
  }
  if (VALID_THEMES.indexOf(override) >= 0) {
    return {
      theme: override,
      intensity: override === "fog" ? 0.85 : 1.0,
      windLevel: override === "windy" || override === "storm" ? 1.0 : override === "autumn" || override === "rain" ? 0.45 : 0.2,
      windDir: weather && weather.windDir ? weather.windDir : -1,
      isNight: override === "starry"
    }
  }

  if (!weather) return { theme: "none", intensity: 0, windLevel: 0, windDir: -1, isNight: false }
  var cond = weather.condition || "unknown"
  var tempC = weather.tempC !== undefined ? weather.tempC : null
  var windKmh = weather.windKmh !== undefined ? weather.windKmh : null
  var windDir = weather.windDir || -1
  var isNight = !!weather.isNight
  var windLevel = windStrength(windKmh)

  if (cond === "unknown" && windKmh === null && tempC === null) {
    return { theme: "none", intensity: 0, windLevel: 0, windDir: windDir, isNight: false }
  }
  if (cond === "storm") {
    return { theme: "storm", intensity: 1.0, windLevel: Math.max(0.7, windLevel), windDir: windDir, isNight: isNight }
  }
  if (cond === "snow" || cond === "lightSnow") {
    return { theme: "snow", intensity: cond === "snow" ? 1.0 : 0.65, windLevel: windLevel, windDir: windDir, isNight: isNight }
  }
  if (cond === "rain" || cond === "lightRain" || cond === "sleet") {
    return { theme: "rain", intensity: cond === "rain" ? 1.0 : 0.6, windLevel: windLevel, windDir: windDir, isNight: isNight }
  }
  if (windKmh !== null && windKmh >= 20) {
    return { theme: "windy", intensity: windKmh >= 30 ? 1.0 : 0.75, windLevel: windLevel, windDir: windDir, isNight: isNight }
  }
  if (cond === "fog" || cond === "cloudy") {
    return { theme: "fog", intensity: cond === "fog" ? 1.0 : 0.6, windLevel: windLevel, windDir: windDir, isNight: isNight }
  }
  if (isNight && (cond === "clear" || cond === "partlyCloudy")) {
    return { theme: "starry", intensity: cond === "clear" ? 1.0 : 0.65, windLevel: windLevel, windDir: windDir, isNight: true }
  }
  if (cond === "clear" || cond === "partlyCloudy") {
    var seasonal = "summer"
    var intensity = 1.0
    if (tempC !== null && isFinite(tempC)) {
      if (tempC <= 1) { seasonal = "snow"; intensity = 0.45 }
      else if (tempC < 12) { seasonal = "autumn"; intensity = 0.7 }
      else if (tempC < 22) { seasonal = "spring"; intensity = 0.75 }
      else { seasonal = "summer"; intensity = 1.0 }
    } else {
      seasonal = seasonFromMonth(monthIndex)
      intensity = seasonal === "snow" ? 0.45 : seasonal === "summer" ? 1.0 : 0.75
    }
    return { theme: seasonal, intensity: intensity, windLevel: windLevel, windDir: windDir, isNight: false }
  }

  return { theme: "none", intensity: 0, windLevel: 0, windDir: windDir, isNight: false }
}

// Wall-clock freshness, not timer ticks: a suspend freezes monotonic timers, so the shell can wake
// after a night asleep still wearing last night's sky. Age is measured from the last reading.
function refreshDue(nowMs, lastSuccessMs, ready, refreshMs) {
  if (!ready || !(lastSuccessMs > 0)) return true
  var now = typeof nowMs === "number" ? nowMs : 0
  return Math.abs(now - lastSuccessMs) >= refreshMs
}

// A failed lookup should wait before trying again instead of spawning wttr on every heartbeat.
function retryAllowed(nowMs, lastAttemptMs, retryMs) {
  if (!(lastAttemptMs > 0)) return true
  var now = typeof nowMs === "number" ? nowMs : 0
  return Math.abs(now - lastAttemptMs) >= retryMs
}

if (typeof module !== "undefined") {
  module.exports = {
    VALID_THEMES: VALID_THEMES,
    normalizeSeason: normalizeSeason,
    parseLocationFile: parseLocationFile,
    hasCoordinates: hasCoordinates,
    openMeteoUrl: openMeteoUrl,
    geocodingUrl: geocodingUrl,
    parseGeocodingResult: parseGeocodingResult,
    shouldUseImperial: shouldUseImperial,
    hasWeatherData: hasWeatherData,
    conditionFromWmoCode: conditionFromWmoCode,
    windDirFromDegrees: windDirFromDegrees,
    parseOpenMeteoForecast: parseOpenMeteoForecast,
    parseWeatherIcon: parseWeatherIcon,
    parseWeatherStatus: parseWeatherStatus,
    parseWeatherOutput: parseWeatherOutput,
    seasonFromMonth: seasonFromMonth,
    windStrength: windStrength,
    resolveTheme: resolveTheme,
    refreshDue: refreshDue,
    retryAllowed: retryAllowed,
    skyLayout: skyLayout
  }
}
