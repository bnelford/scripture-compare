/// What the reader asked to compare.
enum ComparisonRequest: Hashable, Sendable {
    case bookOfMormon(reference: String, translation: Translation)
    case bible(reference: String, left: Translation, right: Translation)
}

/// Two passages and their word diff, ready to display.
struct Comparison: Hashable, Sendable {
    let title: String
    let leftLabel: String
    let rightLabel: String
    let parts: [WordDiff.Part]
    var notice: String?

    init(title: String, leftLabel: String, rightLabel: String, left: [String], right: [String], notice: String? = nil) {
        self.title = title
        self.leftLabel = leftLabel
        self.rightLabel = rightLabel
        self.notice = notice
        parts = WordDiff.diff(left.joined(separator: "\n"), right.joined(separator: "\n"))
    }

    @concurrent
    static func load(_ request: ComparisonRequest, from store: ScriptureStore) async throws -> Comparison {
        switch request {
        case let .bookOfMormon(input, translation):
            let reference = try parse(input)
            guard reference.isBookOfMormon else {
                throw ScriptureError("Enter a Book of Mormon reference like “2 Nephi 12” or “Mosiah 14:3-5”.")
            }
            let entries = CrossReference.matching(reference)
            guard !entries.isEmpty else {
                throw ScriptureError("\(reference.description) has no Bible parallel in this app yet. Try one of the passages below.")
            }
            return try await load(reference, entries: entries, translation: translation, from: store)

        case let .bible(input, left, right):
            let reference = try parse(input)
            guard !reference.isBookOfMormon else {
                throw ScriptureError("That is a Book of Mormon reference. Switch to Book of Mormon to compare it.")
            }
            async let leftVerses = store.verses(for: reference, in: left)
            async let rightVerses = store.verses(for: reference, in: right)
            return try await Comparison(
                title: reference.description,
                leftLabel: label(left, showing: leftVerses, for: reference),
                rightLabel: label(right, showing: rightVerses, for: reference),
                left: leftVerses.map(\.text),
                right: rightVerses.map(\.text)
            )
        }
    }

    /// The translation, plus its own psalm and verse numbers when they differ from the reference's.
    private static func label(_ translation: Translation, showing verses: [BibleVerse], for reference: Reference) -> String {
        guard translation == .dra, DRAPsalm(reference) != nil else { return translation.abbreviation }
        return "\(translation.abbreviation) (\(Reference.format(book: "Psalm", verses: verses)))"
    }

    private static func parse(_ input: String) throws -> Reference {
        guard let reference = Reference(parsing: input) else {
            throw ScriptureError("Invalid reference. Use something like “John 3:16” or “2 Nephi 12”.")
        }
        return reference
    }

    private static func load(
        _ reference: Reference, entries: [CrossReference], translation: Translation, from store: ScriptureStore
    ) async throws -> Comparison {
        let chapter = try await store.chapter(reference.chapter, of: reference.book)
        let passages = try await withThrowingTaskGroup(of: (Int, [BibleVerse]).self) { group in
            for (index, entry) in entries.enumerated() {
                group.addTask { (index, try await store.verses(entry.target, in: translation)) }
            }
            var passages = Array(repeating: [BibleVerse](), count: entries.count)
            for try await (index, verses) in group { passages[index] = verses }
            return passages
        }

        let selection = PassageSelection(reference: reference, entries: entries, chapter: chapter, passages: passages)
        guard !selection.sourceVerses.isEmpty else { throw ScriptureError("\(reference.description) not found") }
        let bibleLabel = selection.bible.map { Reference.format(book: $0.book, verses: $0.verses) }.joined(separator: "; ")
        return Comparison(
            title: selection.sourceLabel,
            leftLabel: selection.sourceLabel,
            rightLabel: "\(bibleLabel) (\(translation.abbreviation))",
            left: selection.sourceVerses.map { chapter[$0 - 1] },
            right: selection.bible.flatMap(\.verses).map(\.text),
            notice: selection.fellBack
                ? "No Bible verses line up with \(reference.description), so the whole parallel passage is shown."
                : nil
        )
    }
}

/// Decides which verses each side of a Book of Mormon comparison shows.
///
/// Without a verse range, both sides show everything the entries cover. With one, the
/// Bible side keeps only verses aligned to the requested BOM verses; if none line up it
/// falls back to the whole passages and sets `fellBack`.
struct PassageSelection {
    let sourceVerses: [Int]
    let sourceLabel: String
    let bible: [(book: String, verses: [BibleVerse])]
    let fellBack: Bool

    /// - Parameters:
    ///   - chapter: verse texts of the whole BOM chapter (index 0 = verse 1)
    ///   - passages: the Bible verses for each entry
    init(reference: Reference, entries: [CrossReference], chapter: [String], passages: [[BibleVerse]]) {
        let numbers = Array(1..<(chapter.count + 1))
        sourceVerses = numbers.filter { n in
            reference.verses != nil ? reference.includes(n) : entries.contains { $0.source.includes(n) }
        }
        sourceLabel = Reference.format(
            book: reference.book, chapter: reference.chapter, verses: sourceVerses, chapterLength: chapter.count
        )

        let whole = zip(entries, passages).map { (book: $0.book, verses: $1) }
        guard reference.verses != nil else {
            (bible, fellBack) = (whole, false)
            return
        }

        let narrowed = zip(entries, passages).map { entry, verses in
            let covered = numbers.filter(entry.source.includes)
            let alignment = VerseAlignment.align(bookOfMormon: covered.map { chapter[$0 - 1] }, bible: verses.map(\.text))
            let kept = zip(verses, alignment).filter { _, match in match.map { reference.includes(covered[$0]) } ?? false }
            return (book: entry.book, verses: kept.map(\.0))
        }.filter { !$0.verses.isEmpty }
        fellBack = narrowed.isEmpty
        bible = narrowed.isEmpty ? whole : narrowed
    }
}
