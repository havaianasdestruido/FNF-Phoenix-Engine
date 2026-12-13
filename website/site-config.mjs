/**
 * Deployment coordinates for the documentation site, shared by
 * `docusaurus.config.js`, the post-build checks and the tests.
 *
 * The docs are served from the custom domain `pato.is-a.dev` and keep the
 * repository's project path, so the public homepage is
 * `https://pato.is-a.dev/FNF-Phoenix-Engine/`. `havaianasdestruido.github.io`
 * only redirects there.
 *
 * Those two values feed every canonical link, `og:url`, sitemap entry and
 * JSON-LD `url`/`image` the build emits. When they disagree with the host the
 * pages are actually served from, Google treats the served pages as
 * duplicates of a canonical it cannot index and reports the whole site as
 * "Alternate page with proper canonical tag" (243 pages, 2026). Keeping them
 * in one module is what lets `scripts/check-canonical-urls.mjs` fail the build
 * instead of shipping the mismatch again.
 */

export const organizationName = 'havaianasdestruido';
export const projectName = 'FNF-Phoenix-Engine';

/** Origin only, as Docusaurus expects in `url` (no trailing slash). */
export const siteUrl = 'https://pato.is-a.dev';

/** Project path the site is served under, as Docusaurus expects in `baseUrl`. */
export const baseUrl = `/${projectName}/`;

/** Absolute URL of a site-relative path (`''`, `'faq'`, `'docs/intro'`, …). */
export function absoluteUrl(relativePath = '') {
  return new URL(relativePath.replace(/^\//, ''), new URL(baseUrl, siteUrl)).href;
}

/** Canonical homepage URL, e.g. `https://pato.is-a.dev/FNF-Phoenix-Engine/`. */
export const homepageUrl = absoluteUrl('');
