import assert from 'node:assert/strict';
import fs from 'node:fs';
import os from 'node:os';
import path from 'node:path';
import test from 'node:test';

import {
  absoluteUrl,
  baseUrl,
  homepageUrl,
  siteUrl,
} from '../site-config.mjs';
import {
  canonicalProblems,
  checkBuild,
  checkSitemap,
  isIndexablePage,
  pageProblems,
  pageUrlFor,
  readCanonical,
  sitemapProblems,
} from '../scripts/check-canonical-urls.mjs';

const page = ({canonical, ogUrl, twitterUrl, robots} = {}) => `<!DOCTYPE html>
<html><head>
<link rel="canonical" href="${canonical ?? `${siteUrl}${baseUrl}faq`}">
${ogUrl ? `<meta property="og:url" content="${ogUrl}">` : ''}
${twitterUrl ? `<meta name="twitter:url" content="${twitterUrl}">` : ''}
${robots ? `<meta name="robots" content="${robots}">` : ''}
</head><body>page</body></html>`;

test('the site config publishes the custom domain with the project path', () => {
  assert.equal(siteUrl, 'https://pato.is-a.dev');
  assert.equal(baseUrl, '/FNF-Phoenix-Engine/');
  assert.equal(homepageUrl, 'https://pato.is-a.dev/FNF-Phoenix-Engine/');
  assert.equal(absoluteUrl('faq'), 'https://pato.is-a.dev/FNF-Phoenix-Engine/faq');
  assert.equal(absoluteUrl('/docs/intro'), 'https://pato.is-a.dev/FNF-Phoenix-Engine/docs/intro');
  assert.equal(absoluteUrl('img/phoenix-icon.png'), 'https://pato.is-a.dev/FNF-Phoenix-Engine/img/phoenix-icon.png');
});

test('reads the canonical URL from <head>', () => {
  assert.equal(
    readCanonical(page({canonical: 'https://pato.is-a.dev/FNF-Phoenix-Engine/docs/intro'})),
    'https://pato.is-a.dev/FNF-Phoenix-Engine/docs/intro',
  );
  assert.equal(readCanonical('<html><head></head><body>no canonical</body></html>'), null);
});

test('accepts pages on the configured host and base path', () => {
  assert.deepEqual(canonicalProblems(page()), []);
  assert.deepEqual(canonicalProblems(page({robots: 'index,follow'})), []);
});

test('rejects the github.io canonical that de-indexed the site (#243 pages)', () => {
  const problems = canonicalProblems(
    page({canonical: 'https://havaianasdestruido.github.io/FNF-Phoenix-Engine/faq'}),
  );

  assert.equal(problems.length, 1);
  assert.match(problems[0], /havaianasdestruido\.github\.io/);
  assert.match(problems[0], /pato\.is-a\.dev/);
});

test('rejects a canonical that drops the project path', () => {
  const problems = canonicalProblems(page({canonical: 'https://pato.is-a.dev/faq'}));

  assert.equal(problems.length, 1);
  assert.match(problems[0], /outside the site base path/);
});

test('rejects relative, missing and noindex canonicals and disagreeing social URLs', () => {
  assert.match(canonicalProblems(page({canonical: '/faq'}))[0], /not an absolute URL/);
  assert.match(canonicalProblems('<html><head></head><body></body></html>')[0], /no <link rel="canonical">/);
  assert.match(canonicalProblems(page({robots: 'noindex,follow'})).join('\n'), /noindex/);

  const mismatch = canonicalProblems(
    page({ogUrl: 'https://pato.is-a.dev/FNF-Phoenix-Engine/docs/intro'}),
  );
  assert.equal(mismatch.length, 1);
  assert.match(mismatch[0], /og:url .* disagrees with the canonical/);
});

