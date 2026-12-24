# PLAN

This is the navishell quickshell rice. It uses QML under
`quickshell/.config/quickshell/`, one plan file, and `make` as the task
runner. The gate is `make test`. lccst `/verify` runs the gate when lccst is
available; without lccst use the Tooling Ladder on `Makefile`.

Status: implementation-ready (green-lighted). Scope is QML only. No dynamic
or wallpaper-derived theming: explicit exclusion.

## Context

Bring the rice to the polish level of `~/Desktop/projects/DankMaterialShell`
and `~/Desktop/projects/Persona-Quickshell`, adapted to its own Iceberg Dark
identity: cocopon palette, Departure Mono + Maple Mono, blue roses, Copland
OS braille glyph, Lain-adjacent but not pure-Lain. Do not reskin into
Material 3 or an anime wallpaper look.

Design principles:

- Iceberg Dark stays static. Keep the KDE `kdeglobals` sync. No matugen and
  no wallpaper color derivation, ever.
- All durations and easings live in `Theme.qml`. No magic numbers per widget.
- Every popup shares one transition helper. No duplicated open/close code.
- Overflowing text uses a marquee, not hard elision.
- Interactive surfaces get hover scale and press feedback. Selected state
  uses `surfaceContainerHigh` plus a border.

Animation tokens to centralize in `Theme.qml`:

| Token | Value | Use |
| --- | --- | --- |
| `animDur` | 140ms | micro-interactions (hover, press) |
| `openDur` | 300-400ms | popup open, Easing.OutCubic |
| `closeDur` | 200-300ms | popup close, Easing.InCubic |
| `easeStandard` | Easing.OutCubic | general entrance |
| `easeEmphasized` | Easing.OutQuart | emphasized, spatial |
| `springExpressive` | stiffness 560, damping 37 | bouncy spring (opt-in) |

Reference material:

- `DankMaterialShell/quickshell/Common/`: shared `Theme` singleton with
  surface roles, `elevationLevel1..4` tokens (blurPx/offsetY/alpha),
  `DankAnim` spring curves, `Appearance` tokens, `ShellLayout` resolve
  pattern, hover and pressed state layers.
- `Persona-Quickshell/`: per-screen `Scope { Variants { model:
  Quickshell.screens ... PanelWindow } }`, `Widgets/Marquee.qml`,
  `MultiEffect`/`ShaderEffectSource` mask and glow, `Data/Colors.qml`.
- Existing rice: `Theme.qml` frame glyphs, shader transitions
  (dissolve/crtwipe/signallock/fade/fluid_dream/digital_rose/
  cyber_classic/iceberg_chill), lookas spectrum visualizer, telemetry pipe,
  `blockMeter` unicode bars.

## v0.2.0

### feat(theme): Add surface and elevation roles

Files:
- edit `quickshell/.config/quickshell/theme/Theme.qml`

Check: make test

#### Change: Add radius and elevation tokens

- [x] Add `radius` (6-8), `radiusLg`, and elevation shadow color, blur, and
      offset tokens.

#### Change: Add surface roles

- [x] Add `surface`, `surfaceVariant`, `surfaceContainer`,
      `surfaceContainerHigh`, `onSurface`, and `onSurfaceVariant`, derived
      from the existing Iceberg palette.
- [x] Add `elevationLevel1`..`elevationLevel4` objects (`blurPx`, `offsetY`,
      `alpha`), modeled on the DankMaterialShell `Theme.qml` tokens.
- [x] Keep all existing properties and signals unchanged so widgets do not
      break.
- [x] Make `applyKdeColors` recompute the derived surfaces on re-application.

### feat(shell): Extract shared popup transition helper

Files:
- create `quickshell/.config/quickshell/components/PopupTransition.qml`
- edit `quickshell/.config/quickshell/shell.qml`

Check: make test

- [x] Create a reusable component exposing `startClose(callback)`, an
      open/close `NumberAnimation` pair, a transition `ShaderEffect`
      (dissolve default, optional per-popup shader), and
      `playingTransition`/`transitionProgress` properties.
- [x] Parameterize duration open/close, easing, shader path, and bg color.
- [x] Delete the duplicated ~150-line transition block from each of the 5
      loader `Component`s in `shell.qml` and use the shared helper.
- [x] Preserve each popup's shader choice (dissolve/crtwipe/signallock/fade)
      and the `Component.onCompleted` open anim so popups animate in on
      first show.
- [x] Leave the `SplitParser` `onRead` telemetry handler untouched except for
      the loader boilerplate removal.

### feat(shell): Adopt per-screen Scope/Variants pattern

Files:
- edit `quickshell/.config/quickshell/shell.qml`

Check: make test

- [x] Convert the `Variants { model: Quickshell.screens ...
      SpectrumVisualizer }` block to the `Scope { Variants { ... } }`
      per-screen pattern from the docs, keeping SpectrumVisualizer per
      screen. No behavior change.

## v0.3.0

### feat(statusbar): Polish StatusBar

Files:
- edit `quickshell/.config/quickshell/components/StatusBar.qml`

Check: make test

