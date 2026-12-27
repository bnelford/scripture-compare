import Foundation
import Observation

@MainActor @Observable
final class CompareModel {
    enum Mode: String, CaseIterable, Identifiable {
        case bookOfMormon = "Book of Mormon"
        case bible = "Bible"
        var id: Self { self }
    }

    var mode = Mode.bookOfMormon {
        didSet { if mode != oldValue { errorMessage = nil } }
    }
    var reference = ""
    var translation = Translation.kjv
    var leftTranslation = Translation.kjv
    var rightTranslation = Translation.web

    private(set) var comparison: Comparison?
    private(set) var errorMessage: String?
    private(set) var isLoading = false

    private let store: ScriptureStore
    private var latestRequest = 0

    init(store: ScriptureStore = ScriptureStore()) {
        self.store = store
    }

    var canCompare: Bool {
        !isLoading && !reference.allSatisfy(\.isWhitespace)
    }

    /// Loads the current selection. Returns whether there is a new comparison to show.
    func compare() async -> Bool {
        latestRequest += 1
        let request = latestRequest
        errorMessage = nil
        isLoading = true
        defer { if request == latestRequest { isLoading = false } }

        do {
            let result = try await Comparison.load(selection, from: store)
            guard request == latestRequest else { return false }
            comparison = result
            return true
        } catch {
            if request == latestRequest { errorMessage = error.localizedDescription }
            return false
        }
    }

    private var selection: ComparisonRequest {
        switch mode {
        case .bookOfMormon: .bookOfMormon(reference: reference, translation: translation)
        case .bible: .bible(reference: reference, left: leftTranslation, right: rightTranslation)
        }
    }
}
