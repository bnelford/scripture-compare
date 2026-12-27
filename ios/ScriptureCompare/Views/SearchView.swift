import SwiftUI

/// Choose what to compare: mode, translations, and a reference or a listed parallel.
struct SearchView: View {
    @Bindable var model: CompareModel
    let onResult: () -> Void
    @FocusState private var referenceFocused: Bool

    var body: some View {
        Form {
            Section {
                Picker("Compare", selection: $model.mode) {
                    ForEach(CompareModel.Mode.allCases) { Text($0.rawValue).tag($0) }
                }
                .pickerStyle(.segmented)
                .listRowSeparator(.hidden)

                switch model.mode {
                case .bookOfMormon:
                    TranslationPicker("Bible translation", selection: $model.translation)
                case .bible:
                    TranslationPicker("First translation", selection: $model.leftTranslation)
                    TranslationPicker("Second translation", selection: $model.rightTranslation)
                }
            } footer: {
                Text(model.mode == .bookOfMormon
                    ? "Compare a Book of Mormon passage with the Bible passage it quotes."
                    : "Compare a passage in two Bible translations.")
            }

            Section {
                TextField(model.mode == .bookOfMormon ? "2 Nephi 12 or Mosiah 14:3-5" : "John 3:16 or Genesis 1:1-3",
                          text: $model.reference)
                    .accessibilityLabel("Reference")
                    .textInputAutocapitalization(.words)
                    .autocorrectionDisabled()
                    .submitLabel(.go)
                    .focused($referenceFocused)
                    .onSubmit { if model.canCompare { compare() } }

                Button(action: compare) {
                    HStack {
                        Text("Compare")
                        Spacer()
                        if model.isLoading { ProgressView() }
                    }
                }
                .disabled(!model.canCompare)
            } header: {
                Text("Reference")
            } footer: {
                if let message = model.errorMessage {
                    Label(message, systemImage: "exclamationmark.triangle")
                        .foregroundStyle(.red)
                }
            }

            if model.mode == .bookOfMormon {
                ForEach(Self.crossReferences, id: \.book) { group in
                    Section(group.book) {
                        ForEach(group.entries) { entry in
                            Button {
                                model.reference = entry.id
                                compare()
                            } label: {
                                LabeledContent(entry.id, value: entry.target)
                            }
                            .tint(.primary)
                            .disabled(model.isLoading)
                        }
                    }
                }
            }
        }
        .scrollDismissesKeyboard(.immediately)
        .onChange(of: model.errorMessage) { _, message in
            if let message { AccessibilityNotification.Announcement(message).post() }
        }
    }

    private func compare() {
        referenceFocused = false
        Task { if await model.compare() { onResult() } }
    }

    /// The cross-reference table grouped by Book of Mormon book, in book order.
    private static let crossReferences = Reference.bookOfMormonBooks.compactMap { book in
        let entries = CrossReference.all.filter { $0.source.book == book }
        return entries.isEmpty ? nil : (book: book, entries: entries)
    }
}

private struct TranslationPicker: View {
    let title: String
    @Binding var selection: Translation

    init(_ title: String, selection: Binding<Translation>) {
        self.title = title
        _selection = selection
    }

    var body: some View {
        Picker(selection: $selection) {
            ForEach(Translation.allCases) { Text($0.menuName).tag($0) }
        } label: {
            Text(title)
        } currentValueLabel: {
            Text(selection.abbreviation)
        }
    }
}
