import assert from 'node:assert/strict';
import {cpSync, existsSync, mkdirSync, mkdtempSync, readFileSync, rmSync, writeFileSync} from 'node:fs';
import os from 'node:os';
import path from 'node:path';
import {spawnSync} from 'node:child_process';
import {fileURLToPath} from 'node:url';
import {test} from 'node:test';

const script = fileURLToPath(new URL('../scripts/stage-browser-game.mjs', import.meta.url));

const {NOINDEX_TAG, withNoIndex} = await import('../scripts/stage-browser-game.mjs');

const limeIndex = `<!DOCTYPE html>
<html lang="en">
  <head>
    <meta charset="utf-8">
    <title>Phoenix Engine</title>
  </head>
  <body>
    <div id="openfl-content"></div>
    <script src="Phoenix.js"></script>
  </body>
</html>`;

function fixture(t) {
  const root = mkdtempSync(path.join(os.tmpdir(), 'phoenix-stage-game-'));
  t.after(() => rmSync(root, {recursive: true, force: true}));
  const scriptDir = path.join(root, 'website', 'scripts');
  const source = path.join(root, 'build', 'release', 'html5', 'bin');
  const destination = path.join(root, 'website', 'static', 'browser-game');
  mkdirSync(scriptDir, {recursive: true});
  mkdirSync(destination, {recursive: true});
  cpSync(script, path.join(scriptDir, 'stage-browser-game.mjs'));
  writeFileSync(path.join(destination, 'index.html'), 'existing placeholder');
  const run = () => spawnSync(process.execPath, [path.join(scriptDir, 'stage-browser-game.mjs')], {encoding: 'utf8'});
  return {source, destination, run};
}

test('stages the release HTML5 output and replaces the placeholder', (t) => {
  const {source, destination, run} = fixture(t);
  mkdirSync(path.join(source, 'assets'), {recursive: true});
  writeFileSync(path.join(source, 'index.html'), 'game');
  writeFileSync(path.join(source, 'Phoenix.js'), 'bundle');
  writeFileSync(path.join(source, 'assets', 'example.txt'), 'asset');
  writeFileSync(path.join(destination, 'old.txt'), 'stale');
  const result = run();
  assert.equal(result.status, 0, result.stderr);
  assert.equal(readFileSync(path.join(destination, 'index.html'), 'utf8'), 'game');
  assert.equal(readFileSync(path.join(destination, 'Phoenix.js'), 'utf8'), 'bundle');
  assert.equal(readFileSync(path.join(destination, 'assets', 'example.txt'), 'utf8'), 'asset');
  assert.equal(existsSync(path.join(destination, 'old.txt')), false);
});

test('a missing or incomplete build fails without replacing the placeholder', (t) => {
  const {source, destination, run} = fixture(t);
  let result = run();
  assert.notEqual(result.status, 0);
  assert.match(result.stderr, /HTML5 build output not found/);
  assert.equal(readFileSync(path.join(destination, 'index.html'), 'utf8'), 'existing placeholder');
  mkdirSync(source, {recursive: true});
  writeFileSync(path.join(source, 'index.html'), 'game');
  result = run();
  assert.notEqual(result.status, 0);
  assert.match(result.stderr, /expected index.html and a JavaScript bundle/);
  assert.equal(readFileSync(path.join(destination, 'index.html'), 'utf8'), 'existing placeholder');
});

test('injects the noindex directive into the staged game', () => {
  const {html, injected, alreadyPresent} = withNoIndex(limeIndex);
  assert.equal(injected, true);
  assert.equal(alreadyPresent, false);
  assert.ok(html.includes(NOINDEX_TAG));
  assert.ok(html.indexOf(NOINDEX_TAG) < html.indexOf('</head>'), 'the tag belongs in <head>');
  assert.match(html, /<script src="Phoenix\.js"><\/script>/, 'the rest of the document is untouched');

  const again = withNoIndex(html);
  assert.equal(again.injected, false);
  assert.equal(again.alreadyPresent, true);
  assert.equal(again.html, html, 'an existing directive is not duplicated');
});

test('a document without a <head> is left alone for the build check to reject', () => {
  const {html, injected, alreadyPresent} = withNoIndex('<div id="game"></div>');
  assert.equal(html, '<div id="game"></div>');
  assert.equal(injected, false);
  assert.equal(alreadyPresent, false);
});

test('staging marks the copied index.html noindex in place', (t) => {
  const {source, destination, run} = fixture(t);
  mkdirSync(source, {recursive: true});
  writeFileSync(path.join(source, 'index.html'), limeIndex);
  writeFileSync(path.join(source, 'Phoenix.js'), 'bundle');

  const result = run();

  assert.equal(result.status, 0, result.stderr);
  const staged = readFileSync(path.join(destination, 'index.html'), 'utf8');
  assert.ok(staged.includes(NOINDEX_TAG));
  assert.match(staged, /<script src="Phoenix\.js"><\/script>/);
  assert.equal(readFileSync(path.join(source, 'index.html'), 'utf8'), limeIndex, 'the Lime output is untouched');
});
