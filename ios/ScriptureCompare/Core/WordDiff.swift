/// Word-level diff, ported from jsdiff's `diffWordsWithSpace` so the app highlights
/// exactly what the website does (same tokens, same choice among equally short diffs).
enum WordDiff {
    enum Kind: Hashable, Sendable { case same, removed, added }

    struct Part: Hashable, Sendable {
        var kind: Kind
        var text: String
    }

    static func diff(_ old: String, _ new: String) -> [Part] {
        let oldTokens = tokenize(old), newTokens = tokenize(new)
        guard !oldTokens.isEmpty || !newTokens.isEmpty else { return [] }
        var search = Search(old: oldTokens, new: newTokens)
        return search.run()
    }

    /// Reorders a diff for reading as one text. Runs of changed words separated only by
    /// spaces become one removal followed by one addition ("~~old words~~ new words")
    /// instead of alternating word by word.
    static func inline(_ parts: [Part]) -> [Part] {
        var result: [Part] = []
        var run: [Part] = [] // starts with a change; the rest are changes and spaces

        func flush() {
            var trailing: [Part] = []
            if let last = run.last, last.kind == .same { trailing = [run.removeLast()] }
            // Spaces between changes belong to both texts
            let removed = run.filter { $0.kind != .added }.map(\.text).joined()
            let added = run.filter { $0.kind != .removed }.map(\.text).joined()
            if removed.allSatisfy({ $0 == " " }) || added.allSatisfy({ $0 == " " }) {
                result += run // only additions or only removals: nothing to regroup
            } else {
                result.append(Part(kind: .removed, text: removed))
                if removed.last != " " && added.first != " " { result.append(Part(kind: .same, text: " ")) }
                result.append(Part(kind: .added, text: added))
            }
            result += trailing
            run = []
        }

        for part in parts {
            if part.kind != .same {
                run.append(part)
            } else if !run.isEmpty, part.text.allSatisfy({ $0 == " " }) {
                run.append(part)
            } else {
                flush()
                result.append(part)
            }
        }
        flush()
        return result
    }

    // MARK: Tokens

    /// Words, single newlines, runs of other whitespace, and single punctuation marks.
    static func tokenize(_ text: String) -> [String] {
        enum Class { case word, space, single }
        func classify(_ s: Unicode.Scalar) -> Class {
            if isWordScalar(s) { return .word }
            if s == "\n" || s == "\r" { return .single }
            return s.properties.isWhitespace ? .space : .single
        }

        var tokens: [String] = []
        var previous = Class.single
        for scalar in text.unicodeScalars {
            let current = classify(scalar)
            if current != .single, current == previous {
                tokens[tokens.count - 1].unicodeScalars.append(scalar)
            } else {
                tokens.append(String(scalar))
            }
            previous = current
        }
        return tokens
    }

    private static func isWordScalar(_ s: Unicode.Scalar) -> Bool {
        switch s.value {
        case 0x30...0x39, 0x41...0x5A, 0x5F, 0x61...0x7A, // 0-9 A-Z _ a-z
             0xAD, 0xC0...0xD6, 0xD8...0xF6, 0xF8...0x2C6, 0x2C8...0x2D7, 0x2DE...0x2FF, 0x1E00...0x1EFF:
            true
        default:
            false
        }
    }

    // MARK: Search

    /// Myers' O(ND) search, following jsdiff's `Diff.diffWithOptionsObj`.
    private struct Search {
        /// A run of same/removed/added tokens, linked to the run before it by index.
        struct Run { var kind: Kind; var count: Int; var previous: Int? }
        struct Path { var oldPosition: Int; var lastRun: Int? }

        let old: [String], new: [String]
        var runs: [Run] = []

        init(old: [String], new: [String]) {
            self.old = old
            self.new = new
        }

        mutating func run() -> [Part] {
            let limit = old.count + new.count
            let offset = limit + 1 // diagonals run from -limit-1 to limit+1
            var best = [Path?](repeating: nil, count: 2 * limit + 3)

            var start = Path(oldPosition: -1, lastRun: nil)
            let startPosition = followCommon(&start, diagonal: 0)
            if isComplete(start, newPosition: startPosition) { return parts(endingAt: start.lastRun) }
            best[offset] = start

            var minDiagonal = -limit, maxDiagonal = limit
            for length in 1...limit {
                // Stay on diagonals with the same parity as the edit length
                var diagonal = max(minDiagonal, -length)
                while diagonal <= min(maxDiagonal, length) {
                    defer { diagonal += 2 }
                    let removePath = best[offset + diagonal - 1], addPath = best[offset + diagonal + 1]
                    best[offset + diagonal - 1] = nil

                    let canAdd = addPath.map { (0..<new.count).contains($0.oldPosition - diagonal) } ?? false
                    let canRemove = removePath.map { $0.oldPosition + 1 < old.count } ?? false

                    var path: Path
                    if let addPath, canAdd, !canRemove || removePath!.oldPosition < addPath.oldPosition {
                        path = extend(addPath, with: .added)
                    } else if let removePath, canRemove {
                        path = extend(removePath, with: .removed)
                    } else {
                        best[offset + diagonal] = nil
                        continue
                    }

                    let newPosition = followCommon(&path, diagonal: diagonal)
                    if isComplete(path, newPosition: newPosition) { return parts(endingAt: path.lastRun) }
                    best[offset + diagonal] = path
                    // Past an edge of the edit graph, further diagonals can't help
                    if path.oldPosition + 1 >= old.count { maxDiagonal = min(maxDiagonal, diagonal - 1) }
                    if newPosition + 1 >= new.count { minDiagonal = max(minDiagonal, diagonal + 1) }
                }
            }
            preconditionFailure("A diff always exists within old.count + new.count edits")
        }

        private func isComplete(_ path: Path, newPosition: Int) -> Bool {
            path.oldPosition + 1 >= old.count && newPosition + 1 >= new.count
        }

        private mutating func extend(_ path: Path, with kind: Kind) -> Path {
            var run = Run(kind: kind, count: 1, previous: path.lastRun)
            if let last = path.lastRun, runs[last].kind == kind {
                run = Run(kind: kind, count: runs[last].count + 1, previous: runs[last].previous)
            }
            runs.append(run)
            return Path(oldPosition: path.oldPosition + (kind == .removed ? 1 : 0), lastRun: runs.count - 1)
        }

        /// Advances through matching tokens and returns the new-text position reached.
        private mutating func followCommon(_ path: inout Path, diagonal: Int) -> Int {
            var oldPosition = path.oldPosition, newPosition = path.oldPosition - diagonal
            while newPosition + 1 < new.count, oldPosition + 1 < old.count, old[oldPosition + 1] == new[newPosition + 1] {
                newPosition += 1
                oldPosition += 1
            }
            let count = oldPosition - path.oldPosition
            if count > 0 {
                runs.append(Run(kind: .same, count: count, previous: path.lastRun))
                path = Path(oldPosition: oldPosition, lastRun: runs.count - 1)
            }
            return newPosition
        }

        private func parts(endingAt last: Int?) -> [Part] {
            var chain: [Run] = []
            var next = last
            while let index = next {
                chain.append(runs[index])
                next = runs[index].previous
            }
            var oldPosition = 0, newPosition = 0
            return chain.reversed().map { run in
                let text: String
                if run.kind == .removed {
                    text = old[oldPosition..<(oldPosition + run.count)].joined()
                } else {
                    text = new[newPosition..<(newPosition + run.count)].joined()
                    newPosition += run.count
                }
                if run.kind != .added { oldPosition += run.count }
                return Part(kind: run.kind, text: text)
            }
        }
    }
}
