import { describe, it, expect } from 'vitest'
import {
  BOM_CROSS_REFS, parseReference, formatReference, formatVerseSpan, formatVerseList, buildApiUrl, buildPassageUrl,
  findCrossRefs, alignVerses, buildCrossRefComparison, diffTexts,
} from './utils.js'

describe('parseReference', () => {
  it('parses Bible references', () => {
    expect(parseReference('John 3:16')).toEqual({ book: 'John', chapter: '3', verse: '16', endVerse: null, isBom: false })
    expect(parseReference('Genesis 1:1-3')).toMatchObject({ book: 'Genesis', chapter: '1', verse: '1', endVerse: '3' })
  })

  it('parses numbered and multi-word Bible books', () => {
    expect(parseReference('1 John 1:1')).toMatchObject({ book: '1 John', chapter: '1', verse: '1', isBom: false })
    expect(parseReference('Song of Solomon 2:1-4')).toMatchObject({ book: 'Song of Solomon', verse: '1', endVerse: '4', isBom: false })
  })

  it('parses every Book of Mormon book', () => {
    for (const book of ['1 Nephi', '2 Nephi', 'Jacob', 'Enos', 'Jarom', 'Omni', 'Words of Mormon', 'Mosiah',
      'Alma', 'Helaman', '3 Nephi', '4 Nephi', 'Mormon', 'Ether', 'Moroni']) {
      expect(parseReference(`${book} 1`)).toMatchObject({ book, chapter: '1', isBom: true })
    }
  })

  it('normalizes case and spacing to the canonical BOM name', () => {
    expect(parseReference('words of mormon 1')).toMatchObject({ book: 'Words of Mormon', isBom: true })
    expect(parseReference('  2   nephi  12:3 ')).toMatchObject({ book: '2 Nephi', chapter: '12', verse: '3' })
  })

  it('rejects garbage', () => {
    expect(parseReference('')).toBeNull()
    expect(parseReference('hello')).toBeNull()
    expect(parseReference('4 Kings 1')).toBeNull()
  })
})

describe('formatting', () => {
  it('formatReference', () => {
    expect(formatReference({ book: 'John', chapter: '3', verse: '16', endVerse: null })).toBe('John 3:16')
    expect(formatReference({ book: 'Genesis', chapter: '1', verse: '1', endVerse: '3' })).toBe('Genesis 1:1-3')
  })

  it('formatVerseSpan', () => {
    const v = (chapter, verse) => ({ chapter, verse })
    expect(formatVerseSpan('Isaiah', [v(51, 1), v(51, 2), v(52, 2)])).toBe('Isaiah 51:1-2, 52:2')
    expect(formatVerseSpan('Isaiah', [v(2, 3), v(2, 4), v(2, 5)])).toBe('Isaiah 2:3-5')
    expect(formatVerseSpan('Isaiah', [v(2, 3)])).toBe('Isaiah 2:3')
    expect(formatVerseSpan('Matthew', [v(6, 9), v(6, 10), v(6, 12), v(6, 13)])).toBe('Matthew 6:9-10, 12-13')
    expect(formatVerseSpan('Isaiah', [v(51, 22), v(51, 23), v(52, 1), v(52, 2)])).toBe('Isaiah 51:22-52:2')
    expect(formatVerseSpan('Isaiah', [v(52, 1), v(52, 3), v(53, 2)])).toBe('Isaiah 52:1, 3, 53:2')
  })

  it('formatVerseList', () => {
    expect(formatVerseList('3 Nephi', '20', [23, 24, 25, 26, 34, 35, 40], 46)).toBe('3 Nephi 20:23-26, 34-35, 40')
    expect(formatVerseList('3 Nephi', '12', [1, 2, 3], 3)).toBe('3 Nephi 12')
  })
})

describe('API URLs', () => {
  it('buildApiUrl', () => {
    expect(buildApiUrl({ book: 'John', chapter: '3', verse: '16', endVerse: null }, 'kjv')).toBe('https://bible-api.com/John+3:16?translation=kjv')
    expect(buildApiUrl({ book: 'Isaiah', chapter: '52', verse: null, endVerse: null }, 'web')).toBe('https://bible-api.com/Isaiah+52?translation=web')
    expect(buildApiUrl({ book: 'Song of Solomon', chapter: '2', verse: null, endVerse: null }, 'kjv')).toBe('https://bible-api.com/Song+of+Solomon+2?translation=kjv')
  })

  it('buildPassageUrl', () => {
    expect(buildPassageUrl('Isaiah 51:1-52:2', 'web')).toBe('https://bible-api.com/Isaiah+51:1-52:2?translation=web')
  })
})

describe('BOM_CROSS_REFS', () => {
  it('has canonical BOM keys', () => {
    for (const key of Object.keys(BOM_CROSS_REFS)) {
      const p = parseReference(key)
      expect(p?.isBom, key).toBe(true)
      expect(formatReference(p)).toBe(key)
    }
  })

  it('uses passages bible-api accepts (no multi-chapter ranges like "51-52")', () => {
    for (const { passage } of Object.values(BOM_CROSS_REFS)) {
      expect(passage).toMatch(/^\d+(:\d+(-(\d+:)?\d+)?)?$/)
    }
    expect(BOM_CROSS_REFS['2 Nephi 8']).toEqual({ book: 'Isaiah', passage: '51:1-52:2' })
  })
})

