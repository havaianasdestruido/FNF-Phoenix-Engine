#!/usr/bin/env node
/**
 * Reads the screenshot section of the repository README and turns it into the
 * data the documentation site renders.
 *
 * The README is the single place where the game's screenshots and their captions
 * are maintained: `## Screenshots` holds one `<details>` block per group, and each
 * entry is an image line (`![alt](res/img/name.png)`) followed by an italic
 * caption line (`*caption*`). Both the generated gallery page and the homepage
 * strip are built from that list, so a screenshot added to the README shows up on
 * the site after the next build with no manual step.
 *
 * The parsing and PNG header reading here are dependency-free and side-effect
 * free, which is what `tests/screenshots.test.mjs` exercises.
 */

import fs from 'node:fs';

/** Heading that opens the screenshot section of the README. */
export const SECTION_HEADING = '## Screenshots';

/** Level-2 heading that ends the screenshot section. */
const NEXT_SECTION = /^##\s+\S/;

/** `![alt](res/img/file.png)` — the only image form the section may use. */
const IMAGE_LINE = /^!\[([^\]]*)\]\((res\/img\/[A-Za-z0-9._-]+\.png)\)\s*$/;

/** `*caption*` — the italic caption printed under an image. */
const CAPTION_LINE = /^\*(.+)\*\s*$/;

/** `<summary>Group title</summary>` inside a `<details>` block. */
const SUMMARY = /^<summary>(.*)<\/summary>\s*$/;

/**
 * Splits a markdown document into its level-2 sections.
 *
 * @param {string} markdown README contents.
 * @returns {Map<string, string[]>} section heading → its lines.
 */
export function splitSections(markdown) {
  const sections = new Map();
  let current = null;
  for (const line of markdown.split(/\r?\n/)) {
    if (line.startsWith('## ')) {
      current = line.trim();
      sections.set(current, []);
      continue;
    }
    if (current) sections.get(current).push(line);
  }
  return sections;
}

/**
 * Parses the `## Screenshots` section into ordered groups of images.
 *
 * A group is a `<details>` block; the block's `<summary>` becomes the group
 * title. Entries outside any `<details>` block are collected into a group
 * titled `Screenshots` so a future README edit cannot silently drop images.
 *
 * @param {string} markdown README contents.
 * @returns {{title: string, items: {alt: string, file: string, slug: string, caption: string}[]}[]}
 *   Screenshot groups in README order. `file` is the repository-relative path
 *   as written in the README (`res/img/in_game.png`).
 * @throws {Error} When the section is missing, has no images, or has an entry
 *   whose image is not followed by a caption.
 */
export function parseScreenshotSection(markdown) {
  const sections = splitSections(markdown);
  const lines = sections.get(SECTION_HEADING);
  if (!lines) {
    throw new Error(`README.md has no "${SECTION_HEADING}" section.`);
  }

  const groups = [];
  let group = {title: 'Screenshots', items: []};
  let pending = null;

  for (const raw of lines) {
    const line = raw.trim();
    if (!line) continue;

    if (line === '<details>') {
      if (pending) throw new Error(`image "${pending.file}" has no caption line`);
      if (group.items.length) groups.push(group);
      group = {title: 'Screenshots', items: []};
      continue;
    }
    if (line === '</details>') {
      if (pending) throw new Error(`image "${pending.file}" has no caption line`);
      if (group.items.length) groups.push(group);
      group = {title: 'Screenshots', items: []};
      continue;
    }

    const summary = SUMMARY.exec(line);
    if (summary) {
      group.title = summary[1].trim();
      continue;
    }

    const image = IMAGE_LINE.exec(line);
    if (image) {
      if (pending) throw new Error(`image "${pending.file}" has no caption line`);
      const file = image[2];
      pending = {
        alt: image[1].trim(),
        file,
        slug: file.slice(file.lastIndexOf('/') + 1, -'.png'.length),
        caption: '',
      };
      continue;
    }

    const caption = CAPTION_LINE.exec(line);
    if (caption) {
      if (!pending) continue;
      pending.caption = caption[1].trim();
      group.items.push(pending);
      pending = null;
    }
  }

  if (pending) throw new Error(`image "${pending.file}" has no caption line`);
  if (group.items.length) groups.push(group);

  if (!groups.length) {
    throw new Error(`"${SECTION_HEADING}" in README.md contains no images.`);
  }

  const seen = new Set();
  for (const {items} of groups) {
    for (const {slug, file} of items) {
      if (seen.has(slug)) throw new Error(`duplicate screenshot "${file}" in README.md`);
      seen.add(slug);
    }
  }

  return groups;
}

/**
 * Reads the pixel size out of a PNG's IHDR chunk.
 *
 * Docs images are rendered with explicit `width`/`height` so the browser can
 * reserve the box before the lazy-loaded bytes arrive and the page does not
 * reflow while scrolling the gallery.
 *
 * @param {Buffer} buffer PNG file contents.
 * @returns {{width: number, height: number}} Pixel dimensions.
 * @throws {Error} When the buffer is not a PNG or is too short to hold IHDR.
 */
export function readPngSize(buffer) {
  const signature = '89504e470d0a1a0a';
  if (buffer.length < 24 || buffer.subarray(0, 8).toString('hex') !== signature) {
    throw new Error('not a PNG file');
  }
  return {width: buffer.readUInt32BE(16), height: buffer.readUInt32BE(20)};
}

/**
 * Reads the PNG dimensions from disk.
 *
 * @param {string} file Absolute path to a PNG.
 * @returns {{width: number, height: number}} Pixel dimensions.
 */
export function pngSizeOf(file) {
  const fd = fs.openSync(file, 'r');
  try {
    const header = Buffer.alloc(24);
    fs.readSync(fd, header, 0, header.length, 0);
    return readPngSize(header);
  } finally {
    fs.closeSync(fd);
  }
}

/**
 * Escapes text so it stays literal inside markdown link/image syntax.
 *
 * @param {string} text Alt text or caption taken from the README.
 * @returns {string} Text with `[`, `]` and `*` neutralised.
 */
export function escapeMarkdown(text) {
  return text.replace(/[\[\]]/g, (char) => `\\${char}`).replace(/\*/g, '\\*');
}
