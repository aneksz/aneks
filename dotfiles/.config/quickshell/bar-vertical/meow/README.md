# Meowarchy (vendored)

Top bar: she walks along the right end of the middle space. Side bar: she
sits at the bottom of it with her bowl underneath (upstream's vertical
layout: no walking or laser there). Her pet card is the bar's "pet" card.

A tiny cat that lives in the bar, from
[19Naveen/Meowarchy](https://github.com/19Naveen/Meowarchy) (MIT, see LICENSE),
commit 4457e86 (21 Dec 2026). `src/`, `config/` and `i18n/` are upstream's,
with these changes:

- Care state and settings live in `~/.local/state/meowarchy` and
  `~/.config/meowarchy` (upstream: under `omarchy/`).
- Weather uses `config/weather.json` (the bar's location) instead of
  Omarchy's weather settings and IP lookup, and doesn't need
  Quickshell.Networking (it just retries when offline).

Layout differs from upstream: every plugin file sits in `src/` (upstream
splits them into `src/components` and `src/state`), and Omarchy's shell
modules it imports (`qs.Commons`, `qs.Ui`) are stand-ins in `src/omarchy`,
wired to this bar's theme. All imports point down into a subfolder
(`import "omarchy"`, `import "core"`, the JS helpers named in
`core/qmldir`): this Quickshell has no `qs.*` imports and wouldn't load
types reached through `../` paths.

Settings, as upstream: `~/.config/meowarchy/settings.json`, e.g.
`{ "name": "Mochi", "catColor": "#e07a5f", "bowlLeft": true, "season": "auto" }`.
App rules: `~/.config/meowarchy/apps.json`.
