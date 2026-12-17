import { useState } from 'react'
import DiffView from './components/DiffView'
import { BOM_CROSS_REFS, parseReference, formatReference, formatVerseSpan, buildApiUrl, buildPassageUrl, sliceVerses, crossRefVerses } from './utils.js'

const TRANSLATIONS = [
  { id: 'kjv', name: 'KJV' },
  { id: 'web', name: 'WEB' },
  { id: 'asv', name: 'ASV' },
  { id: 'bbe', name: 'BBE' },
  { id: 'darby', name: 'Darby' },
  { id: 'dra', name: 'DRA' },
  { id: 'ylt', name: 'YLT' },
  { id: 'oeb-us', name: 'OEB-US' },
]

const BOM_JSON_URL ='https://raw.githubusercontent.com/bcbooks/scriptures-json/master/reference/book-of-mormon-reference.json'

let bomCache = null
let bomCachePromise = null

function getBomData() {
  if (bomCache) return Promise.resolve(bomCache)
  if (bomCachePromise) return bomCachePromise
  bomCachePromise = fetch(BOM_JSON_URL)
    .then(r => r.json())
    .then(data => { bomCache = data; return data })
    .catch(() => { bomCachePromise = null; throw new Error('Failed to load Book of Mormon data') })
  return bomCachePromise
}

// Verse texts of a BOM chapter, in verse order
async function fetchBomChapter(book, chapter) {
  const data = await getBomData()
  const ch = data[book]?.[chapter]
  if (!ch) throw new Error(`${book} ${chapter} not found`)
  return Object.keys(ch).sort((a, b) => a - b).map(v => ch[v].trim())
}

// bible-api.com verse objects: { chapter, verse, text, ... }
async function fetchBibleVerses(url, label) {
  const res = await fetch(url)
  const data = await res.json().catch(() => ({}))
  if (data.error) throw new Error(`${label}: ${data.error}`)
  if (!res.ok || !data.verses) throw new Error(`Failed to fetch: ${res.status}`)
  return data.verses
}

const joinVerses = (verses) => verses.map(v => v.text.trim()).join('\n')

