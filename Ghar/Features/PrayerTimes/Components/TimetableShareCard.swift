import SwiftUI

struct TimetableShareCard: View {
    let mosqueName: String
    let prayers: [PrayerEntry]

    private var dateString: String {
        let formatter = DateFormatter()
        formatter.locale = LanguageManager.locale
        formatter.dateStyle = .full
        return formatter.string(from: Date())
    }

    private var hijriString: String {
        let formatter = DateFormatter()
        formatter.calendar = Calendar(identifier: .islamicUmmAlQura)
        formatter.locale = LanguageManager.locale
        formatter.dateFormat = "d MMMM yyyy"
        return formatter.string(from: HijriDateHelper.adjusted())
    }

    var body: some View {
        VStack(spacing: 22) {
            VStack(spacing: 8) {
                Text("غار")
                    .font(.system(size: 34, weight: .bold, design: .serif))
                    .foregroundStyle(Color(hex: "F7E3BD"))

                LaurelStemShape()
                    .stroke(Color(hex: "DFAF73"), style: StrokeStyle(lineWidth: 1.6, lineCap: .round))
                    .overlay(
                        LaurelBranchShape()
                            .fill(Color(hex: "DFAF73"))
                    )
                    .frame(width: 90, height: 34)
            }

            VStack(spacing: 5) {
                Text(mosqueName)
                    .font(.system(size: 21, weight: .bold, design: .rounded))
                    .foregroundStyle(.white)
                    .multilineTextAlignment(.center)
                    .lineLimit(2)

                Text(dateString)
                    .font(.system(size: 13, weight: .medium, design: .rounded))
                    .foregroundStyle(.white.opacity(0.7))

                Text(hijriString)
                    .font(.system(size: 12, weight: .semibold, design: .rounded))
                    .foregroundStyle(Color(hex: "DFAF73"))
            }

            VStack(spacing: 0) {
                ForEach(Array(prayers.enumerated()), id: \.element.id) { index, prayer in
                    HStack {
                        Image(systemName: prayer.name.icon)
                            .font(.system(size: 14, weight: .medium))
                            .foregroundStyle(Color(hex: "DFAF73"))
                            .frame(width: 26)

                        Text(prayer.name.localizedName)
                            .font(.system(size: 16, weight: .semibold, design: .rounded))
                            .foregroundStyle(.white)

                        Spacer()

                        if let iqama = prayer.formattedIqamaTime {
                            Text("\(String(localized: "Iqama", bundle: LanguageManager.bundle)) \(iqama)")
                                .font(.system(size: 11, weight: .medium, design: .rounded))
                                .foregroundStyle(.white.opacity(0.55))
                                .padding(.trailing, 8)
                        }

                        Text(prayer.formattedTime)
                            .font(.system(size: 17, weight: .bold, design: .rounded))
                            .monospacedDigit()
                            .foregroundStyle(.white)
                    }
                    .padding(.horizontal, 18)
                    .padding(.vertical, 11)

                    if index < prayers.count - 1 {
                        Divider()
                            .overlay(Color.white.opacity(0.12))
                            .padding(.leading, 44)
                    }
                }
            }
            .background(Color.white.opacity(0.08))
            .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))

            Text("Ghar · غار")
                .font(.system(size: 11, weight: .semibold, design: .rounded))
                .foregroundStyle(.white.opacity(0.4))
        }
        .padding(28)
        .frame(width: 420)
        .background(
            LinearGradient(
                colors: [Color(hex: "1F4E3D"), Color(hex: "296B54")],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        )
    }
}
