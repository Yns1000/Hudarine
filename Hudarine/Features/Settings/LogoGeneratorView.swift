import SwiftUI

struct LogoGeneratorView: View {
    @State private var generatedUIImage: UIImage?
    @State private var showShareSheet = false
    @State private var generationTheme: HudaIconThemeStyle = .dark

    var body: some View {
        ZStack {
            Theme.Colors.background.ignoresSafeArea()
            
            ScrollView {
                VStack(spacing: Theme.Spacing.lg) {
                    Text("App Icon Generator")
                        .font(Theme.Typography.title)
                        .foregroundStyle(Theme.Colors.textPrimary)
                        .padding(.top)
                    
                    Text("Generates a stunning 1024x1024 iOS App Icon representing 'Huda' (The Guided Path) towards the horizon.")
                        .font(Theme.Typography.body)
                        .foregroundStyle(Theme.Colors.textSecondary)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal)
                    
                    Picker("Theme", selection: $generationTheme) {
                        ForEach(HudaIconThemeStyle.allCases, id: \.self) { style in
                            Text(style.rawValue).tag(style)
                        }
                    }
                    .pickerStyle(.segmented)
                    .padding(.horizontal)
                    
                    VStack {
                        HudaIconView(style: generationTheme)
                            .frame(width: 256, height: 256)
                            .clipShape(RoundedRectangle(cornerRadius: 56, style: .continuous))
                            .shadow(color: .black.opacity(generationTheme == .light ? 0.1 : 0.3), radius: 20, y: 10)
                            .padding()
                        
                        Text("Preview (256x256)")
                            .font(.caption)
                            .foregroundStyle(Theme.Colors.textTertiary)
                    }
                    .padding(.vertical)
                    
                    Button(action: generateAndSave) {
                        HStack {
                            Image(systemName: "square.and.arrow.up")
                            Text("Generate & Share")
                        }
                        .font(Theme.Typography.headline)
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 16)
                        .background(Theme.Colors.primary)
                        .clipShape(Capsule())
                        .shadow(color: Theme.Colors.primary.opacity(0.3), radius: 10, y: 5)
                    }
                    .padding(.horizontal, Theme.Spacing.xl)
                }
            }
        }
        .navigationTitle("Logo Generator")
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $showShareSheet) {
            if let img = generatedUIImage {
                ShareSheet(items: [img])
            }
        }
    }
    
    @MainActor
    private func generateAndSave() {
        let renderer = ImageRenderer(content: HudaIconView(style: generationTheme).frame(width: 1024, height: 1024))
        renderer.scale = 1.0
        renderer.isOpaque = generationTheme != .tinted
        
        if let uiImage = renderer.uiImage {
            generatedUIImage = uiImage
            showShareSheet = true
        }
    }
}

struct ShareSheet: UIViewControllerRepresentable {
    var items: [Any]
    
    func makeUIViewController(context: Context) -> UIActivityViewController {
        let controller = UIActivityViewController(activityItems: items, applicationActivities: nil)
        return controller
    }
    
    func updateUIViewController(_ uiViewController: UIActivityViewController, context: Context) {}
}

#Preview {
    NavigationView {
        LogoGeneratorView()
    }
}
