#!/usr/bin/env python3
"""Regenerate ScriptureCompare/Resources/book-of-mormon.json.

Source: https://github.com/bcbooks/scriptures-json (public domain). The output is
{ book: [chapter: [verse text, ...], ...] }, with book and chapter headings dropped.
"""
import json
import pathlib
import urllib.request

URL = "https://raw.githubusercontent.com/bcbooks/scriptures-json/master/reference/book-of-mormon-reference.json"
OUT = pathlib.Path(__file__).resolve().parent.parent / "ScriptureCompare/Resources/book-of-mormon.json"


def numbered(d):
    """Values of the numeric keys of d, in order. Fails if the numbering has a gap."""
    nums = sorted(int(k) for k in d if k.isdigit())
    assert nums == list(range(1, len(nums) + 1)), nums
    return [d[str(n)] for n in nums]


with urllib.request.urlopen(URL) as res:
    source = json.load(res)

books = {
    name: [[" ".join(v.split()) for v in numbered(ch)] for ch in numbered(book)]
    for name, book in source.items()
    if isinstance(book, dict)
}
OUT.write_text(json.dumps(books, ensure_ascii=False, separators=(",", ":")), encoding="utf-8")
print(f"{len(books)} books, {sum(len(c) for b in books.values() for c in b)} verses -> {OUT}")
