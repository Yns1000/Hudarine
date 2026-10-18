import SwiftUI
import MapKit

struct MosqueSearchView: View {
    @Environment(\.dismiss) private var dismiss

    var viewModel: PrayerTimesViewModel
    @State private var searchText = ""
    @FocusState private var isSearchFocused: Bool
    @State private var mosqueToReplace: MosqueSearchResult?
    @State private var showingReplaceDialog = false
    @State private var viewMode: ViewMode = .list
    @State private var selectedMosque: MosqueSearchResult?
    @State private var mapRegion = MKCoordinateRegion(
        center: CLLocationCoordinate2D(latitude: 48.8566, longitude: 2.3522),
        span: MKCoordinateSpan(latitudeDelta: 0.05, longitudeDelta: 0.05)
    )

    enum ViewMode: String, CaseIterable {
        case list = "List"
        case map = "Map"

        var label: String {
            switch self {
            case .list: return String(localized: "List", bundle: LanguageManager.bundle)
            case .map: return String(localized: "Map", bundle: LanguageManager.bundle)
            }
        }
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                searchHeader
                    .padding(.horizontal, Theme.Spacing.md)
                    .padding(.top, Theme.Spacing.sm)

                if !viewModel.searchResults.isEmpty {
                    Picker("", selection: $viewMode) {
                        ForEach(ViewMode.allCases, id: \.self) { mode in
                            Text(mode.label).tag(mode)
                        }
                    }
                    .pickerStyle(.segmented)
                    .padding(.horizontal, Theme.Spacing.md)
                    .padding(.top, Theme.Spacing.sm)
                }

