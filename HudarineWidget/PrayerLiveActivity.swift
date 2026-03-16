import ActivityKit
import WidgetKit
import SwiftUI
import AppIntents

#if canImport(ActivityKit)
struct PrayerLiveActivity: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: PrayerAttributes.self) { context in
            VStack(spacing: 12) {
                HStack(alignment: .center) {
                    HStack(spacing: 8) {
                        Image(systemName: context.state.prayerIcon)
                            .font(.system(size: 24, weight: .medium))
                            .foregroundStyle(Color(red: 0.87, green: 0.69, blue: 0.45))
                        
                        VStack(alignment: .leading, spacing: 0) {
                            Text("PROCHAINE PRIÈRE")
                                .font(.system(size: 10, weight: .semibold, design: .rounded))
                                .foregroundStyle(.white.opacity(0.5))
                            Text(context.state.prayerName.uppercased())
                                .font(.system(size: 16, weight: .bold, design: .rounded))
                                .tracking(1)
                                .foregroundStyle(.white)
                        }
                    }
                    
                    Spacer()
                    
                    HStack(spacing: 12) {
                        VStack(alignment: .trailing, spacing: 0) {
                            Text(context.state.isTime == true ? "MAINTENANT" : "DANS")
                                .font(.system(size: 10, weight: .semibold, design: .rounded))
                                .foregroundStyle(.white.opacity(0.5))
                            if context.state.isTime {
                                Text("IT'S TIME")
                                    .font(.system(size: 18, weight: .bold, design: .rounded))
                                    .foregroundStyle(Color(red: 0.87, green: 0.69, blue: 0.45))
                            } else {
                                Text(context.state.targetDate, style: .timer)
                                    .font(.system(size: 18, weight: .bold, design: .monospaced))
                                    .foregroundStyle(Color(red: 0.87, green: 0.69, blue: 0.45))
                                    .multilineTextAlignment(.trailing)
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
            .activityBackgroundTint(Color(red: 0.05, green: 0.17, blue: 0.13))
            .activitySystemActionForegroundColor(.white)
            
        } dynamicIsland: { context in
            DynamicIsland {
                DynamicIslandExpandedRegion(.leading) {
                    HStack(alignment: .center, spacing: 8) {
                        Image(systemName: context.state.prayerIcon)
                            .font(.system(size: 22, weight: .medium))
                            .foregroundStyle(Color(red: 0.87, green: 0.69, blue: 0.45))
                        
                        VStack(alignment: .leading, spacing: 0) {
                            Text("PRIÈRE")
                                .font(.system(size: 10, weight: .semibold, design: .rounded))
                                .foregroundStyle(Color.white.opacity(0.5))
                            Text(context.state.prayerName.uppercased())
                                .font(.system(size: 16, weight: .bold, design: .rounded))
                                .foregroundStyle(.white)
                        }
                    }
                    .padding(.top, 6)
                }
                DynamicIslandExpandedRegion(.trailing) {
                    HStack(spacing: 12) {
                        VStack(alignment: .trailing, spacing: 0) {
                            Text(context.state.isTime ? "MAINTENANT" : "DANS")
                                .font(.system(size: 10, weight: .semibold, design: .rounded))
                                .foregroundStyle(Color.white.opacity(0.5))
                            if context.state.isTime {
                                Text("IT'S TIME")
                                    .font(.system(size: 17, weight: .bold, design: .rounded))
                                    .foregroundStyle(Color(red: 0.87, green: 0.69, blue: 0.45))
                            } else {
                                Text(context.state.targetDate, style: .timer)
                                    .font(.system(size: 17, weight: .bold, design: .monospaced))
                                    .foregroundStyle(Color(red: 0.87, green: 0.69, blue: 0.45))
                                    .multilineTextAlignment(.trailing)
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
                HStack(spacing: 4) {
                    Spacer(minLength: 0)
                    Image(systemName: context.state.prayerIcon)
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(Color(red: 0.87, green: 0.69, blue: 0.45))
                    Text(context.state.prayerName.uppercased())
                        .font(.system(size: 13, weight: .bold, design: .rounded))
                        .foregroundStyle(.white)
                }
                .padding(.trailing, 2)
            } compactTrailing: {
                HStack(spacing: 0) {
                    if context.state.isTime {
                        Text("IT'S TIME")
                            .font(.system(size: 11, weight: .bold, design: .rounded))
                            .foregroundStyle(Color(red: 0.87, green: 0.69, blue: 0.45))
                            .frame(width: 58, alignment: .leading)
                    } else {
                        Text(context.state.targetDate, style: .timer)
                            .font(.system(size: 13, weight: .bold, design: .monospaced))
                            .foregroundStyle(Color(red: 0.87, green: 0.69, blue: 0.45))
                            .multilineTextAlignment(.leading)
                            .frame(width: 38, alignment: .leading)
                    }
                    Spacer(minLength: 0)
                }
                .padding(.leading, 2)
            } minimal: {
                Image(systemName: context.state.prayerIcon)
                    .foregroundStyle(Color(red: 0.87, green: 0.69, blue: 0.45))
            }
            .widgetURL(URL(string: "hudarine://prayer"))
            .keylineTint(Color(red: 0.87, green: 0.69, blue: 0.45))
        }
    }
}
#endif
