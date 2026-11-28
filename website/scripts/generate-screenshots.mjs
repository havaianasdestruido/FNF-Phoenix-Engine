#!/usr/bin/env node
/**
 * Renders the screenshot gallery from the README.
 *
 *   node scripts/generate-screenshots.mjs
 *
 * Reads the `## Screenshots` section of README.md and writes two files:
 *
 *  - `src/data/screenshots.mjs` — the manifest the homepage imports, with each
 *    PNG resolved through webpack so the site ships exactly the files the README
 *    points at (no second copy of the screenshots in the repository);
 *  - `docs/screenshots/gallery.md` — the gallery page that groups the images the
 *    same way the README does.
 *
 * Both files are generated and git-ignored: edit the README, not them. The
 * script runs from `prestart`/`prebuild`, so the site can never drift from the
 * README, and it fails the build when a referenced PNG is missing.
 */

import {mkdir, readFile, writeFile} from 'node:fs/promises';
import path from 'node:path';
import {fileURLToPath} from 'node:url';

import {parseScreenshotSection, pngSizeOf, escapeMarkdown} from './screenshot-manifest.mjs';

const scriptDir = path.dirname(fileURLToPath(import.meta.url));
const websiteRoot = path.resolve(scriptDir, '..');
const repoRoot = path.resolve(websiteRoot, '..');

const readmePath = path.join(repoRoot, 'README.md');
const manifestPath = path.join(websiteRoot, 'src', 'data', 'screenshots.mjs');
const galleryPath = path.join(websiteRoot, 'docs', 'screenshots', 'gallery.md');

/**
 * Builds a POSIX path from one directory to a README image.
 *
 * @param {string} fromDir Absolute directory the link is written from.
 * @param {string} repoRelativePath Image path as written in the README (`res/img/x.png`).
 * @returns {string} Relative POSIX path such as `../../../res/img/x.png`.
 */
function relativeLink(fromDir, repoRelativePath) {
  return path.relative(fromDir, path.join(repoRoot, repoRelativePath)).split(path.sep).join('/');
}

/**
 * Collects the groups with the pixel size of every PNG, failing loudly when a
 * README entry points at a file that does not exist.
 *
 * @param {ReturnType<typeof parseScreenshotSection>} groups Parsed README groups.
 * @returns {{title: string, images: {slug: string, file: string, alt: string, caption: string, width: number, height: number}[]}[]}
 *   Groups ready to render.
 */
function withSizes(groups) {
  return groups.map(({title, items}) => ({
    title,
    images: items.map((image) => ({
      ...image,
      ...readSize(path.join(repoRoot, image.file)),
    })),
  }));
}

/**
 * Reads a PNG's dimensions, adding the README path to any failure.
 *
 * @param {string} file Absolute path to the image.
 * @returns {{width: number, height: number}} Pixel dimensions.
 */
function readSize(file) {
  try {
    return pngSizeOf(file);
  } catch (error) {
    throw new Error(`README.md screenshot ${path.relative(repoRoot, file)}: ${error.message}`);
  }
}

/**
 * Renders `src/data/screenshots.mjs`, with one webpack import per screenshot.
 *
 * @param {{title: string, images: object[]}[]} groups Groups from {@link withSizes}.
 * @returns {string} Module source.
 */
function renderManifest(groups) {
  const imports = [];
  const groupLines = groups.map((group, groupIndex) => {
    const images = group.images.map((image, imageIndex) => {
      const binding = `shot${groupIndex}_${imageIndex}`;
      imports.push(`import ${binding} from '${relativeLink(path.join(websiteRoot, 'src', 'data'), image.file)}';`);
      const {slug, alt, caption, width, height} = image;
      return `      {slug: ${JSON.stringify(slug)}, alt: ${JSON.stringify(alt)}, `
        + `caption: ${JSON.stringify(caption)}, width: ${width}, height: ${height}, `
        + `image: ${binding}},`;
    });
    return `  {\n    title: ${JSON.stringify(group.title)},\n    images: [\n${images.join('\n')}\n    ],\n  },`;
  });

  return `// GENERATED FILE — edit the "## Screenshots" section of README.md instead.
// Regenerate with: npm run gen:screens   (also runs on prestart and prebuild)
//
// Every screenshot is imported straight from res/img/, so webpack fingerprints and
// copies the same files the README shows and the docs site keeps no second copy.

${imports.join('\n')}

/** Screenshot groups, in README order. */
export const screenshotGroups = [
${groupLines.join('\n')}
];

/** Every screenshot in one flat list. */
export const allScreenshots = screenshotGroups.flatMap((group) => group.images);

/** The README's first screenshot, used for the homepage strip and social cards. */
export const featuredScreenshot = allScreenshots[0];

/** Number of screenshots published from the README. */
export const screenshotCount = allScreenshots.length;

/** The gallery page this manifest also feeds. */
export const screenshotsPage = '/docs/screenshots/gallery';

export default {screenshotGroups, allScreenshots, featuredScreenshot, screenshotCount, screenshotsPage};
`;
}

/**
 * Renders `docs/screenshots/gallery.md`: one `##` section per README group and
 * the README's own caption text under each image.
 *
 * @param {{title: string, images: object[]}[]} groups Groups from {@link withSizes}.
 * @returns {string} Markdown page source.
 */
function renderGallery(groups) {
  const count = groups.reduce((total, group) => total + group.images.length, 0);
  const blocks = groups.map((group) => {
    const images = group.images.map((image) => {
      const caption = escapeMarkdown(image.caption || image.alt);
      return `![${escapeMarkdown(image.alt)}](${relativeLink(path.dirname(galleryPath), image.file)})\n\n*${caption}*`;
    });
    return `## ${group.title}\n\n${images.join('\n\n')}`;
  });

  return `---
title: Screenshot gallery
sidebar_position: 0.5
description: Real screenshots of Phoenix Engine's menus, gameplay, options and support screens, generated from the repository README.
---

# Screenshot gallery

Real captures of the running engine — the same ${count} screenshots the
[repository README](https://github.com/havaianasdestruido/FNF-Phoenix-Engine#screenshots)
shows, grouped the way it groups them. The images and captions live in the README;
this page is generated from it, so a new screenshot only has to be added there.

:::info[Capture settings]

1280×720 windowed, base game, no mods, default preferences, one frame per screen
after the intro transition. [Screens and their pages](./intro.md) covers what each
screen is and which code owns it.

:::

${blocks.join('\n\n')}
`;
}

const groups = withSizes(parseScreenshotSection(await readFile(readmePath, 'utf8')));

await mkdir(path.dirname(manifestPath), {recursive: true});
await mkdir(path.dirname(galleryPath), {recursive: true});
await writeFile(manifestPath, renderManifest(groups));
await writeFile(galleryPath, renderGallery(groups));

const count = groups.reduce((total, group) => total + group.images.length, 0);
console.log(`[screenshots] ${count} screenshots in ${groups.length} groups from README.md → `
  + `${path.relative(websiteRoot, manifestPath)}, ${path.relative(websiteRoot, galleryPath)}.`);
