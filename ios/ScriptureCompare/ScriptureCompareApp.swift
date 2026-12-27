import SwiftUI

@main
struct ScriptureCompareApp: App {
    @State private var model = CompareModel()

    var body: some Scene {
        WindowGroup {
            ContentView(model: model)
        }
    }
}