describe('findCrossRefs', () => {
  const keys = (ref) => findCrossRefs(parseReference(ref)).map(e => e.key)

  it('finds whole-chapter entries for any verse in the chapter', () => {
    expect(keys('2 Nephi 12')).toEqual(['2 Nephi 12'])
    expect(keys('2 Nephi 12:5')).toEqual(['2 Nephi 12'])
  })

  it('finds every partial entry in a chapter, or only the overlapping ones', () => {
    expect(keys('3 Nephi 20')).toEqual(['3 Nephi 20:23-26', '3 Nephi 20:34-35', '3 Nephi 20:36-45'])
    expect(keys('3 Nephi 20:40')).toEqual(['3 Nephi 20:36-45'])
    expect(keys('3 Nephi 20:1-5')).toEqual([])
    expect(keys('Alma 5')).toEqual([])
  })
})

describe('alignVerses', () => {
  it('matches verses whose wording is quoted inside a longer BOM verse', () => {
    const bom = [
      'And it came to pass that he said unto them: the grass withereth and the flower fadeth',
      'but the word of our God shall stand for ever and ever',
    ]
    const bible = ['The grass withereth and the flower fadeth', 'But the word of our God shall stand for ever']
    expect(alignVerses(bom, bible)).toEqual([0, 1])
  })

  it('leaves Bible verses the BOM omits unmatched', () => {
    const bom = ['after this manner therefore pray ye our father', 'and forgive us our debts as we forgive our debtors']
    const bible = ['After this manner therefore pray ye: Our Father', 'Give us this day our daily bread', 'And forgive us our debts, as we forgive our debtors']
    expect(alignVerses(bom, bible)).toEqual([0, -1, 1])
  })

  it('keeps matches moving forward despite repeated stock phrases', () => {
    const bom = [
      'ye have heard that it was said by them of old time thou shalt not kill',
      'something reworded entirely here',
      'ye have heard that it hath been said an eye for an eye and a tooth for a tooth',
    ]
    const bible = [
      'Ye have heard that it was said by them of old time, Thou shalt not kill',
      'Ye have heard that it hath been said, An eye for an eye, and a tooth for a tooth',
      'Ye have heard that it was said by them of old time, Thou shalt not forswear thyself',
    ]
    // The last verse shares a stock phrase with BOM verse 1, but comes after a match to
    // BOM verse 3, so it must not snap back (as Matthew 5:33 did to 3 Nephi 12:21).
    expect(alignVerses(bom, bible)).toEqual([0, 2, -1])
  })

  it('fills a reworded verse between two matches positionally', () => {
    const bom = ['blessed are the meek for they shall inherit the earth', 'totally different wording now', 'blessed are the merciful for they shall obtain mercy']
    const bible = ['Blessed are the meek: for they shall inherit the earth', 'Blessed are they which do hunger', 'Blessed are the merciful: for they shall obtain mercy']
    expect(alignVerses(bom, bible)).toEqual([0, 1, 2])
  })
})

describe('buildCrossRefComparison', () => {
  const bomChapter = ['intro narrative only', 'the grass withereth and the flower fadeth', 'the word of our God shall stand for ever']
  const bible = [
    { chapter: 40, verse: 7, text: 'The grass withereth, the flower fadeth' },
    { chapter: 40, verse: 8, text: 'The word of our God shall stand for ever' },
  ]
  const entry = { key: 'Test 1', bom: { book: 'Test', chapter: '1', verse: null, endVerse: null }, book: 'Isaiah', passage: '40:7-8' }
  const ref = (verse, endVerse = null) => ({ book: 'Test', chapter: '1', verse, endVerse, isBom: true })

  it('shows everything for a whole-chapter request', () => {
    const r = buildCrossRefComparison(ref(null), [entry], bomChapter, [bible])
    expect(r.bomLabel).toBe('Test 1')
    expect(r.bomNums).toEqual([1, 2, 3])
    expect(r.bible[0].verses).toEqual(bible)
    expect(r.fellBack).toBe(false)
  })

  it('narrows the Bible side to verses aligned with the requested range', () => {
    const r = buildCrossRefComparison(ref('3'), [entry], bomChapter, [bible])
    expect(r.bomText).toBe('the word of our God shall stand for ever')
    expect(r.bible[0].verses.map(v => v.verse)).toEqual([8])
  })

  it('falls back to the whole passage when nothing lines up', () => {
    const r = buildCrossRefComparison(ref('1'), [entry], bomChapter, [bible])
    expect(r.fellBack).toBe(true)
    expect(r.bible[0].verses).toEqual(bible)
  })

  it('limits the BOM side to the verses partial entries cover', () => {
    const partial = { ...entry, bom: { ...entry.bom, verse: '2', endVerse: '3' } }
    const r = buildCrossRefComparison(ref(null), [partial], bomChapter, [bible])
    expect(r.bomLabel).toBe('Test 1:2-3')
    expect(r.bomNums).toEqual([2, 3])
  })
})

describe('diffTexts', () => {
  it('rebuilds both sides exactly (no glued words)', () => {
    const a = 'as the ground and as the street to them\nNext verse here'
    const b = 'as the ground, and as the street, to them\nNext verse there'
    const parts = diffTexts(a, b)
    expect(parts.filter(p => !p.added).map(p => p.value).join('')).toBe(a)
    expect(parts.filter(p => !p.removed).map(p => p.value).join('')).toBe(b)
  })
})
