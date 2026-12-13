#!/usr/bin/env node
/**
 * Fails the build when a page advertises a canonical URL (or Open Graph URL)
 * that does not match the domain the site is actually served from.
 *
 *   node scripts/check-canonical-urls.mjs
 *
 * Why this exists: Docusaurus derives `<link rel="canonical">`, `og:url` and the
 * sitemap from `url` + `baseUrl` in `docusaurus.config.js`. Those settings once
 * pointed at `havaianasdestruido.github.io` while the site was crawled on
 * `pato.is-a.dev`, so every page declared a canonical on a host that only
 * redirects. Google answered with "Alternate page with proper canonical tag"
 * for the whole site (243 pages) and indexed none of the real pages. The build
 * itself was perfectly green, so nothing caught it — this check does.
 *
 * Runs after `npm run build`; the Pages workflow builds with `npm run build`,
 * so a mismatch breaks CI instead of silently de-indexing the docs again.
 */

import assert from 'node:assert/strict';
import fs from 'node:fs';
import path from 'node:path';
import {fileURLToPath} from 'node:url';

import {baseUrl, siteUrl} from '../site-config.mjs';

const websiteDir = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '..');

const canonicalPattern =
  /<link\b(?=[^>]*\brel\s*=\s*["']?canonical["']?)[^>]*\bhref\s*=\s*(?:"([^"]+)"|'([^']+)'|([^\s>]+))/i;
const propertyUrlPattern = (property) =>
  new RegExp(
    `<meta\\b(?=[^>]*\\b(?:property|name)\\s*=\\s*["']?${property}["']?)[^>]*\\bcontent\\s*=\\s*(?:"([^"]*)"|'([^']*)'|([^\\s>]+))`,
    'i',
  );
const ogUrlPattern = propertyUrlPattern('og:url');
const twitterUrlPattern = propertyUrlPattern('twitter:url');
const robotsPattern = /<meta\b(?=[^>]*\bname\s*=\s*["']?robots["']?(?=[\s>]))[^>]*>/gi;

/** Reads the `content`/`href` of the first matching tag, decoded enough to compare. */
function firstCapture(match) {
  if (!match) return null;
  const value = match[1] ?? match[2] ?? match[3];
  return value == null ? null : decodeHtmlEntities(value);
}

function decodeHtmlEntities(value) {
  return value
    .replace(/&#x2f;/gi, '/')
    .replace(/&#47;/g, '/')
    .replace(/&amp;/gi, '&')
    .trim();
}

/** Extracts the canonical URL declared by an HTML document, or `null`. */
export function readCanonical(html) {
  const head = html.match(/<head\b[^>]*>([\s\S]*?)<\/head>/i)?.[1] ?? html;
  return firstCapture(head.match(canonicalPattern));
}

/** Extracts the first `rel=canonical` value and the social URLs from a page. */
export function readPageUrls(html) {
  const head = html.match(/<head\b[^>]*>([\s\S]*?)<\/head>/i)?.[1] ?? html;
  return {
    canonical: firstCapture(head.match(canonicalPattern)),
    ogUrl: firstCapture(head.match(ogUrlPattern)),
    twitterUrl: firstCapture(head.match(twitterUrlPattern)),
    robots: [...head.matchAll(robotsPattern)].map(([tag]) => tag),
  };
}

/**
 * Checks a single built page against the configured deployment.
 *
 * @param {string} html Page HTML.
 * @param {{siteUrl?: string, baseUrl?: string}} [config]
 * @returns {string[]} Human-readable problems; empty when the page is correct.
 */
export function canonicalProblems(html, {siteUrl: root = siteUrl, baseUrl: prefix = baseUrl} = {}) {
  const {canonical, ogUrl, twitterUrl, robots} = readPageUrls(html);
  const problems = [];

  if (!canonical) {
    problems.push('no <link rel="canonical"> in <head>');
    return problems;
  }

  const expectedRoot = new URL(prefix, root);
  let parsed;
  try {
    parsed = new URL(canonical);
  } catch {
    return [`canonical is not an absolute URL: ${canonical}`];
  }

  if (parsed.origin !== expectedRoot.origin) {
    problems.push(
      `canonical points at ${parsed.origin}, but the site is served from ${expectedRoot.origin}`,
    );
  }
  if (!parsed.pathname.startsWith(expectedRoot.pathname)) {
    problems.push(
      `canonical path ${parsed.pathname} is outside the site base path ${expectedRoot.pathname}`,
    );
  }

  for (const [label, value] of [['og:url', ogUrl], ['twitter:url', twitterUrl]]) {
    if (value && value !== canonical) {
      problems.push(`${label} (${value}) disagrees with the canonical (${canonical})`);
    }
  }

  for (const tag of robots) {
    if (/\bnoindex\b/i.test(tag)) problems.push(`page is marked noindex: ${tag}`);
  }

  return problems;
}

/**
 * Directories that are copied verbatim into the build but are not pages of the
 * documentation site. `browser-game/` holds the staged Lime HTML5 build (an
 * iframe target with its own `<head>` and no Docusaurus metadata), so its
 * missing canonical is expected, not a regression.
 */
export const NON_DOCUMENT_DIRS = new Set(['browser-game']);

/** Recursively lists the documentation `.html` files under `dir`, relative to it. */
export function listHtmlFiles(dir) {
  const files = [];
  const walk = (current, prefix = '') => {
    for (const entry of fs.readdirSync(current, {withFileTypes: true})) {
      const relative = prefix ? `${prefix}/${entry.name}` : entry.name;
      const full = path.join(current, entry.name);
      if (entry.isDirectory()) {
        if (prefix === '' && NON_DOCUMENT_DIRS.has(entry.name)) continue;
        walk(full, relative);
      } else if (entry.isFile() && entry.name.endsWith('.html')) {
        files.push(relative);
      }
    }
  };
  walk(dir);
  return files.sort();
}

/**
 * Checks every prerendered page in `outDir`. Returns the page-relative paths
 * with problems instead of throwing, so tests can assert on the result.
 */
export function checkBuild(outDir = path.join(websiteDir, 'build'), config = {}) {
  assert.ok(fs.existsSync(outDir), `build directory not found: ${outDir} — run \`npm run build\``);

  const pages = listHtmlFiles(outDir);
  assert.ok(pages.length > 0, `no prerendered HTML pages found in ${outDir}`);
  assert.ok(
    pages.some((page) => page === 'index.html' || page === 'index.htm'),
    `no index.html found in ${outDir} — the build looks incomplete`,
  );

  const failures = [];
  for (const relativePath of pages) {
    const html = fs.readFileSync(path.join(outDir, relativePath), 'utf8');
    const problems = canonicalProblems(html, config);
    if (problems.length) failures.push({page: relativePath, problems});
  }

  return {pages, failures};
}

// Only act when run as a script; the tests import the helpers above.
if (process.argv[1] && path.resolve(process.argv[1]) === fileURLToPath(import.meta.url)) {
  const {pages, failures} = checkBuild();

  if (failures.length) {
    for (const {page, problems} of failures.slice(0, 20)) {
      console.error(`[canonical] ${page}`);
      for (const problem of problems) console.error(`  - ${problem}`);
    }
    if (failures.length > 20) console.error(`[canonical] … and ${failures.length - 20} more pages`);
    console.error(
      `[canonical] ${failures.length}/${pages.length} pages advertise a canonical that is not `
      + `${new URL(baseUrl, siteUrl).href}. Fix url/baseUrl in website/site-config.mjs.`,
    );
    process.exitCode = 1;
  } else {
    console.log(
      `[canonical] ${pages.length} pages declare ${new URL(baseUrl, siteUrl).href} as their canonical base.`,
    );
  }
}
