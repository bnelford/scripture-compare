import Foundation
import Testing
@testable import ScriptureCompare

@MainActor
struct TourTests {
    @Test func sampleQuotesTheBundledBookOfMormon() async throws {
        let store = ScriptureStore(cacheDirectory: .temporaryDirectory.appending(path: UUID().uuidString)) { _ in
            throw URLError(.notConnectedToInternet)
        }
        let verse = try await store.chapter(12, of: "3 Nephi")[2]
        let left = TourView.sample.parts.filter { $0.kind != .added }.map(\.text).joined()
        #expect(left == verse)
    }

    @Test func sampleShowsBothKindsOfChange() {
        let kinds = Set(TourView.sample.parts.map(\.kind))
        #expect(kinds == [.same, .removed, .added])
    }

    @Test func exampleHasABibleParallel() throws {
        let reference = try #require(Reference(parsing: TourView.exampleReference))
        #expect(!CrossReference.matching(reference).isEmpty)
    }

    @Test func pagesRunInOrderToTheEnd() {
        #expect(Array(sequence(first: TourView.Page.differences, next: \.next)) == TourView.Page.allCases)
    }
}
