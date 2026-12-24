#!/usr/bin/env node
/**
 * Fails the build when a prerendered page does not declare itself as its own
 * canonical URL, or when the published sitemap disagrees with the pages.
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
 * A correct host is not enough on its own: a page whose canonical names a
 * *different* page on the same host is still reported as an "alternate page"
 * and never indexed. So every indexable page must canonicalise to its own URL,
 * and every canonical must appear in `sitemap.txt` (a canonical that is missing
 * from the sitemap is a page Google is asked to index but never told about).
 *
 * Pages that must never be indexed — the 404 shell and the staged HTML5 game —
 * have to carry `noindex` instead, and must stay out of the sitemap. They still
 * declare their own canonical on the served domain: a shipped HTML file with no
 * canonical is how a stale host sneaks back in the moment that file is linked.
 *
 * Runs after `npm run build` and after `generate-sitemap-txt.mjs`; the Pages
 * workflow builds with `npm run build`, so a mismatch breaks CI instead of
 * silently de-indexing the docs again.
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

/**
 * Directories copied verbatim into the build that are not pages of the
 * documentation site. `browser-game/` holds the staged Lime HTML5 build — a
 * canvas application embedded by `/play`, with no text of its own — so it is
 * never indexed, but it must not be indexable either.
 */
export const NON_DOCUMENT_DIRS = new Set(['browser-game']);

/**
 * Prerendered files that are documents but must never be indexed. `404.html`
 * is what GitHub Pages serves (with a 404 status) for every unknown path; a
 * canonical pointing at it invites Google to index the error page as content.
 */
export const NON_INDEXABLE_PAGES = new Set(['404.html']);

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
 * True when a built `.html` file should be indexed and therefore belong to the
 * sitemap. The 404 shell and anything under `NON_DOCUMENT_DIRS` are excluded.
 *
 * @param {string} relativePath Path relative to the build directory, `/`-separated.
 * @returns {boolean}
 */
