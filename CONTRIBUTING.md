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
4. If you change `src/utils.js`, add a case to `src/tests.js`.
5. Keep PRs focused on one change, and describe what you changed and how you checked it.

## Adding cross-references

BOM → Bible mappings live in `BOM_CROSS_REFS` in `src/utils.js`, keyed by `"<Book> <chapter>"`. `passage` is anything [bible-api.com](https://bible-api.com) accepts after the book name. It can be a whole chapter, or a verse span that crosses a chapter boundary:

```js
'2 Nephi 12': { book: 'Isaiah', passage: '2' },
'2 Nephi 8': { book: 'Isaiah', passage: '51:1-52:2' },
```

Note that bible-api rejects multi-chapter ranges like `51-52`. Please cite a source for any new mapping in your PR description, and mention whether the verse counts match.
