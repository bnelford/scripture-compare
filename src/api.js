import { buildApiUrl, buildPassageUrl, formatReference, formatVerseSpan } from './utils.js'
import { draPsalm } from './psalms.js'

const BOM_JSON_URL = 'https://raw.githubusercontent.com/bcbooks/scriptures-json/master/reference/book-of-mormon-reference.json'

let bomCachePromise = null

function getBomData() {
  if (bomCachePromise) return bomCachePromise
  bomCachePromise = fetch(BOM_JSON_URL)
    .then(r => r.json())
    .catch(() => { bomCachePromise = null; throw new Error('Failed to load Book of Mormon data') })
  return bomCachePromise
}

// bible-api.com breaks poetic verses across lines; one verse per line keeps the diff readable
const normalize = (text) => text.replace(/\s+/g, ' ').trim()

// Verse texts of a BOM chapter, in verse order
async function fetchBomChapter(book, chapter) {
  const data = await getBomData()
  const ch = data[book]?.[chapter]
  if (!ch) throw new Error(`${book} ${chapter} not found`)
  return Object.keys(ch).sort((a, b) => a - b).map(v => normalize(ch[v]))
}

// bible-api.com responses keyed by request URL: in memory for this page, and in
// sessionStorage so a reload doesn't hit the API again. Storage can be missing or
// full (private windows), so every access is best-effort.
const bibleCache = new Map()

async function loadBibleVerses(url, label) {
  try {
    const hit = sessionStorage.getItem(url)
    if (hit) return JSON.parse(hit)
  } catch { /* storage unavailable */ }

  const res = await fetch(url)
  const data = await res.json().catch(() => ({}))
  if (res.status === 429) throw new Error('The Bible text service is limiting requests. Wait half a minute and try again.')
  // Some translations are incomplete (OEB-US has no Isaiah), so this isn't always a typo
  if (res.status === 404 || data.error) throw new Error(`${label} isn't available in this translation. Check the reference or try another translation.`)
  if (!res.ok || !data.verses) throw new Error(`The Bible text service returned an error (${res.status}). Try again later.`)

  const verses = data.verses.map(v => ({ ...v, text: normalize(v.text) }))
  try { sessionStorage.setItem(url, JSON.stringify(verses)) } catch { /* storage unavailable */ }
  return verses
}

// bible-api.com verse objects: { chapter, verse, text, ... }
function fetchBibleVerses(url, label) {
  if (!bibleCache.has(url)) {
    const request = loadBibleVerses(url, label)
    request.catch(() => bibleCache.delete(url))
    bibleCache.set(url, request)
  }
  return bibleCache.get(url)
}

// Verses for a parsed Bible reference, and the label to show for them. The reference is
// in KJV numbering, so DRA psalms are looked up (and labelled) by their own numbers.
async function fetchBibleReference(ref, translation) {
  const name = formatReference(ref)
  const label = `${name} (${translation.toUpperCase()})`
  const psalm = translation === 'dra' ? draPsalm(ref) : null
  if (!psalm) return { label: name, verses: await fetchBibleVerses(buildApiUrl(ref, translation), label) }

  const lists = await Promise.all(psalm.chapters.map(n => fetchBibleVerses(buildPassageUrl(`Psalm ${n}`, translation), label)))
  const verses = lists.flat().filter(psalm.includes)
  if (!verses.length) throw new Error(`${label} not found`)
  return { label: formatVerseSpan('Psalm', verses), verses }
}

// For tests
function clearCaches() {
  bomCachePromise = null
  bibleCache.clear()
  try { sessionStorage.clear() } catch { /* storage unavailable */ }
}

export { fetchBomChapter, fetchBibleVerses, fetchBibleReference, clearCaches }
