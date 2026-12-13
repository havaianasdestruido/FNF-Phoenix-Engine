import assert from 'node:assert/strict';
import fs from 'node:fs';
import path from 'node:path';
import test from 'node:test';
import {fileURLToPath} from 'node:url';

import {main} from '../scripts/generate-api-docs.mjs';

const referenceDir = path.resolve(
  path.dirname(fileURLToPath(import.meta.url)),
  '..',
  'docs',
  'reference',
);

/** Docusaurus' folder-index rule: `Foo.md` in `reference/foo/` becomes the index. */
const collidesWithPackageIndex = (dirName, fileName) =>
  path.basename(fileName, '.md').toLowerCase() === dirName.toLowerCase();

test('every generated type page keeps its own route', () => {
  // `main()` rewrites `docs/reference/` from scratch; regenerate afterwards so
  // `prebuild` leaves the directory exactly as the build expects it.
  main();

  const collisions = [];
  for (const entry of fs.readdirSync(referenceDir, {withFileTypes: true})) {
    if (!entry.isDirectory()) continue;
    for (const file of fs.readdirSync(path.join(referenceDir, entry.name))) {
      if (!file.endsWith('.md') || file === 'index.md') continue;
      if (!collidesWithPackageIndex(entry.name, file)) continue;

      const frontMatter = fs.readFileSync(path.join(referenceDir, entry.name, file), 'utf8')
        .match(/^---\n([\s\S]*?)\n---/)[1];
      collisions.push({package: entry.name, file, frontMatter});
    }
  }

  // `flxanimate.FlxAnimate` is the type this guards: without an explicit slug,
  // Docusaurus routed it onto `reference/flxanimate/` and dropped its page.
  for (const {package: pkg, file, frontMatter} of collisions) {
    const expected = `/reference/${pkg}/${path.basename(file, '.md')}`;
    assert.match(
      frontMatter,
      new RegExp(`^slug: ${expected.replace(/\//g, '\\/')}$`, 'm'),
      `${pkg}/${file} must declare slug: ${expected} to keep its own route`,
    );
  }

  assert.ok(
    collisions.some(({package: pkg, file}) => pkg === 'flxanimate' && file === 'FlxAnimate.md'),
    'the flxanimate.FlxAnimate page must still be generated',
  );

  main();
});
