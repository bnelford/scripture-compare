import Testing
@testable import ScriptureCompare

struct ReferenceTests {
    @Test func parsesBibleReferences() {
        #expect(Reference(parsing: "John 3:16") == Reference(book: "John", chapter: 3, verses: 16...16, isBookOfMormon: false))
        #expect(Reference(parsing: "Genesis 1:1-3")?.verses == 1...3)
        #expect(Reference(parsing: "Genesis 1:1–3")?.verses == 1...3)
        #expect(Reference(parsing: "1 John 1:1")?.book == "1 John")
        #expect(Reference(parsing: "Song of Solomon 2:1-4")?.book == "Song of Solomon")
    }

    @Test(arguments: Reference.bookOfMormonBooks)
    func parsesEveryBookOfMormonBook(book: String) {
        #expect(Reference(parsing: "\(book) 1") == Reference(book: book, chapter: 1, isBookOfMormon: true))
    }

    @Test func normalizesCaseAndSpacing() {
        #expect(Reference(parsing: "words of mormon 1")?.book == "Words of Mormon")
        #expect(Reference(parsing: "  2   nephi  12:3 ")?.description == "2 Nephi 12:3")
    }

    @Test(arguments: ["", "hello", "4 Kings 1", "John 3:5-2", "John 99999999999999999999", "John/../x 1"])
    func rejectsGarbage(input: String) {
        #expect(Reference(parsing: input) == nil)
    }

    @Test func formatsBibleVerses() {
        func label(_ book: String, _ verses: [(Int, Int)]) -> String {
            Reference.format(book: book, verses: verses.map { BibleVerse(chapter: $0.0, verse: $0.1, text: "") })
        }
        #expect(label("Isaiah", [(51, 1), (51, 2), (52, 2)]) == "Isaiah 51:1-2, 52:2")
        #expect(label("Isaiah", [(2, 3)]) == "Isaiah 2:3")
        #expect(label("Matthew", [(6, 9), (6, 10), (6, 12), (6, 13)]) == "Matthew 6:9-10, 12-13")
        #expect(label("Isaiah", [(51, 22), (51, 23), (52, 1), (52, 2)]) == "Isaiah 51:22-52:2")
        #expect(label("Isaiah", [(52, 1), (52, 3), (53, 2)]) == "Isaiah 52:1, 3, 53:2")
    }

    @Test func formatsVerseLists() {
        #expect(Reference.format(book: "3 Nephi", chapter: 20, verses: [23, 24, 25, 26, 34, 35, 40], chapterLength: 46) == "3 Nephi 20:23-26, 34-35, 40")
        #expect(Reference.format(book: "3 Nephi", chapter: 12, verses: [1, 2, 3], chapterLength: 3) == "3 Nephi 12")
    }
}

struct CrossReferenceTests {
    private func keys(_ reference: String) throws -> [String] {
        CrossReference.matching(try #require(Reference(parsing: reference))).map(\.id)
    }

    @Test func passagesAreAcceptedByTheAPI() {
        for entry in CrossReference.all {
            #expect(entry.passage.wholeMatch(of: /\d+(:\d+(-(\d+:)?\d+)?)?/) != nil, "\(entry.id)")
        }
    }

    @Test func matchesWholeAndPartialEntries() throws {
        #expect(try keys("2 Nephi 12") == ["2 Nephi 12"])
        #expect(try keys("2 Nephi 12:5") == ["2 Nephi 12"])
        #expect(try keys("3 Nephi 20") == ["3 Nephi 20:23-26", "3 Nephi 20:34-35", "3 Nephi 20:36-45"])
        #expect(try keys("3 Nephi 20:40") == ["3 Nephi 20:36-45"])
        #expect(try keys("3 Nephi 20:1-5").isEmpty)
        #expect(try keys("Alma 5").isEmpty)
    }
}

struct VerseAlignmentTests {
    @Test func leavesOmittedVersesUnmatched() {
        #expect(VerseAlignment.align(
            bookOfMormon: ["after this manner therefore pray ye our father", "and forgive us our debts as we forgive our debtors"],
            bible: ["After this manner therefore pray ye: Our Father", "Give us this day our daily bread", "And forgive us our debts, as we forgive our debtors"]
        ) == [0, nil, 1])
    }

    @Test func keepsMovingForwardDespiteStockPhrases() {
        #expect(VerseAlignment.align(
            bookOfMormon: [
                "ye have heard that it was said by them of old time thou shalt not kill",
                "something reworded entirely here",
                "ye have heard that it hath been said an eye for an eye and a tooth for a tooth",
            ],
            bible: [
                "Ye have heard that it was said by them of old time, Thou shalt not kill",
                "Ye have heard that it hath been said, An eye for an eye, and a tooth for a tooth",
                "Ye have heard that it was said by them of old time, Thou shalt not forswear thyself",
            ]
        ) == [0, 2, nil])
    }

    @Test func fillsRewordedGapsByPosition() {
        #expect(VerseAlignment.align(
            bookOfMormon: ["blessed are the meek for they shall inherit the earth", "totally different wording now", "blessed are the merciful for they shall obtain mercy"],
            bible: ["Blessed are the meek: for they shall inherit the earth", "Blessed are they which do hunger", "Blessed are the merciful: for they shall obtain mercy"]
        ) == [0, 1, 2])
    }

    @Test func handlesEmptyInput() {
        #expect(VerseAlignment.align(bookOfMormon: [], bible: ["a b c"]) == [nil])
        #expect(VerseAlignment.align(bookOfMormon: ["a b c"], bible: []) == [])
    }
}

