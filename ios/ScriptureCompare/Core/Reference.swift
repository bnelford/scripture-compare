import Foundation

/// A parsed scripture reference such as "2 Nephi 12" or "John 3:16-18".
struct Reference: Hashable, Sendable {
    let book: String
    let chapter: Int
    /// Requested verses, or nil for the whole chapter.
    let verses: ClosedRange<Int>?
    let isBookOfMormon: Bool

    static let bookOfMormonBooks = [
        "1 Nephi", "2 Nephi", "Jacob", "Enos", "Jarom", "Omni", "Words of Mormon", "Mosiah",
        "Alma", "Helaman", "3 Nephi", "4 Nephi", "Mormon", "Ether", "Moroni",
    ]

    init(book: String, chapter: Int, verses: ClosedRange<Int>? = nil, isBookOfMormon: Bool) {
        self.book = book
        self.chapter = chapter
        self.verses = verses
        self.isBookOfMormon = isBookOfMormon
    }

    init?(parsing input: String) {
        // En dashes show up in references pasted from other apps
        let text = input.collapsingWhitespace.replacingOccurrences(of: "–", with: "-")
        let pattern = #/(.+?) ([0-9]{1,3})(?::([0-9]{1,3})(?:-([0-9]{1,3}))?)?/#
        guard let match = text.wholeMatch(of: pattern), let chapter = Int(match.2) else { return nil }

        var verses: ClosedRange<Int>?
        if let first = match.3.flatMap({ Int($0) }) {
            let last = match.4.flatMap { Int($0) } ?? first
            guard last >= first else { return nil }
            verses = first...last
        }

        let rawBook = String(match.1)
        if let book = Self.bookOfMormonBooks.first(where: { $0.lowercased() == rawBook.lowercased() }) {
            self.init(book: book, chapter: chapter, verses: verses, isBookOfMormon: true)
        } else if rawBook.wholeMatch(of: #/(?:[1-3] )?[A-Za-z]+(?: [A-Za-z]+)*/#) != nil {
            // Optional leading 1-3, then one or more words ("1 John", "Song of Solomon")
            self.init(book: rawBook, chapter: chapter, verses: verses, isBookOfMormon: false)
        } else {
            return nil
        }
    }

    /// Whether a verse falls in the requested range (no range = whole chapter).
    func includes(_ verse: Int) -> Bool {
        verses?.contains(verse) ?? true
    }

    /// The part after the book name, e.g. "3:16-18".
    var passage: String {
        guard let verses else { return "\(chapter)" }
        return "\(chapter):" + Self.format(verses)
    }

    var description: String { "\(book) \(passage)" }

    /// "3 Nephi 20:23-26, 34-45", or just "3 Nephi 12" when every verse is included.
    static func format(book: String, chapter: Int, verses: [Int], chapterLength: Int) -> String {
        if verses.count == chapterLength { return "\(book) \(chapter)" }
        var runs: [ClosedRange<Int>] = []
        for n in verses {
            if let last = runs.last, n == last.upperBound + 1 {
                runs[runs.count - 1] = last.lowerBound...n
            } else {
                runs.append(n...n)
            }
        }
        return "\(book) \(chapter):" + runs.map(format).joined(separator: ", ")
    }

    /// "Isaiah 51:1-52:2" or "Matthew 6:9-10, 12-13" from Bible verses in order. A run
    /// continues across a chapter break when the next chapter starts at verse 1.
    static func format(book: String, verses: [BibleVerse]) -> String {
        var runs: [(first: BibleVerse, last: BibleVerse)] = []
        for v in verses {
            if let end = runs.last?.last,
               (v.chapter == end.chapter && v.verse == end.verse + 1) || (v.chapter == end.chapter + 1 && v.verse == 1) {
                runs[runs.count - 1].last = v
            } else {
                runs.append((v, v))
            }
        }
        var chapter: Int?
        let parts = runs.map { first, last in
            var part = first.chapter == chapter ? "\(first.verse)" : "\(first.chapter):\(first.verse)"
            if last.chapter != first.chapter {
                part += "-\(last.chapter):\(last.verse)"
            } else if last.verse != first.verse {
                part += "-\(last.verse)"
            }
            chapter = last.chapter
            return part
        }
        return "\(book) " + parts.joined(separator: ", ")
    }

    private static func format(_ range: ClosedRange<Int>) -> String {
        range.count == 1 ? "\(range.lowerBound)" : "\(range.lowerBound)-\(range.upperBound)"
    }
}

struct BibleVerse: Codable, Hashable, Sendable {
    let chapter: Int
    let verse: Int
    var text: String
}

extension String {
    /// Trimmed, with each run of whitespace (including newlines) collapsed to one space.
    var collapsingWhitespace: String {
        split(whereSeparator: \.isWhitespace).joined(separator: " ")
    }
}
