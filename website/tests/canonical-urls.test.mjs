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
  readCanonical,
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

test('checkBuild walks every prerendered page and reports only the bad ones', (t) => {
  const outDir = fs.mkdtempSync(path.join(os.tmpdir(), 'phoenix-canonical-'));
  t.after(() => fs.rmSync(outDir, {recursive: true, force: true}));

  fs.mkdirSync(path.join(outDir, 'docs'), {recursive: true});
  fs.mkdirSync(path.join(outDir, 'browser-game'), {recursive: true});
  fs.writeFileSync(path.join(outDir, 'index.html'), page({canonical: homepageUrl}));
  fs.writeFileSync(path.join(outDir, 'faq.html'), page());
  // The staged Lime HTML5 build is an iframe target, not a docs page.
  fs.writeFileSync(path.join(outDir, 'browser-game', 'index.html'), '<html><head></head></html>');
  fs.writeFileSync(
    path.join(outDir, 'docs', 'intro.html'),
    page({canonical: 'https://havaianasdestruido.github.io/FNF-Phoenix-Engine/docs/intro'}),
  );

  const {pages, failures} = checkBuild(outDir);

  assert.deepEqual(pages, ['docs/intro.html', 'faq.html', 'index.html']);
  assert.equal(failures.length, 1);
  assert.equal(failures[0].page, 'docs/intro.html');
});

test('checkBuild fails loudly when there is nothing to check', (t) => {
  const outDir = fs.mkdtempSync(path.join(os.tmpdir(), 'phoenix-canonical-empty-'));
  t.after(() => fs.rmSync(outDir, {recursive: true, force: true}));

  assert.throws(() => checkBuild(outDir), /no prerendered HTML pages/);
});