export function isIndexablePage(relativePath) {
  const normalized = relativePath.replace(/^\.?\//, '');
  if (NON_INDEXABLE_PAGES.has(normalized)) return false;
  const [top] = normalized.split('/');
  return !(normalized.includes('/') && NON_DOCUMENT_DIRS.has(top));
}

/**
 * The URL a page must declare as its own canonical, given the deployment.
 *
 * Docusaurus runs with `trailingSlash: false`, so `docs/intro.html` is served at
 * `/docs/intro` and the homepage at `/FNF-Phoenix-Engine/`. A *directory* index
 * (`browser-game/index.html`) is different: GitHub Pages serves it at the
 * slashed URL (`/browser-game/`), and the unslashed form only redirects there.
 *
 * @param {string} relativePath Path relative to the build directory, `/`-separated.
 * @param {{siteUrl?: string, baseUrl?: string}} [config]
 * @returns {string} Absolute URL.
 */
export function pageUrlFor(relativePath, {siteUrl: root = siteUrl, baseUrl: prefix = baseUrl} = {}) {
  const base = new URL(prefix, root);
  const normalized = relativePath.replace(/^\.?\//, '');

  if (normalized === 'index.html' || normalized === 'index.htm') return base.href;
  // GitHub Pages serves the 404 shell at its file URL (`…/404.html`) as well
  // as for every unknown path; Docusaurus canonicalises it to the file URL.
  if (normalized === '404.html' || normalized === '404.htm') {
    return new URL(normalized, base).href;
  }
  if (normalized.endsWith('/index.html')) {
    const directory = normalized.slice(0, -'index.html'.length);
    return new URL(directory, base).href;
  }
  if (normalized.endsWith('.html')) {
    return new URL(normalized.slice(0, -'.html'.length), base).href;
  }
  return new URL(normalized, base).href;
}

/**
 * Checks a single built page against the configured deployment.
 *
 * @param {string} html Page HTML.
 * @param {{siteUrl?: string, baseUrl?: string}} [config]
 * @param {{allowNoindex?: boolean}} [options] `allowNoindex` skips the robots
 *   directive rule for pages that are *supposed* to be noindexed; their
 *   canonical still has to exist and name their own URL.
 * @returns {string[]} Human-readable problems; empty when the page is correct.
 */
export function canonicalProblems(
  html,
  {siteUrl: root = siteUrl, baseUrl: prefix = baseUrl} = {},
  {allowNoindex = false} = {},
) {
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

  if (!allowNoindex) {
    for (const tag of robots) {
      if (/\bnoindex\b/i.test(tag)) problems.push(`page is marked noindex: ${tag}`);
    }
  }

  return problems;
}

/**
 * Checks one page for the invariants Google needs, given its position in the
 * build. Indexable pages must canonicalise to themselves and must not be
 * noindexed; the 404 shell and the staged game must be noindexed instead.
 *
 * @param {string} relativePath Path relative to the build directory.
 * @param {string} html Page HTML.
 * @param {{siteUrl?: string, baseUrl?: string}} [config]
 * @returns {string[]} Human-readable problems; empty when the page is correct.
 */
export function pageProblems(relativePath, html, config = {}) {
  const {canonical, robots} = readPageUrls(html);
  const noIndexed = robots.some((tag) => /\bnoindex\b/i.test(tag));

  if (!isIndexablePage(relativePath)) {
    const problems = [];
    if (!noIndexed) {
      problems.push('page must be marked noindex so Google never treats it as content');
    }
    // The canonical rules still apply: a noindexed page that names another
    // host, or ships without a canonical, is exactly how `github.io` crept
    // back into files this check used to skip entirely.
    problems.push(...canonicalProblems(html, config, {allowNoindex: true}));
    if (canonical) {
      const expected = pageUrlFor(relativePath, config);
      if (canonical !== expected) {
        problems.push(
          `canonical (${canonical}) is not the page's own URL (${expected}); `
          + 'Google files such a page as "Alternate page with proper canonical tag" instead of indexing it',
        );
      }
    }
    return problems;
  }

  const problems = canonicalProblems(html, config);
  if (!canonical) return problems;

  const expected = pageUrlFor(relativePath, config);
  if (canonical !== expected) {
    problems.push(
      `canonical (${canonical}) is not the page's own URL (${expected}); `
      + 'Google files such a page as "Alternate page with proper canonical tag" instead of indexing it',
    );
  }

  return problems;
}

/**
 * Compares the published sitemap with the indexable pages of the build.
 *
 * Every canonical must be listed (otherwise Google is never told the URL
 * exists) and every listed URL must be an indexable page (a redirecting or
 * noindexed entry reproduces the "Page with redirect" and "Soft 404" reports).
 *
 * @param {string[]} sitemapUrls URLs read from `sitemap.txt`, in file order.
 * @param {string[]} pageUrls Self-canonicals of the indexable pages.
 * @returns {string[]} Human-readable problems; empty when both agree.
 */
export function sitemapProblems(sitemapUrls, pageUrls) {
  const listed = new Set(sitemapUrls);
  const wanted = new Set(pageUrls);
  const problems = [];

  for (const url of pageUrls) {
    if (!listed.has(url)) problems.push(`sitemap.txt is missing the canonical ${url}`);
  }
  for (const url of sitemapUrls) {
    if (!wanted.has(url)) problems.push(`sitemap.txt lists ${url}, which is not an indexable page`);
  }

  return problems;
}

/** Recursively lists every `.html` file under `dir`, relative to it. */
export function listHtmlFiles(dir) {
  const files = [];
  const walk = (current, prefix = '') => {
    for (const entry of fs.readdirSync(current, {withFileTypes: true})) {
      const relative = prefix ? `${prefix}/${entry.name}` : entry.name;
      if (entry.isDirectory()) {
        walk(path.join(current, entry.name), relative);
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
  const pageUrls = [];
  for (const relativePath of pages) {
    const html = fs.readFileSync(path.join(outDir, relativePath), 'utf8');
    const problems = pageProblems(relativePath, html, config);
    if (problems.length) failures.push({page: relativePath, problems});
    if (isIndexablePage(relativePath)) pageUrls.push(pageUrlFor(relativePath, config));
  }

  return {pages, failures, pageUrls};
}

/**
 * Reads the deployed `sitemap.txt` and compares it with the build's canonicals.
 * Returns the raw lines and the problems found; an empty file is an error.
 */
export function checkSitemap(outDir, pageUrls) {
  const sitemapPath = path.join(outDir, 'sitemap.txt');
  assert.ok(
    fs.existsSync(sitemapPath),
    `build/sitemap.txt is missing — run \`node scripts/generate-sitemap-txt.mjs\` after the build`,
  );

  const urls = fs.readFileSync(sitemapPath, 'utf8').split('\n').map((line) => line.trim()).filter(Boolean);
  assert.ok(urls.length > 0, 'build/sitemap.txt is empty');
  assert.equal(new Set(urls).size, urls.length, 'build/sitemap.txt contains duplicate URLs');

  return {urls, problems: sitemapProblems(urls, pageUrls)};
}

// Only act when run as a script; the tests import the helpers above.
if (process.argv[1] && path.resolve(process.argv[1]) === fileURLToPath(import.meta.url)) {
  const outDir = path.join(websiteDir, 'build');
  const {pages, failures, pageUrls} = checkBuild(outDir);
  const sitemap = checkSitemap(outDir, pageUrls);

  if (failures.length || sitemap.problems.length) {
    for (const {page, problems} of failures.slice(0, 20)) {
      console.error(`[canonical] ${page}`);
      for (const problem of problems) console.error(`  - ${problem}`);
    }
    for (const problem of sitemap.problems.slice(0, 20)) console.error(`[canonical] ${problem}`);

    if (failures.length) {
      console.error(
        `[canonical] ${failures.length}/${pages.length} pages do not declare themselves as `
        + `${new URL(baseUrl, siteUrl).href}… Fix url/baseUrl in website/site-config.mjs `
        + 'and keep the 404 shell plus the staged game noindexed and self-canonical.',
      );
    }
    if (sitemap.problems.length) {
      console.error(
        `[canonical] sitemap.txt and the page canonicals disagree (${sitemap.problems.length} problem(s)).`,
      );
    }
    process.exitCode = 1;
  } else {
    console.log(
      `[canonical] ${pageUrls.length} indexable pages canonicalise to themselves; `
      + `sitemap.txt lists exactly those ${sitemap.urls.length} URLs · `
      + `${pages.length - pageUrls.length} page(s) intentionally noindexed.`,
    );
  }
}
