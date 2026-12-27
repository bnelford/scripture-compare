/// A Book of Mormon chapter or verse range and the Bible passage it quotes.
struct CrossReference: Hashable, Identifiable, Sendable {
    let source: Reference
    let book: String
    /// Anything bible-api.com accepts after the book name. It rejects multi-chapter
    /// ranges like "51-52", so use "51:1-52:2".
    let passage: String

    var id: String { source.description }
    var target: String { "\(book) \(passage)" }

    private init(_ source: String, _ book: String, _ passage: String) {
        guard let reference = Reference(parsing: source), reference.isBookOfMormon else {
            preconditionFailure("Bad cross-reference key: \(source)")
        }
        self.init(source: reference, book: book, passage: passage)
    }

    init(source: Reference, book: String, passage: String) {
        self.source = source
        self.book = book
        self.passage = passage
    }

    /// Entries in the reference's chapter whose verses overlap it, in table order.
    static func matching(_ reference: Reference) -> [CrossReference] {
        all.filter { entry in
            guard entry.source.book == reference.book, entry.source.chapter == reference.chapter else { return false }
            guard let wanted = reference.verses, let covered = entry.source.verses else { return true }
            return wanted.overlaps(covered)
        }
    }

    /// Keep in sync with BOM_CROSS_REFS in the web app's src/utils.js. Verses within a
    /// pair are matched by wording at runtime, so counts don't need to agree.
    static let all: [CrossReference] = [
        CrossReference("1 Nephi 20", "Isaiah", "48"),
        CrossReference("1 Nephi 21", "Isaiah", "49"),
        CrossReference("2 Nephi 6:6-7", "Isaiah", "49:22-23"),
        CrossReference("2 Nephi 6:16-18", "Isaiah", "49:24-26"),
        CrossReference("2 Nephi 7", "Isaiah", "50"),
        CrossReference("2 Nephi 8", "Isaiah", "51:1-52:2"),
        CrossReference("2 Nephi 12", "Isaiah", "2"),
        CrossReference("2 Nephi 13", "Isaiah", "3"),
        CrossReference("2 Nephi 14", "Isaiah", "4"),
        CrossReference("2 Nephi 15", "Isaiah", "5"),
        CrossReference("2 Nephi 16", "Isaiah", "6"),
        CrossReference("2 Nephi 17", "Isaiah", "7"),
        CrossReference("2 Nephi 18", "Isaiah", "8"),
        CrossReference("2 Nephi 19", "Isaiah", "9"),
        CrossReference("2 Nephi 20", "Isaiah", "10"),
        CrossReference("2 Nephi 21", "Isaiah", "11"),
        CrossReference("2 Nephi 22", "Isaiah", "12"),
        CrossReference("2 Nephi 23", "Isaiah", "13"),
        CrossReference("2 Nephi 24", "Isaiah", "14"),
        CrossReference("2 Nephi 27", "Isaiah", "29"),
        CrossReference("2 Nephi 30:9-15", "Isaiah", "11:4-9"),
        CrossReference("Mosiah 12:21-24", "Isaiah", "52:7-10"),
        CrossReference("Mosiah 12:34-36", "Exodus", "20:2-4"),
        CrossReference("Mosiah 13:12-24", "Exodus", "20:4-17"),
        CrossReference("Mosiah 14", "Isaiah", "53"),
        CrossReference("Mosiah 15:29-31", "Isaiah", "52:8-10"),
        CrossReference("3 Nephi 12", "Matthew", "5"),
        CrossReference("3 Nephi 13", "Matthew", "6"),
        CrossReference("3 Nephi 14", "Matthew", "7"),
        CrossReference("3 Nephi 16:18-20", "Isaiah", "52:8-10"),
        CrossReference("3 Nephi 20:23-26", "Acts", "3:22-26"),
        CrossReference("3 Nephi 20:34-35", "Isaiah", "52:9-10"),
        CrossReference("3 Nephi 20:36-45", "Isaiah", "52:1-15"),
        CrossReference("3 Nephi 21:12-18", "Micah", "5:8-14"),
        CrossReference("3 Nephi 22", "Isaiah", "54"),
        CrossReference("3 Nephi 24", "Malachi", "3"),
        CrossReference("3 Nephi 25", "Malachi", "4"),
        CrossReference("Mormon 9:22-24", "Mark", "16:15-18"),
        CrossReference("Moroni 7:45", "1 Corinthians", "13:4-7"),
    ]
}
