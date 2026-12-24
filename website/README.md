# Phoenix Engine documentation site

[Docusaurus 3](https://docusaurus.io/) site documenting the FNF Phoenix Engine codebase.
Published to GitHub Pages by `.github/workflows/docs.yml`. The workflow also builds the
compact Lime HTML5 game and stages it under `/browser-game/`; the `/play` page embeds it
at the repository's project-site path so relative game assets continue to load correctly.

## Run it

```bash
cd website
npm install
npm start          # dev server (regenerates the reference first)
npm run build      # production build into website/build (also runs docs and SEO checks)
npm run serve      # serve the production build
npm run lint:docs  # check the markdown conventions the site needs to render
npm run test:seo   # check the engine/platform and FAQ structured-data metadata
npm run gen:screens # regenerate the screenshot gallery from README.md
npm run gen:sitemap # turn the built sitemap.xml into the published sitemap.txt
npm run stage:game # copy build/release/html5/bin into static/browser-game after a release HTML5 build
```

Node 20+ is required.

## What is generated

Three parts of the site are produced from their sources and are **git-ignored** — never
edit them by hand:

| Command | Reads | Writes |
|---|---|---|
| `npm run gen:api` | `source/**/*.hx` | `docs/reference/**` — one page per type, one index per package |
| `npm run gen:scripts` | `source/psychlua/**` | `docs/modding/lua-api-reference.md`, `docs/modding/python-api-reference.md` |
| `npm run gen:screens` | `README.md` | `docs/screenshots/gallery.md`, `src/data/screenshots.mjs` |
| `npm run gen` | all three | all three |

`npm start` and `npm run build` run `npm run gen` first, so the reference is always in
sync with the code. `npm run build` additionally runs `npm run lint:docs`, which rejects
markdown that builds fine but renders wrong — most often an admonition written as
`:::note Title` instead of `:::note[Title]`.

To document something in the reference, write a `/** ... */` doc comment on the Haxe type
or field, or a `//` comment directly above a `registerFunction(...)` call, and regenerate.

The screenshots come from the repository README, so the site never carries its own copy of
a capture: the `## Screenshots` section (one `<details>` block per group, one
`![alt](res/img/file.png)` line with an italic caption line under it) is parsed into the
[gallery page](./docs/screenshots/gallery.md) and the homepage strip, and every PNG is
imported from `res/img/` so webpack ships exactly those files. Add a screenshot to the
README and the next build publishes it; a missing file, a duplicate name or a missing
caption fails the build. `tests/screenshots.test.mjs` covers the parser and the README.

## Engine and FAQ structured data

The homepage describes Phoenix Engine with Google's `SoftwareApplication` JSON-LD
format. `src/data/engine.mjs` is the shared source for that metadata and the visible
platform cards in `src/pages/index.js`; update both together by editing that file.
The JSON-LD is prerendered into the HTML `<head>`, not injected only after JavaScript
loads. Canonical, image and download URLs use the configured site URL/base path.

- `operatingSystem` lists Windows, Linux, macOS, Android and iOS.
- HTML5 is described through the `WebApplication` type and browser requirements.
- Neko, Flash and AIR are visible compilation targets/runtimes, not operating systems.
- The engine is free and open source, so `offers.price` is `0`.

The `/faq` page (`src/pages/faq.js`) publishes a schema.org `@graph` containing
`WebPage`, `BreadcrumbList` and `FAQPage` (`mainEntity` with sixteen `Question` /
`Answer` entries). `src/data/faq.mjs` is the single source for those sixteen Q&As:
the first eight (`homepageFaqEntries`) also appear in the `#faq` preview section on
the homepage, while inline `[label](url)` links and `` `code` `` spans are rendered
visibly with `<FaqAnswer>` and stripped to plain text for `acceptedAnswer.text`.

Google also requires a real `aggregateRating` or `review` for software rich-result
eligibility. Neither is invented here: add one only when a verified, visible rating
source exists and follows Google's review-snippet guidelines. Valid markup alone
does not guarantee a rich result.

`npm run build` runs `test:seo` before building and `check-structured-data.mjs`
afterwards. The latter checks both `build/index.html` and `build/faq.html` for valid
JSON-LD, matching canonical/breadcrumb/image URLs, visible platform targets, every
visible Q&A question and answer, and no `noindex` directive.
After deployment, use Google's Rich Results Test and Search Console URL Inspection
to check the live pages; indexing can take time.

## Canonical URLs

The site is served from `https://pato.is-a.dev/FNF-Phoenix-Engine/`, and `url` +
`baseUrl` must say so. Both live in `site-config.mjs`, imported by
`docusaurus.config.js`, the post-build checks and the tests. Docusaurus derives
every `<link rel="canonical">`, `og:url`, sitemap entry and JSON-LD `url`/`image`
from them; pointing them at `havaianasdestruido.github.io` made Google file the
whole site (243 pages) as *"Alternate page with proper canonical tag"* and index
nothing.

The host alone is not enough. A page that declares *another* page's URL as its
canonical — or that carries `noindex` — is filed as an alternate and never
indexed either, so `scripts/check-canonical-urls.mjs` (run by `npm run postbuild`,
after the sitemap is written) fails the build unless, for every prerendered file:

| Page | Must |
|---|---|
| `index.html`, every docs/blog/page route | canonicalise to **its own** URL (`docs/intro.html` → `/docs/intro`, `index.html` → `/…/FNF-Phoenix-Engine/`), agree with `og:url`/`twitter:url`, and carry no `noindex` |
| `404.html` | be `noindex, follow` **and** canonicalise to its own URL — GitHub Pages serves this shell for every unknown path, and a self-canonical error page is the shape Google reports as a soft 404. `noindex` is injected by the swizzled `src/theme/NotFound/index.js` |
| `browser-game/index.html` | be `noindex, follow` **and** canonicalise to `…/browser-game/` (the slashed URL GitHub Pages serves the directory index from) — the staged Lime canvas is embedded by `/play` and has no text of its own; `scripts/stage-browser-game.mjs` injects both tags into the real build, and the local placeholder ships with them |

`tests/canonical-urls.test.mjs` covers each rule, including a page whose
canonical is on the right host but names a different page.

### Outside this repository

Two settings and two files live on the *domain root* — `havaianasdestruido/havaianasdestruido.github.io`
and `havaianasdestruido/global-sitemap` — and no change here can reach them. They
must agree with `site-config.mjs`, or Search Console keeps reporting the site:

- The repository's Pages settings need **Enforce HTTPS** enabled, so `http://…/FNF-Phoenix-Engine/…`
  redirects instead of answering 200 with an https canonical (an alternate page).
- The repository **homepage** URL should be `https://pato.is-a.dev/FNF-Phoenix-Engine/`,
  not the `http://` form.
- `https://pato.is-a.dev/robots.txt` (served by the user site) must list
  `https://pato.is-a.dev/FNF-Phoenix-Engine/sitemap.txt`. Crawlers only read
  `/robots.txt` at the host root, so a `robots.txt` inside this project's base
  path would be ignored — that is why none is shipped here.
- `https://pato.is-a.dev/sitemap.xml` (also the user site) still lists ~945
  `havaianasdestruido.github.io` URLs from October 2026. Every one of them
  redirects to `pato.is-a.dev`, which Search Console reports as *"Page with
  redirect"*. Regenerate or delete it, and keep `global-sitemap` crawled against
  the custom domain.

## Sitemap

The site publishes a **plain-text sitemap**: `https://pato.is-a.dev/FNF-Phoenix-Engine/sitemap.txt`,
one absolute URL per line, and no `sitemap.xml`.

Docusaurus still generates the XML sitemap during the build, because that is
where the page list comes from, but `scripts/generate-sitemap-txt.mjs` (run by
`npm run postbuild`) converts it and deletes the XML file before the artifact is
uploaded. GitHub Pages intermittently serves `sitemap.xml` in a way Google
Search Console refuses to fetch even when the file is valid, and a text sitemap
is the common workaround — it is a documented sitemap format, so crawlers read
it the same way. The step fails the build when no URLs were found, so the site
can never deploy without a sitemap.

Every line must be the self-canonical of an indexable page, and every indexable
page must appear: `scripts/check-canonical-urls.mjs` compares the file against
the built HTML and fails the build on a missing or extra URL, because a sitemap
entry that redirects, is noindexed or canonicalises elsewhere reproduces the
very Search Console issues this page is about. The 404 shell and `/browser-game/`
are therefore never listed.

Submit `…/FNF-Phoenix-Engine/sitemap.txt` in Search Console and Bing Webmaster
Tools. `tests/sitemap.test.mjs` covers the conversion, the entity decoding and
the rejection of relative or off-site URLs; `tests/canonical-urls.test.mjs`
covers the comparison with the page canonicals.

## Dependency overrides

Docusaurus pins a few transitive packages that the GitHub advisory database flags
(worker pools, the dev-server HTTP stack, the SVG/DOMPurify/Mermaid chain). Their
direct parents cannot move yet — `@docusaurus/core` still declares
`tinypool: ^1.0.2` and `webpack-dev-server: ^5.2.2`, so a plain
`npm install` keeps resolving the vulnerable versions.

`package.json` therefore uses npm `overrides` to force the patched release of each
one. The overrides are deliberate and have to stay:

| Package | Override | Why the parent cannot move |
|---|---|---|
| `tinypool` | `2.2.0` | `@docusaurus/core` asks for `^1.0.2`; 2.x is API-compatible for the SSG pool it creates |
| `serialize-javascript` | `7.1.4` | `copy-webpack-plugin`/`css-minimizer-webpack-plugin` ask for `^6`; 7.x keeps the same default export |
| `minimatch` | `11.0.4` | `serve-handler@6.1.7` (latest) pins `3.1.5`; the APIs it uses are stable |
| `uuid` | `11.1.1` | `sockjs` asks for `^8.3.2`; only `v4()` is used |
| `postcss-selector-parser` | `6.1.5` | 6.x parents need `^6`; the `^7` copies are resolved separately and are already patched |
| `katex` | `0.18.10` | `mermaid` asks for `^0.16.47`; 0.18.x is the first patched line (`0.18.11` was published broken) |
| `dompurify`, `follow-redirects`, `launch-editor`, `joi`, `body-parser`, `qs`, `fast-uri` | latest patch | declared ranges are compatible, the override just skips a stale lock entry |

Bumping `@docusaurus/*` can make some of these unnecessary; drop an override only
after `npm audit --omit=dev --audit-level=low` (and the plain audit) comes back with
nothing but `deepmerge` (no patched release exists upstream). Do not run
`npm audit fix --force` here: it downgrades Docusaurus to 3.7.0 and breaks the build.

After changing an override, verify with a clean `rm -rf node_modules && npm ci &&
npm run build` and a quick `npm start` — the dev server is what exercises
`webpack-dev-server` and `sockjs`.

## Layout

```text
docs/
├── intro.md
├── getting-started/   requirements, building, running, project.hxp, troubleshooting
├── architecture/      overview, source tree, boot, state flow, paths, timing, patches
├── subsystems/        gameplay, charts, characters, shaders, options, editors, audio, mobile…
├── modding/           folder layout, Lua, Python, HScript, hooks, events/notetypes
├── contributing/      workflow, code style, CI, docs
├── screenshots/        screen pages + gallery.md, GENERATED from README.md
└── reference/         GENERATED
scripts/
├── haxe-parser.mjs          dependency-free Haxe parser
├── generate-api-docs.mjs    code reference generator
├── generate-script-api.mjs  Lua/Python API generator
├── check-doc-syntax.mjs     markdown/admonition lint
├── check-structured-data.mjs  production homepage and FAQ JSON-LD check
├── check-canonical-urls.mjs   fails the build when a page's canonical is off-site
└── generate-sitemap-txt.mjs   sitemap.xml -> sitemap.txt for GitHub Pages
site-config.mjs             url/baseUrl (the served domain) shared by config, checks, tests
src/
├── components/FaqAnswer/    renders inline FAQ links and code tokens
├── data/engine.mjs          shared engine metadata and platform targets
├── data/faq.mjs             shared Q&A copy and FAQPage @graph builder
├── data/screenshots.mjs     GENERATED screenshot manifest from README.md
└── pages/
    ├── index.js             homepage, visible platforms, FAQ preview and JSON-LD head tag
    └── faq.js               dedicated FAQ page, breadcrumbs and @graph JSON-LD head tag
tests/
├── screenshots.test.mjs      README screenshot parser and gallery regressions
├── structured-data.test.mjs  metadata regression tests
├── function-faq.test.mjs     generated Q&A tests
├── sitemap.test.mjs          sitemap.txt conversion tests
├── canonical-urls.test.mjs   site-config and canonical-URL regressions
└── api-docs-routes.test.mjs  generated type pages keep a unique route
```

`sidebars.js` autogenerates one sidebar from the folder tree; ordering comes from
`sidebar_position` front matter and `_category_.json` files.

More detail: [Contributing → Documentation](./docs/contributing/documentation.md).

### Generated function Q&A

Generated Haxe type pages and the Lua/Python API references include visible
function Q&As and prerendered FAQPage JSON-LD. Both use the same entries, built
by `scripts/function-faq.mjs`; the generator takes descriptions and signatures
from the source, and labels invocation patterns as placeholders rather than
pretending they are runnable examples. When a source description is missing, the
answer says so and points readers to the linked implementation. Improve those
answers by documenting the function at its source. A few verified scripting
examples are maintained in `function-faq.mjs`. The post-build check verifies
representative Haxe, Lua and Python pages against their visible Q&As. FAQ schema
is not a guarantee of search-engine rich results.