test('every indexable page must canonicalise to its own URL', () => {
  // The shape that produced "Alternate page with proper canonical tag": the
  // canonical is on the right host but names a different page.
  assert.deepEqual(canonicalProblems(page({canonical: `${homepageUrl}faq`})), []);
  const problems = pageProblems(
    'docs/intro.html',
    page({canonical: `${homepageUrl}faq`}),
  );
  assert.equal(problems.length, 1);
  assert.match(problems[0], /is not the page's own URL/);
  assert.match(problems[0], /Alternate page with proper canonical tag/);

  assert.deepEqual(pageProblems('faq.html', page({canonical: `${homepageUrl}faq`})), []);
  assert.deepEqual(pageProblems('index.html', page({canonical: homepageUrl})), []);
});

test('maps built files to the URLs GitHub Pages serves them from', () => {
  assert.equal(pageUrlFor('index.html'), 'https://pato.is-a.dev/FNF-Phoenix-Engine/');
  assert.equal(pageUrlFor('faq.html'), 'https://pato.is-a.dev/FNF-Phoenix-Engine/faq');
  assert.equal(
    pageUrlFor('docs/reference/backend/Paths.html'),
    'https://pato.is-a.dev/FNF-Phoenix-Engine/docs/reference/backend/Paths',
  );
  // A directory index is served at the slashed URL; the unslashed form only
  // redirects there, and a canonical that names the redirect is itself a
  // "Page with redirect" report.
  assert.equal(
    pageUrlFor('browser-game/index.html'),
    'https://pato.is-a.dev/FNF-Phoenix-Engine/browser-game/',
  );
  assert.equal(
    pageUrlFor('404.html'),
    'https://pato.is-a.dev/FNF-Phoenix-Engine/404.html',
  );
  assert.equal(
    pageUrlFor('index.html', {siteUrl: 'https://example.com', baseUrl: '/docs/'}),
    'https://example.com/docs/',
  );
});

test('the 404 shell and the staged game must be noindexed and self-canonical', () => {
  assert.equal(isIndexablePage('404.html'), false);
  assert.equal(isIndexablePage('browser-game/index.html'), false);
  assert.equal(isIndexablePage('faq.html'), true);
  assert.equal(isIndexablePage('docs/intro.html'), true);

  assert.match(
    pageProblems('404.html', page({canonical: `${homepageUrl}404.html`})).join('\n'),
    /must be marked noindex/,
  );
  assert.deepEqual(
    pageProblems('404.html', page({canonical: `${homepageUrl}404.html`, robots: 'noindex, follow'})),
    [],
  );
  assert.deepEqual(
    pageProblems(
      'browser-game/index.html',
      page({
        canonical: `${homepageUrl}browser-game/`,
        robots: 'noindex, follow',
      }),
    ),
    [],
  );

  // A noindexed page that names another host, or ships with no canonical at
  // all, still fails: that is how `github.io` crept back in.
  assert.match(
    pageProblems(
      'browser-game/index.html',
      page({
        canonical: 'https://havaianasdestruido.github.io/FNF-Phoenix-Engine/browser-game/',
        robots: 'noindex, follow',
      }),
    ).join('\n'),
    /havaianasdestruido\.github\.io/,
  );
  assert.match(
    pageProblems(
      'browser-game/index.html',
      '<html><head><meta name="robots" content="noindex, follow"></head><body>game</body></html>',
    ).join('\n'),
    /no <link rel="canonical">/,
  );
  assert.match(
    pageProblems(
      'browser-game/index.html',
      page({canonical: `${homepageUrl}browser-game`, robots: 'noindex, follow'}),
    ).join('\n'),
    /is not the page's own URL/,
  );
});

test('indexable pages must not be noindexed', () => {
  assert.match(
    pageProblems('faq.html', page({canonical: `${homepageUrl}faq`, robots: 'noindex'})).join('\n'),
    /noindex/,
  );
});

test('the sitemap must list exactly the page canonicals', () => {
  const urls = [homepageUrl, `${homepageUrl}faq`];
  assert.deepEqual(sitemapProblems(urls, urls), []);

  const missing = sitemapProblems([homepageUrl], urls);
  assert.equal(missing.length, 1);
  assert.match(missing[0], /missing the canonical .*\/faq/);

  const extra = sitemapProblems([...urls, `${homepageUrl}404.html`], urls);
  assert.equal(extra.length, 1);
  assert.match(extra[0], /not an indexable page/);
});

test('checkBuild walks every prerendered page and reports only the bad ones', (t) => {
  const outDir = fs.mkdtempSync(path.join(os.tmpdir(), 'phoenix-canonical-'));
  t.after(() => fs.rmSync(outDir, {recursive: true, force: true}));

  fs.mkdirSync(path.join(outDir, 'docs'), {recursive: true});
  fs.mkdirSync(path.join(outDir, 'browser-game'), {recursive: true});
  fs.writeFileSync(path.join(outDir, 'index.html'), page({canonical: homepageUrl}));
  fs.writeFileSync(path.join(outDir, 'faq.html'), page({canonical: `${homepageUrl}faq`}));
  fs.writeFileSync(
    path.join(outDir, '404.html'),
    page({canonical: `${homepageUrl}404.html`, robots: 'noindex, follow'}),
  );
  // The staged Lime HTML5 build is an iframe target, not a docs page; it must
  // be noindexed *and* carry the served-domain self-canonical.
  fs.writeFileSync(
    path.join(outDir, 'browser-game', 'index.html'),
    page({
      canonical: `${homepageUrl}browser-game/`,
      robots: 'noindex, follow',
    }),
  );
  fs.writeFileSync(
    path.join(outDir, 'docs', 'intro.html'),
    page({canonical: 'https://havaianasdestruido.github.io/FNF-Phoenix-Engine/docs/intro'}),
  );

  const {pages, failures, pageUrls} = checkBuild(outDir);

  assert.deepEqual(pages, ['404.html', 'browser-game/index.html', 'docs/intro.html', 'faq.html', 'index.html']);
  assert.deepEqual(pageUrls, [
    `${homepageUrl}docs/intro`,
    `${homepageUrl}faq`,
    homepageUrl,
  ]);
  assert.equal(failures.length, 1);
  assert.equal(failures[0].page, 'docs/intro.html');
});

test('checkBuild fails loudly when there is nothing to check', (t) => {
  const outDir = fs.mkdtempSync(path.join(os.tmpdir(), 'phoenix-canonical-empty-'));
  t.after(() => fs.rmSync(outDir, {recursive: true, force: true}));

  assert.throws(() => checkBuild(outDir), /no prerendered HTML pages/);
});

test('checkSitemap reads sitemap.txt and compares it with the page canonicals', (t) => {
  const outDir = fs.mkdtempSync(path.join(os.tmpdir(), 'phoenix-canonical-sitemap-'));
  t.after(() => fs.rmSync(outDir, {recursive: true, force: true}));
  const urls = [homepageUrl, `${homepageUrl}faq`];

  assert.throws(() => checkSitemap(outDir, urls), /sitemap\.txt is missing/);

  fs.writeFileSync(path.join(outDir, 'sitemap.txt'), `${urls.join('\n')}\n`);
  const ok = checkSitemap(outDir, urls);
  assert.deepEqual(ok.urls, urls);
  assert.deepEqual(ok.problems, []);

  fs.writeFileSync(path.join(outDir, 'sitemap.txt'), `${homepageUrl}\n${homepageUrl}\n`);
  assert.throws(() => checkSitemap(outDir, urls), /duplicate URLs/);

  fs.writeFileSync(path.join(outDir, 'sitemap.txt'), '');
  assert.throws(() => checkSitemap(outDir, urls), /sitemap\.txt is empty/);
});
