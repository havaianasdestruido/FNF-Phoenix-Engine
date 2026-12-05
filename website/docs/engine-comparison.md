---
title: Differences between the other FNF engines
sidebar_label: Differences vs. other engines
sidebar_position: 2
slug: /engine-comparison
description: How Phoenix differs from Psych Engine, Kade Engine and Codename Engine, with a full feature matrix.
---

# Differences between the other FNF engines

Phoenix is not the only *Friday Night Funkin'* engine, and it is not trying to be.
Each of the engines compared here was built for a different player:

- **Psych Engine** is the de-facto standard for softmodded content and the base
  Phoenix inherits its mod contract from.
- **Kade Engine** is the 2021 performance-and-input overhaul that popularised
  replays, accuracy displays and custom keybinds.
- **Codename Engine** is an HScript-first engine that tries to make *everything*
  softcoded — data files, states, editors and updates.
- **Phoenix Engine** is a Psych-lineage engine (via JS Engine) focused on
  performance on weak hardware, three scripting languages, mobile support and
  player-facing accessibility and diagnostics.

This page explains where Phoenix overlaps with each engine, where it adds
something they do not have, and — just as importantly — where they are still
ahead. It ends with a [full feature matrix](#full-feature-matrix).

:::note[Scope and method]

The comparison is a static review of each public repository on **2026-12-05**:
Phoenix `main` (`96800b0`), Psych Engine **1.0.4** (the repository is archived at
that release), Kade Engine's `stable` branch (last pushed 2023-08-05) and
Codename Engine `main` (v1.0.1 release, still active). A capability counts as
**implemented** only when the engine ships it and it works without source
changes. A mod that reproduces it with scripting does **not** count, and
features hidden behind an optional build flag count as **partial**. This is a
source-level comparison, not a playtest of every feature on every platform.

:::

## At a glance

| Engine | Lineage | What it is best at | How Phoenix differs |
| --- | --- | --- | --- |
| **Psych Engine** | Vanilla FNF 0.2.7.1 → Psych | The largest mod ecosystem, a mature Lua/HScript API, translations and a complete editor suite | Keeps the Psych mod/folder contract, then adds Python, script security, mobile, accessibility and performance tooling |
| **Kade Engine** | Vanilla FNF 0.2.7.1 | Low-latency input, accuracy/score presentation, replays and an interactive offset test | Modern scripting, editors and platforms; Phoenix still has no replay system or StepMania import |
| **Codename Engine** | YoshiCrafter Engine → independent codebase | HScript that can replace nearly the whole engine, XML/meta data, addons and advanced editors | Psych-format compatibility, Lua/Python, Android/iOS and native integrations; it does not load CNE mods |
| **Phoenix Engine** | Psych → JS Engine → Phoenix | Mobile, performance profiles, three script hosts, accessibility, diagnostics and Psych mod compatibility | The only engine here with Android support, Python, a script sandbox and adaptive performance |

## Psych Engine

Psych is the closest relative: JS Engine — the project Phoenix forked — is itself
a performance-oriented Psych fork. Phoenix deliberately keeps Psych's **mod
contract**, so most Psych mods are expected to load without changes.

### What carries over

- `mods/<name>/` folders with `characters/`, `stages/`, `weeks/`, `songs/`,
  `scripts/`, `custom_events/` and `custom_notetypes/`.
- Psych's JSON chart format, including event notes, custom note types, decimal
  BPM and per-section camera/Gf/alt flags.
- Lua and HScript scripting, the `Function_Stop`/`Function_Continue` sentinels
  and the usual `onCreatePost`/`onUpdatePost`/`onNoteHit` hook names.
- The Psych editor family: chart, character, stage, week, dialogue, dialogue
  character, menu character and note-splash tools.
- Achievements, dialogue boxes, video cutscenes, shaders and Discord RPC.

### What Phoenix adds on top

- **Python scripting** through Hython, mirroring the Lua API, so a mod can be
  Python-only, Lua + Python, or HScript + Lua + Python.
- **A script security sandbox** that scans Lua, Python and standalone HScript
  before the interpreter runs and blocks filesystem, network, process and
  native-reflection access by default. It can be disabled per mod in the Mods
  menu. Psych has no equivalent layer.
- **Mobile support** — Android touch controls, safe-area/cut-out handling,
  haptics, a MediaSession/Media3 bridge and storage permissions — in the same
  branch as desktop.
- **Accessibility and comfort** as a first-class options category: high contrast,
  reduced motion, colorblind note palettes, lane glyphs, UI scaling and
  hold-to-confirm destructive actions.
- **Performance tooling** that Psych does not ship: adaptive performance,
  memory profiles (including a low-memory mode), a benchmark screen, a RAM graph,
  1% low statistics and a maximum-rendered-notes cap.
- **Platform integration**: `phoenix://` deep links, desktop notifications,
  Windows transparent/click-through windows, Linux GameMode, safe mode, crash
  bundles and a settings export/import.

### Where Psych is still ahead

- **Ecosystem and documentation.** The vast majority of published softmods target
  Psych, and its wiki is the reference every other engine is measured against.
  Phoenix can run many of them, but it cannot replace that community overnight.
- **Translations.** Psych 1.0 ships a `Language` loader, a language picker and
  translated assets. Phoenix has a `locale` preference placeholder, but no
  loader or picker yet (see the localization gap in the roadmap).
- **V-Slice chart conversion and export.** Psych's chart editor can convert
  Funkin' V-Slice charts to Psych JSON and export back. Phoenix reads Psych 1.0
  `format` charts at runtime, but does not parse V-Slice JSON.
- **A smaller, flatter source tree.** Psych keeps almost everything in
  `source/`; Phoenix splits gameplay into `play/helpers/`, menus into
  `states/helpers/` and so on. The split is deliberate, but Psych's layout is
  the one most modders already know.
- **Upstream stability.** Psych 1.0.4 is a frozen, widely tested baseline.
  Phoenix moves faster and therefore carries more compatibility risk.

### Compatibility

Most Psych mods should load, with two caveats: scripts that call `os.*`, `io.*`,
`require`, `loadstring`, `Sys.command` or similar are blocked by the sandbox
until the player trusts that mod, and functions added by *other* Psych forks
(not upstream Psych) are not guaranteed to exist. If a mod ships its own engine
build or patches Psych internals, it needs a real port.

## Kade Engine

Kade Engine is the oldest engine in this comparison. It is a heavily modified
vanilla FNF 0.2.7.1 — not a Psych fork — and it introduced or popularised many
quality-of-life features that later engines absorbed.

### What Kade still does better

- **Replays.** Kade records and replays input, stores replay files and shows a
  replay analysis and results screen. Phoenix's roadmap explicitly lists a
  deterministic replay layer as missing; Psych and Codename do not have one
  either.
- **Interactive offset calibration.** Kade's *Time your offset* option runs a
  live test and writes the measured offset. Phoenix has separate note, audio and
  Bluetooth offsets, but they are manual sliders.
- **StepMania import.** Kade can load `.sm` simfiles behind `FEATURE_STEPMANIA`
  on desktop. Phoenix, Psych and Codename cannot import StepMania charts.
- **A small reference codebase.** About 95 Haxe files make Kade easy to read as a
  2021-era example of input, scoring and replay design.

### What Phoenix adds over Kade

- General-purpose **Lua, Python and HScript** scripting. Kade's Lua is limited to
  `modchart.lua` and is gated behind `FEATURE_LUAMODCHART` on Windows; there is no
  general mod API.
- Psych-compatible **mod folders**, custom events, custom note types, custom
  substates and scripted states.
- The full **editor suite** (character, stage, week, dialogue and note-splash
  editors), not just a chart editor and a stage-position debugger.
- **Android (plus an iOS core layer)**, touch controls, accessibility options,
  adaptive performance, memory profiles, diagnostics, deep links and
  notifications.
- A modern **Psych chart parser** with Psych 1.0 `format` support.

### Compatibility

Kade mods are **not** drop-in. Kade uses Polymod for asset replacement, its own
chart `eventObjects`, a Lua modchart API and a replay format; none of those are
loaded by Phoenix. Individual legacy FNF JSON charts may still open, but a Kade
mod as a whole needs a port.

## Codename Engine

Codename Engine grew out of YoshiCrafter Engine into an independent HaxeFlixel
codebase. It is the most ambitious of the three about **softcoding the engine
itself**: if a screen exists, Codename wants a script to be able to replace it.

### Where Codename is ahead

- **Full-engine HScript softcoding.** Every state and substate can be overlaid or
  replaced through `data/states/<Name>.hx`, with script packs, global scripts,
  public/static variables and cancellable event objects.
- **Data formats.** XML definitions for characters, stages and weeks; a
  `songs/<name>/meta.json` folder layout; auto-detected difficulties; per-song
  scripts; song variations; and arbitrary per-strumline vocal stems.
- **Editors.** The chart, character, stage and **alphabet** editors share
  undo/redo and unsaved-work handling, and the chart editor autosaves. Codename
  can also create a song, difficulty or variation in-engine; Phoenix's chart
  editor is text-field based for difficulty creation.
- **Addons and load priority.** Addons can layer over the core and other mods,
  and players can disable individual addons. Phoenix has global mods but no
  priority-based addon system.
- **Hot reload and developer tools.** F5 reloads scripts without restarting the
  context, and a console (F2) and live inspector (F4) are built in.
- **A real auto-updater.** Codename downloads the new executable and changed
  assets. Phoenix only checks for updates and opens the release page.
- **Translations and co-op.** A complete translation loader/picker, plus true
  opponent and local co-op modes with P2 bindings.
- **Performance-minded defaults.** A low-memory mode, ratio-aware scaling and
  forks of common libraries tuned for the engine.

### What Phoenix adds over Codename

- **Lua and Python** in addition to HScript. Codename is HScript-only by design;
  Phoenix's identity is the three-host mix.
- **Psych/JS compatibility** — mod folders, chart format and hook names. Codename
  can parse Psych and V-Slice *charts*, but Psych Lua/HScript mods and folder
  layouts are not drop-in.
- **Mobile** — Android is supported today and iOS has a working core platform
  layer. Codename's README lists web and mobile as future work.
- **Script security**, accessibility, adaptive performance, benchmarks,
  diagnostics, crash bundles, safe mode, deep links, notifications and
  settings backup.
- **A player-facing widescreen option** (16:10, 9:17 and custom ratios) and
  native transparent-window controls.

### Compatibility

Codename mods do not load in Phoenix. The HScript APIs, XML data, `meta.json`
layout and event-object model are different, and Phoenix deliberately keeps the
Psych/JS contracts working instead of adopting CNE's formats. Chart-level
interop exists only in the other direction (Codename reads Psych and V-Slice
charts).

## What Phoenix has that the other three do not

These are the capabilities that are unique to Phoenix among the four engines
compared here.

- **[Python mods](./modding/python-scripting.md)** through Hython, alongside Lua
  and HScript.
- **A default-on [script sandbox](./modding/script-security.md)** for all three
  languages.
- **[Android support](./subsystems/mobile.md) in the main branch**, with touch
  controls, haptics, a MediaSession bridge, cut-out handling and Android TV
  policy.
- **[An accessibility category](./subsystems/options-menu.md)** with high
  contrast, reduced motion, colorblind note palettes, lane glyphs, UI scaling
  and hold-to-confirm.
- **Adaptive performance**, **memory profiles**, a **benchmark screen**, **RAM
  graph**, **1% low statistics** and a maximum-rendered-notes cap. See
  [Adaptive performance](https://github.com/havaianasdestruido/FNF-Phoenix-Engine/blob/main/docs/ADAPTIVE_PERFORMANCE.md)
  and [Low memory mode](https://github.com/havaianasdestruido/FNF-Phoenix-Engine/blob/main/docs/LOW_MEMORY_MODE.md).
- **Native [widescreen](https://github.com/havaianasdestruido/FNF-Phoenix-Engine/blob/main/docs/WIDESCREEN.md)**
  and **transparent, click-through windows**.
- **[`phoenix://` deep links](./subsystems/deep-links.md)**, desktop
  notifications, safe mode, crash bundles, diagnostic reports, a mod health
  report and settings export/import.
- **[Early/Late note ratings](https://github.com/havaianasdestruido/FNF-Phoenix-Engine/blob/main/docs/EARLY_LATE.md)**,
  selectable health-icon style sets and extra vocal stems.
- **Freeplay search and filters**, a results screen, and a pause/resume
  countdown.

Some of these are player-facing polish rather than engine architecture, but they
are the reason someone picks Phoenix over a stock Psych build.

## Where Phoenix still has catching up to do

The honest list, in roughly descending order of impact:

- **Replays and determinism** — Kade has them; Phoenix has an explicit roadmap
  entry and no implementation.
- **Translations** — Psych and Codename both ship a loader, picker and translated
  assets; Phoenix does not.
- **V-Slice chart interchange** — Psych's editor can convert and export V-Slice;
  Phoenix only reads Psych 1.0 `format` charts.
- **StepMania import** — Kade can load `.sm` files; Phoenix cannot.
- **Codename's data model** — XML definitions, `meta.json`, song variations,
  global charts and custom chart/character properties are all still backlog.
- **True local co-op** — Phoenix's `bothSides` lets one player hit both sides;
  it is not a second player with P2 bindings.
- **Hot reload and an in-engine console/inspector** — Codename has both.
- **An auto-updater that installs** — Phoenix only links to the release page.
- **Alphabet and in-engine song/difficulty creation** — Codename has them;
  Phoenix does not.
- **Unlimited strumlines** — none of the four engines support them; Phoenix's
  fixed player/opponent lines are not a regression, just an open limitation.

## Compatibility at a glance

| You have… | Loads in Phoenix? | What to expect |
| --- | --- | --- |
| A Psych Engine mod | ✅ Mostly | Psych folder contract, Lua/HScript and Psych JSON charts; the sandbox may block dangerous calls until the mod is trusted |
| A JS Engine mod | ✅ | Direct lineage; JS Engine is the project Phoenix forked |
| A Psych 1.0 `format` chart | ✅ | Converted at load time by `data.Song` |
| A Funkin' V-Slice chart | ❌ | No V-Slice JSON parser; convert it with Psych's chart editor first |
| A Kade mod | ❌ | Polymod layout, Kade event objects and replay/modchart APIs are not loaded; a legacy chart alone may still open |
| A Kade replay | ❌ | Phoenix has no replay layer |
| A Codename mod | ❌ | HScript/XML/`meta.json` layout, not the Psych contract |
| A Codename chart | ❌ | CNE's chart format is not parsed; Psych-format charts are |

## Full feature matrix

Legend: **✅** implemented and shipped · **🟡** partial, optional or build-flag
gated · **❌** not implemented in the engine.

| Area | Feature | Phoenix | Psych | Kade | Codename |
| --- | --- | :---: | :---: | :---: | :---: |
| Platforms | Desktop (Windows / Linux / macOS) | ✅ | ✅ | ✅ | ✅ |
| Platforms | Android | ✅ | ❌ | ❌ | ❌ |
| Platforms | iOS | 🟡 | ❌ | ❌ | ❌ |
| Platforms | Web (HTML5) | 🟡 | ✅ | ✅ | ❌ |
| Platforms | Flash / Adobe AIR | 🟡 | ❌ | ❌ | ❌ |
| Platforms | Discord Rich Presence | ✅ | ✅ | ✅ | ✅ |
| Platforms | Auto-updater that downloads and installs | 🟡 | ❌ | ❌ | ✅ |
| Platforms | Crash handler | ✅ | ✅ | ❌ | ✅ |
| Platforms | Safe mode / recovery boot | ✅ | ❌ | ❌ | ❌ |
| Platforms | Deep links (`phoenix://`) | ✅ | ❌ | ❌ | ❌ |
| Platforms | Desktop notifications | ✅ | ❌ | ❌ | ❌ |
| Platforms | Custom aspect ratio / widescreen | ✅ | ❌ | ❌ | 🟡 |
| Scripting | Lua | ✅ | ✅ | 🟡 | ❌ |
| Scripting | HScript | ✅ | ✅ | ❌ | ✅ |
| Scripting | Python | ✅ | ❌ | ❌ | ❌ |
| Scripting | Script security sandbox | ✅ | ❌ | ❌ | ❌ |
| Scripting | Custom events | ✅ | ✅ | 🟡 | ✅ |
| Scripting | Custom note types | ✅ | ✅ | ❌ | ✅ |
| Scripting | Custom substates | ✅ | ✅ | ❌ | ✅ |
| Scripting | Scripted states / state overlays | ✅ | 🟡 | ❌ | ✅ |
| Scripting | Global scripts / shared script scope | ✅ | ✅ | ❌ | ✅ |
| Scripting | Script hot reload | ❌ | ❌ | ❌ | ✅ |
| Modding | Addons with load priority | ❌ | ❌ | ❌ | ✅ |
| Modding | Universal asset replacement | 🟡 | 🟡 | ✅ | ✅ |
| Modding | Mods menu / per-mod settings | ✅ | ✅ | 🟡 | ✅ |
| Modding | Psych mod compatibility | ✅ | ✅ | ❌ | 🟡 |
| Modding | Codename mod compatibility | ❌ | ❌ | ❌ | ✅ |
| Modding | XML character / stage / week data | ❌ | ❌ | ❌ | ✅ |
| Modding | Song folder + `meta.json` + variations | ❌ | ❌ | ❌ | ✅ |
| Modding | Extra vocal stems per strumline | ✅ | ❌ | ❌ | ✅ |
| Charts | Psych JSON chart format | ✅ | ✅ | ❌ | ✅ |
| Charts | Modern chart import (Psych 1.0 / V-Slice) | 🟡 | ✅ | ❌ | ✅ |
| Charts | Codename chart format | ❌ | ❌ | ❌ | ✅ |
| Charts | StepMania `.sm` import | ❌ | ❌ | ✅ | ❌ |
| Editors | Chart editor | ✅ | ✅ | ✅ | ✅ |
| Editors | Character editor | ✅ | ✅ | ❌ | ✅ |
| Editors | Stage editor | ✅ | ✅ | 🟡 | ✅ |
| Editors | Week editor | ✅ | ✅ | ❌ | ❌ |
| Editors | Dialogue editor | ✅ | ✅ | ❌ | ❌ |
| Editors | Note splash editor / debugger | ✅ | ✅ | ❌ | ❌ |
| Editors | Alphabet editor | ❌ | ❌ | ❌ | ✅ |
| Editors | Undo/redo + autosave | ✅ | ✅ | ❌ | ✅ |
| Editors | In-engine song / difficulty creation | ❌ | ❌ | ❌ | ✅ |
| Editors | Multi-strumline charts and editor | ❌ | ❌ | ❌ | ❌ |
| Gameplay | Note/audio offset | ✅ | ✅ | ✅ | ✅ |
| Gameplay | Interactive offset calibration | ❌ | ❌ | ✅ | ❌ |
| Gameplay | Ghost tapping | ✅ | ✅ | ✅ | ✅ |
| Gameplay | Downscroll / middlescroll | ✅ | ✅ | ✅ | ✅ |
| Gameplay | Keyboard rebinding | ✅ | ✅ | ✅ | ✅ |
| Gameplay | Gamepad support and rebinding | 🟡 | 🟡 | 🟡 | 🟡 |
| Gameplay | Touch controls / mobile UI | ✅ | ❌ | ❌ | ❌ |
| Gameplay | Botplay | ✅ | ✅ | ✅ | ✅ |
| Gameplay | Hitsounds | ✅ | ✅ | ✅ | ❌ |
| Gameplay | Health icon style sets | ✅ | ❌ | ❌ | ❌ |
| Gameplay | Early/Late ratings | ✅ | ❌ | ❌ | ❌ |
| Gameplay | Accuracy presets / custom hit windows | ✅ | 🟡 | ✅ | 🟡 |
| Gameplay | Replays | ❌ | ❌ | ✅ | ❌ |
| Gameplay | Results screen | ✅ | ❌ | ✅ | ❌ |
| Gameplay | Achievements | ✅ | ✅ | ❌ | ❌ |
| Gameplay | Opponent / local co-op modes | 🟡 | ❌ | ❌ | ✅ |
| Presentation | Modcharts | ✅ | ✅ | ✅ | ✅ |
| Presentation | Runtime shaders | ✅ | ✅ | ✅ | ✅ |
| Presentation | Video cutscenes | ✅ | ✅ | ✅ | ✅ |
| Presentation | Dialogue system | ✅ | ✅ | ✅ | ✅ |
| Presentation | Freeplay search / filters | ✅ | ❌ | ❌ | ❌ |
| Presentation | Localization / translations | ❌ | ✅ | ❌ | ✅ |
| Performance | Adaptive performance | ✅ | ❌ | ❌ | ❌ |
| Performance | Low-memory mode / profiles | ✅ | ❌ | ❌ | ✅ |
| Performance | Benchmark / performance test screen | ✅ | ❌ | ❌ | ❌ |
| Performance | RAM graph / 1% low statistics | ✅ | ❌ | ❌ | 🟡 |
| Performance | Crash bundles / diagnostic export | ✅ | 🟡 | ❌ | 🟡 |
| Performance | Mod health report | ✅ | ❌ | ❌ | ❌ |
| Performance | Settings export / import | ✅ | ❌ | ❌ | ❌ |
| Accessibility | Accessibility category (reduced motion, contrast) | ✅ | 🟡 | ❌ | 🟡 |
| Accessibility | Colorblind note palettes | ✅ | ❌ | ❌ | ❌ |
| Accessibility | UI scaling | ✅ | ❌ | ❌ | ❌ |
| Accessibility | Hold-to-confirm / large touch targets | ✅ | ❌ | ❌ | ❌ |
| Accessibility | Pause / resume countdown | ✅ | ❌ | ❌ | ❌ |

### Matrix notes

- **Web (HTML5)** — Phoenix builds and runs, and the docs site embeds the game,
  but mods are disabled on web and video playback is unavailable; it is still
  described as work in progress. Psych and Kade ship browser builds. Codename
  lists web as planned.
- **Flash / AIR** — Phoenix keeps a compiling Flash/AIR target with features
  gated off, not a fully supported platform. The other three do not target it.
- **Lua (Kade)** — Kade's Lua is a modchart API (`FEATURE_LUAMODCHART`, Windows
  only), not a general scripting layer.
- **Scripted states (Psych)** — Psych can open custom substates, but it cannot
  overlay or replace arbitrary screens the way Phoenix's
  [scripted states](./modding/scripted-states.md) and Codename's
  `data/states/<Name>.hx` can.
- **Custom events (Kade)** — Kade supports fixed event objects such as BPM and
  time-signature changes, not script-defined event types.
- **Universal asset replacement (Kade)** — Polymod, behind `FEATURE_MODCORE` on
  desktop. Phoenix and Psych can override many mod asset categories, but not
  arbitrary engine/Flixel files.
- **Psych mod compatibility (Codename)** — Codename parses Psych-format charts,
  but its mods are HScript/XML based and are not drop-in Psych mods.
- **Modern chart import** — Phoenix converts Psych 1.0 `format` charts at
  runtime, but does not parse Funkin' V-Slice JSON. Psych's editor converts and
  exports V-Slice; Codename parses Psych and V-Slice at runtime.
- **Stage editor (Kade)** — `StageDebugState` positions characters and stages for
  debugging; it does not edit a stage file.
- **Note splash editor** — Phoenix's splash tool is a debugger/editor for splash
  skins and offsets; Psych ships a dedicated editor state.
- **Gamepad** — All four can read a gamepad through Flixel, but persisted
  per-device rebinding is incomplete in Phoenix, Psych and Kade. Codename wires a
  default pad for P2/co-op, but its keybind UI is keyboard-first.
- **Opponent / co-op (Phoenix)** — `bothSides` lets one player hit both sides; a
  real second player with P2 bindings is still a TODO.
- **Results screen (Psych / Codename)** — Both show the score in Freeplay and the
  menus, but neither has a dedicated results state like Phoenix and Kade.
- **Crash handler vs crash bundle** — Psych and Codename show a crash
  handler/dialog. Phoenix additionally writes a zip with logs and system info.
- **Auto-updater (Phoenix)** — `checkForUpdates` and `OutdatedState` notify the
  player and open the GitHub release page; they do not download or install the
  update.
- **Accessibility (Psych / Codename)** — Both expose flashing-lights or menu-flash
  options. Neither has Phoenix's combined reduced-motion, high-contrast,
  colorblind and UI-scale set.
- **Widescreen (Codename)** — Codename has a ratio-aware scale mode, but no
  player-facing aspect-ratio option like Phoenix's.
- **Localization (Phoenix)** — The `locale` preference exists, but there is no
  language loader, translated asset library or picker yet.

## Sources

- [Phoenix Engine repository](https://github.com/havaianasdestruido/FNF-Phoenix-Engine)
  and its [roadmap](https://github.com/havaianasdestruido/FNF-Phoenix-Engine/blob/main/TODO.md)
- [Psych Engine 1.0.4](https://github.com/ShadowMario/FNF-PsychEngine)
- [Kade Engine `stable`](https://github.com/KadeDev/Kade-Engine)
- [Codename Engine](https://github.com/CodenameCrew/CodenameEngine) and its
  [feature list](https://github.com/CodenameCrew/CodenameEngine/blob/main/FEATURES.md)
