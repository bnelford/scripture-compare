# Contributing

Issues and pull requests are welcome. The [Known limitations](README.md#known-limitations) list in the README is a good starting point.

## Workflow

1. Fork the repo and create a branch from `main`.
2. `npm install`, then `npm run dev` to work locally.
3. Before opening a PR, make sure these pass (CI runs both):
   ```sh
   npm run lint
   npm run build   # also runs the tests
   ```
   CI also runs the iOS unit tests. If you changed anything in `ios/`, run them first with the command in the README's iOS section.
4. Add or update tests. `src/utils.test.js` covers the pure logic and `src/App.test.jsx` covers the UI with `fetch` mocked. `npx vitest` runs them in watch mode.
5. Keep PRs focused on one change, and describe what you changed and how you checked it.

## Adding cross-references

BOM → Bible mappings live in `BOM_CROSS_REFS` in `src/utils.js`. The key is a Book of Mormon chapter or verse range, and `passage` is anything [bible-api.com](https://bible-api.com) accepts after the book name:

```js
'2 Nephi 12': { book: 'Isaiah', passage: '2' },
'2 Nephi 8': { book: 'Isaiah', passage: '51:1-52:2' },
'Mosiah 12:21-24': { book: 'Isaiah', passage: '52:7-10' },
```

- Add the same entry to `ios/ScriptureCompare/Core/CrossReference.swift`, which mirrors this table for the iOS app.
- bible-api rejects multi-chapter ranges like `51-52`. Use `51:1-52:2`.
- Verse counts don't need to match, because verses are aligned by wording at runtime.
- Please cite a source for any new mapping in your PR description. A test in `src/utils.test.js` checks that every key and passage is well-formed.
