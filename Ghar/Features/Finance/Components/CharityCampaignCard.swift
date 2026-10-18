import SwiftUI

struct CharityCampaignCard: View {
    let project: CharityProject
    @Environment(\.openURL) private var openURL
    
    var body: some View {
        let themeColor = Color(hex: project.themeColorHex)
        let buttonColor = Color(hex: "55A6D0")
        
        VStack(alignment: .leading, spacing: Theme.Spacing.md) {
            VStack(alignment: .leading, spacing: Theme.Spacing.xs) {
                Text(project.name)
                    .font(Theme.Typography.headline)
                    .foregroundStyle(Theme.Colors.textPrimary)
                    .fontWeight(.bold)
                
                Text(project.description)
                    .font(Theme.Typography.body)
                    .foregroundStyle(Theme.Colors.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            
            HStack(spacing: Theme.Spacing.sm) {
                Button {
                    if let url = URL(string: project.donationURL) {
                        openURL(url)
                    }
                } label: {
                    Text(String(localized: "Faire un don", bundle: LanguageManager.bundle))
                        .font(Theme.Typography.callout)
                        .fontWeight(.semibold)
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                        .background(buttonColor)
                        .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.md))
                }
                
                Button {
                    if let url = URL(string: project.instagramURL) {
                        openURL(url)
                    }
                } label: {
                    Image("instagram")
                        .resizable()
                        .scaledToFit()
                        .frame(width: 24, height: 24)
                        .frame(width: 48, height: 48)
                        .background(themeColor.opacity(0.1))
                        .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.md))
                }
            }
        }
        .padding(Theme.Spacing.md)
        .background(themeColor.opacity(0.05))
        .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.lg))
        .overlay(
            RoundedRectangle(cornerRadius: Theme.Radius.lg)
                .stroke(themeColor.opacity(0.2), lineWidth: 1)
        )
    }
}
