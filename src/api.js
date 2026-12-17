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
  if (data.error) throw new Error(`${label}: ${data.error}`)
  if (!res.ok || !data.verses) throw new Error(`Failed to fetch: ${res.status}`)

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

// For tests
function clearCaches() {
  bomCachePromise = null
  bibleCache.clear()
  try { sessionStorage.clear() } catch { /* storage unavailable */ }
}

export { fetchBomChapter, fetchBibleVerses, clearCaches }
