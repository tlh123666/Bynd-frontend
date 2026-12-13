# Community UI reference

These are the publicly served HTML/CSS/JS of the actual embedded community page:
https://bynd-app.vercel.app/app-paginas/comunidade.html?app

The top-level React bundle embeds this page. It does not itself contain the Story UI.
The files are preserved unmodified; SHA-256 hashes and provenance are in source.json.
They are reference material, not bundled executable application code. In Flutter the
native community widgets implement the same structure and interactions. In particular:

- Personal Story authors are grouped by account, independently of group chat rows.
- A trophy badge marks the distinct live group standings summary.
- Story views use author-local progress segments, 8/9-second timelines, press-to-pause,
  tap/swipe navigation, chart animations, group replies, and saved likes/views.
- Real camera/gallery photos can become statistic cards sent to selected groups.
- Remove background means an image-free statistic sticker; it is not subject segmentation.
- The steps track background is copied from the public /img/atv-azul1.webp template.

Prototype people, fabricated values, dummy conversations, and membership bypasses are
not copied into the production feed. Real health snapshots and membership checks are
provided by authenticated /me/community/stories endpoints. The current implementation
covers steps, sleep, photos, shared goal rankings and comparisons derived from available
published weekly readings. Missing telemetry is not replaced by prototype values.

Verification: test/features/community/community_stories_test.dart exercises interactions.
An optional BYND_PREVIEW_DIR dart define exports sleep, comparison, standings and composer
renders using loaded Urbanist and Material icon fonts. Test fixtures are not production data.
