# Scripture Compare

Side-by-side, word-level diffs of scripture text.

- **BOM → Translation**: compare a Book of Mormon chapter against the Bible chapter it quotes (e.g. 2 Nephi 12 ↔ Isaiah 2, 3 Nephi 12 ↔ Matthew 5), in the Bible translation of your choice.
- **Bible Translation Compare**: compare the same passage in two Bible translations (KJV, WEB, ASV, BBE, Darby, DRA, YLT, OEB-US).

Removed words are shown struck through in red on the left; added words are highlighted green on the right.

## Running locally

Requires Node.js 20.19+ or 22.12+.

```sh
npm install
npm run dev      # start the dev server
npm test         # run unit tests (src/tests.js)
npm run lint     # oxlint
npm run build    # runs tests, then builds to dist/
```

## How it works

It's a client-only React + Vite + Tailwind app with no backend.

| File | Purpose |
| --- | --- |
| `src/App.jsx` | UI, mode switching, fetching text |
| `src/utils.js` | Reference parsing, API URLs, verse slicing, diffing, BOM → Bible cross-reference table |
| `src/components/DiffView.jsx` | Side-by-side rendering of the word diff (`diffTexts` in `utils.js`, via [`diff`](https://www.npmjs.com/package/diff)) |
| `src/tests.js` | Plain-Node unit tests for `utils.js` |

### Data sources

- **Bible text**: [bible-api.com](https://bible-api.com) ([source](https://github.com/seven1m/bible_api), MIT). It's fetched live, so the app needs network access and is subject to that service's availability and rate limits.
- **Book of Mormon text**: [`bcbooks/scriptures-json`](https://github.com/bcbooks/scriptures-json) (public domain), fetched once per session from GitHub.

## Known limitations

These are good places to start contributing:

- Only the Book of Mormon chapters listed in `BOM_CROSS_REFS` (`src/utils.js`) have a Bible counterpart. The table covers whole-chapter quotations only (no partial ones such as Mosiah 12:21–24 ↔ Isaiah 52:7–10).
- When a verse range is entered in BOM mode, verses are matched by position, and only when both chapters have the same verse count. Equal counts don't guarantee the verses line up (3 Nephi adds narrative to some chapters). 2 Nephi 27 and 3 Nephi 14 have different counts, so they always show the whole Bible passage.
- Bible text depends on bible-api.com being available and within its rate limits. Nothing is cached between page loads.
- There are no component or end-to-end tests. `src/tests.js` covers `utils.js` only.

## Contributing

See [CONTRIBUTING.md](CONTRIBUTING.md).

## License

[MIT](LICENSE). Scripture texts are provided by the third-party sources listed above under their own terms.
