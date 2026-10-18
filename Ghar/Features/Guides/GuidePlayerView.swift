import SwiftUI

struct GuidePlayerView: View {
    let guide: PracticalGuide
    var inSheet: Bool = false
    @Environment(\.dismiss) private var dismiss
    @State private var currentStep = 0
    @State private var viewModel = ProphetStoryReaderViewModel()
    @State private var quranTarget: QuranExcerptTarget?
    @State private var hadithTarget: ProphetStory.HadithRef?
    @State private var tafsirTarget: QuranExcerptTarget?

    var body: some View {
        VStack(spacing: 0) {
            progressHeader
                .padding(.horizontal, Theme.Spacing.md)
                .padding(.top, Theme.Spacing.sm)

            TabView(selection: $currentStep) {
                ForEach(Array(guide.steps.enumerated()), id: \.offset) { index, step in
                    stepCard(step, index: index)
                        .tag(index)
                }
            }
            .tabViewStyle(.page(indexDisplayMode: .never))
            .animation(.spring(response: 0.35, dampingFraction: 0.85), value: currentStep)

            controls
                .padding(.horizontal, Theme.Spacing.md)
                .padding(.bottom, inSheet ? Theme.Spacing.md : 96)
        }
        .background(Theme.Colors.background)
        .navigationTitle(guide.name.value)
        .navigationBarTitleDisplayMode(.inline)
        .sheet(item: $quranTarget) { target in
            QuranExcerptSheet(surahNumber: target.surah, ayah: target.ayah)
        }
        .sheet(item: $hadithTarget) { ref in
            HadithExcerptSheet(ref: ref)
        }
        .sheet(item: $tafsirTarget) { target in
            TafsirSheet(surah: target.surah, ayah: target.ayah)
        }
        .task {
            await viewModel.preloadAll(guide.steps.flatMap { $0.verses })
        }
        .onDisappear { viewModel.stopAudio() }
    }

    private var progressHeader: some View {
        VStack(spacing: 8) {
            HStack(spacing: 4) {
                ForEach(0..<guide.steps.count, id: \.self) { index in
                    Capsule()
                        .fill(index <= currentStep ? Theme.Colors.primary : Theme.Colors.primary.opacity(0.15))
                        .frame(height: 4)
                        .animation(.easeInOut(duration: 0.25), value: currentStep)
                }
            }

            Text(String(format: String(localized: "Step %lld of %lld", bundle: LanguageManager.bundle), currentStep + 1, guide.steps.count))
                .font(Theme.Typography.caption2)
                .foregroundStyle(Theme.Colors.textSecondary)
        }
    }

