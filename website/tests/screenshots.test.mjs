/**
 * Guards the README-driven screenshot pipeline.
 *
 * The gallery page and the homepage strip are generated from the
 * `## Screenshots` section of the repository README, so the parser, the PNG
 * header reader and the README itself are checked here: a screenshot that is
 * added to the README without a caption, or points at a file that does not
 * exist, must fail `npm run test:seo` instead of shipping a broken page.
 */

import assert from 'node:assert/strict';
import {readFileSync, existsSync, statSync} from 'node:fs';
import path from 'node:path';
import {fileURLToPath} from 'node:url';
import {test} from 'node:test';

import {
  parseScreenshotSection,
  readPngSize,
  pngSizeOf,
  escapeMarkdown,
  SECTION_HEADING,
} from '../scripts/screenshot-manifest.mjs';

const here = path.dirname(fileURLToPath(import.meta.url));
const repoRoot = path.resolve(here, '..', '..');
const readme = readFileSync(path.join(repoRoot, 'README.md'), 'utf8');

/** README-shaped fixture: two groups, one image each. */
const SAMPLE = `# Title

## Screenshots

Explore the game.

<details>
<summary>Menus</summary>

![Main menu.](res/img/story_mode.png)

*Main menu with the option stack.*

</details>

<details>
<summary>Options</summary>

![Reduced motion.](res/img/reduce_mot.png)

*Reduced Motion accessibility setting.*

</details>

## Contributing

Not a screenshot.
`;

test('reads the README screenshot groups in order', () => {
  const groups = parseScreenshotSection(SAMPLE);
  assert.equal(groups.length, 2);
  assert.deepEqual(groups.map((group) => group.title), ['Menus', 'Options']);
  assert.deepEqual(groups[0].items[0], {
    alt: 'Main menu.',
    file: 'res/img/story_mode.png',
    slug: 'story_mode',
    caption: 'Main menu with the option stack.',
  });
  assert.equal(groups[1].items[0].slug, 'reduce_mot');
});

test('stops at the next level-2 heading', () => {
  const groups = parseScreenshotSection(SAMPLE);
  const slugs = groups.flatMap((group) => group.items.map((item) => item.slug));
  assert.equal(slugs.includes('contributing'), false);
});

test('an image without a caption fails loudly', () => {
  const broken = SAMPLE.replace('\n*Main menu with the option stack.*\n', '\n');
  assert.throws(() => parseScreenshotSection(broken), /has no caption line/);
});

test('a duplicate screenshot fails loudly', () => {
  const broken = SAMPLE.replace('res/img/reduce_mot.png', 'res/img/story_mode.png');
  assert.throws(() => parseScreenshotSection(broken), /duplicate screenshot/);
});

test('a README without the screenshot section fails loudly', () => {
  assert.throws(() => parseScreenshotSection('# Title\n\n## Contributing\n'), /has no "## Screenshots" section/);
});

test('a screenshot section without images fails loudly', () => {
  assert.throws(() => parseScreenshotSection('## Screenshots\n\nNothing here.\n'), /contains no images/);
});

test('PNG sizes are read from the IHDR chunk', () => {
  const width = 1280;
  const height = 720;
  const header = Buffer.alloc(24);
  header.write('89504e470d0a1a0a', 0, 'hex');
  header.writeUInt32BE(13, 8);
  header.write('IHDR', 12, 'ascii');
  header.writeUInt32BE(width, 16);
  header.writeUInt32BE(height, 20);
  assert.deepEqual(readPngSize(header), {width, height});
  assert.throws(() => readPngSize(Buffer.from('not a png at all')), /not a PNG/);
});

test('markdown-significant characters in captions are escaped', () => {
  assert.equal(escapeMarkdown('Freeplay [search] *box*'), 'Freeplay \\[search\\] \\*box\\*');
});

test('every README screenshot exists, is a real PNG and has a unique slug', () => {
  const groups = parseScreenshotSection(readme);
  const count = groups.reduce((total, group) => total + group.items.length, 0);
  assert.ok(count > 0, `${SECTION_HEADING} has no screenshots`);
  assert.ok(groups.length > 1, 'the README groups screenshots with <details> blocks');

  const seen = new Set();
  for (const {items} of groups) {
    for (const {file, slug, alt, caption} of items) {
      assert.ok(alt.length > 0, `${file} has empty alt text`);
      assert.ok(caption.length > 0, `${file} has an empty caption`);
      assert.equal(seen.has(slug), false, `${file} is listed twice`);
      seen.add(slug);

      const absolute = path.join(repoRoot, file);
      assert.ok(existsSync(absolute), `${file} referenced by README.md does not exist`);
      assert.ok(statSync(absolute).size > 0, `${file} is empty`);
      const {width, height} = pngSizeOf(absolute);
      assert.ok(width > 0 && height > 0, `${file} has no readable size`);
    }
  }
});

test('the generator runs as part of gen, so builds cannot ship a stale gallery', () => {
  const pkg = JSON.parse(readFileSync(path.join(repoRoot, 'website', 'package.json'), 'utf8'));
  assert.match(pkg.scripts.gen, /gen:screens/);
  assert.match(pkg.scripts['gen:screens'], /generate-screenshots\.mjs/);
  assert.match(pkg.scripts.prebuild, /gen/);
});

test('the gallery page and manifest are generated, never hand-written', () => {
  // Both are git-ignored outputs of scripts/generate-screenshots.mjs: if they ever
  // show up in Git, the README would stop being the single source of truth.
  const ignore = readFileSync(path.join(repoRoot, '.gitignore'), 'utf8');
  assert.match(ignore, /^website\/src\/data\/screenshots\.mjs$/m);
  assert.match(ignore, /^website\/docs\/screenshots\/gallery\.md$/m);
});