                if viewModel.isSearching {
                    loadingState
                } else if let error = viewModel.searchError {
                    errorState(message: error)
                } else if viewModel.searchResults.isEmpty && viewModel.hasSearched {
                    emptyResultsState
                } else if viewModel.searchResults.isEmpty {
                    initialState
                } else {
                    switch viewMode {
                    case .list:
                        resultsList
                    case .map:
                        mapView
                    }
                }
            }
            .background(Theme.Colors.background.ignoresSafeArea())
            .navigationTitle(String(localized: "Find My Mosque", bundle: LanguageManager.bundle))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(String(localized: "Cancel", bundle: LanguageManager.bundle)) { dismiss() }
                        .foregroundStyle(Theme.Colors.textSecondary)
                }
                ToolbarItemGroup(placement: .keyboard) {
                    Spacer()
                    Button(String(localized: "OK", bundle: LanguageManager.bundle)) {
                        UIApplication.shared.sendAction(
                            #selector(UIResponder.resignFirstResponder),
                            to: nil, from: nil, for: nil
                        )
                    }
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(Theme.Colors.primary)
                }
            }
            .onChange(of: viewModel.searchResults) { _, results in
                updateMapRegion(for: results)
            }
        }
        .confirmationDialog(
            String(localized: "Mosque Limit Reached", bundle: LanguageManager.bundle),
            isPresented: $showingReplaceDialog,
            titleVisibility: .visible
        ) {
            ForEach(Array(viewModel.savedMosques.enumerated()), id: \.element.id) { index, savedMosque in
                Button("\(String(localized: "Replace", bundle: LanguageManager.bundle)) \(viewModel.nameIsArabic(savedMosque.name) ? viewModel.translateArabicName(savedMosque.name) : savedMosque.name)") {
                    if let newMosque = mosqueToReplace {
                        let slug = newMosque.slug ?? newMosque.uuid
                        viewModel.removeMosque(at: index)
                        viewModel.addMosque(name: newMosque.name, slug: slug, localisation: newMosque.localisation, latitude: newMosque.latitude, longitude: newMosque.longitude)
                        dismiss()
                    }
                }
            }
            Button(String(localized: "Cancel", bundle: LanguageManager.bundle), role: .cancel) {
                mosqueToReplace = nil
            }
        } message: {
            Text("You can only save up to 5 mosques. Please tap one of your current mosques to replace it.", bundle: LanguageManager.bundle)
        }
        .sheet(item: $selectedMosque) { mosque in
            mosqueDetailSheet(mosque)
        }
        .presentationDetents([.large])
        .presentationDragIndicator(.visible)
        .presentationCornerRadius(Theme.Radius.xl)
    }

    private var searchHeader: some View {
        VStack(spacing: Theme.Spacing.md) {
            HStack(spacing: Theme.Spacing.sm) {
                Image(systemName: "magnifyingglass")
                    .font(.system(size: 16, weight: .medium))
                    .foregroundStyle(Theme.Colors.textTertiary)

                TextField(String(localized: "Mosque name or city…", bundle: LanguageManager.bundle), text: $searchText)
                    .textFieldStyle(.plain)
                    .font(Theme.Typography.body)
                    .focused($isSearchFocused)
                    .onSubmit { viewModel.searchByText(searchText) }

                if !searchText.isEmpty {
                    Button {
                        searchText = ""
                        viewModel.clearSearch()
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .font(.system(size: 16))
                            .foregroundStyle(Theme.Colors.textTertiary)
                    }
                }
            }
            .padding(14)
            .background(
                RoundedRectangle(cornerRadius: Theme.Radius.md, style: .continuous)
                    .fill(Theme.Colors.surfaceSecondary)
            )

            Button(action: { viewModel.searchNearby() }) {
                HStack(spacing: Theme.Spacing.sm) {
                    Image(systemName: "location.fill")
                        .font(.system(size: 16, weight: .medium))
                    Text("Use My Location", bundle: LanguageManager.bundle)
                        .font(Theme.Typography.headline)
                }
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 14)
                .background(
                    RoundedRectangle(cornerRadius: Theme.Radius.md, style: .continuous)
                        .fill(Theme.Colors.primary)
                )
                .shadow(color: Theme.Colors.primary.opacity(0.25), radius: 10, x: 0, y: 5)
            }
            .buttonStyle(.plain)
        }
    }

    private var mapView: some View {
        ZStack(alignment: .bottom) {
            Map(initialPosition: .region(mapRegion)) {
                ForEach(viewModel.searchResults) { mosque in
                    if let coord = mosque.coordinate {
                        Annotation(mosque.translatedName, coordinate: coord) {
                            Button {
                                selectedMosque = mosque
                            } label: {
                                ZStack {
                                    Circle()
                                        .fill(Theme.Colors.primary)
                                        .frame(width: 36, height: 36)
                                        .shadow(color: Theme.Colors.primary.opacity(0.4), radius: 6, y: 3)

                                    Image("mosque-02")
                                        .renderingMode(.template)
                                        .resizable()
                                        .interpolation(.high)
                                        .antialiased(true)
                                        .scaledToFit()
                                        .frame(width: 18, height: 18)
                                        .foregroundStyle(.white)
                                }
                            }
                        }
                    }
                }

                UserAnnotation()
            }
            .mapStyle(.standard(elevation: .realistic))
            .mapControls {
                MapUserLocationButton()
                MapCompass()
            }
        }
    }

    private func mosqueDetailSheet(_ mosque: MosqueSearchResult) -> some View {
        VStack(spacing: Theme.Spacing.lg) {
            ZStack {
                Circle()
                    .fill(Theme.Colors.primary.opacity(0.1))
                    .frame(width: 56, height: 56)

                Image("mosque-location")
                    .renderingMode(.template)
                    .resizable()
                    .interpolation(.high)
                    .antialiased(true)
                    .scaledToFit()
                    .frame(width: 28, height: 28)
                    .foregroundStyle(Theme.Colors.primary)
            }

            VStack(spacing: 6) {
                Text(mosque.translatedName)
                    .font(.system(size: 18, weight: .bold, design: .rounded))
                    .foregroundStyle(Theme.Colors.textPrimary)
                    .multilineTextAlignment(.center)
                    .lineLimit(2)

                if viewModel.nameIsArabic(mosque.name) && mosque.translatedName != mosque.name {
                    Text(mosque.name)
                        .font(.system(size: 14, weight: .medium, design: .serif))
                        .foregroundStyle(Theme.Colors.textTertiary)
                }

                if let address = mosque.localisation, !address.isEmpty {
                    HStack(spacing: 4) {
                        Image(systemName: "mappin.circle.fill")
                            .font(.system(size: 11))
                            .foregroundStyle(Theme.Colors.textTertiary)
                        Text(address)
                            .font(.system(size: 12, weight: .medium, design: .rounded))
                            .foregroundStyle(Theme.Colors.textTertiary)
                            .lineLimit(2)
                    }
                }

                if let distance = mosque.formattedDistance {
                    Text(distance)
                        .font(.system(size: 12, weight: .bold, design: .rounded))
                        .foregroundStyle(Theme.Colors.primary)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 5)
                        .background(Theme.Colors.primary.opacity(0.1))
                        .clipShape(Capsule())
                        .padding(.top, 2)
                }
            }

            Spacer()

            Button {
                selectMosque(mosque)
            } label: {
                Text("Select This Mosque", bundle: LanguageManager.bundle)
                    .font(.system(size: 17, weight: .bold, design: .rounded))
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 16)
                    .background(
                        RoundedRectangle(cornerRadius: Theme.Radius.md, style: .continuous)
                            .fill(Theme.Colors.primary)
                    )
                    .shadow(color: Theme.Colors.primary.opacity(0.3), radius: 10, x: 0, y: 5)
            }
            .padding(.horizontal, Theme.Spacing.md)
        }
        .padding(.top, Theme.Spacing.lg)
        .padding(.bottom, Theme.Spacing.md)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Theme.Colors.background)
        .presentationDetents([.fraction(0.45)])
        .presentationBackground(Theme.Colors.background)
        .presentationDragIndicator(.visible)
        .presentationCornerRadius(Theme.Radius.xl)
    }

    private var loadingState: some View {
        GharLoadingView(String(localized: "Searching mosques…", bundle: LanguageManager.bundle))
    }

    private func errorState(message: String) -> some View {
        VStack(spacing: Theme.Spacing.md) {
            Spacer()
            Image(systemName: "exclamationmark.triangle.fill")
                .font(.system(size: 40))
                .foregroundStyle(Theme.Colors.warning)
            Text(message)
                .font(Theme.Typography.body)
                .foregroundStyle(Theme.Colors.textSecondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, Theme.Spacing.xl)
            Button(String(localized: "Retry", bundle: LanguageManager.bundle)) { viewModel.searchNearby() }
                .font(Theme.Typography.headline)
                .foregroundStyle(Theme.Colors.primary)
            Spacer()
        }
    }

    private var emptyResultsState: some View {
        VStack(spacing: Theme.Spacing.md) {
            Spacer()
            Image("mosque-location")
                .renderingMode(.template)
                .resizable()
                .interpolation(.high)
                .antialiased(true)
                .scaledToFit()
                .frame(width: 40, height: 40)
                .foregroundStyle(Theme.Colors.textTertiary)
            Text("No mosques found", bundle: LanguageManager.bundle)
                .font(Theme.Typography.headline)
                .foregroundStyle(Theme.Colors.textPrimary)
            Text("Try a different search term or use your location", bundle: LanguageManager.bundle)
                .font(Theme.Typography.caption)
                .foregroundStyle(Theme.Colors.textTertiary)
            Spacer()
        }
    }

    private var initialState: some View {
        VStack(spacing: Theme.Spacing.md) {
            Spacer()

            Image("mosque-location")
                .renderingMode(.template)
                .resizable()
                .interpolation(.high)
                .antialiased(true)
                .scaledToFit()
                .frame(width: 48, height: 48)
                .foregroundStyle(
                    LinearGradient(
                        colors: [Theme.Colors.primary, Theme.Colors.primaryLight],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )

            Text("Search for a mosque", bundle: LanguageManager.bundle)
                .font(Theme.Typography.title2)
                .foregroundStyle(Theme.Colors.textPrimary)

            Text("Type a name to find mosques nearby", bundle: LanguageManager.bundle)
                .font(Theme.Typography.body)
                .foregroundStyle(Theme.Colors.textSecondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, Theme.Spacing.xl)

            Spacer()
            Spacer()
        }
    }

    private var searchRadiusText: String? {
        let distances = viewModel.searchResults.compactMap { $0.proximity }
        guard let maxDist = distances.max() else { return nil }
        let within = String(localized: "Within", bundle: LanguageManager.bundle)
        let km = maxDist / 1000.0
        if km < 1 {
            return "\(within) \(Int(maxDist))m"
        }
        return "\(within) \(String(format: "%.1f", km))km"
    }

    private var resultsList: some View {
        ScrollView(showsIndicators: false) {
            LazyVStack(spacing: Theme.Spacing.sm) {
                if let radius = searchRadiusText {
                    HStack(spacing: 6) {
                        Image(systemName: "location.circle.fill")
                            .font(.system(size: 12))
                            .foregroundStyle(Theme.Colors.primary)
                        Text("\(viewModel.searchResults.count) \(String(localized: "mosques found", bundle: LanguageManager.bundle))")
                            .font(.system(size: 13, weight: .semibold, design: .rounded))
                            .foregroundStyle(Theme.Colors.textPrimary)
                        Text("·")
                            .foregroundStyle(Theme.Colors.textTertiary)
                        Text(radius)
                            .font(.system(size: 13, weight: .medium, design: .rounded))
                            .foregroundStyle(Theme.Colors.textTertiary)
                        Spacer()
                    }
                    .padding(.horizontal, 4)
                    .padding(.bottom, 4)
                }

                ForEach(viewModel.searchResults) { mosque in
                    mosqueCard(mosque)
                }
            }
            .padding(Theme.Spacing.md)
            .padding(.bottom, Theme.Spacing.xxl)
        }
    }

    private func mosqueCard(_ mosque: MosqueSearchResult) -> some View {
        Button {
            selectMosque(mosque)
        } label: {
            HStack(spacing: Theme.Spacing.md) {
                ZStack {
                    Circle()
                        .fill(Theme.Colors.primary.opacity(0.1))
                        .frame(width: 48, height: 48)

                    Image("mosque-location")
                        .renderingMode(.template)
                        .resizable()
                        .interpolation(.high)
                        .antialiased(true)
                        .scaledToFit()
                        .frame(width: 24, height: 24)
                        .foregroundStyle(Theme.Colors.primary)
                }

                VStack(alignment: .leading, spacing: 3) {
                    Text(mosque.translatedName)
                        .font(Theme.Typography.headline)
                        .foregroundStyle(Theme.Colors.textPrimary)
                        .lineLimit(2)
                        .multilineTextAlignment(.leading)

                    if let address = mosque.localisation, !address.isEmpty {
                        Text(address)
                            .font(Theme.Typography.caption)
                            .foregroundStyle(Theme.Colors.textTertiary)
                            .lineLimit(1)
                    }
                }

                Spacer()

                if let distance = mosque.formattedDistance {
                    Text(distance)
                        .font(.system(size: 12, weight: .semibold, design: .rounded))
                        .foregroundStyle(Theme.Colors.primary)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 5)
                        .background(Theme.Colors.primary.opacity(0.1))
                        .clipShape(Capsule())
                }

                Image(systemName: "chevron.right")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(Theme.Colors.textTertiary)
            }
            .padding(Theme.Spacing.md)
            .glassCard(radius: Theme.Radius.md, padding: 0)
        }
        .buttonStyle(.plain)
    }

    private func selectMosque(_ mosque: MosqueSearchResult) {
        let slug = mosque.slug ?? mosque.uuid

        if let existingIndex = viewModel.savedMosques.firstIndex(where: { $0.slug == slug }) {
            viewModel.switchToMosque(at: existingIndex)
            selectedMosque = nil
            dismiss()
            return
        }

        if viewModel.savedMosques.count >= 5 {
            mosqueToReplace = mosque
            showingReplaceDialog = true
        } else {
            viewModel.addMosque(name: mosque.name, slug: slug, localisation: mosque.localisation, latitude: mosque.latitude, longitude: mosque.longitude)
            selectedMosque = nil
            dismiss()
        }
    }

    private func updateMapRegion(for results: [MosqueSearchResult]) {
        let coords = results.compactMap { $0.coordinate }
        guard !coords.isEmpty else {
            if let userLoc = LocationManager.shared.location {
                mapRegion = MKCoordinateRegion(
                    center: userLoc.coordinate,
                    span: MKCoordinateSpan(latitudeDelta: 0.05, longitudeDelta: 0.05)
                )
            }
            return
        }

        if coords.count == 1 {
            mapRegion = MKCoordinateRegion(
                center: coords[0],
                span: MKCoordinateSpan(latitudeDelta: 0.02, longitudeDelta: 0.02)
            )
            return
        }

        let lats = coords.map { $0.latitude }
        let lons = coords.map { $0.longitude }
        let center = CLLocationCoordinate2D(
            latitude: (lats.min()! + lats.max()!) / 2,
            longitude: (lons.min()! + lons.max()!) / 2
        )
        let span = MKCoordinateSpan(
            latitudeDelta: max(0.02, (lats.max()! - lats.min()!) * 1.4),
            longitudeDelta: max(0.02, (lons.max()! - lons.min()!) * 1.4)
        )
        mapRegion = MKCoordinateRegion(center: center, span: span)
    }
}
