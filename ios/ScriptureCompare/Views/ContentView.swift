import SwiftUI

struct ContentView: View {
    @Bindable var model: CompareModel
    /// On iPhone the split view is a stack; this moves it to the result and back.
    @State private var column = NavigationSplitViewColumn.sidebar

    var body: some View {
        NavigationSplitView(preferredCompactColumn: $column) {
            SearchView(model: model) { column = .detail }
                .navigationTitle("Scripture Compare")
                .navigationSplitViewColumnWidth(min: 300, ideal: 340)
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
    }
}
