---
title: Source tree
sidebar_position: 2
description: Every folder in the repository and the package layout of source/.
---

# Source tree

## Repository root

| Path | Contents |
|---|---|
| `source/` | all engine Haxe code — 559 modules in 44 packages (plus 29 modules under `source-haxelib-patches/`) |
| `source/source-haxelib-patches/` | whole-file overrides of `flixel`, `openfl`, `lime`, `flxanimate`, `funkin.vis` ([details](./haxelib-patches.md)) |
| `assets/` | asset libraries: `preload/`, `shared/`, `songs/`, `week*/`, `videos/`, `fonts/`, `embed/` |
| `mods/` | user mods; ships with the `bf-clicker` Python example, the `phoenix-showcase` Lua feature tour, the Windows-only `win32modchart` GDI modchart test, `transparency-test`, the `shaders` pack and the `psych-scripts` submodule |
| `example_mods/` | `modTemplate.zip` and script templates |
| `source/android/src/quack/fnf/phoenix/android/` | Java injected into Android builds (`PhoenixCore`, `PhoenixDisplay`, `PhoenixInput`, `PhoenixMedia`, `PhoenixMediaService`, `PhoenixStorage`) |
| `art/` | icons and developer build scripts |
| `setup/` | haxelib bootstrap (`windows.bat`, `unix.sh`), MSVC fix, Android STL copy, URI registration |
| `source/templates/` | Lime project templates (`MainActivity.java`, `AndroidManifest.xml`, iOS `Info.plist`) |
| `tools/` | repository tooling |
| `tests/` | test project |
| `docs/` | legacy docs: `ANDROID_PLATFORM.md`, script templates, the old JS Engine PDF |
| `website/` | this documentation site |
| `project.hxp` | the Lime project, written in Haxe ([details](../getting-started/project-configuration.md)) |
| `hmm.json` | pinned haxelib dependencies |
| `checkstyle.json` / `hxformat.json` | lint and formatter configuration |
| `modsList.txt` | enabled/disabled mods |
| `gamemode.ini` | Feral GameMode profile (Linux) |

Documentation files at the root: `README.md` (features and the patch system),
`BUILDING.md` (build instructions), `CODESTYLE.md` (per-language style rules),
`AGENTS.md` (canonical instructions for AI agents), `TODO.md`, `THECHANGELOG.md`,
`URI.MD` (the `phoenix://` scheme).

## Packages in `source/`

| Package | Modules | Role |
|---|---|---|
| *(root)* | 4 | `Main` (entry point), `import.hx` (implicit imports), `Dialog`, `Windows` |
| `android` | 1 (+14) | `PsychJNI` plus the `android.platform` JNI bridges; `android/src/` holds the Java |
| `android.platform` | 14 | Android services — display, input, haptics, media, storage, lifecycle |
| `backend` | 111 | engine services — paths, prefs, conductor, controls, mods, state bases |
| `backend.deeplink` | 4 | `phoenix://` URI parsing and routing |
| `backend.game` | 1 | `DoidoPreloader` |
| `data` | 6 | `Song`, `Section`, `StageData`, `ExtraVocals`, `StageEditorCore`, `StageUndoStack` — the chart/stage data model |
| `debug` | 7 | FPS counter, memory sampling, crash diagnostics |
| `debug.mem` | 1 | memory sampling (has a C++ include) |
| `debug.profiler` | 2 | hotspot and native frame profilers (native `build.xml`) |
| `debug.system` | 1 | `SystemInfo` |
| `editors` | 12 | chart, character, stage, dialogue, week, menu-character, note-splash editors |
| `editors.charting` | 8 | grid, sections, waveform, selection, save/load, events |
| `editors.helpers` | 5 | per-editor helper modules |
| `states` | 25 | title, main menu, story, freeplay, mods, credits, achievements, loading, error |
| `states.helpers` | 4 | freeplay, mods menu, gameplay changers |
| `states.substates` | 9 | pause, game over, gameplay changers, reset score |
| `play` | 3 | `PlayState`, `BaseStage`, `CutsceneHandler` |
| `play.helpers` | 37 | the split halves of `PlayState` |
| `play.objects` | 4 | rating/judge/MS popups, sustain splash |
| `objects` | 35 | `Note`, `Character`, `Alphabet`, icons, dialogue, menu items |
| `objects.ui` | 2 | `CustomFlxUI`, `EditorTooltips` |
| `options` | 15 | options menus and the `Option` model |
| `options.helpers` | 2 | note-colour preview, shared menu logic |
| `psychlua` | 16 | Lua/Python/HScript hosts, `Convert`, modchart sprites |
| `psychlua.callbacks` | 22 | the Lua standard library, grouped by topic |
| `psychlua.pystdlib` | 19 | the Python standard library |
| `modchart` | 12 | modifier model, event manager, playfield, easing, output |
| `modchart.modifiers` | 36 | one module per modifier (`Drunk`, `Bounce`, `CenterRotate`, …) |
| `modchart.lab` | 8 | the Modchart Lab: catalog, keyframes, export |
| `stages` | 13 | hardcoded base-game stages |
| `stages.objects` | 13 | stage props (train, tankmen, A-Bot speaker, …) |
| `shaders` | 76 | GLSL effects, mostly `*Shader` + `*Effect` pairs |
| `music` | 1 | the freeplay music player |
| `mobile` | 4 | touch controls, storage, first-run copy state |
| `mobile.flixel` | 4 | virtual pad, hitbox and button overrides |
| `mobile.files` | 2 | file picker, mod zip installer |
| `mobile.options` | 1 | `MobileOptionsSubState` |
| `ios.platform` | 4 | iOS display, platform, std-fire and storage bridges |
| `utils` | 6 | platform detection, native calls, memory, dates |
| `system` | 1 | `Window` |
| `headers` | 6 | `typedef` re-export modules |
| `hxluajit` | 1 | `BionicStdio` for Android LuaJIT |
| `flxanimate` | 1 | `PsychFlxAnimate` override |

Library overrides of `flixel`, `openfl`, `lime`, `flxanimate` and `funkin.vis` live under
`source/source-haxelib-patches/` (29 modules) and are described in
[the patch page](./haxelib-patches.md).

## Naming and layout conventions

- **One public type per module**, file name equal to the type name.
- **Helpers are static** and take the owning state as the first parameter.
- **State classes stay thin**: a helper module's name and package say where the logic lives,
  so relocated code needs no marker comments recording where it came from.
- **`*Shader` / `*Effect` pairs**: the shader holds the GLSL, the effect wraps it with
  animatable parameters and an `update(elapsed)`.
- **Platform-specific code** lives in `utils/`, `mobile/`, `android/` rather than inside
  gameplay files; gameplay code should rarely contain `#if android`.

See the [code reference](../reference/index.md) for a per-package type listing generated
from the sources.