- [ ] Apply `Theme.radius` and an elevation shadow to bar slices.
- [ ] Replace hardcoded `implicitWidth`/`Layout.preferredWidth` ratios with a
      responsive `RowLayout` (left/center/right) using
      `Layout.fillWidth: true`.
- [ ] Marquee `focusedTitle` when it overflows (Persona-Quickshell
      `Widgets/Marquee.qml` pattern).
- [ ] Add hover scale and an active accent to the media slice. Keep
      telemetry-driven metadata.

### feat(tasktracker): Polish TaskTracker

Files:
- edit `quickshell/.config/quickshell/components/TaskTracker.qml`

Check: make test

- [ ] Add hover scale and press feedback to pinned-app delegates. Selected
      state uses `Theme.surfaceContainerHigh` plus a border.
- [ ] Round the unpinned running-app repeater chips with `Theme.radius` and
      a subtle background.
- [ ] Keep the native `ToplevelManager` to kdotool fallback logic intact
      (KDE-correct).

### feat(mediahud): Polish MediaHUD

Files:
- edit `quickshell/.config/quickshell/components/MediaHUD.qml`

Check: make test

- [ ] Add `Theme.radius` and elevation to the card. Crop album art with
      `Theme.radius` and add a `MultiEffect` shadow.
- [ ] Marquee the track title and album when they overflow.
- [ ] Use `Theme.radius` on the scrubber. Keep the `mediaPositionStale`
      indeterminate behavior.
- [ ] Add hover and press feedback to prev, play, and next.

### feat(wifi): Polish WifiWidget and BluetoothControlCenter

Files:
- edit `quickshell/.config/quickshell/components/WifiWidget.qml`
- edit `quickshell/.config/quickshell/components/BluetoothControlCenter.qml`

Check: make test

- [ ] Apply `Theme.radius` and elevation to cards and list rows.
- [ ] Marquee the SSID when it overflows. Highlight the active row with
      `Theme.surfaceContainerHigh`.
- [ ] Keep the expand/collapse and spinner behavior.

### feat(applauncher): Polish AppLauncher

Files:
- edit `quickshell/.config/quickshell/components/AppLauncher.qml`

Check: make test

- [ ] Round the search field with `Theme.radius`. Selected row uses
      `Theme.surfaceContainerHigh` plus a border. Hover scale on rows.
- [ ] Keep `DesktopEntries`, the filter, and the Ctrl+N/P/J/K bindings.

## v0.4.0

### docs(readme): Document aesthetic and inspiration

Files:
- edit `README.md`

- [ ] Add an "Aesthetic and inspiration" section: Iceberg Dark palette,
      Lain-adjacent (not pure-Lain), Departure Mono + Maple Mono, blue
      roses, Copland OS braille glyph, "navishell" name.
- [ ] List adopted references with adaptation notes: DankMaterialShell
      (surface and elevation roles, spring curves, shared Theme) and
      Persona-Quickshell (Scope/Variants per-screen, Marquee, MultiEffect
      glow and mask).
- [ ] State explicit exclusions: no wallpaper or matugen dynamic theming, no
      Material 3 reskin, no anime wallpaper look.
- [ ] Credit both reference projects. Expand the existing Credits with what
      was adopted versus what was kept as rice identity.
- [ ] This item belongs to the implementation agent. The plan-mode agent does
      not edit non-plan docs.

### test: Validate the revamp

Files:
- edit `Makefile`

Check: make test

- [ ] Run `qmllint` on every edited QML file, when available.
- [ ] Run `make test`, `make test-bash`, and `make test-py`. All must pass.
- [ ] Restart the shell via `make shell`. Verify visually: popups open and
      close with the shared transition, radius and shadow render, the
      marquee scrolls on overflow, and the bar is responsive.
- [ ] Regression-check battery, wifi, media, volume, brightness, keyboard,
      and focus telemetry. The existing bash tests cover command formats.

## Out of scope (v2 candidates)

- `Quickshell.Services.Mpris` migration to replace the playerctl pipe.
- Wallpaper and matugen dynamic theming (explicitly excluded).
- New widgets: clock capsule, volume/brightness OSD, search layer.
- Per-monitor wallpaper support.

## Risks and notes

- `Theme.qml` is a `pragma Singleton`. Adding derived computed properties
  must not break `applyKdeColors` re-application.
- The shared transition helper must preserve per-popup shader choice and the
  first-show open anim.
- The `SplitParser` telemetry parsing in `shell.qml` is unchanged. Do not
  touch the `onRead` handler except for loader boilerplate removal.

## Quality gate (lccst)

- Delegate the format, lint, test, and build gate to lccst `/verify` when
  lccst is available. The per-feature `Check:` target is `make test`. A step
  with no command is `skipped`. A step after a failure is
  `skipped_after_failure`.
- When lccst is absent, use the Tooling Ladder: prefer the task runner
  (`Makefile`) over a language manifest. A runner counts only when its file
  declares the command.
- `/jh:plan` calls lccst `/init` for project context and `/tooling` for
  runner commands. `/jh:check` calls lccst `/verify`. `/jh:clear` calls
  `/compliance` and `/audit`. One hop only. When lccst is absent, read the
  `Makefile` directly.
- Mark an item done only when the code and its check pass. Clear each
  completed version with `/jh:clear` after the gate passes.
