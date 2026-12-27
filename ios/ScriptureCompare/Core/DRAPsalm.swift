/// The Douay-Rheims (DRA) follows the Vulgate's psalm numbering, which runs one behind the
/// KJV's for most of the book, and it counts many psalm titles as verses. So KJV Psalm 51:1
/// is DRA Psalm 50:3. References are always read in KJV numbering; this finds the DRA verses
/// that hold the same text. Worked out by comparing the two texts on bible-api.com.
struct DRAPsalm: Sendable {
    /// The DRA psalms that hold the text.
    let psalms: [Int]
    private let start: Position
    private let lastStart: Position
    private let end: Position

    /// Nil if the reference isn't to a psalm.
    init?(_ reference: Reference) {
        let names = ["ps", "psa", "psm", "pss", "psalm", "psalms"]
        guard names.contains(reference.book.lowercased()), (1...150).contains(reference.chapter) else { return nil }

        let points: [Point], pastEnd: Int
        if let irregular = Self.irregular[reference.chapter], let last = irregular.last {
            (points, pastEnd) = (irregular, last.verse)
        } else {
            let psalm = reference.chapter
            let titleVerses = Self.twoTitleVerses.contains(psalm) ? 2 : Self.oneTitleVerse.contains(psalm) ? 1 : 0
            points = [Point(1, psalm <= 8 || psalm >= 148 ? psalm : psalm - 1, 1 + titleVerses)]
            pastEnd = 1000 // longer than any psalm
        }

        func locate(_ verse: Int) -> Position {
            let point = points.last { $0.verse <= verse } ?? points[0]
            return Position(psalm: point.dra.psalm, verse: point.dra.verse + verse - point.verse)
        }

        let wanted = reference.verses ?? 1...(pastEnd - 1)
        let last = min(wanted.upperBound, pastEnd - 1)
        psalms = Set(points.map(\.dra.psalm)).sorted()
        start = locate(max(wanted.lowerBound, 1))
        lastStart = locate(last)
        end = wanted.lowerBound < pastEnd ? locate(last + 1) : start
    }

    /// Whether a verse of the DRA is part of the reference. A KJV verse runs to where the
    /// next one starts, or shares a DRA verse with it.
    func includes(_ verse: BibleVerse) -> Bool {
        let position = Position(psalm: verse.chapter, verse: verse.verse)
        return position >= start && (position < end || position == lastStart)
    }

    private struct Position: Comparable {
        let psalm: Int, verse: Int
        static func < (a: Position, b: Position) -> Bool { (a.psalm, a.verse) < (b.psalm, b.verse) }
    }

    /// Where a KJV verse starts in the DRA. Verses after it count up from there.
    private struct Point {
        let verse: Int
        let dra: Position
        init(_ verse: Int, _ draPsalm: Int, _ draVerse: Int) {
            self.verse = verse
            dra = Position(psalm: draPsalm, verse: draVerse)
        }
    }

    // Keep these tables in sync with the web app's src/psalms.js.

    /// KJV psalms whose title is a verse of its own in the DRA, shifting the rest.
    private static let oneTitleVerse: Set = [
        3, 5, 6, 7, 8, 11, 12, 18, 19, 21, 22, 30, 31, 34, 36, 38, 39, 40, 41, 42, 45, 46, 47,
        48, 49, 53, 55, 57, 58, 59, 61, 62, 63, 64, 65, 67, 68, 69, 70, 75, 76, 77, 80, 81, 83,
        84, 85, 88, 89, 92, 102, 108, 140, 142,
    ]
    private static let twoTitleVerses: Set = [51, 52, 54, 60]

    /// Psalms that are split, joined, or have verses divided differently. The last point
    /// is just past the end of the psalm.
    private static let irregular: [Int: [Point]] = [
        2: [Point(1, 2, 1), Point(13, 2, 14)],
        4: [Point(1, 4, 2), Point(6, 4, 6), Point(7, 4, 7), Point(8, 4, 9), Point(9, 4, 11)],
        9: [Point(1, 9, 2), Point(21, 9, 22)],
        10: [Point(1, 9, 22), Point(19, 9, 40)],
        13: [Point(1, 12, 1), Point(3, 12, 4), Point(6, 12, 6), Point(7, 12, 7)],
        20: [Point(1, 19, 2), Point(9, 19, 9), Point(10, 19, 10)],
        43: [Point(1, 42, 1), Point(6, 42, 7)],
        44: [Point(1, 43, 2), Point(22, 43, 22), Point(27, 43, 27)],
        56: [Point(1, 55, 2), Point(11, 55, 11), Point(14, 55, 14)],
        72: [Point(1, 71, 2), Point(2, 71, 2), Point(21, 71, 21)],
        114: [Point(1, 113, 1), Point(9, 113, 9)],
        115: [Point(1, 113, 9), Point(19, 113, 27)],
        116: [Point(1, 114, 1), Point(10, 115, 1), Point(20, 115, 11)],
        126: [Point(1, 125, 1), Point(7, 125, 8)],
        136: [Point(1, 135, 1), Point(27, 135, 28)],
        146: [Point(1, 145, 2), Point(2, 145, 2), Point(11, 145, 11)],
        147: [Point(1, 146, 1), Point(12, 147, 1), Point(21, 147, 10)],
    ]
}
