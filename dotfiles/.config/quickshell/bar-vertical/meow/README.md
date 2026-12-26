# Meowarchy (vendored)

A tiny cat that lives in the bar, from
[19Naveen/Meowarchy](https://github.com/19Naveen/Meowarchy) (MIT, see LICENSE),
commit 4457e86 (21 Dec 2026). `src/`, `config/` and `i18n/` are upstream's,
with these changes:

- Care state and settings live in `~/.local/state/meowarchy` and
  `~/.config/meowarchy` (upstream: under `omarchy/`).
- Weather uses `config/weather.json` (the bar's location) instead of
  Omarchy's weather settings and IP lookup, and doesn't need
  Quickshell.Networking (it just retries when offline).

Omarchy's shell modules it imports (`qs.Commons`, `qs.Ui`) are stand-ins in
`../Commons` and `../Ui`, wired to this bar's theme. The plugin's files
import them by relative path (`import "../../Commons"`), since this
Quickshell doesn't provide `qs.*` imports. Likewise the JavaScript helpers in `src/core`
are imported as a folder (`import "../core"`, via `core/qmldir`), since
`import "../core/X.js"` file imports don't resolve here.

Settings, as upstream: `~/.config/meowarchy/settings.json`, e.g.
`{ "name": "Mochi", "catColor": "#e07a5f", "bowlLeft": true, "season": "auto" }`.
App rules: `~/.config/meowarchy/apps.json`.
