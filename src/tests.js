import { diffTexts, BOM_CROSS_REFS, parseReference, formatReference, formatVerseSpan, buildApiUrl, buildPassageUrl, sliceVerses, crossRefVerses } from './utils.js'

function testParseReference() {
  const results = []
  const r1 = parseReference('John 3:16')
  results.push({ name: 'parse John 3:16', pass: r1 && r1.book === 'John' && r1.chapter === '3' && r1.verse === '16' })
  const r2 = parseReference('Genesis 1:1-3')
  results.push({ name: 'parse Genesis 1:1-3', pass: r2 && r2.book === 'Genesis' && r2.chapter === '1' && r2.verse === '1' && r2.endVerse === '3' })
  const r3 = parseReference('1 Nephi 22')
  results.push({ name: 'parse 1 Nephi 22', pass: r3 && r3.isBom && r3.book === '1 Nephi' && r3.chapter === '22' })
  const r4 = parseReference('3 Nephi 12')
  results.push({ name: 'parse 3 Nephi 12', pass: r4 && r4.isBom && r4.book === '3 Nephi' && r4.chapter === '12' })
  const r5 = parseReference('1 John 1:1')
  results.push({ name: 'parse 1 John 1:1', pass: r5 && !r5.isBom && r5.book === '1 John' && r5.chapter === '1' && r5.verse === '1' })
  const r6 = parseReference('Song of Solomon 2:1-4')
  results.push({ name: 'parse Song of Solomon 2:1-4', pass: r6 && !r6.isBom && r6.book === 'Song of Solomon' && r6.verse === '1' && r6.endVerse === '4' })
  const r7 = parseReference('words of mormon 1')
  results.push({ name: 'parse words of mormon 1 (canonical case)', pass: r7 && r7.isBom && r7.book === 'Words of Mormon' })
  const r8 = parseReference('Mormon 8')
  results.push({ name: 'parse Mormon 8', pass: r8 && r8.isBom && r8.book === 'Mormon' })
  for (const b of ['Jacob', 'Enos', 'Jarom', 'Omni', '4 Nephi']) {
    const r = parseReference(`${b} 1`)
    results.push({ name: `parse ${b} 1`, pass: r && r.isBom && r.book === b })
  }
  const r9 = parseReference('  2   nephi  12:3 ')
  results.push({ name: 'parse normalizes spacing and case', pass: r9 && r9.book === '2 Nephi' && r9.chapter === '12' && r9.verse === '3' })
  results.push({ name: 'parse rejects garbage', pass: parseReference('hello') === null && parseReference('') === null && parseReference('4 Kings 1') === null })
  return results
}

function testBuildApiUrl() {
  const results = []
  const u1 = buildApiUrl({ book: 'John', chapter: '3', verse: '16', endVerse: null }, 'kjv')
  results.push({ name: 'buildApiUrl John 3:16', pass: u1 === 'https://bible-api.com/John+3:16?translation=kjv' })
  const u2 = buildApiUrl({ book: 'Isaiah', chapter: '52', verse: null, endVerse: null }, 'web')
  results.push({ name: 'buildApiUrl Isaiah 52', pass: u2 === 'https://bible-api.com/Isaiah+52?translation=web' })
  const u3 = buildApiUrl({ book: 'Genesis', chapter: '1', verse: '1', endVerse: '3' }, 'kjv')
  results.push({ name: 'buildApiUrl Genesis 1:1-3', pass: u3 === 'https://bible-api.com/Genesis+1:1-3?translation=kjv' })
  const u4 = buildApiUrl({ book: 'Song of Solomon', chapter: '2', verse: null, endVerse: null }, 'kjv')
  results.push({ name: 'buildApiUrl Song of Solomon 2', pass: u4 === 'https://bible-api.com/Song+of+Solomon+2?translation=kjv' })
  const u5 = buildPassageUrl('Isaiah 51:1-52:2', 'web')
  results.push({ name: 'buildPassageUrl Isaiah 51:1-52:2', pass: u5 === 'https://bible-api.com/Isaiah+51:1-52:2?translation=web' })
  return results
}

