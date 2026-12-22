import React from 'react';
import Head from '@docusaurus/Head';
import NotFound from '@theme-original/NotFound';

/**
 * Marks the 404 shell as non-indexable.
 *
 * Docusaurus prerenders `build/404.html` with a self-referential canonical and no
 * robots directive. GitHub Pages serves that file (with a 404 status) for every
 * unknown path, so the page is reachable on its own at `…/404.html` too, where a
 * 200 response plus an "Page Not Found" body is exactly the shape Google reports
 * as a soft 404. `noindex, follow` keeps the error page out of the index while
 * still letting crawlers follow the links back into the documentation.
 *
 * `scripts/check-canonical-urls.mjs` fails the build when this directive is
 * missing, so the swizzle cannot be dropped by accident.
 */
export default function NotFoundWithNoIndex(props) {
  return (
    <>
      <Head>
        <meta name="robots" content="noindex, follow" />
      </Head>
      <NotFound {...props} />
    </>
  );
}
