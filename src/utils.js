import { diffWordsWithSpace } from 'diff'

// BOM chapter -> Bible passage it quotes. Most pairs have equal verse counts, so
// the nth BOM verse lines up with the nth verse of the passage; see crossRefVerses.
const BOM_CROSS_REFS = {
  '1 Nephi 20': { book: 'Isaiah', passage: '48' },
  '1 Nephi 21': { book: 'Isaiah', passage: '49' },
  '2 Nephi 7': { book: 'Isaiah', passage: '50' },
  '2 Nephi 8': { book: 'Isaiah', passage: '51:1-52:2' },
  '2 Nephi 12': { book: 'Isaiah', passage: '2' },
  '2 Nephi 13': { book: 'Isaiah', passage: '3' },
  '2 Nephi 14': { book: 'Isaiah', passage: '4' },
  '2 Nephi 15': { book: 'Isaiah', passage: '5' },
  '2 Nephi 16': { book: 'Isaiah', passage: '6' },
  '2 Nephi 17': { book: 'Isaiah', passage: '7' },
  '2 Nephi 18': { book: 'Isaiah', passage: '8' },
  '2 Nephi 19': { book: 'Isaiah', passage: '9' },
  '2 Nephi 20': { book: 'Isaiah', passage: '10' },
  '2 Nephi 21': { book: 'Isaiah', passage: '11' },
  '2 Nephi 22': { book: 'Isaiah', passage: '12' },
  '2 Nephi 23': { book: 'Isaiah', passage: '13' },
  '2 Nephi 24': { book: 'Isaiah', passage: '14' },
  '2 Nephi 27': { book: 'Isaiah', passage: '29' },
  'Mosiah 14': { book: 'Isaiah', passage: '53' },
  '3 Nephi 12': { book: 'Matthew', passage: '5' },
  '3 Nephi 13': { book: 'Matthew', passage: '6' },
  '3 Nephi 14': { book: 'Matthew', passage: '7' },
  '3 Nephi 22': { book: 'Isaiah', passage: '54' },
  '3 Nephi 24': { book: 'Malachi', passage: '3' },
  '3 Nephi 25': { book: 'Malachi', passage: '4' },
}

// Order matters: "Words of Mormon" must be tried before "Mormon".
const BOM_BOOKS = [
  '1 Nephi', '2 Nephi', 'Jacob', 'Enos', 'Jarom', 'Omni', 'Words of Mormon', 'Mosiah',
  'Alma', 'Helaman', '3 Nephi', '4 Nephi', 'Mormon', 'Ether', 'Moroni',
]

const VERSES = /\s+(\d+)(?::(\d+)(?:-(\d+))?)?$/

function parseReference(input) {
  const trimmed = input.trim().replace(/\s+/g, ' ')
  if (!trimmed) return null

  const m = trimmed.match(new RegExp('^(.+?)' + VERSES.source))
  if (!m) return null
  const [, rawBook, chapter, verse = null, endVerse = null] = m

  const bomBook = BOM_BOOKS.find(b => b.toLowerCase() === rawBook.toLowerCase())
  if (bomBook) return { book: bomBook, chapter, verse, endVerse, isBom: true }

  // Optional leading 1-3, then one or more words ("1 John", "Song of Solomon")
  if (/^(?:[1-3] )?[a-z]+(?: [a-z]+)*$/i.test(rawBook)) {
    return { book: rawBook, chapter, verse, endVerse, isBom: false }
  }

  return null
}

function formatReference(ref) {
  let r = ref.book + ' ' + ref.chapter
  if (ref.verse) { r += ':' + ref.verse; if (ref.endVerse && ref.verse !== ref.endVerse) { r += '-' + ref.endVerse } }
  return r
}

// "Isaiah 51:1-52:2" from a list of { chapter, verse } objects
function formatVerseSpan(book, verses) {
  const first = verses[0]
  const last = verses[verses.length - 1]
  let r = `${book} ${first.chapter}:${first.verse}`
  if (last.chapter !== first.chapter) r += `-${last.chapter}:${last.verse}`
  else if (last.verse !== first.verse) r += `-${last.verse}`
  return r
}

function buildPassageUrl(passage, translation) {
  return `https://bible-api.com/${passage.trim().replace(/\s+/g, '+')}?translation=${translation}`
}

function buildApiUrl(ref, translation) {
  return buildPassageUrl(formatReference(ref), translation)
}

// Pick the 1-based verse range [verse, endVerse] out of a list, by position.
// No verse means the whole list.
function sliceVerses(list, verse, endVerse) {
  if (!verse) return list
  const start = parseInt(verse)
  const end = endVerse ? parseInt(endVerse) : start
  return list.slice(start - 1, end)
}

// Narrow a cross-ref's Bible verses to the requested BOM verse range. Only safe when
// both sides have the same number of verses; otherwise keep the whole passage.
function crossRefVerses(bibleVerses, bomVerseCount, verse, endVerse) {
  const aligned = bibleVerses.length === bomVerseCount
  return { verses: aligned ? sliceVerses(bibleVerses, verse, endVerse) : bibleVerses, aligned }
}

// Word diff that keeps whitespace as its own token, so each side rebuilds exactly.
// (diffWords attaches spaces to changed tokens, which glues words together on the
// side the change is hidden from: "ground, and" vs "ground and" showed "groundand".)
function diffTexts(left, right) {
  return diffWordsWithSpace(left, right)
}

export { diffTexts, BOM_CROSS_REFS, BOM_BOOKS, parseReference, formatReference, formatVerseSpan, buildPassageUrl, buildApiUrl, sliceVerses, crossRefVerses }
