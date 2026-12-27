import SwiftUI

struct ContentView: View {
    @Bindable var model: CompareModel
    /// On iPhone the split view is a stack; this moves it to the result and back.
    @State private var column = NavigationSplitViewColumn.sidebar
    @State private var showsSplash = true
    @State private var showsTour = false
    @State private var wantsExample = false
    @AppStorage("hasSeenTour") private var hasSeenTour = false

    var body: some View {
        NavigationSplitView(preferredCompactColumn: $column) {
            SearchView(model: model, onResult: showResult)
                .navigationTitle("Scripture Compare")
                .navigationSplitViewColumnWidth(min: 300, ideal: 340)
                .toolbar {
                    ToolbarItem(placement: .primaryAction) {
                        Button("Take the Tour", systemImage: "questionmark.circle") { showsTour = true }
                    }
                }
        } detail: {
            if let comparison = model.comparison {
                ComparisonView(comparison: comparison)
                    .id(comparison) // start each comparison at the top
            } else {
                ContentUnavailableView(
                    "No Comparison Yet", systemImage: "book",
                    description: Text("Enter a reference or choose a cross-reference.")
                )
            }
        }
        .accessibilityHidden(showsSplash)
        .overlay {
            if showsSplash {
                SplashView {
                    showsSplash = false
                    showsTour = !hasSeenTour
                }
            }
        }
        .sheet(isPresented: $showsTour, onDismiss: tourClosed) {
            TourView { wantsExample = true }
        }
    }

    private func showResult() { column = .detail }

    /// The example waits for the sheet to close: opening it sooner loses the comparison's title.
    private func tourClosed() {
        hasSeenTour = true
        guard wantsExample else { return }
        wantsExample = false
        model.mode = .bookOfMormon
        model.translation = .kjv
        model.reference = TourView.exampleReference
        Task { if await model.compare() { showResult() } }
    }
}