function testBomCrossRefs() {
  const results = []
  results.push({ name: 'BOM cross-ref 1 Nephi 20', pass: BOM_CROSS_REFS['1 Nephi 20'] && BOM_CROSS_REFS['1 Nephi 20'].book === 'Isaiah' && BOM_CROSS_REFS['1 Nephi 20'].passage === '48' })
  results.push({ name: 'BOM cross-ref 2 Nephi 12', pass: BOM_CROSS_REFS['2 Nephi 12'] && BOM_CROSS_REFS['2 Nephi 12'].book === 'Isaiah' && BOM_CROSS_REFS['2 Nephi 12'].passage === '2' })
  results.push({ name: 'BOM cross-ref Mosiah 14', pass: BOM_CROSS_REFS['Mosiah 14'] && BOM_CROSS_REFS['Mosiah 14'].book === 'Isaiah' && BOM_CROSS_REFS['Mosiah 14'].passage === '53' })
  results.push({ name: 'BOM cross-ref 3 Nephi 12', pass: BOM_CROSS_REFS['3 Nephi 12'] && BOM_CROSS_REFS['3 Nephi 12'].book === 'Matthew' && BOM_CROSS_REFS['3 Nephi 12'].passage === '5' })
  results.push({ name: 'BOM cross-ref 3 Nephi 24', pass: BOM_CROSS_REFS['3 Nephi 24'] && BOM_CROSS_REFS['3 Nephi 24'].book === 'Malachi' && BOM_CROSS_REFS['3 Nephi 24'].passage === '3' })
  // bible-api rejects "Isaiah 51-52" (too many chapters); 2 Nephi 8 is Isaiah 51:1-52:2
  results.push({ name: 'BOM cross-ref 2 Nephi 8 (Isaiah 51:1-52:2)', pass: BOM_CROSS_REFS['2 Nephi 8'] && BOM_CROSS_REFS['2 Nephi 8'].passage === '51:1-52:2' })
  results.push({ name: 'BOM cross-ref keys all parse as BOM', pass: Object.keys(BOM_CROSS_REFS).every(k => { const p = parseReference(k); return p && p.isBom && p.book + ' ' + p.chapter === k }) })
  return results
}

function testFormatReference() {
  const results = []
  const fr = formatReference({ book: 'John', chapter: '3', verse: '16', endVerse: null })
  results.push({ name: 'formatReference John 3:16', pass: fr === 'John 3:16' })
  const fr2 = formatReference({ book: 'Genesis', chapter: '1', verse: '1', endVerse: '3' })
  results.push({ name: 'formatReference Genesis 1:1-3', pass: fr2 === 'Genesis 1:1-3' })
  return results
}

function testVerses() {
  const results = []
  const list = ['a', 'b', 'c', 'd']
  results.push({ name: 'sliceVerses whole', pass: sliceVerses(list, null, null).join('') === 'abcd' })
  results.push({ name: 'sliceVerses single', pass: sliceVerses(list, '2', null).join('') === 'b' })
  results.push({ name: 'sliceVerses range', pass: sliceVerses(list, '2', '3').join('') === 'bc' })
  const aligned = crossRefVerses(list, 4, '3', '4')
  results.push({ name: 'crossRefVerses slices when counts match', pass: aligned.aligned && aligned.verses.join('') === 'cd' })
  const unaligned = crossRefVerses(list, 6, '3', '4')
  results.push({ name: 'crossRefVerses keeps whole passage when counts differ', pass: !unaligned.aligned && unaligned.verses.join('') === 'abcd' })
  const v = (chapter, verse) => ({ chapter, verse })
  results.push({ name: 'formatVerseSpan cross-chapter', pass: formatVerseSpan('Isaiah', [v(51, 1), v(51, 2), v(52, 2)]) === 'Isaiah 51:1-52:2' })
  results.push({ name: 'formatVerseSpan same chapter', pass: formatVerseSpan('Isaiah', [v(2, 3), v(2, 5)]) === 'Isaiah 2:3-5' })
  results.push({ name: 'formatVerseSpan single verse', pass: formatVerseSpan('Isaiah', [v(2, 3)]) === 'Isaiah 2:3' })
  return results
}

function testDiff() {
  const a = 'as the ground and as the street to them\nNext verse here'
  const b = 'as the ground, and as the street, to them\nNext verse there'
  const parts = diffTexts(a, b)
  const left = parts.filter(p => !p.added).map(p => p.value).join('')
  const right = parts.filter(p => !p.removed).map(p => p.value).join('')
  return [
    { name: 'diffTexts left side rebuilds exactly (no glued words)', pass: left === a },
    { name: 'diffTexts right side rebuilds exactly', pass: right === b },
  ]
}

export function runTests() {
  return [...testDiff(), ...testParseReference(), ...testBuildApiUrl(), ...testBomCrossRefs(), ...testFormatReference(), ...testVerses()]
}

if (import.meta.url === `file://${process.argv[1]}`) {
  const results = runTests()
  let passed = 0
  let failed = 0
  for (const t of results) {
    if (t.pass) { passed++; console.log(`✓ ${t.name}`) }
    else { failed++; console.log(`✗ ${t.name}`) }
  }
  console.log(`\n${passed} passed, ${failed} failed`)
  if (failed > 0) process.exit(1)
}
