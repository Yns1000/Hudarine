import WidgetKit
import SwiftUI

struct HadithWidgetEntry: TimelineEntry {
    let date: Date
    let title: String
    let arabic: String
    let translation: String
    let source: String
    let deepLink: URL?
    let hasContent: Bool
}

struct HadithTimelineProvider: TimelineProvider {
    private struct SnapshotItem {
        let fireDate: Date
        let title: String
        let arabic: String
        let translation: String
        let source: String
        let deepLink: URL?
    }

    private func loadSnapshot() -> [SnapshotItem] {
        guard let defaults = UserDefaults(suiteName: AppConstants.appGroupSuiteName),
              let data = defaults.data(forKey: "hadithWidgetSnapshot"),
              let raw = try? JSONDecoder().decode([[String: String]].self, from: data) else { return [] }

        return raw.compactMap { dict in
            guard let fireRaw = dict["fireDate"], let fire = TimeInterval(fireRaw),
                  let arabic = dict["arabic"], let translation = dict["translation"] else { return nil }
            var deepLink: URL?
            if let collectionId = dict["collectionId"], let section = dict["section"], let number = dict["number"] {
                deepLink = URL(string: "ghar://hadith/\(collectionId)/\(section)/\(number)")
            }
            return SnapshotItem(
                fireDate: Date(timeIntervalSince1970: fire),
                title: dict["title"] ?? "Hadith",
                arabic: arabic,
                translation: translation,
                source: dict["source"] ?? "",
                deepLink: deepLink
            )
        }
        .sorted { $0.fireDate < $1.fireDate }
    }

    private func entry(from item: SnapshotItem, at date: Date) -> HadithWidgetEntry {
        HadithWidgetEntry(
            date: date,
            title: item.title,
            arabic: item.arabic,
            translation: item.translation,
            source: item.source,
            deepLink: item.deepLink,
            hasContent: true
        )
    }

    private func emptyEntry() -> HadithWidgetEntry {
        HadithWidgetEntry(
            date: Date(),
            title: "Hadith",
            arabic: "",
            translation: "",
            source: "",
            deepLink: nil,
            hasContent: false
        )
    }

    func placeholder(in context: Context) -> HadithWidgetEntry {
        HadithWidgetEntry(
            date: Date(),
            title: "Hadith",
            arabic: "إِنَّمَا الْأَعْمَالُ بِالنِّيَّاتِ",
            translation: "Actions are but by intentions.",
            source: "40 Hadith Nawawi · 1",
            deepLink: nil,
            hasContent: true
        )
    }

    func getSnapshot(in context: Context, completion: @escaping (HadithWidgetEntry) -> Void) {
        let items = loadSnapshot()
        let now = Date()
        if let current = items.last(where: { $0.fireDate <= now }) ?? items.first {
            completion(entry(from: current, at: now))
        } else {
            completion(placeholder(in: context))
        }
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<HadithWidgetEntry>) -> Void) {
        let items = loadSnapshot()
        let now = Date()

        guard !items.isEmpty else {
            completion(Timeline(entries: [emptyEntry()], policy: .after(now.addingTimeInterval(3600))))
            return
        }

        var entries: [HadithWidgetEntry] = []
        if let current = items.last(where: { $0.fireDate <= now }) {
            entries.append(entry(from: current, at: now))
        }
        for item in items where item.fireDate > now {
            entries.append(entry(from: item, at: item.fireDate))
        }
        if entries.isEmpty, let first = items.first {
            entries.append(entry(from: first, at: now))
        }

        let policyDate = items.last.map { $0.fireDate.addingTimeInterval(3600) } ?? now.addingTimeInterval(6 * 3600)
        completion(Timeline(entries: entries, policy: .after(max(policyDate, now.addingTimeInterval(3600)))))
    }
}

struct HadithWidgetEntryView: View {
    var entry: HadithWidgetEntry
    @Environment(\.widgetFamily) var family

    private let gold = Color(red: 0.89, green: 0.73, blue: 0.51)

    var body: some View {
        Group {
            switch family {
            case .accessoryRectangular:
                accessoryContent
            default:
                mediumContent
            }
        }
        .widgetURL(entry.deepLink)
    }

    private var mediumContent: some View {
        Group {
            if entry.hasContent {
                VStack(alignment: .leading, spacing: 0) {
                    HStack(alignment: .firstTextBaseline) {
                        HStack(spacing: 5) {
                            Image(systemName: "quote.opening")
                                .font(.system(size: 8, weight: .bold))
                            Text(entry.title.uppercased())
                                .font(.system(size: 9, weight: .bold, design: .rounded))
                                .tracking(1.4)
                        }
                        .foregroundStyle(gold)

                        Spacer()

                        Text(entry.source)
                            .font(.system(size: 9, weight: .semibold, design: .rounded))
                            .foregroundStyle(.white.opacity(0.45))
                            .lineLimit(1)
                    }

                    Spacer(minLength: 6)

                    Text(entry.translation)
                        .font(.system(size: 13, weight: .regular, design: .serif))
                        .foregroundStyle(.white.opacity(0.92))
                        .lineSpacing(2.5)
                        .lineLimit(4)
                        .minimumScaleFactor(0.78)
                        .frame(maxWidth: .infinity, alignment: .leading)

                    Spacer(minLength: 6)

                    HStack {
                        Rectangle()
                            .fill(gold.opacity(0.45))
                            .frame(width: 26, height: 1)

                        Spacer()

                        Text("غار")
                            .font(.system(size: 13, weight: .medium, design: .serif))
                            .foregroundStyle(gold.opacity(0.8))
                    }
                }
            } else {
                VStack(spacing: 7) {
                    Text("غار")
                        .font(.system(size: 24, weight: .medium, design: .serif))
                        .foregroundStyle(gold)

                    Rectangle()
                        .fill(gold.opacity(0.4))
                        .frame(width: 30, height: 1)

                    Text("Ouvre l'app pour charger\nle hadith du jour")
                        .font(.system(size: 11, weight: .medium, design: .rounded))
                        .foregroundStyle(.white.opacity(0.6))
                        .multilineTextAlignment(.center)
                        .lineSpacing(2)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
    }

    private var accessoryContent: some View {
        VStack(alignment: .leading, spacing: 1) {
            if entry.hasContent {
                Text(entry.translation)
                    .font(.system(size: 11, weight: .medium, design: .rounded))
                    .lineLimit(3)
                    .minimumScaleFactor(0.9)
                Text(entry.source)
                    .font(.system(size: 9, weight: .semibold, design: .rounded))
                    .opacity(0.6)
                    .lineLimit(1)
            } else {
                Text("Ghar")
                    .font(.system(size: 12, weight: .bold, design: .rounded))
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

struct GharHadithWidget: Widget {
    let kind: String = "GharHadithWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: HadithTimelineProvider()) { entry in
            HadithWidgetEntryView(entry: entry)
                .containerBackground(for: .widget) {
                    WidgetGradient()
                }
        }
        .configurationDisplayName("Hadith")
        .description("The hadith of the day, refreshed every morning.")
        .supportedFamilies([.systemMedium, .accessoryRectangular])
    }
}
