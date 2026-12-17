import { diffWordsWithSpace } from 'diff'

// BOM chapter or verse range -> Bible passage it quotes. Verses within a pair are
// matched by wording at runtime (alignVerses), so counts don't need to agree.
// Partial-chapter entries were found by matching shared word runs against the KJV.
const BOM_CROSS_REFS = {
  '1 Nephi 20': { book: 'Isaiah', passage: '48' },
  '1 Nephi 21': { book: 'Isaiah', passage: '49' },
  '2 Nephi 6:6-7': { book: 'Isaiah', passage: '49:22-23' },
  '2 Nephi 6:16-18': { book: 'Isaiah', passage: '49:24-26' },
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
  '2 Nephi 30:9-15': { book: 'Isaiah', passage: '11:4-9' },
  'Mosiah 12:21-24': { book: 'Isaiah', passage: '52:7-10' },
  'Mosiah 12:34-36': { book: 'Exodus', passage: '20:2-4' },
  'Mosiah 13:12-24': { book: 'Exodus', passage: '20:4-17' },
  'Mosiah 14': { book: 'Isaiah', passage: '53' },
  'Mosiah 15:29-31': { book: 'Isaiah', passage: '52:8-10' },
  '3 Nephi 12': { book: 'Matthew', passage: '5' },
  '3 Nephi 13': { book: 'Matthew', passage: '6' },
  '3 Nephi 14': { book: 'Matthew', passage: '7' },
  '3 Nephi 16:18-20': { book: 'Isaiah', passage: '52:8-10' },
  '3 Nephi 20:23-26': { book: 'Acts', passage: '3:22-26' },
  '3 Nephi 20:34-35': { book: 'Isaiah', passage: '52:9-10' },
  '3 Nephi 20:36-45': { book: 'Isaiah', passage: '52:1-15' },
  '3 Nephi 21:12-18': { book: 'Micah', passage: '5:8-14' },
  '3 Nephi 22': { book: 'Isaiah', passage: '54' },
  '3 Nephi 24': { book: 'Malachi', passage: '3' },
  '3 Nephi 25': { book: 'Malachi', passage: '4' },
  'Mormon 9:22-24': { book: 'Mark', passage: '16:15-18' },
  'Moroni 7:45': { book: '1 Corinthians', passage: '13:4-7' },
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

// "Isaiah 51:1-52:2" or "Matthew 6:9-10, 12-13" from a list of { chapter, verse }
// objects in order. A run continues across a chapter break when the next chapter
// starts at verse 1.
function formatVerseSpan(book, verses) {
  const runs = []
  for (const v of verses) {
    const run = runs[runs.length - 1]
    const end = run?.[1]
    if (end && ((v.chapter === end.chapter && v.verse === end.verse + 1) || (v.chapter === end.chapter + 1 && v.verse === 1))) run[1] = v
    else runs.push([v, v])
  }
  let chapter = null
  const parts = runs.map(([a, z]) => {
    let r = a.chapter === chapter ? `${a.verse}` : `${a.chapter}:${a.verse}`
    if (z.chapter !== a.chapter) r += `-${z.chapter}:${z.verse}`
    else if (z.verse !== a.verse) r += `-${z.verse}`
    chapter = z.chapter
    return r
  })
  return `${book} ${parts.join(', ')}`
}

function buildPassageUrl(passage, translation) {
  return `https://bible-api.com/${passage.trim().replace(/\s+/g, '+')}?translation=${translation}`
}

function buildApiUrl(ref, translation) {
  return buildPassageUrl(formatReference(ref), translation)
}

const verseSpan = (ref) => [parseInt(ref.verse), parseInt(ref.endVerse || ref.verse)]

// Whether verse number n falls in ref's verse range (no range = whole chapter)
function inRange(n, ref) {
  if (!ref.verse) return true
  const [a, b] = verseSpan(ref)
  return n >= a && n <= b
}

// Cross-ref entries in ref's chapter whose BOM verses overlap ref's verses, in table order
function findCrossRefs(ref) {
  return Object.entries(BOM_CROSS_REFS).flatMap(([key, target]) => {
    const bom = parseReference(key)
    if (bom.book !== ref.book || bom.chapter !== ref.chapter) return []
    if (ref.verse && bom.verse) {
      const [a1, a2] = verseSpan(ref)
      const [b1, b2] = verseSpan(bom)
      if (a2 < b1 || b2 < a1) return []
    }
    return [{ key, bom, ...target }]
  })
}

// "3 Nephi 20:23-26, 34-45", or just "3 Nephi 12" when every verse is included
function formatVerseList(book, chapter, nums, chapterLength) {
  if (nums.length === chapterLength) return `${book} ${chapter}`
  const runs = []
  for (const n of nums) {
    const last = runs[runs.length - 1]
    if (last && n === last[1] + 1) last[1] = n
    else runs.push([n, n])
  }
  return `${book} ${chapter}:` + runs.map(([a, b]) => a === b ? `${a}` : `${a}-${b}`).join(', ')
}

// Decide what each side shows for a BOM-mode comparison.
//   ref:          parsed BOM reference the user asked for
//   entries:      findCrossRefs(ref)
//   bomChapter:   verse texts of the whole BOM chapter (index 0 = verse 1)
//   bibleLists:   per entry, bible-api verse objects { chapter, verse, text }
// Without a verse range, both sides show everything the entries cover. With one, the
// Bible side keeps only verses aligned to the requested BOM verses; if none line up it
// falls back to the whole passages and sets fellBack.
function buildCrossRefComparison(ref, entries, bomChapter, bibleLists) {
  const chapterNums = bomChapter.map((_, i) => i + 1)
  const bomNums = chapterNums.filter(n => ref.verse ? inRange(n, ref) : entries.some(e => inRange(n, e.bom)))

  const bible = entries.map((e, k) => {
    const entryNums = chapterNums.filter(n => inRange(n, e.bom))
    const align = alignVerses(entryNums.map(n => bomChapter[n - 1]), bibleLists[k].map(v => v.text))
    const verses = ref.verse
      ? bibleLists[k].filter((_, j) => align[j] >= 0 && inRange(entryNums[align[j]], ref))
      : bibleLists[k]
    return { entry: e, verses }
  })

  const fellBack = Boolean(ref.verse) && bible.every(b => !b.verses.length)
  return {
    bomNums,
    bomLabel: formatVerseList(ref.book, ref.chapter, bomNums, bomChapter.length),
    bomText: bomNums.map(n => bomChapter[n - 1]).join('\n'),
    bible: fellBack ? entries.map((e, k) => ({ entry: e, verses: bibleLists[k] })) : bible.filter(b => b.verses.length),
    fellBack,
  }
}

const SHINGLE = 3
const MIN_SCORE = 0.3

function shingles(text) {
  const w = text.toLowerCase().replace(/[^a-z\s]/g, ' ').split(/\s+/).filter(Boolean)
  const out = new Set()
  for (let i = 0; i + SHINGLE <= w.length; i++) out.add(w.slice(i, i + SHINGLE).join(' '))
  return out
}

// For each Bible verse, the index of the BOM verse that quotes it, or -1.
// A pair scores by how much of the Bible verse's wording appears in the BOM verse,
// since BOM verses often add narrative around the quoted text. Matches must move
// forward through both texts (several Bible verses may share one BOM verse), which
// stops stock phrases like "ye have heard that it was said" pulling a verse back to
// an earlier one. Picks the forward-moving set of matches with the highest total score.
// Bible verses with no counterpart (e.g. Matthew 6:11 in 3 Nephi 13) stay -1.
function alignVerses(bomTexts, bibleTexts) {
  const bom = bomTexts.map(shingles)
  const score = bibleTexts.map(text => {
    const sh = shingles(text)
    return bom.map(b => {
      if (!sh.size) return 0
      let n = 0
      for (const s of sh) if (b.has(s)) n++
      return n / sh.size >= MIN_SCORE ? n / sh.size : 0
    })
  })

  // best[j][i]: top total score for Bible verses j.. using BOM verses i..
  const J = bibleTexts.length, I = bomTexts.length
  const best = Array.from({ length: J + 1 }, () => new Array(I + 1).fill(0))
  for (let j = J - 1; j >= 0; j--) {
    for (let i = I - 1; i >= 0; i--) {
      best[j][i] = Math.max(best[j + 1][i], best[j][i + 1], score[j][i] ? score[j][i] + best[j + 1][i] : 0)
    }
  }

  const result = new Array(J).fill(-1)
  let j = 0, i = 0
  while (j < J && i < I) {
    if (score[j][i] && best[j][i] === score[j][i] + best[j + 1][i]) { result[j++] = i }
    else if (best[j][i] === best[j + 1][i]) j++
    else i++
  }

  // Reworded verses can fall below MIN_SCORE. Fill a gap between two matches
  // positionally when it spans the same number of verses on both sides.
  let prev = -1
  for (let k = 0; k < J; k++) {
    if (result[k] < 0) continue
    if (prev >= 0 && k - prev > 1 && k - prev === result[k] - result[prev]) {
      for (let g = prev + 1; g < k; g++) result[g] = result[prev] + (g - prev)
    }
    prev = k
  }
  return result
}

// Word diff that keeps whitespace as its own token, so each side rebuilds exactly.
// (diffWords attaches spaces to changed tokens, which glues words together on the
// side the change is hidden from: "ground, and" vs "ground and" showed "groundand".)
function diffTexts(left, right) {
  return diffWordsWithSpace(left, right)
}

export {
  BOM_CROSS_REFS, BOM_BOOKS, parseReference, formatReference, formatVerseSpan, formatVerseList, buildPassageUrl, buildApiUrl,
  findCrossRefs, alignVerses, buildCrossRefComparison, diffTexts,
}
