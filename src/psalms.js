// The Douay-Rheims (DRA) follows the Vulgate's psalm numbering, which runs one behind the
// KJV's for most of the book, and it counts many psalm titles as verses. So KJV Psalm 51:1
// is DRA Psalm 50:3. References are always read in KJV numbering; this finds the DRA verses
// that hold the same text. Worked out by comparing the two texts on bible-api.com.

// KJV psalms whose title is one or two verses of its own in the DRA, shifting the rest
const TITLE_VERSES = new Map([
  ...[
    3, 5, 6, 7, 8, 11, 12, 18, 19, 21, 22, 30, 31, 34, 36, 38, 39, 40, 41, 42, 45, 46, 47, 48,
    49, 53, 55, 57, 58, 59, 61, 62, 63, 64, 65, 67, 68, 69, 70, 75, 76, 77, 80, 81, 83, 84, 85,
    88, 89, 92, 102, 108, 140, 142,
  ].map(n => [n, 1]),
  ...[51, 52, 54, 60].map(n => [n, 2]),
])

// Psalms that are split, joined, or have verses divided differently, as
// [KJV verse, DRA psalm, DRA verse] points. Verses after a point count up from it, and
// the last point is just past the end of the psalm.
const IRREGULAR = {
  2: [[1, 2, 1], [13, 2, 14]],
  4: [[1, 4, 2], [6, 4, 6], [7, 4, 7], [8, 4, 9], [9, 4, 11]],
  9: [[1, 9, 2], [21, 9, 22]],
  10: [[1, 9, 22], [19, 9, 40]],
  13: [[1, 12, 1], [3, 12, 4], [6, 12, 6], [7, 12, 7]],
  20: [[1, 19, 2], [9, 19, 9], [10, 19, 10]],
  43: [[1, 42, 1], [6, 42, 7]],
  44: [[1, 43, 2], [22, 43, 22], [27, 43, 27]],
  56: [[1, 55, 2], [11, 55, 11], [14, 55, 14]],
  72: [[1, 71, 2], [2, 71, 2], [21, 71, 21]],
  114: [[1, 113, 1], [9, 113, 9]],
  115: [[1, 113, 9], [19, 113, 27]],
  116: [[1, 114, 1], [10, 115, 1], [20, 115, 11]],
  126: [[1, 125, 1], [7, 125, 8]],
  136: [[1, 135, 1], [27, 135, 28]],
  146: [[1, 145, 2], [2, 145, 2], [11, 145, 11]],
  147: [[1, 146, 1], [12, 147, 1], [21, 147, 10]],
}

// For a parsed reference to a KJV psalm: the DRA psalms to load, and which of their
// verses (bible-api objects) to keep. Null if the reference isn't to a psalm.
function draPsalm(ref) {
  const psalm = Number(ref.chapter)
  if (!/^(ps|psa|psm|pss|psalms?)$/i.test(ref.book) || psalm < 1 || psalm > 150) return null

  const irregular = IRREGULAR[psalm]
  const points = irregular ?? [[1, psalm <= 8 || psalm >= 148 ? psalm : psalm - 1, 1 + (TITLE_VERSES.get(psalm) ?? 0)]]
  const pastEnd = irregular ? points.at(-1)[0] : Infinity
  // Position of a KJV verse in the DRA, as one comparable number
  const position = (chapter, verse) => chapter * 1000 + verse
  const locate = (n) => {
    const [from, chapter, verse] = points.findLast(p => p[0] <= n)
    return position(chapter, verse + n - from)
  }

  const first = Number(ref.verse ?? 1)
  const last = ref.verse ? Math.min(Number(ref.endVerse ?? ref.verse), pastEnd - 1) : pastEnd - 1
  const start = locate(Math.max(first, 1)), lastStart = locate(last), end = locate(last + 1)
  return {
    chapters: [...new Set(points.map(p => p[1]))],
    // A KJV verse runs to where the next one starts, or shares a DRA verse with it
    includes: ({ chapter, verse }) => {
      const at = position(chapter, verse)
      return first < pastEnd && at >= start && (at < end || at === lastStart)
    },
  }
}

export { draPsalm }
