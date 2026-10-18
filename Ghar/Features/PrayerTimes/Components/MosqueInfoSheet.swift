import SwiftUI

enum DirectionsApp: CaseIterable {
    case apple
    case google
    case waze

    var title: String {
        switch self {
        case .apple: return "Plans"
        case .google: return "Google Maps"
        case .waze: return "Waze"
        }
    }

    func url(latitude: Double?, longitude: Double?, address: String?) -> URL? {
        let query: String
        if let latitude, let longitude {
            query = "\(latitude),\(longitude)"
        } else if let address,
                  let encoded = address.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) {
            query = encoded
        } else {
            return nil
        }

        switch self {
        case .apple:
            return URL(string: "http://maps.apple.com/?daddr=\(query)")
        case .google:
            return URL(string: "https://www.google.com/maps/dir/?api=1&destination=\(query)")
        case .waze:
            let param = latitude != nil ? "ll=\(query)&navigate=yes" : "q=\(query)&navigate=yes"
            return URL(string: "https://waze.com/ul?\(param)")
        }
    }
}

struct MosqueInfoSheet: View {
    let mosqueName: String
    let localisation: String?
    let facilities: MosqueFacilities?
    var latitude: Double? = nil
    var longitude: Double? = nil
    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL

    private var destinationQuery: String? {
        if let latitude, let longitude {
            return "\(latitude),\(longitude)"
        }
        if let localisation, !localisation.isEmpty {
            return localisation.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed)
        }
        return nil
    }

    private struct Service: Identifiable {
        let id: String
        let icon: String
        let title: String
        let isAvailable: Bool?
        var isAssetIcon: Bool = false
    }

    private var services: [Service] {
        guard let f = facilities else { return [] }
        return [
            Service(id: "women", icon: "figure.dress.line.vertical.figure", title: String(localized: "Women's space", bundle: LanguageManager.bundle), isAvailable: f.womenSpace),
            Service(id: "childrenCourses", icon: "graduationcap.fill", title: String(localized: "Children's courses", bundle: LanguageManager.bundle), isAvailable: f.childrenCourses),
            Service(id: "adultCourses", icon: "book.fill", title: String(localized: "Adult courses", bundle: LanguageManager.bundle), isAvailable: f.adultCourses),
            Service(id: "janaza", icon: "salah", title: String(localized: "Janaza prayer", bundle: LanguageManager.bundle), isAvailable: f.janazaPrayer, isAssetIcon: true),
            Service(id: "aid", icon: "star.fill", title: String(localized: "Eid prayer", bundle: LanguageManager.bundle), isAvailable: f.aidPrayer),
            Service(id: "ablutions", icon: "drop.fill", title: String(localized: "Ablution room", bundle: LanguageManager.bundle), isAvailable: f.ablutions),
            Service(id: "parking", icon: "car.fill", title: String(localized: "Parking", bundle: LanguageManager.bundle), isAvailable: f.parking),
            Service(id: "handicap", icon: "figure.roll", title: String(localized: "Wheelchair access", bundle: LanguageManager.bundle), isAvailable: f.handicapAccessibility),
            Service(id: "ramadanMeal", icon: "fork.knife", title: String(localized: "Ramadan iftar meals", bundle: LanguageManager.bundle), isAvailable: f.ramadanMeal)
        ].filter { $0.isAvailable != nil }
    }

    var body: some View {
        NavigationStack {
            ScrollView(showsIndicators: false) {
                VStack(spacing: Theme.Spacing.lg) {
                    header

                    if destinationQuery != nil {
                        directionsSection
                    }

                    if services.isEmpty && facilities?.hasAnyContact != true {
                        emptyState
                    } else {
                        if !services.isEmpty {
                            servicesSection
                        }

                        if facilities?.hasAnyContact == true {
                            contactSection
                        }
                    }

                    Text("Information provided by the mosque via Mawaqit.", bundle: LanguageManager.bundle)
                        .font(Theme.Typography.caption2)
                        .foregroundStyle(Theme.Colors.textTertiary.opacity(0.7))
                        .multilineTextAlignment(.center)
                }
                .padding(Theme.Spacing.md)
                .padding(.bottom, Theme.Spacing.xl)
            }
            .background(Theme.Colors.background.ignoresSafeArea())
            .navigationTitle(String(localized: "Mosque info", bundle: LanguageManager.bundle))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button(String(localized: "Done", bundle: LanguageManager.bundle)) { dismiss() }
                        .fontWeight(.semibold)
                        .foregroundStyle(Theme.Colors.primary)
                }
            }
        }
        .presentationDetents([.medium, .large])
        .presentationDragIndicator(.visible)
    }

    private var header: some View {
        VStack(spacing: 6) {
            Image("salah")
                .renderingMode(.template)
                .resizable()
                .interpolation(.high)
                .antialiased(true)
                .scaledToFit()
                .frame(width: 44, height: 44)
                .foregroundStyle(Theme.Colors.primary)

            Text(mosqueName)
                .font(.system(size: 19, weight: .bold, design: .serif))
                .foregroundStyle(Theme.Colors.textPrimary)
                .multilineTextAlignment(.center)

            if let localisation {
                Text(localisation)
                    .font(Theme.Typography.caption)
                    .foregroundStyle(Theme.Colors.textTertiary)
                    .multilineTextAlignment(.center)
            }
        }
        .padding(.top, Theme.Spacing.sm)
    }

    private var directionsSection: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.sm) {
            Text("Get directions", bundle: LanguageManager.bundle)
                .font(Theme.Typography.headline)
                .foregroundStyle(Theme.Colors.textPrimary)
                .padding(.leading, 4)

            HStack(spacing: 10) {
                ForEach(DirectionsApp.allCases, id: \.title) { app in
                    directionButton(title: app.title) {
                        if let url = app.url(latitude: latitude, longitude: longitude, address: localisation) {
                            openURL(url)
                        }
                    }
                }
            }
        }
    }

    private func directionButton(title: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: 13, weight: .semibold, design: .rounded))
                .foregroundStyle(Theme.Colors.primary)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 13)
                .glassCard(radius: Theme.Radius.md, padding: 0)
        }
        .buttonStyle(.plain)
    }

    private var servicesSection: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.sm) {
            Text("Services", bundle: LanguageManager.bundle)
                .font(Theme.Typography.headline)
                .foregroundStyle(Theme.Colors.textPrimary)
                .padding(.leading, 4)

            LazyVGrid(columns: [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)], spacing: 10) {
                ForEach(services) { service in
                    serviceCell(service)
                }
            }
        }
    }

    private func serviceCell(_ service: Service) -> some View {
        let available = service.isAvailable == true
        return HStack(spacing: 8) {
            Group {
                if service.isAssetIcon {
                    Image(service.icon)
                        .renderingMode(.template)
                        .resizable()
                        .interpolation(.high)
                        .antialiased(true)
                        .scaledToFit()
                        .frame(width: 16, height: 16)
                } else {
                    Image(systemName: service.icon)
                        .font(.system(size: 13, weight: .semibold))
                }
            }
            .foregroundStyle(available ? Theme.Colors.primary : Theme.Colors.textTertiary.opacity(0.5))
            .frame(width: 22)

            Text(service.title)
                .font(.system(size: 12, weight: .medium, design: .rounded))
                .foregroundStyle(available ? Theme.Colors.textPrimary : Theme.Colors.textTertiary.opacity(0.6))
                .strikethrough(!available, color: Theme.Colors.textTertiary.opacity(0.4))
                .lineLimit(2)
                .minimumScaleFactor(0.8)

            Spacer(minLength: 0)

            Image(systemName: available ? "checkmark.circle.fill" : "xmark.circle")
                .font(.system(size: 13))
                .foregroundStyle(available ? Theme.Colors.success : Theme.Colors.textTertiary.opacity(0.4))
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 11)
        .glassCard(radius: Theme.Radius.md, padding: 0)
        .opacity(available ? 1 : 0.75)
    }

    private var contactSection: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.sm) {
            Text("Contact", bundle: LanguageManager.bundle)
                .font(Theme.Typography.headline)
                .foregroundStyle(Theme.Colors.textPrimary)
                .padding(.leading, 4)

            VStack(spacing: 0) {
                if let association = facilities?.association {
                    contactRow(icon: "person.3.fill", title: association, action: nil)
                }

                if let phone = facilities?.phone {
                    contactRow(icon: "phone.fill", title: phone) {
                        if let url = URL(string: "tel:\(phone.filter { !$0.isWhitespace })") {
                            openURL(url)
                        }
                    }
                }

                if let email = facilities?.email {
                    contactRow(icon: "envelope.fill", title: email) {
                        if let url = URL(string: "mailto:\(email)") {
                            openURL(url)
                        }
                    }
                }

                if let site = facilities?.site {
                    contactRow(icon: "globe", title: site.replacingOccurrences(of: "https://", with: "").replacingOccurrences(of: "http://", with: "")) {
                        if let url = URL(string: site) {
                            openURL(url)
                        }
                    }
                }
            }
            .glassCard(radius: Theme.Radius.md, padding: 0)
        }
    }

    private func contactRow(icon: String, title: String, action: (() -> Void)?) -> some View {
        Button {
            action?()
        } label: {
            HStack(spacing: 12) {
                Image(systemName: icon)
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(Theme.Colors.primary)
                    .frame(width: 24)

                Text(title)
                    .font(.system(size: 14, weight: .medium, design: .rounded))
                    .foregroundStyle(Theme.Colors.textPrimary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)

                Spacer()

                if action != nil {
                    Image(systemName: "arrow.up.right")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(Theme.Colors.textTertiary)
                }
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 12)
        }
        .buttonStyle(.plain)
        .disabled(action == nil)
    }

    private var emptyState: some View {
        VStack(spacing: 8) {
            Image(systemName: "info.circle")
                .font(.system(size: 28, weight: .light))
                .foregroundStyle(Theme.Colors.textTertiary)

            Text("This mosque hasn't shared additional information on Mawaqit yet.", bundle: LanguageManager.bundle)
                .font(Theme.Typography.callout)
                .foregroundStyle(Theme.Colors.textSecondary)
                .multilineTextAlignment(.center)
        }
        .padding(.vertical, Theme.Spacing.xl)
    }
}
