import { describe, it, expect } from 'vitest'
import { draPsalm } from './psalms.js'
import { parseReference, formatVerseSpan } from './utils.js'

// Verse counts of the DRA psalms used below
const LENGTHS = { 1: 6, 3: 9, 9: 39, 12: 6, 22: 6, 43: 26, 50: 21, 113: 26, 114: 9, 115: 10, 125: 7, 146: 11, 147: 9, 150: 6 }

function draVerses(reference) {
  const psalm = draPsalm(parseReference(reference))
  const verses = psalm.chapters.flatMap(chapter => Array.from({ length: LENGTHS[chapter] }, (_, i) => ({ chapter, verse: i + 1 })))
  return formatVerseSpan('Psalm', verses.filter(psalm.includes))
}

describe('draPsalm', () => {
  // Same cases as DRAPsalmTests in the iOS app
  it.each([
    ['Psalm 1', '1:1-6'], ['Psalm 23', '22:1-6'], ['Psalm 23:4', '22:4'], ['psalms 3:1-2', '3:2-3'], ['Ps 51:1', '50:3'],
    ['Psalm 9', '9:2-21'], ['Psalm 10', '9:22-39'], ['Psalm 115:1', '113:9'], ['Psalm 116:9-10', '114:9-115:1'],
    ['Psalm 147:12', '147:1'], ['Psalm 13:2', '12:2-3'], ['Psalm 44:21', '43:22'], ['Psalm 44:22', '43:22'],
    ['Psalm 126:6', '125:6-7'], ['Psalm 150', '150:1-6'],
  ])('%s is DRA %s', (reference, expected) => {
    expect(draVerses(reference)).toBe(`Psalm ${expected}`)
  })

  it('ignores other books', () => {
    expect(draPsalm(parseReference('John 3:16'))).toBeNull()
    expect(draPsalm(parseReference('Psalm 151'))).toBeNull()
  })
})
