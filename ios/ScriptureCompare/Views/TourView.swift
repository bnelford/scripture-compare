import SwiftUI

/// The introduction shown on first launch, and again from the search screen's help button.
struct TourView: View {
    enum Page: Int, CaseIterable, Identifiable {
        case differences, passages, translations, layouts
        var id: Self { self }
        var next: Page? { Page(rawValue: rawValue + 1) }
    }

    /// The comparison opened by the last page's button.
    static let exampleReference = "3 Nephi 13:9-13"

    /// The sample on the first page: 3 Nephi 12:3 and Matthew 5:3.
    static let sample = Comparison(
        title: "3 Nephi 12:3",
        leftLabel: "3 Nephi 12:3",
        rightLabel: "Matthew 5:3 (KJV)",
        left: ["Yea, blessed are the poor in spirit who come unto me, for theirs is the kingdom of heaven."],
        right: ["Blessed are the poor in spirit: for theirs is the kingdom of heaven."]
    )

    let onTryExample: () -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var page = Page.differences

    var body: some View {
        NavigationStack {
            TabView(selection: $page) {
                ForEach(Page.allCases) { page in
                    content(for: page).tag(page)
                }
            }
            .tabViewStyle(.page(indexDisplayMode: .never))
            .safeAreaInset(edge: .bottom) {
                VStack(spacing: 20) {
                    pageDots
                    Button(action: advance) {
                        Text(page.next == nil ? "Try an Example" : "Next")
                            .foregroundStyle(Color(.systemBackground)) // the accent is pale in dark mode
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedProminent)
                    .controlSize(.large)
                    .frame(maxWidth: 420)
                }
                .padding()
            }
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(page.next == nil ? "Done" : "Skip") { dismiss() }
                }
            }
        }
    }

    /// The system's page dots are white, which disappears on a light background.
    private var pageDots: some View {
        HStack(spacing: 9) {
            ForEach(Page.allCases) { dot in
                Circle()
                    .fill(dot == page ? AnyShapeStyle(.tint) : AnyShapeStyle(.tertiary))
                    .frame(width: 8, height: 8)
            }
        }
        .accessibilityElement()
        .accessibilityLabel("Page \(page.rawValue + 1) of \(Page.allCases.count)")
    }

    private func advance() {
        if let next = page.next {
            withAnimation { page = next }
        } else {
            onTryExample()
            dismiss()
        }
    }

    @ViewBuilder
    private func content(for page: Page) -> some View {
        switch page {
        case .differences:
            TourPage(
                title: "See What Changed",
                message: "Scripture Compare puts two passages together and marks every word that differs."
            ) {
                VStack(alignment: .leading, spacing: 14) {
                    LegendRow(kind: .removed, label: "Only in \(Self.sample.leftLabel)")
                    LegendRow(kind: .added, label: "Only in \(Self.sample.rightLabel)")
                    DiffText(parts: WordDiff.inline(Self.sample.parts))
                }
            }
        case .passages:
            TourPage(
                title: "Find a Passage",
                message: "Type a Book of Mormon reference, or tap one in the list. The app finds the Bible passage it quotes."
            ) {
                VStack(spacing: 14) {
                    ForEach(Self.listedPassages) { entry in
                        LabeledContent(entry.id, value: entry.target)
                    }
                }
            }
        case .translations:
            TourPage(
                title: "Compare Translations",
                message: "Switch to Bible to compare any two of \(Translation.allCases.count) translations. Passages you’ve opened stay available offline."
            ) {
                VStack(alignment: .leading, spacing: 10) {
                    ForEach(Translation.allCases) { Text($0.menuName) }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
        case .layouts:
            TourPage(
                title: "Read It Your Way",
                message: "Use the layout button above a comparison to switch views. You can reopen this tour with the help button on the search screen."
            ) {
                VStack(alignment: .leading, spacing: 18) {
                    layoutRow(.inline, "Both passages in one text")
                    layoutRow(.sideBySide, "Each passage in its own column")
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
    }

    private static let listedPassages = ["2 Nephi 12", "Mosiah 14", "3 Nephi 13"].compactMap { id in
        CrossReference.all.first { $0.id == id }
    }

    private func layoutRow(_ layout: ComparisonView.Layout, _ detail: String) -> some View {
        Label {
            VStack(alignment: .leading, spacing: 2) {
                Text(layout.rawValue).font(.headline)
                Text(detail).font(.subheadline).foregroundStyle(.secondary)
            }
        } icon: {
            Image(systemName: layout.symbol)
                .foregroundStyle(.tint)
                .frame(width: 28)
        }
        .accessibilityElement(children: .combine)
    }
}

/// One page: an example from the app above a title and a short explanation.
private struct TourPage<Example: View>: View {
    let title: String
    let message: String
    @ViewBuilder let example: Example

    var body: some View {
        ScrollView {
            VStack(spacing: 28) {
                example
                    .padding(20)
                    .background(.fill.quaternary, in: .rect(cornerRadius: 20))
                    .allowsHitTesting(false) // it's a picture of the app, not controls
                VStack(spacing: 10) {
                    Text(title)
                        .font(.title.bold())
                        .accessibilityAddTraits(.isHeader)
                    Text(message)
                        .foregroundStyle(.secondary)
                }
                .multilineTextAlignment(.center)
            }
            .frame(maxWidth: 480)
            .padding(.horizontal, 24)
            .padding(.vertical, 16)
            .frame(maxWidth: .infinity)
        }
        .scrollBounceBehavior(.basedOnSize)
    }
}
