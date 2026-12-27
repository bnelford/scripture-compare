import SwiftUI

/// Picks up where the system launch screen (ios/Info.plist) leaves off: the same logo in the
/// same place, then the app's name, then a fade to the app.
struct SplashView: View {
    let onFinish: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var showsName = false
    @State private var isLeaving = false

    var body: some View {
        ZStack {
            Color.launchBackground
            Image(.launchLogo)
                .accessibilityHidden(true)
                // An overlay, so the name can't move the logo off the launch screen's spot
                .overlay(alignment: .bottom) {
                    Text("Scripture Compare")
                        .font(.system(.title, design: .serif, weight: .semibold))
                        .foregroundStyle(.white)
                        .dynamicTypeSize(...DynamicTypeSize.accessibility1)
                        .fixedSize()
                        .alignmentGuide(.bottom) { $0[.top] - 28 }
                        .opacity(showsName ? 1 : 0)
                }
                .scaleEffect(isLeaving && !reduceMotion ? 1.15 : 1)
        }
        .ignoresSafeArea()
        .opacity(isLeaving ? 0 : 1)
        .task {
            withAnimation(.easeOut(duration: 0.35)) { showsName = true }
            try? await Task.sleep(for: .seconds(0.9))
            withAnimation(.easeIn(duration: 0.3)) { isLeaving = true } completion: { onFinish() }
        }
    }
}
