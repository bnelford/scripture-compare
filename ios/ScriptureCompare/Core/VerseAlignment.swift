/// Matches Bible verses to the Book of Mormon verses that quote them.
enum VerseAlignment {
    private static let shingleLength = 3
    private static let minimumScore = 0.3

    /// For each Bible verse, the index of the BOM verse that quotes it, or nil.
    ///
    /// A pair scores by how much of the Bible verse's wording appears in the BOM verse,
    /// since BOM verses often add narrative around the quoted text. Matches must move
    /// forward through both texts (several Bible verses may share one BOM verse), which
    /// stops stock phrases like "ye have heard that it was said" pulling a verse back to
    /// an earlier one. Picks the forward-moving set of matches with the highest total
    /// score. Bible verses with no counterpart (Matthew 6:11 in 3 Nephi 13) stay nil.
    static func align(bookOfMormon: [String], bible: [String]) -> [Int?] {
        let sources = bookOfMormon.map(shingles)
        let score: [[Double]] = bible.map { text in
            let wanted = shingles(text)
            return sources.map { source in
                guard !wanted.isEmpty else { return 0 }
                let share = Double(wanted.intersection(source).count) / Double(wanted.count)
                return share >= minimumScore ? share : 0
            }
        }

        // best[j][i]: top total score for Bible verses j... using BOM verses i...
        let bibleCount = bible.count, sourceCount = bookOfMormon.count
        var best = Array(repeating: Array(repeating: 0.0, count: sourceCount + 1), count: bibleCount + 1)
        for j in stride(from: bibleCount - 1, through: 0, by: -1) {
            for i in stride(from: sourceCount - 1, through: 0, by: -1) {
                let match = score[j][i] > 0 ? score[j][i] + best[j + 1][i] : 0
                best[j][i] = max(best[j + 1][i], best[j][i + 1], match)
            }
        }

        var result = [Int?](repeating: nil, count: bibleCount)
        var j = 0, i = 0
        while j < bibleCount, i < sourceCount {
            if score[j][i] > 0, best[j][i] == score[j][i] + best[j + 1][i] {
                result[j] = i
                j += 1
            } else if best[j][i] == best[j + 1][i] {
                j += 1
            } else {
                i += 1
            }
        }

        // Reworded verses can fall below the minimum score. Fill a gap between two matches
        // positionally when it spans the same number of verses on both sides.
        var previous: (bible: Int, source: Int)?
        for k in 0..<bibleCount {
            guard let source = result[k] else { continue }
            if let previous, k - previous.bible > 1, k - previous.bible == source - previous.source {
                for gap in (previous.bible + 1)..<k {
                    result[gap] = previous.source + (gap - previous.bible)
                }
            }
            previous = (k, source)
        }
        return result
    }

    /// Every run of three consecutive words, ignoring case and punctuation.
    private static func shingles(_ text: String) -> Set<[Substring]> {
        let letters = String(text.lowercased().map { ("a"..."z").contains($0) ? $0 : " " })
        let words = letters.split(separator: " ")
        guard words.count >= shingleLength else { return [] }
        return Set((0...(words.count - shingleLength)).map { Array(words[$0..<($0 + shingleLength)]) })
    }
}
