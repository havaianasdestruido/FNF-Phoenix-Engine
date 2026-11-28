---
title: Screens and their pages
sidebar_position: 0
description: How the screen pages and the screenshot gallery work, and how to capture a real screenshot of any screen.
---

# Screens and their pages

This section has one page per screen the engine can display: boot, title, the menus,
gameplay, its overlays, and the support screens. Each page explains what the screen is
for, which code owns it, and what its widgets actually are — positions, sizes and strings
taken from the state source files themselves.

**[Screenshot gallery](./gallery.md)** is the companion page with the actual pictures.

## The screenshots come from the README

The gallery is generated from the `## Screenshots` section of
[`README.md`](https://github.com/havaianasdestruido/FNF-Phoenix-Engine#screenshots) —
the same images, the same `<details>` groups, the same captions. `npm run gen:screens`
(`website/scripts/generate-screenshots.mjs`) parses that section at build time and emits
both the gallery page and the manifest behind the homepage strip, importing each PNG
straight from `res/img/`, so the site ships no second copy of any screenshot.

That keeps one source of truth: **add a screenshot to the README and the site follows**.
A README entry needs an image line and an italic caption line under it:

```markdown
![Freeplay song selection and search.](res/img/freeplay.png)

*Freeplay song selection and search.*
```

`npm run gen:screens` fails when an entry points at a missing file, has a duplicate file
name, or has no caption, and `npm run test:seo` (`tests/screenshots.test.mjs`) covers the
parser and the README itself.

## No fabricated captures

The images must be **real captures of the running game**. An earlier revision of these
pages showed layout reconstructions composed from the shipped art by a Python generator;
they were produced without a GPU or a display server and did not match what the game
really renders, so they were removed rather than passed off as screenshots. Do not
re-introduce generated "captures" here or in the README.

The settings the current set was captured with, so a new one matches:

- 1280×720 windowed (the `project.hxp` default), 100 % scale, no mobile virtual pad.
- `F2` saves to `./screenshots/` through `backend.SSPlugin`; Photo Mode (`Pause → Photo
  Mode`) gives the HUD-off variant.
- Base game, no mods enabled, default `ClientPrefs` (up-scroll, classic notes, VCR font).
- One frame per screen, taken after the intro transition finished.

## Related pages

- [Screenshot gallery](./gallery.md) — every image from the README, grouped.
- [State flow](../architecture/state-flow.md) — how the screens connect.
- [PlayState](../subsystems/playstate.md) — the gameplay screen in depth.
- [Options menu](../subsystems/options-menu.md) — every category and setting.