struct WordDiffTests {
    private func text(_ parts: [WordDiff.Part], without kind: WordDiff.Kind) -> String {
        parts.filter { $0.kind != kind }.map(\.text).joined()
    }

    @Test(arguments: [
        ("as the ground and as the street to them\nNext verse here", "as the ground, and as the street, to them\nNext verse there"),
        ("same text", "same text"), ("", "added"), ("removed", ""), ("", ""), ("a b c", "x y z"),
    ])
    func rebuildsBothSides(old: String, new: String) {
        let parts = WordDiff.diff(old, new)
        #expect(text(parts, without: .added) == old)
        #expect(text(parts, without: .removed) == new)
    }

    @Test func inlineGroupsAdjacentChanges() {
        #expect(WordDiff.inline(WordDiff.diff("he which art here", "he who is here")) == [
            .init(kind: .same, text: "he "),
            .init(kind: .removed, text: "which art"),
            .init(kind: .same, text: " "),
            .init(kind: .added, text: "who is"),
            .init(kind: .same, text: " here"),
        ])
    }

    /// An addition, a shared space, then a removal: the space must survive on both sides.
    @Test func inlineKeepsSpacesOnBothSides() {
        let parts = WordDiff.inline(WordDiff.diff("not they were told, lest", "not; lest"))
        #expect(text(parts, without: .added) == "not they were told, lest")
        #expect(text(parts, without: .removed) == "not; lest")
        #expect(WordDiff.inline([]) == [])
    }
}

struct DRAPsalmTests {
    /// Same cases as src/psalms.test.js.
    @Test(arguments: [
        ("Psalm 1", "1:1-6"), ("Psalm 23", "22:1-6"), ("Psalm 23:4", "22:4"), ("psalms 3:1-2", "3:2-3"), ("Ps 51:1", "50:3"),
        ("Psalm 9", "9:2-21"), ("Psalm 10", "9:22-39"), ("Psalm 115:1", "113:9"), ("Psalm 116:9-10", "114:9-115:1"),
        ("Psalm 147:12", "147:1"), ("Psalm 13:2", "12:2-3"), ("Psalm 44:21", "43:22"), ("Psalm 44:22", "43:22"),
        ("Psalm 126:6", "125:6-7"), ("Psalm 150", "150:1-6"),
    ])
    func findsTheSameText(reference: String, expected: String) throws {
        let parsed = try #require(Reference(parsing: reference))
        let psalm = try #require(DRAPsalm(parsed))
        // Verse counts of the DRA psalms used above
        let lengths = [1: 6, 3: 9, 9: 39, 12: 6, 22: 6, 43: 26, 50: 21, 113: 26, 114: 9, 115: 10, 125: 7, 146: 11, 147: 9, 150: 6]
        let verses = try psalm.psalms.flatMap { n in
            let length = try #require(lengths[n])
            return (1...length).map { BibleVerse(chapter: n, verse: $0, text: "") }
        }
        #expect(Reference.format(book: "Psalm", verses: verses.filter(psalm.includes)) == "Psalm \(expected)")
    }

    @Test func ignoresOtherBooks() throws {
        for reference in ["John 3:16", "Psalm 151"] {
            let parsed = try #require(Reference(parsing: reference))
            #expect(DRAPsalm(parsed) == nil)
        }
    }
}
