import Foundation
import Testing
@testable import ScriptureCompare

/// Stands in for bible-api.com and counts requests.
private actor FakeAPI {
    private(set) var requests: [String] = []
    private let responses: [String: String] = [
        "Matthew+6?translation=kjv": """
            {"verses":[{"chapter":6,"verse":9,"text":"After this manner therefore pray ye: Our Father which art in heaven, Hallowed be thy name."},
            {"chapter":6,"verse":11,"text":"Give us this day our daily bread."},
            {"chapter":6,"verse":12,"text":"And forgive us our debts,\\n as we forgive our debtors."}]}
            """,
        "John+3:16?translation=kjv": #"{"verses":[{"chapter":3,"verse":16,"text":"For God so loved the world"}]}"#,
        "Psalm+23:1?translation=kjv": #"{"verses":[{"chapter":23,"verse":1,"text":"The LORD is my shepherd"}]}"#,
        "Psalm+22?translation=dra": #"{"verses":[{"chapter":22,"verse":1,"text":"The Lord ruleth me"},{"chapter":22,"verse":2,"text":"He hath set me"}]}"#,
        "John+3:16?translation=web": #"{"verses":[{"chapter":3,"verse":16,"text":"For God so loved the world"}]}"#,
    ]

    func respond(to url: URL) -> (data: Data, status: Int) {
        let key = url.absoluteString.replacingOccurrences(of: "https://bible-api.com/", with: "")
        requests.append(key)
        if key.hasPrefix("Busy") { return (Data("Retry later".utf8), 429) }
        if key.hasPrefix("Down") { return (Data("<html>".utf8), 502) }
        guard let body = responses[key] else { return (Data(#"{"error":"not found"}"#.utf8), 404) }
        return (Data(body.utf8), 200)
    }
}

@MainActor
struct ComparisonTests {
    private let api = FakeAPI()
    private let cache = URL.temporaryDirectory.appending(path: UUID().uuidString)

    private func makeStore() -> ScriptureStore {
        ScriptureStore(cacheDirectory: cache) { [api] in await api.respond(to: $0) }
    }

    private func model(_ mode: CompareModel.Mode, _ reference: String) -> CompareModel {
        let model = CompareModel(store: makeStore())
        model.mode = mode
        model.reference = reference
        return model
    }

    @Test func bundledBookOfMormonIsComplete() async throws {
        let store = makeStore()
        #expect(try await store.chapter(12, of: "2 Nephi").count == 22)
        #expect(try await store.chapter(10, of: "Moroni").count == 34)
        for entry in CrossReference.all {
            let chapter = try await store.chapter(entry.source.chapter, of: entry.source.book)
            #expect(entry.source.verses.map { $0.upperBound <= chapter.count } ?? true, "\(entry.id)")
        }
        await #expect(throws: ScriptureError("2 Nephi 40 not found")) { try await store.chapter(40, of: "2 Nephi") }
        await #expect(throws: ScriptureError.self) { try await store.chapter(0, of: "2 Nephi") }
    }

    @Test func narrowsTheBibleSideToMatchingVerses() async throws {
        let model = model(.bookOfMormon, "3 Nephi 13:11")
        #expect(await model.compare())
        let comparison = try #require(model.comparison)
        #expect(comparison.leftLabel == "3 Nephi 13:11")
        #expect(comparison.rightLabel == "Matthew 6:12 (KJV)")
        let right = comparison.parts.filter { $0.kind != .removed }.map(\.text).joined()
        #expect(right == "And forgive us our debts, as we forgive our debtors.")
    }

    @Test func rejectsBadReferencesWithoutFetching() async {
        for (mode, reference, message) in [
            (CompareModel.Mode.bookOfMormon, "Alma 5", "Alma 5 has no Bible parallel"),
            (.bookOfMormon, "John 3:16", "Enter a Book of Mormon reference"),
            (.bible, "Alma 5", "That is a Book of Mormon reference"),
            (.bible, "nonsense", "Invalid reference"),
        ] {
            let model = model(mode, reference)
            #expect(await model.compare() == false)
            #expect(model.errorMessage?.hasPrefix(message) == true, "\(model.errorMessage ?? "nil")")
            #expect(!model.isLoading)
        }
        #expect(await api.requests.isEmpty)
    }

    @Test func comparesTwoTranslations() async {
        let model = model(.bible, "John 3:16")
        #expect(await model.compare())
        #expect(model.comparison?.leftLabel == "KJV")
        #expect(model.comparison?.rightLabel == "WEB")
        #expect(model.comparison?.parts == [.init(kind: .same, text: "For God so loved the world")])
    }

    @Test func readsDouayRheimsPsalmsInKJVNumbering() async {
        let model = model(.bible, "Psalm 23:1")
        model.rightTranslation = .dra
        #expect(await model.compare())
        #expect(model.comparison?.leftLabel == "KJV")
        #expect(model.comparison?.rightLabel == "DRA (Psalm 22:1)")
        #expect(model.comparison?.parts.filter { $0.kind != .removed }.map(\.text).joined() == "The Lord ruleth me")
    }

    @Test(arguments: [("Hezekiah 1:1", "Hezekiah 1:1 isn't available"), ("Busy 1", "The Bible text service is limiting"), ("Down 1", "The Bible text service returned an error (502)")])
    func explainsAPIFailures(reference: String, message: String) async {
        let model = model(.bible, reference)
        #expect(await model.compare() == false)
        #expect(model.errorMessage?.hasPrefix(message) == true, "\(model.errorMessage ?? "nil")")
    }

    @Test func keepsPassagesOnDisk() async throws {
        _ = try await makeStore().verses("John 3:16", in: .kjv)
        _ = try await makeStore().verses("John 3:16", in: .kjv)
        #expect(await api.requests.count == 1)
    }
}
