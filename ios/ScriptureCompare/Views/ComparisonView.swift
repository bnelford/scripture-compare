import SwiftUI

struct ComparisonView: View {
    enum Layout: String, CaseIterable, Identifiable {
        case inline = "Inline"
        case sideBySide = "Side by Side"
        var id: Self { self }
        var symbol: String { self == .inline ? "text.alignleft" : "rectangle.split.2x1" }
    }

    let comparison: Comparison

    /// Nil until the reader picks one; then it applies at every size.
    @AppStorage("comparisonLayout") private var chosenLayout: Layout?
    @Environment(\.horizontalSizeClass) private var sizeClass

    private var layout: Layout { chosenLayout ?? (sizeClass == .compact ? .inline : .sideBySide) }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                if let notice = comparison.notice {
                    Label(notice, systemImage: "info.circle")
                        .font(.callout)
                        .padding(12)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(.yellow.opacity(0.18), in: .rect(cornerRadius: 12))
                }

                switch layout {
                case .inline:
                    VStack(alignment: .leading, spacing: 6) {
                        LegendRow(kind: .removed, label: "Only in \(comparison.leftLabel)")
                        LegendRow(kind: .added, label: "Only in \(comparison.rightLabel)")
                    }
                    DiffText(parts: WordDiff.inline(comparison.parts))
                case .sideBySide:
                    HStack(alignment: .top, spacing: 16) {
                        pane(comparison.leftLabel, hiding: .added)
                        Divider()
                        pane(comparison.rightLabel, hiding: .removed)
                    }
                }
            }
            .padding()
            .frame(maxWidth: layout == .inline ? 720 : 1200)
            .frame(maxWidth: .infinity)
        }
        .navigationTitle(comparison.title)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Menu("Layout", systemImage: layout.symbol) {
                    Picker("Layout", selection: Binding(get: { layout }, set: { chosenLayout = $0 })) {
                        ForEach(Layout.allCases) { Label($0.rawValue, systemImage: $0.symbol).tag($0) }
                    }
                }
            }
        }
    }

    private func pane(_ label: String, hiding hidden: WordDiff.Kind) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(label)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.secondary)
                .accessibilityAddTraits(.isHeader)
            DiffText(parts: comparison.parts.filter { $0.kind != hidden })
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

private struct LegendRow: View {
    let kind: WordDiff.Kind
    let label: String

    var body: some View {
        DiffText(parts: [.init(kind: kind, text: label)], font: .footnote)
    }
}

/// Diff parts as one selectable text: removals red and struck through, additions green.
private struct DiffText: View {
    let parts: [WordDiff.Part]
    var font = Font.system(.body, design: .serif)

    @Environment(\.accessibilityDifferentiateWithoutColor) private var differentiateWithoutColor

    var body: some View {
        Text(attributed)
            .font(font)
            .lineSpacing(5)
            .textSelection(.enabled)
            .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var attributed: AttributedString {
        parts.reduce(into: AttributedString()) { result, part in
            // One verse per line in the data; a blank line between verses on screen
            var text = AttributedString(part.text.replacingOccurrences(of: "\n", with: "\n\n"))
            switch part.kind {
            case .same:
                break
            case .removed:
                text.foregroundColor = .removedText
                text.backgroundColor = .removedBackground
                text.strikethroughStyle = .single
            case .added:
                text.foregroundColor = .addedText
                text.backgroundColor = .addedBackground
                if differentiateWithoutColor { text.underlineStyle = .single }
            }
            result += text
        }
    }
}