export default function App() {
  const [mode, setMode] = useState('bom')
  const [trans, setTrans] = useState('kjv')
  const [trans1, setTrans1] = useState('kjv')
  const [trans2, setTrans2] = useState('web')
  const [reference, setReference] = useState('')
  const [leftText, setLeftText] = useState('')
  const [rightText, setRightText] = useState('')
  const [leftLabel, setLeftLabel] = useState('')
  const [rightLabel, setRightLabel] = useState('')
  const [loading, setLoading] = useState(false)
  const [error, setError] = useState('')
  const [notice, setNotice] = useState('')

  // Takes the reference explicitly so callers that just set it (quick-ref buttons)
  // don't fetch with the stale state value.
  const handleFetch = async (input = reference) => {
    setError('')
    setNotice('')
    setLeftText('')
    setRightText('')
    setLeftLabel('')
    setRightLabel('')

    const parsed = parseReference(input)
    if (!parsed) { setError('Invalid reference. Use e.g. "John 3:16" or "2 Nephi 12"'); return }
    const chapterKey = parsed.book + ' ' + parsed.chapter
    const crossRef = BOM_CROSS_REFS[chapterKey]

    if (mode === 'bom' && !parsed.isBom) {
      setError('Enter a Book of Mormon reference like "2 Nephi 12" or "Mosiah 14:3-5"'); return
    }
    if (mode === 'bom' && !crossRef) {
      setError(`${chapterKey} has no Bible parallel in this app yet. Try one of the cross-references below.`); return
    }
    if (mode === 'bible' && parsed.isBom) {
      setError('That is a Book of Mormon reference. Switch to "BOM → Translation" to compare it.'); return
    }

    setLoading(true)
    try {
      if (mode === 'bom') {
        const [bomChapter, bibleVerses] = await Promise.all([
          fetchBomChapter(parsed.book, parsed.chapter),
          fetchBibleVerses(buildPassageUrl(`${crossRef.book} ${crossRef.passage}`, trans), `${crossRef.book} ${crossRef.passage}`),
        ])
        const bomVerses = sliceVerses(bomChapter, parsed.verse, parsed.endVerse)
        if (!bomVerses.length) throw new Error(`${formatReference(parsed)} not found`)
        const { verses, aligned } = crossRefVerses(bibleVerses, bomChapter.length, parsed.verse, parsed.endVerse)
        if (parsed.verse && !aligned) {
          setNotice(`${chapterKey} and ${crossRef.book} ${crossRef.passage} have different verse counts, so the whole Bible passage is shown.`)
        }
        setLeftLabel(`📖 Book of Mormon — ${formatReference(parsed)}`)
        setRightLabel(`📖 ${formatVerseSpan(crossRef.book, verses)} (${trans.toUpperCase()})`)
        setLeftText(bomVerses.join('\n'))
        setRightText(joinVerses(verses))
      } else {
        const [left, right] = await Promise.all([
          fetchBibleVerses(buildApiUrl(parsed, trans1), formatReference(parsed)),
          fetchBibleVerses(buildApiUrl(parsed, trans2), formatReference(parsed)),
        ])
        setLeftLabel(`${trans1.toUpperCase()} — ${formatReference(parsed)}`)
        setRightLabel(`${trans2.toUpperCase()} — ${formatReference(parsed)}`)
        setLeftText(joinVerses(left))
        setRightText(joinVerses(right))
      }
    } catch (err) {
      setError(err.message || 'Failed to fetch text')
    } finally {
      setLoading(false)
    }
  }

  const handleKeyDown = (e) => { if (e.key === 'Enter' && !loading) handleFetch() }

  return (
    <div className="min-h-screen bg-white dark:bg-gray-950 text-gray-900 dark:text-gray-100">
      <header className="border-b border-gray-200 dark:border-gray-800 px-4 py-4">
        <div className="max-w-7xl mx-auto flex items-center justify-between flex-wrap gap-4">
          <div>
            <h1 className="text-2xl font-bold tracking-tight">Scripture Compare</h1>
            <p className="text-sm text-gray-500 dark:text-gray-400">Compare Book of Mormon passages with the Bible, or Bible translations with each other, word by word</p>
          </div>
        </div>
      </header>

      <main className="max-w-7xl mx-auto px-4 py-6">
        <div className="mb-6">
          <div className="flex flex-wrap gap-2">
            <button
              onClick={() => setMode('bom')}
              className={`px-4 py-2 rounded-lg text-sm font-medium transition-colors ${
                mode === 'bom' ? 'bg-purple-600 text-white' : 'bg-gray-200 text-gray-700 hover:bg-gray-300 dark:bg-gray-700 dark:text-gray-200'
              }`}
            >
              📖 BOM → Translation
            </button>
            <button
              onClick={() => setMode('bible')}
              className={`px-4 py-2 rounded-lg text-sm font-medium transition-colors ${
                mode === 'bible' ? 'bg-purple-600 text-white' : 'bg-gray-200 text-gray-700 hover:bg-gray-300 dark:bg-gray-700 dark:text-gray-200'
              }`}
            >
              📜 Bible Translation Compare
            </button>
          </div>
        </div>

        <div className="flex flex-wrap gap-4 items-end mb-6">
          {mode === 'bom' ? (
            <div className="flex flex-col gap-1">
              <label className="text-xs font-medium text-gray-500 dark:text-gray-400">Bible Translation</label>
              <select value={trans} onChange={(e) => setTrans(e.target.value)} className="rounded-lg border border-gray-300 dark:border-gray-700 bg-white dark:bg-gray-900 px-3 py-2 text-sm focus:ring-2 focus:ring-purple-500 focus:border-purple-500 outline-none min-w-[180px]">
                {TRANSLATIONS.map(t => <option key={t.id} value={t.id}>{t.name}</option>)}
              </select>
            </div>
          ) : (
            <>
              <div className="flex flex-col gap-1">
                <label className="text-xs font-medium text-gray-500 dark:text-gray-400">Translation 1</label>
                <select value={trans1} onChange={(e) => setTrans1(e.target.value)} className="rounded-lg border border-gray-300 dark:border-gray-700 bg-white dark:bg-gray-900 px-3 py-2 text-sm focus:ring-2 focus:ring-purple-500 focus:border-purple-500 outline-none min-w-[180px]">
                  {TRANSLATIONS.map(t => <option key={t.id} value={t.id}>{t.name}</option>)}
                </select>
              </div>
              <div className="flex flex-col gap-1">
                <label className="text-xs font-medium text-gray-500 dark:text-gray-400">Translation 2</label>
                <select value={trans2} onChange={(e) => setTrans2(e.target.value)} className="rounded-lg border border-gray-300 dark:border-gray-700 bg-white dark:bg-gray-900 px-3 py-2 text-sm focus:ring-2 focus:ring-purple-500 focus:border-purple-500 outline-none min-w-[180px]">
                  {TRANSLATIONS.map(t => <option key={t.id} value={t.id}>{t.name}</option>)}
                </select>
              </div>
            </>
          )}

          <div className="flex-1 min-w-[250px] flex flex-col gap-1">
            <label className="text-xs font-medium text-gray-500 dark:text-gray-400">
              {mode === 'bom' ? 'Book of Mormon Reference' : 'Bible Reference'}
            </label>
            <div className="flex gap-2">
              <input
                type="text"
                value={reference}
                onChange={(e) => setReference(e.target.value)}
                onKeyDown={handleKeyDown}
                placeholder={mode === 'bom' ? 'e.g. 2 Nephi 12 or Mosiah 14:3-5' : 'e.g. John 3:16 or Genesis 1:1-3'}
                className="flex-1 rounded-lg border border-gray-300 dark:border-gray-700 bg-white dark:bg-gray-900 px-3 py-2 text-sm focus:ring-2 focus:ring-purple-500 focus:border-purple-500 outline-none"
              />
              <button onClick={() => handleFetch()} disabled={loading || !reference.trim()} className="px-5 py-2 bg-purple-600 hover:bg-purple-700 disabled:bg-gray-400 text-white rounded-lg text-sm font-medium transition-colors">
                {loading ? '...' : 'Compare'}
              </button>
            </div>
          </div>
        </div>

        {error && (
          <div className="mb-4 p-3 bg-red-50 dark:bg-red-900/20 border border-red-200 dark:border-red-800 rounded-lg text-red-700 dark:text-red-300 text-sm">{error}</div>
        )}

        {notice && (
          <div className="mb-4 p-3 bg-amber-50 dark:bg-amber-900/20 border border-amber-200 dark:border-amber-800 rounded-lg text-amber-800 dark:text-amber-300 text-sm">{notice}</div>
        )}

        <DiffView leftRef={leftLabel} rightRef={rightLabel} leftText={leftText} rightText={rightText} />

        {(leftText || rightText) && (
          <div className="mt-4 text-xs text-gray-400 dark:text-gray-600 text-center">Differences highlighted in red (strikethrough) with green additions</div>
        )}

        {mode === 'bom' && (
          <div className="mt-8">
            <h2 className="text-lg font-semibold mb-3">Quick BOM Cross-References</h2>
            <div className="flex flex-wrap gap-2">
              {Object.entries(BOM_CROSS_REFS).map(([ref, target]) => (
                <button key={ref} onClick={() => { setReference(ref); handleFetch(ref) }} disabled={loading} className="px-3 py-1 text-xs rounded-full border border-gray-300 dark:border-gray-600 hover:border-purple-400 hover:bg-purple-50 dark:hover:bg-purple-900/20 transition-colors">
                  {ref} → {target.book} {target.passage}
                </button>
              ))}
            </div>
          </div>
        )}

        
      </main>
    </div>
  )
}

