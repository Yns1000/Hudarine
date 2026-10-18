import ActivityKit
import WidgetKit
import SwiftUI
import AppIntents

#if canImport(ActivityKit)
private let activityAccent = Color(red: 0.87, green: 0.69, blue: 0.45)
private let activityBackground = Color(red: 0.05, green: 0.17, blue: 0.13)

private func activityTimeString(_ date: Date) -> String {
    let formatter = DateFormatter()
    formatter.dateFormat = "HH:mm"
    return formatter.string(from: date)
}

private extension ActivityViewContext<PrayerAttributes> {
    var isTimeNow: Bool {
        state.isTime || isStale || state.targetDate <= Date()
    }
}

struct PrayerLiveActivity: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: PrayerAttributes.self) { context in
            VStack(spacing: 12) {
                HStack(alignment: .center) {
                    HStack(spacing: 8) {
                        Image(systemName: context.state.prayerIcon)
                            .font(.system(size: 24, weight: .medium))
                            .foregroundStyle(activityAccent)

                        VStack(alignment: .leading, spacing: 0) {
                            Text((context.isTimeNow ? context.state.nowLabel : context.state.headerLabel).uppercased())
                                .font(.system(size: 10, weight: .semibold, design: .rounded))
                                .foregroundStyle(.white.opacity(0.5))
                            Text(context.state.prayerName.uppercased())
                                .font(.system(size: 16, weight: .bold, design: .rounded))
                                .tracking(1)
                                .foregroundStyle(.white)
                                .lineLimit(1)
                                .minimumScaleFactor(0.7)
                        }
                    }

                    Spacer()

                    HStack(spacing: 12) {
                        VStack(alignment: .trailing, spacing: 2) {
                            if context.isTimeNow {
                                Text(context.state.itsTimeLabel.uppercased())
                                    .font(.system(size: 18, weight: .bold, design: .rounded))
                                    .foregroundStyle(activityAccent)
                                    .lineLimit(1)
                                    .minimumScaleFactor(0.6)

                                if let iqama = context.state.iqamaDate, iqama > Date() {
                                    HStack(spacing: 4) {
                                        Text(context.state.iqamaLabel)
                                        Text(timerInterval: Date.now...iqama, countsDown: true)
                                            .monospacedDigit()
                                            .frame(maxWidth: 46, alignment: .leading)
                                    }
                                    .font(.system(size: 12, weight: .semibold, design: .rounded))
                                    .foregroundStyle(Color.white.opacity(0.7))
                                } else if let iqama = context.state.iqamaDate {
                                    Text("\(context.state.iqamaLabel) \(activityTimeString(iqama))")
                                        .font(.system(size: 12, weight: .semibold, design: .rounded))
                                        .foregroundStyle(Color.white.opacity(0.7))
                                } else {
                                    Text(activityTimeString(context.state.targetDate))
                                        .font(.system(size: 12, weight: .semibold, design: .rounded))
                                        .foregroundStyle(Color.white.opacity(0.7))
                                }
                            } else {
                                Text(context.state.countdownLabel.uppercased())
                                    .font(.system(size: 10, weight: .semibold, design: .rounded))
                                    .foregroundStyle(.white.opacity(0.5))
                                Text(timerInterval: min(Date.now, context.state.targetDate)...context.state.targetDate, countsDown: true)
                                    .font(.system(size: 18, weight: .bold, design: .monospaced))
                                    .foregroundStyle(activityAccent)
                                    .multilineTextAlignment(.trailing)

                                Text(activityTimeString(context.state.targetDate))
                                    .font(.system(size: 11, weight: .semibold, design: .rounded))
                                    .foregroundStyle(Color.white.opacity(0.5))
                            }
                        }

                        Button(intent: EndPrayerActivityIntent()) {
                            Image(systemName: "xmark.circle.fill")
                                .font(.system(size: 22))
                                .foregroundStyle(.white.opacity(0.5))
                        }
                        .buttonStyle(.plain)
                    }
                }

                if !context.attributes.mosqueName.isEmpty {
                    Divider()
                        .background(Color.white.opacity(0.1))

                    HStack(spacing: 4) {
                        Image(systemName: "mappin.circle.fill")
                            .font(.system(size: 12))
                            .foregroundStyle(Color.white.opacity(0.5))
                        Text(context.attributes.mosqueName)
                            .font(.system(size: 13, weight: .medium, design: .rounded))
                            .foregroundStyle(Color.white.opacity(0.8))
                        Spacer()
                    }
                }
            }
            .padding(16)
            .activityBackgroundTint(activityBackground)
            .activitySystemActionForegroundColor(.white)

        } dynamicIsland: { context in
            DynamicIsland {
                DynamicIslandExpandedRegion(.leading) {
                    HStack(alignment: .center, spacing: 8) {
                        Image(systemName: context.state.prayerIcon)
                            .font(.system(size: 22, weight: .medium))
                            .foregroundStyle(activityAccent)

                        VStack(alignment: .leading, spacing: 0) {
                            Text((context.isTimeNow ? context.state.nowLabel : context.state.headerLabel).uppercased())
                                .font(.system(size: 10, weight: .semibold, design: .rounded))
                                .foregroundStyle(Color.white.opacity(0.5))
                                .lineLimit(1)
                                .minimumScaleFactor(0.6)
                            Text(context.state.prayerName.uppercased())
                                .font(.system(size: 16, weight: .bold, design: .rounded))
                                .foregroundStyle(.white)
                                .lineLimit(1)
                                .minimumScaleFactor(0.7)
                        }
                    }
                    .padding(.top, 6)
                }
                DynamicIslandExpandedRegion(.trailing) {
                    HStack(spacing: 12) {
                        VStack(alignment: .trailing, spacing: 2) {
                            if context.isTimeNow {
                                Text(context.state.itsTimeLabel.uppercased())
                                    .font(.system(size: 15, weight: .bold, design: .rounded))
                                    .foregroundStyle(activityAccent)
                                    .minimumScaleFactor(0.5)
                                    .lineLimit(1)

                                if let iqama = context.state.iqamaDate, iqama > Date() {
                                    HStack(spacing: 3) {
                                        Text(context.state.iqamaLabel)
                                        Text(timerInterval: Date.now...iqama, countsDown: true)
                                            .monospacedDigit()
                                            .frame(maxWidth: 40, alignment: .leading)
                                    }
                                    .font(.system(size: 10, weight: .semibold, design: .rounded))
                                    .foregroundStyle(Color.white.opacity(0.6))
                                    .lineLimit(1)
                                } else if let iqama = context.state.iqamaDate {
                                    Text("\(context.state.iqamaLabel) \(activityTimeString(iqama))")
                                        .font(.system(size: 10, weight: .semibold, design: .rounded))
                                        .foregroundStyle(Color.white.opacity(0.6))
                                        .lineLimit(1)
                                }
                            } else {
                                Text(context.state.countdownLabel.uppercased())
                                    .font(.system(size: 10, weight: .semibold, design: .rounded))
                                    .foregroundStyle(Color.white.opacity(0.5))
                                Text(timerInterval: min(Date.now, context.state.targetDate)...context.state.targetDate, countsDown: true)
                                    .font(.system(size: 17, weight: .bold, design: .monospaced))
                                    .foregroundStyle(activityAccent)
                                    .multilineTextAlignment(.trailing)

                                Text(activityTimeString(context.state.targetDate))
                                    .font(.system(size: 10, weight: .semibold, design: .rounded))
                                    .foregroundStyle(Color.white.opacity(0.5))
                            }
                        }

                        Button(intent: EndPrayerActivityIntent()) {
                            Image(systemName: "xmark.circle.fill")
                                .font(.system(size: 22))
                                .foregroundStyle(.white.opacity(0.5))
                        }
                        .buttonStyle(.plain)
                        .padding(.leading, 4)
                    }
                    .padding(.top, 6)
                }
                DynamicIslandExpandedRegion(.bottom) {
                    if !context.attributes.mosqueName.isEmpty {
                        HStack(spacing: 6) {
                            Image(systemName: "mappin.circle.fill")
                                .font(.system(size: 13))
                                .foregroundStyle(Color.white.opacity(0.5))
                            Text(context.attributes.mosqueName)
                                .font(.system(size: 14, weight: .medium, design: .rounded))
                                .foregroundStyle(Color.white.opacity(0.8))
                        }
                        .padding(.top, 10)
                        .padding(.bottom, 6)
                    }
                }
            } compactLeading: {
                Image(systemName: context.state.prayerIcon)
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(activityAccent)
                    .padding(.leading, 2)
            } compactTrailing: {
                if context.isTimeNow {
                    Text(context.state.prayerName.uppercased())
                        .font(.system(size: 12, weight: .bold, design: .rounded))
                        .foregroundStyle(activityAccent)
                        .lineLimit(1)
                        .minimumScaleFactor(0.5)
                        .frame(maxWidth: 74)
                        .padding(.leading, 2)
                } else {
                    Text(timerInterval: min(Date.now, context.state.targetDate)...context.state.targetDate, countsDown: true)
                        .font(.system(size: 13, weight: .bold, design: .rounded))
                        .monospacedDigit()
                        .foregroundStyle(activityAccent)
                        .multilineTextAlignment(.center)
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                        .frame(maxWidth: 56)
                        .padding(.leading, 2)
                }
            } minimal: {
                Image(systemName: context.state.prayerIcon)
                    .foregroundStyle(activityAccent)
            }
            .widgetURL(URL(string: "ghar://prayer"))
            .keylineTint(activityAccent)
        }
    }
}
#endif