    private func stepCard(_ step: PracticalGuide.Step, index: Int) -> some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: Theme.Spacing.md) {
                HStack(alignment: .center, spacing: Theme.Spacing.md) {
                    Text("\(index + 1)")
                        .font(.system(size: 22, weight: .bold, design: .rounded))
                        .foregroundStyle(.white)
                        .frame(width: 44, height: 44)
                        .background(Circle().fill(Theme.Colors.primary))

                    Text(step.title.value)
                        .font(.system(size: 24, weight: .bold, design: .serif))
                        .foregroundStyle(Theme.Colors.textPrimary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .padding(.top, Theme.Spacing.md)

                if step.text.value.isEmpty {
                    Text("Introduction being written", bundle: LanguageManager.bundle)
                        .font(Theme.Typography.caption)
                        .italic()
                        .foregroundStyle(Theme.Colors.textSecondary.opacity(0.7))
                } else {
                    // Rendu paragraphe par paragraphe : les passages arabes (formules a reciter)
                    // s'affichent en RTL, alignes a droite et agrandis, au lieu de rester colles a gauche
                    let paragraphs = step.text.value.components(separatedBy: "\n\n")
                    VStack(alignment: .leading, spacing: Theme.Spacing.sm) {
                        ForEach(Array(paragraphs.enumerated()), id: \.offset) { _, paragraph in
                            if Self.isArabic(paragraph) {
                                Text(paragraph)
                                    .font(.system(size: 21, weight: .medium))
                                    .lineSpacing(8)
                                    .foregroundStyle(Theme.Colors.textPrimary)
                                    .multilineTextAlignment(.trailing)
                                    .frame(maxWidth: .infinity, alignment: .trailing)
                                    .environment(\.layoutDirection, .rightToLeft)
                                    .fixedSize(horizontal: false, vertical: true)
                            } else {
                                Text(paragraph)
                                    .font(.system(size: 17, weight: .regular))
                                    .lineSpacing(4)
                                    .foregroundStyle(Theme.Colors.textPrimary)
                                    .fixedSize(horizontal: false, vertical: true)
                            }
                        }
                    }
                }

                ForEach(step.verses, id: \.self) { range in
                    verseRangeView(range)
                }

                ForEach(step.hadiths ?? [], id: \.self) { ref in
                    hadithCard(ref)
                }

                Spacer(minLength: Theme.Spacing.xl)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, Theme.Spacing.md)
        }
    }

    private var controls: some View {
        HStack(spacing: Theme.Spacing.md) {
            Button {
                withAnimation { currentStep = max(0, currentStep - 1) }
                UIImpactFeedbackGenerator(style: .light).impactOccurred()
            } label: {
                Image(systemName: "chevron.left")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(currentStep == 0 ? Theme.Colors.textSecondary.opacity(0.3) : Theme.Colors.primary)
                    .frame(width: 52, height: 48)
                    .background(RoundedRectangle(cornerRadius: Theme.Radius.md).fill(Theme.Colors.surface))
            }
            .buttonStyle(.plain)
            .disabled(currentStep == 0)

            Button {
                UIImpactFeedbackGenerator(style: .light).impactOccurred()
                if currentStep < guide.steps.count - 1 {
                    withAnimation { currentStep += 1 }
                } else {
                    dismiss()
                }
            } label: {
                HStack(spacing: 6) {
                    Text(currentStep == guide.steps.count - 1
                         ? String(localized: "Done", bundle: LanguageManager.bundle)
                         : String(localized: "Next step", bundle: LanguageManager.bundle))
                    if currentStep == guide.steps.count - 1 {
                        Image(systemName: "checkmark")
                            .font(.system(size: 14, weight: .bold))
                    }
                }
                .font(.system(size: 16, weight: .semibold, design: .rounded))
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity)
                .frame(height: 48)
                .background(RoundedRectangle(cornerRadius: Theme.Radius.md).fill(Theme.Colors.primary))
            }
            .buttonStyle(.plain)
        }
    }

    @ViewBuilder
    private func verseRangeView(_ range: ProphetStory.VerseRange) -> some View {
        switch viewModel.state(for: range) {
        case .loaded(let ayahs):
            VStack(spacing: Theme.Spacing.sm) {
                ForEach(ayahs) { ayah in
                    verseCard(ayah, range: range)
                }
            }
        case .failed:
            Button {
                Task { await viewModel.load(range) }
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
        case .loading:
            HStack {
                Spacer()
                ProgressView()
                Spacer()
            }
            .padding(.vertical, Theme.Spacing.md)
            .task { await viewModel.load(range) }
        }
    }

    private func verseCard(_ ayah: AyahViewData, range: ProphetStory.VerseRange) -> some View {
        let isPlaying = viewModel.isPlaying(range: range, ayah: ayah)

        return VStack(alignment: .trailing, spacing: Theme.Spacing.sm) {
            Text(TajweedParser.plainText(from: ayah.arabicText))
                .font(.system(size: 20, weight: .medium))
                .foregroundStyle(Theme.Colors.textPrimary)
                .multilineTextAlignment(.trailing)
                .frame(maxWidth: .infinity, alignment: .trailing)
                .environment(\.layoutDirection, .rightToLeft)

            if LanguageManager.current.resolvedCode != "ar" {
                Text(ayah.translationText)
                    .font(Theme.Typography.body)
                    .foregroundStyle(Theme.Colors.textSecondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .fixedSize(horizontal: false, vertical: true)
            }

            HStack(spacing: Theme.Spacing.sm) {
                Button {
                    viewModel.togglePlay(range: range, from: ayah)
                } label: {
                    Image(systemName: isPlaying ? "stop.fill" : "play.fill")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(isPlaying ? .white : Theme.Colors.primary)
                        .frame(width: 28, height: 28)
                        .background(Circle().fill(isPlaying ? Theme.Colors.primary : Theme.Colors.primary.opacity(0.1)))
                }
                .buttonStyle(.plain)

                Button {
                    quranTarget = QuranExcerptTarget(surah: range.surah, ayah: ayah.numberInSurah)
                } label: {
                    Label {
                        Text("Open in Quran", bundle: LanguageManager.bundle)
                    } icon: {
                        Image(systemName: "book.fill")
                    }
                    .font(.system(size: 11, weight: .semibold, design: .rounded))
                    .foregroundStyle(Theme.Colors.primary)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .background(Capsule().fill(Theme.Colors.primary.opacity(0.1)))
                }
                .buttonStyle(.plain)

                Button {
                    tafsirTarget = QuranExcerptTarget(surah: range.surah, ayah: ayah.numberInSurah)
                } label: {
                    Text("Tafsir", bundle: LanguageManager.bundle)
                        .font(.system(size: 11, weight: .semibold, design: .rounded))
                        .foregroundStyle(Theme.Colors.accentWarm)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 6)
                        .background(Capsule().fill(Theme.Colors.accentWarm.opacity(0.12)))
                }
                .buttonStyle(.plain)

                Spacer()

                Text("\(range.surah):\(ayah.numberInSurah)")
                    .font(Theme.Typography.caption2)
                    .foregroundStyle(Theme.Colors.textSecondary.opacity(0.7))
            }
        }
        .padding(Theme.Spacing.md)
        .background(RoundedRectangle(cornerRadius: Theme.Radius.lg).fill(Theme.Colors.surface))
        .overlay(
            RoundedRectangle(cornerRadius: Theme.Radius.lg)
                .stroke(isPlaying ? Theme.Colors.primary.opacity(0.4) : .clear, lineWidth: 1.5)
        )
    }

    private func hadithCard(_ ref: ProphetStory.HadithRef) -> some View {
        Button {
            hadithTarget = ref
        } label: {
            HStack(spacing: Theme.Spacing.sm) {
                Image(systemName: "quote.opening")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(Theme.Colors.accentWarm)

                VStack(alignment: .leading, spacing: 2) {
                    Text("Related hadith", bundle: LanguageManager.bundle)
                        .font(Theme.Typography.caption2)
                        .foregroundStyle(Theme.Colors.textSecondary)
                    Text(ref.label)
                        .font(Theme.Typography.callout)
                        .fontWeight(.semibold)
                        .foregroundStyle(Theme.Colors.textPrimary)
                }

                Spacer()

                Image(systemName: "chevron.right")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(Theme.Colors.textSecondary.opacity(0.5))
            }
            .padding(Theme.Spacing.md)
            .background(RoundedRectangle(cornerRadius: Theme.Radius.lg).fill(Theme.Colors.accentWarm.opacity(0.08)))
        }
        .buttonStyle(.plain)
    }

    // Un paragraphe est considere arabe si la majorite de ses lettres sont dans la plage arabe
    static func isArabic(_ text: String) -> Bool {
        var arabic = 0
        var latin = 0
        for scalar in text.unicodeScalars {
            if (0x0600...0x06FF).contains(scalar.value) || (0x0750...0x077F).contains(scalar.value) || (0xFB50...0xFDFF).contains(scalar.value) || (0xFE70...0xFEFF).contains(scalar.value) {
                arabic += 1
            } else if scalar.properties.isAlphabetic {
                latin += 1
            }
        }
        return arabic > latin
    }
}
