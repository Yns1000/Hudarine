import SwiftUI

struct TafsirSheet: View {
    let surah: Int
    let ayah: Int
    @State private var selectedSource = TafsirSource.all[0]
    @State private var text: String?
    @State private var failed = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: Theme.Spacing.md) {
                    Picker("", selection: $selectedSource) {
                        ForEach(TafsirSource.all) { source in
                            Text(source.name).tag(source)
                        }
                    }
                    .pickerStyle(.segmented)

                    Text("Tafsir available in English and Arabic.", bundle: LanguageManager.bundle)
                        .font(Theme.Typography.caption2)
                        .foregroundStyle(Theme.Colors.textSecondary.opacity(0.8))

                    if let text {
                        if selectedSource.isArabic {
                            Text(text)
                                .font(.system(size: 19))
                                .lineSpacing(5)
                                .foregroundStyle(Theme.Colors.textPrimary)
                                .frame(maxWidth: .infinity, alignment: .trailing)
                                .multilineTextAlignment(.trailing)
                                .environment(\.layoutDirection, .rightToLeft)
                                .textSelection(.enabled)
                        } else {
                            AutoTranslatedText(original: text, font: .system(size: 16), color: Theme.Colors.textPrimary)
                                .lineSpacing(5)
                        }
                    } else if failed {
                        Button {
                            Task { await load() }
                        } label: {
                            Label {
                                Text("Retry", bundle: LanguageManager.bundle)
                            } icon: {
                                Image(systemName: "arrow.clockwise")
                            }
                            .font(Theme.Typography.callout)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 12)
                            .background(RoundedRectangle(cornerRadius: Theme.Radius.md).fill(Theme.Colors.surface))
                        }
                        .buttonStyle(.plain)
                    } else {
                        HStack {
                            Spacer()
                            ProgressView()
                            Spacer()
                        }
                        .padding(.vertical, Theme.Spacing.xl)
                    }
                }
                .padding(Theme.Spacing.md)
            }
            .background(Theme.Colors.background)
            .navigationTitle("Tafsir \(surah):\(ayah)")
            .navigationBarTitleDisplayMode(.inline)
            .task(id: selectedSource) { await load() }
        }
        .presentationDragIndicator(.visible)
    }

    private func load() async {
        text = nil
        failed = false
        do {
            text = try await TafsirService.shared.fetch(source: selectedSource.key, surah: surah, ayah: ayah)
        } catch {
            failed = true
        }
    }
}
