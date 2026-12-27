import Foundation

/// An error whose message is written for the reader.
struct ScriptureError: LocalizedError, Equatable {
    let message: String
    init(_ message: String) { self.message = message }
    var errorDescription: String? { message }
}

/// Scripture text: the Book of Mormon from the app bundle, the Bible from bible-api.com.
/// Bible passages are kept on disk, so anything opened once works offline until the
/// system reclaims the cache.
actor ScriptureStore {
    typealias Fetch = @Sendable (URL) async throws -> (data: Data, status: Int)

    private let bookOfMormonURL: URL?
    private let cacheDirectory: URL?
    private let fetch: Fetch
    private var bookOfMormon: [String: [[String]]]?

    init(
        bookOfMormonURL: URL? = Bundle.main.url(forResource: "book-of-mormon", withExtension: "json"),
        cacheDirectory: URL? = URL.cachesDirectory.appending(path: "bible"),
        fetch: @escaping Fetch = ScriptureStore.fetchFromNetwork
    ) {
        self.bookOfMormonURL = bookOfMormonURL
        self.cacheDirectory = cacheDirectory
        self.fetch = fetch
    }

    /// Verse texts of a Book of Mormon chapter, in order.
    func chapter(_ chapter: Int, of book: String) throws -> [String] {
        if bookOfMormon == nil {
            guard let bookOfMormonURL else { throw ScriptureError("Book of Mormon text is missing from the app") }
            bookOfMormon = try JSONDecoder().decode([String: [[String]]].self, from: Data(contentsOf: bookOfMormonURL))
        }
        guard let chapters = bookOfMormon?[book], chapters.indices.contains(chapter - 1) else {
            throw ScriptureError("\(book) \(chapter) not found")
        }
        return chapters[chapter - 1]
    }

    /// Verses for a Bible reference. The reference is in KJV numbering, so DRA psalms are
    /// looked up by their own numbers.
    func verses(for reference: Reference, in translation: Translation) async throws -> [BibleVerse] {
        guard translation == .dra, let psalm = DRAPsalm(reference) else {
            return try await verses(reference.description, in: translation)
        }
        var verses: [BibleVerse] = []
        for number in psalm.psalms {
            verses += try await self.verses("Psalm \(number)", in: translation).filter(psalm.includes)
        }
        guard !verses.isEmpty else { throw ScriptureError("\(reference.description) not found") }
        return verses
    }

    func verses(_ passage: String, in translation: Translation) async throws -> [BibleVerse] {
        let cacheFile = cacheFile(for: passage, in: translation)
        if let cacheFile, let data = try? Data(contentsOf: cacheFile),
           let verses = try? JSONDecoder().decode([BibleVerse].self, from: data) {
            return verses
        }

        let (data, status) = try await fetch(Self.url(for: passage, in: translation))
        let response = try? JSONDecoder().decode(Response.self, from: data)
        if status == 429 {
            throw ScriptureError("The Bible text service is limiting requests. Wait half a minute and try again.")
        }
        if status == 404 || response?.error != nil {
            throw ScriptureError("\(passage) isn't available in the \(translation.name). Check the reference or try another translation.")
        }
        guard status == 200, var verses = response?.verses, !verses.isEmpty else {
            throw ScriptureError("The Bible text service returned an error (\(status)). Try again later.")
        }

        // The API breaks poetic verses across lines; one line per verse keeps the diff readable
        for i in verses.indices { verses[i].text = verses[i].text.collapsingWhitespace }

        // Best effort: without a cache the passage is just fetched again
        if let cacheFile, let cacheDirectory, let encoded = try? JSONEncoder().encode(verses) {
            try? FileManager.default.createDirectory(at: cacheDirectory, withIntermediateDirectories: true)
            try? encoded.write(to: cacheFile, options: .atomic)
        }
        return verses
    }

    static func url(for passage: String, in translation: Translation) -> URL {
        // Passages come from Reference, which only lets through letters, digits, spaces, ":" and "-"
        URL(string: "https://bible-api.com/\(passage.replacingOccurrences(of: " ", with: "+"))?translation=\(translation.rawValue)")!
    }

    private func cacheFile(for passage: String, in translation: Translation) -> URL? {
        let name = "\(translation.rawValue)_\(passage.lowercased())"
            .replacingOccurrences(of: " ", with: "_")
            .replacingOccurrences(of: ":", with: ".")
        return cacheDirectory?.appending(path: name + ".json")
    }

    private struct Response: Decodable {
        var verses: [BibleVerse]?
        var error: String?
    }

    static let fetchFromNetwork: Fetch = { url in
        let (data, response) = try await URLSession.shared.data(from: url)
        return (data, (response as? HTTPURLResponse)?.statusCode ?? 0)
    }
}
