#!/usr/bin/env node

/**
 * Copy Lime's HTML5 output into Docusaurus' static directory so the game is
 * deployed on the same GitHub Pages origin as the documentation.
 *
 * Lime writes its own `index.html` with no metadata beyond a title, so the
 * staged copy also gets a `noindex` directive: the game is a canvas application
 * embedded by `/play`, and an indexable page with no text is what Google files
 * as a soft 404. `/play` stays the indexable, described entry point.
 *
 * It also gets a self-canonical on the served domain
 * (`https://pato.is-a.dev/FNF-Phoenix-Engine/browser-game/`). A noindexed page
 * without a canonical is how a stale host reappears the moment anything links
 * to the file directly; `scripts/check-canonical-urls.mjs` fails the build
 * when either tag is missing.
 */
import {cp, mkdir, readFile, readdir, rm, writeFile} from 'node:fs/promises';
import path from 'node:path';
import {fileURLToPath} from 'node:url';

import {absoluteUrl} from '../site-config.mjs';

const scriptDir = path.dirname(fileURLToPath(import.meta.url));
const repoRoot = path.resolve(scriptDir, '../..');
// project.hxp sets app.path to build/release/ for the non-debug CI build;
// Lime appends html5/bin to that path.
const source = path.join(repoRoot, 'build', 'release', 'html5', 'bin');
const destination = path.join(scriptDir, '..', 'static', 'browser-game');

export const NOINDEX_TAG = '<meta name="robots" content="noindex, follow">';
// A directory index is served at the slashed URL; the unslashed form only
// redirects there, and a canonical that names the redirect is itself a
// "Page with redirect" report.
export const CANONICAL_TAG = `<link rel="canonical" href="${absoluteUrl('browser-game/')}">`;

const noIndexPattern =
  /<meta\b(?=[^>]*\bname\s*=\s*["']?robots["']?(?=[\s>]))[^>]*\bnoindex\b/i;
const canonicalPattern =
  /<link\b(?=[^>]*\brel\s*=\s*["']?canonical["']?)[^>]*>/i;

/**
 * Inserts `tag` just before `</head>` unless `pattern` already matches.
 *
 * The tag is only inserted when the document has a `<head>` to hold it. A
 * template without one returns `injected: false` so the caller can warn, and
 * `scripts/check-canonical-urls.mjs` still fails the build on the result.
 *
 * @param {string} html Contents of the staged `index.html`.
 * @param {RegExp} pattern Matches an already-present copy of the tag.
 * @param {string} tag Element to insert.
 * @returns {{html: string, injected: boolean, alreadyPresent: boolean}}
 */
function withHeadTag(html, pattern, tag) {
  if (pattern.test(html)) return {html, injected: false, alreadyPresent: true};

  const headEnd = html.search(/<\/head\s*>/i);
  if (headEnd === -1) return {html, injected: false, alreadyPresent: false};

  return {
    html: `${html.slice(0, headEnd)}    ${tag}\n  ${html.slice(headEnd)}`,
    injected: true,
    alreadyPresent: false,
  };
}

/**
 * Adds the `noindex` directive to a Lime `index.html` head.
 *
 * @param {string} html Contents of the staged `index.html`.
 * @returns {{html: string, injected: boolean, alreadyPresent: boolean}}
 */
export function withNoIndex(html) {
  return withHeadTag(html, noIndexPattern, NOINDEX_TAG);
}

/**
 * Adds the served-domain self-canonical to a Lime `index.html` head.
 *
 * @param {string} html Contents of the staged `index.html`.
 * @returns {{html: string, injected: boolean, alreadyPresent: boolean}}
 */
export function withCanonical(html) {
  return withHeadTag(html, canonicalPattern, CANONICAL_TAG);
}

/**
 * Adds both SEO directives (`noindex` and the self-canonical) in one pass.
 *
 * @param {string} html Contents of the staged `index.html`.
 * @returns {{html: string, noindex: ReturnType<typeof withNoIndex>,
 *   canonical: ReturnType<typeof withCanonical>}}
 */
export function withSeoTags(html) {
  const noindex = withNoIndex(html);
  const canonical = withCanonical(noindex.html);
  return {html: canonical.html, noindex, canonical};
}

async function exists(file) {
  try {
    await readdir(file);
    return true;
  } catch {
    return false;
  }
}

if (process.argv[1] && path.resolve(process.argv[1]) === fileURLToPath(import.meta.url)) {
  if (!(await exists(source))) {
    throw new Error(`HTML5 build output not found at ${source}. Build with: haxelib run lime build html5`);
  }

  const outputFiles = await readdir(source);
  if (!outputFiles.includes('index.html') || !outputFiles.some((file) => file.endsWith('.js'))) {
    throw new Error(`Unexpected Lime HTML5 output in ${source}: expected index.html and a JavaScript bundle.`);
  }

  await rm(destination, {recursive: true, force: true});
  await mkdir(destination, {recursive: true});
  await cp(source, destination, {recursive: true});

  const indexPath = path.join(destination, 'index.html');
  const {html, noindex, canonical} = withSeoTags(await readFile(indexPath, 'utf8'));
  if (noindex.injected || canonical.injected) {
    await writeFile(indexPath, html);
  }
  if ((!noindex.injected && !noindex.alreadyPresent) || (!canonical.injected && !canonical.alreadyPresent)) {
    console.warn(
      `[stage] ${path.relative(repoRoot, indexPath)} has no </head>, so the noindex/canonical directives `
      + 'could not be added. check-canonical-urls.mjs will reject this build.',
    );
  }

  console.log(`Staged ${outputFiles.length} HTML5 output entries into ${path.relative(repoRoot, destination)}.`);
}
