# Scripture Compare

[![Live demo](https://img.shields.io/badge/demo-live-7e22ce)](https://bnelford.github.io/scripture-compare/)
[![CI](https://github.com/bnelford/scripture-compare/actions/workflows/ci.yml/badge.svg)](https://github.com/bnelford/scripture-compare/actions/workflows/ci.yml)
[![iOS](https://github.com/bnelford/scripture-compare/actions/workflows/ios.yml/badge.svg)](https://github.com/bnelford/scripture-compare/actions/workflows/ios.yml)
[![License: MIT](https://img.shields.io/github/license/bnelford/scripture-compare)](LICENSE)
[![Open issues](https://img.shields.io/github/issues/bnelford/scripture-compare)](https://github.com/bnelford/scripture-compare/issues)
[![PRs welcome](https://img.shields.io/badge/PRs-welcome-brightgreen.svg)](CONTRIBUTING.md)

Side-by-side, word-level diffs of scripture text. **[Try it live →](https://bnelford.github.io/scripture-compare/)**

![3 Nephi 13:9-13 compared with Matthew 6 (KJV): the Book of Mormon omits "Thy kingdom come" and the "daily bread" verse](docs/screenshot.png)

- **BOM → Translation**: compare a Book of Mormon passage with the Bible passage it quotes (e.g. 2 Nephi 12 ↔ Isaiah 2, 3 Nephi 13 ↔ Matthew 6, Mosiah 12:21–24 ↔ Isaiah 52:7–10), in the Bible translation of your choice. Ask for a verse range and the Bible side narrows to the verses that actually line up.
- **Bible Translation Compare**: compare the same passage in two Bible translations (KJV, WEB, ASV, BSB, BBE, Darby, DRA, OEB-US).

Removed words are shown struck through in red on the left; added words are highlighted green on the right.

## Running locally

Requires Node.js 20.19+ or 22.12+.

```sh
npm install
npm run dev      # start the dev server
npm test         # run tests (Vitest)
npm run lint     # oxlint
npm run build    # runs tests, then builds to dist/
```

## iOS app

<p align="center">
  <img src="docs/ios-search.png" width="30%" alt="iPhone search screen: a reference field above a list of Book of Mormon chapters and the Bible passages they quote">
  <img src="docs/ios-compare.png" width="30%" alt="iPhone inline comparison of 3 Nephi 13:9-13 and Matthew 6 (KJV), with removed words in red and added words in green">
  <img src="docs/ios-tour.png" width="30%" alt="First page of the tour, titled See What Changed">
</p>
<p align="center">
  <img src="docs/ios-ipad.png" width="92%" alt="iPad with the search list on the left and 3 Nephi 13:9-13 side by side with Matthew 6 (KJV)">
</p>

`ios/` holds a native SwiftUI version for iPhone and iPad (iOS 18+), with no third-party dependencies. Open `ios/ScriptureCompare.xcodeproj` in Xcode and run. To run on a device, pick your team under Signing & Capabilities. To run the tests from the command line:

```sh
xcodebuild test -project ios/ScriptureCompare.xcodeproj -scheme ScriptureCompare \
  -destination 'platform=iOS Simulator,name=iPhone 17'
```

It uses the same cross-references, verse alignment and word diff as the website, ported to Swift in `ios/ScriptureCompare/Core`. It differs in two ways:

- The Book of Mormon text is bundled (regenerate it with `ios/scripts/build-bom.py`), and Bible passages are cached on disk, so passages you've opened work offline.
- An inline view shows both texts as one, which reads better on a phone. Side by side is the default on iPad.

A short tour opens on first launch; the help button on the search screen brings it back.

## How it works

It's a client-only React + Vite + Tailwind app with no backend. Every push to `main` deploys to GitHub Pages (`.github/workflows/deploy.yml`).

| File | Purpose |
| --- | --- |
| `src/App.jsx` | UI and mode switching |
| `src/api.js` | Fetching and caching scripture text |
| `src/utils.js` | Reference parsing, the BOM → Bible cross-reference table, verse alignment, diffing |
| `src/psalms.js` | Finding Douay-Rheims psalms from KJV psalm numbers |
| `src/components/DiffView.jsx` | Side-by-side rendering of the word diff (via [`diff`](https://www.npmjs.com/package/diff)) |
| `src/*.test.js(x)` | Unit tests for `utils.js` and `psalms.js`, and component tests for `App` (`fetch` is mocked) |

### Verse alignment

Book of Mormon passages don't always match their Bible source verse for verse. Verses get added, dropped or merged (3 Nephi 13 leaves out Matthew 6:11, for example). `alignVerses` matches each Bible verse to the Book of Mormon verse that contains the most of its wording (three-word sequences). Matches must move forward through both texts. It then fills short reworded gaps by position. Bible verses with no counterpart are left out when you ask for a verse range.

### Data sources

- **Bible text**: [bible-api.com](https://bible-api.com) ([source](https://github.com/seven1m/bible_api), MIT). It's fetched live and cached for the browser session, so the app needs network access and is subject to that service's availability and rate limits.
- **Book of Mormon text**: [`bcbooks/scriptures-json`](https://github.com/bcbooks/scriptures-json) (public domain), fetched once per page load from GitHub.

## Known limitations

- References use KJV chapter and verse numbers. Psalms are converted for the Douay-Rheims, which numbers them differently, but a few of its verses divide the text at slightly different points.
- OEB-US is an unfinished translation. It has the New Testament, Psalms, Ruth, Esther and the minor prophets, so it can't be compared with the Isaiah and Exodus passages in the Book of Mormon.
- The cross-reference table covers runs of two or more verses that closely quote the KJV. Paraphrases, allusions and single-verse quotations are mostly missing.
- Alignment is word-based. Heavily reworded verses (much of 2 Nephi 27 vs Isaiah 29) can go unmatched, and then the whole passage is shown with a notice.

## Contributing

See [CONTRIBUTING.md](CONTRIBUTING.md).

## License

[MIT](LICENSE). Scripture texts are provided by the third-party sources listed above under their own terms.
