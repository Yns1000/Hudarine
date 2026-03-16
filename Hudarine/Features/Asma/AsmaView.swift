import SwiftUI

struct AsmaView: View {
    @State private var viewModel = AsmaViewModel()
    @State private var audioPlayer = AsmaAudioPlayer.shared

    private let columns = [
        GridItem(.flexible(), spacing: Theme.Spacing.sm),
        GridItem(.flexible(), spacing: Theme.Spacing.sm),
    ]

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: Theme.Spacing.lg) {
                progressHeader

                searchBar

                if viewModel.filteredNames.isEmpty && !viewModel.searchText.isEmpty {
                    emptySearch
                } else {
                    namesGrid
                }
            }
            .padding(.horizontal, Theme.Spacing.md)
            .padding(.bottom, 100)
        }
        .background(Theme.Colors.background.ignoresSafeArea())
        .navigationTitle("99 Names of Allah")
        .navigationBarTitleDisplayMode(.inline)
    }

    private var progressHeader: some View {
        VStack(spacing: Theme.Spacing.md) {
            ZStack {
                Circle()
                    .stroke(Theme.Colors.surfaceSecondary.opacity(0.5), lineWidth: 8)
                    .frame(width: 100, height: 100)

                Circle()
                    .trim(from: 0, to: viewModel.memorizationProgress)
                    .stroke(
                        LinearGradient(
                            colors: [Theme.Colors.accentWarm, Theme.Colors.secondary],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ),
                        style: StrokeStyle(lineWidth: 8, lineCap: .round)
                    )
                    .frame(width: 100, height: 100)
                    .rotationEffect(.degrees(-90))
                    .animation(.spring(response: 0.6, dampingFraction: 0.7), value: viewModel.memorizationProgress)

                VStack(spacing: 2) {
                    Text("\(viewModel.memorizedCount)")
                        .font(.system(size: 28, weight: .bold, design: .rounded))
                        .foregroundStyle(Theme.Colors.textPrimary)
                    Text("of 99")
                        .font(.system(size: 11, weight: .medium, design: .rounded))
                        .foregroundStyle(Theme.Colors.textTertiary)
                }
            }

            Text(progressLabel)
                .font(.system(size: 14, weight: .semibold, design: .rounded))
                .foregroundStyle(Theme.Colors.textSecondary)
        }
        .padding(.vertical, Theme.Spacing.md)
    }

    private var progressLabel: String {
        let count = viewModel.memorizedCount
        if count == 0 { return "Start memorizing!" }
        if count == 99 { return "Masha'Allah! All memorized!" }
        return "\(count) memorized"
    }

    private var searchBar: some View {
        HStack(spacing: Theme.Spacing.sm) {
            Image(systemName: "magnifyingglass")
                .font(.system(size: 14, weight: .medium))
                .foregroundStyle(Theme.Colors.textTertiary)

            TextField("Search by name, meaning...", text: $viewModel.searchText)
                .font(.system(size: 14, weight: .medium, design: .rounded))
                .foregroundStyle(Theme.Colors.textPrimary)

            if !viewModel.searchText.isEmpty {
                Button {
                    viewModel.searchText = ""
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .font(.system(size: 14))
                        .foregroundStyle(Theme.Colors.textTertiary)
                }
            }
        }
        .padding(.horizontal, Theme.Spacing.md)
        .padding(.vertical, 10)
        .background(
            RoundedRectangle(cornerRadius: Theme.Radius.md, style: .continuous)
                .fill(.ultraThinMaterial)
                .overlay(
                    RoundedRectangle(cornerRadius: Theme.Radius.md, style: .continuous)
                        .strokeBorder(
                            LinearGradient(
                                colors: [Theme.Colors.glassBorderBright, Theme.Colors.glassBorderFaint],
                                startPoint: .top,
                                endPoint: .bottom
                            ),
                            lineWidth: 0.5
                        )
                )
        )
    }

    private var emptySearch: some View {
        VStack(spacing: Theme.Spacing.md) {
            Spacer().frame(height: 40)
            Image(systemName: "magnifyingglass")
                .font(.system(size: 36))
                .foregroundStyle(Theme.Colors.textTertiary.opacity(0.5))
            Text("No results")
                .font(.system(size: 15, weight: .semibold, design: .rounded))
                .foregroundStyle(Theme.Colors.textSecondary)
        }
    }

    private var namesGrid: some View {
        LazyVGrid(columns: columns, spacing: Theme.Spacing.sm) {
            ForEach(viewModel.filteredNames) { name in
                AsmaCard(
                    name: name,
                    isMemorized: viewModel.isMemorized(id: name.number),
                    isPlayingThis: audioPlayer.isPlaying && audioPlayer.currentlyPlayingNumber == name.number,
                    onPlay: { viewModel.playAudio(for: name) },
                    onToggleMemorized: {
                        withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                            viewModel.toggleMemorized(id: name.number)
                        }
                    }
                )
            }
        }
    }
}

#Preview {
    NavigationStack {
        AsmaView()
    }
}
