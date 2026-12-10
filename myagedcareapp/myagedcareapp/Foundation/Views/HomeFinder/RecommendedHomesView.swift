import SwiftUI

struct RecommendedHomesView: View {
    @Bindable var model: HomeFinderModel
    @State private var searchText = ""
    @State private var showFilters = false
    @State private var saveToListHomeID: HomeID?
    @FocusState private var isSearchFocused: Bool

    private var preferences: SearchPreferences {
        model.profile.preferences
    }

    private var matches: [MatchResult] {
        model.matches
    }

    private var searchQuery: String {
        searchText.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private var isSearching: Bool {
        !searchQuery.isEmpty
    }

    /// Preference-ranked matches when idle; all homes matching the query when searching.
    private var displayedMatches: [MatchResult] {
        if isSearching {
            return HomeStore.all
                .filter { homeMatchesSearch($0, query: searchQuery) }
                .compactMap { model.match(for: $0.id) }
                .sorted {
                    ($0.percent, $0.starRating.rawValue, -$0.distanceKm)
                        > ($1.percent, $1.starRating.rawValue, -$1.distanceKm)
                }
        }
        return matches
    }

    private var activeFilterCount: Int {
        var count = 0
        if !preferences.radius.isUnlimited { count += 1 }

        for need in preferences.careNeeds {
            if !model.inactiveFilters.contains("care:" + need.rawValue) { count += 1 }
        }
        for interest in preferences.interests {
            if !model.inactiveFilters.contains("interest:" + interest.rawValue) { count += 1 }
        }
        for interest in preferences.customInterests {
            if !model.inactiveFilters.contains("custom:" + interest.text) { count += 1 }
        }
        return count
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                searchField
                    .padding(.horizontal, 20)
                    .padding(.top, 8)
                    .padding(.bottom, 12)

                ScrollView {
                    VStack(alignment: .leading, spacing: 18) {
                        HStack(alignment: .center, spacing: 12) {
                            Text(resultsSummary)
                                .font(.subheadline)
                                .foregroundStyle(Color("HomeFinderSecondaryText"))
                                .frame(maxWidth: .infinity, alignment: .leading)

                            filterButton
                        }

                        if displayedMatches.isEmpty {
                            ContentUnavailableView(
                                isSearching ? "No homes found" : "No matching homes",
                                systemImage: "magnifyingglass",
                                description: Text(
                                    isSearching
                                        ? "Try another name, suburb, or postcode."
                                        : "Try adjusting your filters."
                                )
                            )
                            .frame(maxWidth: .infinity)
                            .padding(.top, 24)
                        } else {
                            LazyVStack(spacing: 16) {
                                ForEach(displayedMatches) { match in
                                    if let home = model.home(for: match.homeID) {
                                        HomeCardView(
                                            home: home,
                                            match: match,
                                            isSaved: model.isSaved(home.id),
                                            onToggleSave: { saveToListHomeID = home.id },
                                            showsPhotoGallery: true
                                        )
                                    }
                                }
                            }
                        }
                    }
                    .padding(.horizontal, 20)
                    .padding(.bottom, 16)
                }
            }
            .background(Color("HomeFinderPageBackground").ignoresSafeArea())
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItemGroup(placement: .keyboard) {
                    Spacer()
                    Button {
                        isSearchFocused = false
                    } label: {
                        Image(systemName: "keyboard.chevron.compact.down")
                    }
                    .accessibilityLabel("Dismiss keyboard")
                }
            }
            .sheet(isPresented: $showFilters) {
                SearchFiltersSheet(model: model)
            }
            .sheet(isPresented: Binding(
                get: { saveToListHomeID != nil },
                set: { if !$0 { saveToListHomeID = nil } }
            )) {
                if let homeID = saveToListHomeID {
                    SaveToListSheet(model: model, homeID: homeID)
                }
            }
            .navigationDestination(for: HomeFinderRoute.self) { route in
                if case .homeDetail(let id) = route, let home = model.home(for: id) {
                    HomeDetailsView(model: model, home: home)
                }
            }
        }
    }

    private var searchField: some View {
        HStack(spacing: 10) {
            Image(systemName: "magnifyingglass")
                .foregroundStyle(Color("HomeFinderAccent"))
            TextField("Search by name, suburb, or postcode", text: $searchText)
                .focused($isSearchFocused)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .foregroundStyle(Color("HomeFinderPrimaryText"))
                .submitLabel(.search)
                .onSubmit {
                    isSearchFocused = false
                }
            if !searchText.isEmpty {
                Button {
                    searchText = ""
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundStyle(Color("HomeFinderSecondaryText"))
                }
                .buttonStyle(.plain)
            }
        }
        .padding(14)
        .background(Color("HomeFinderSurface"), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .stroke(Color("HomeFinderBorder"), lineWidth: 1)
        )
    }

    private var filterButton: some View {
        Button {
            showFilters = true
        } label: {
            HStack(spacing: 6) {
                Image(systemName: "line.3.horizontal.decrease")
                Text("Filter")
                    .fontWeight(.semibold)
                if activeFilterCount > 0 {
                    Text("\(activeFilterCount)")
                        .font(.caption2.weight(.bold))
                        .foregroundStyle(Color("HomeFinderOnAccent"))
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(Color("HomeFinderAccent"), in: Capsule())
                }
            }
            .font(.subheadline)
            .foregroundStyle(Color("HomeFinderAccent"))
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .background(Color("HomeFinderAccentSoft"), in: Capsule())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Filter")
        .accessibilityValue(
            activeFilterCount > 0
                ? "\(activeFilterCount) active"
                : "None active"
        )
    }

    private var resultsSummary: String {
        if isSearching {
            let count = displayedMatches.count
            return "\(count) \(count == 1 ? "home" : "homes") matching \"\(searchQuery)\""
        }
        let count = matches.count
        return "\(count) \(count == 1 ? "home" : "homes") near \(preferences.location.label.isEmpty ? "you" : preferences.location.label)"
    }

    private func homeMatchesSearch(_ home: Home, query: String) -> Bool {
        if home.name.localizedCaseInsensitiveContains(query) { return true }
        if home.address.fullLine.localizedCaseInsensitiveContains(query) { return true }
        if home.address.suburb.localizedCaseInsensitiveContains(query) { return true }
        if home.address.postcode.localizedCaseInsensitiveContains(query) { return true }
        if let provider = home.providerName,
           provider.localizedCaseInsensitiveContains(query) {
            return true
        }
        return false
    }
}

private struct SearchFiltersSheet: View {
    @Bindable var model: HomeFinderModel
    @Environment(\.dismiss) private var dismiss

    private var preferences: SearchPreferences {
        model.profile.preferences
    }

    private var answeredCareNeeds: [CareNeed] {
        CareNeed.allCases.filter { preferences.careNeeds.contains($0) }
    }

    private var answeredInterests: [(title: String, key: String)] {
        let chips = preferences.interests.map {
            (title: $0.label, key: "interest:" + $0.rawValue)
        }
        let custom = preferences.customInterests.map {
            (title: $0.text, key: "custom:" + $0.text)
        }
        return chips + custom
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 24) {
                    filterSection(title: "Search radius") {
                        VStack(alignment: .leading, spacing: 10) {
                            HStack {
                                Text("Distance")
                                    .foregroundStyle(Color("HomeFinderPrimaryText"))
                                Spacer()
                                Text(preferences.radius.label)
                                    .foregroundStyle(Color("HomeFinderSecondaryText"))
                            }
                            .font(.subheadline.weight(.medium))

                            Slider(
                                value: $model.profile.preferences.radius.km,
                                in: SearchRadius.range,
                                step: 1
                            )
                            .tint(Color("HomeFinderAccent"))
                        }
                    }

                    filterSection(title: "Stay type") {
                        FlowLayout(spacing: 10) {
                            ForEach(StayType.allCases, id: \.self) { stay in
                                PillChip(
                                    title: stay.label,
                                    isSelected: preferences.stayType == stay
                                ) {
                                    model.profile.preferences.stayType = stay
                                }
                            }
                        }
                    }

                    if !answeredCareNeeds.isEmpty {
                        filterSection(title: "Care needs") {
                            Text("From your questionnaire answers")
                                .font(.caption)
                                .foregroundStyle(Color("HomeFinderSecondaryText"))

                            FlowLayout(spacing: 10) {
                                ForEach(answeredCareNeeds, id: \.self) { need in
                                    let key = "care:" + need.rawValue
                                    PillChip(
                                        title: need.title,
                                        isSelected: !model.inactiveFilters.contains(key)
                                    ) {
                                        model.toggleFilter(key)
                                    }
                                }
                            }
                        }
                    }

                    if !answeredInterests.isEmpty {
                        filterSection(title: "Interests") {
                            Text("From your questionnaire answers")
                                .font(.caption)
                                .foregroundStyle(Color("HomeFinderSecondaryText"))

                            FlowLayout(spacing: 10) {
                                ForEach(answeredInterests, id: \.key) { interest in
                                    PillChip(
                                        title: interest.title,
                                        isSelected: !model.inactiveFilters.contains(interest.key)
                                    ) {
                                        model.toggleFilter(interest.key)
                                    }
                                }
                            }
                        }
                    }
                }
                .padding(20)
            }
            .background(Color("HomeFinderPageBackground").ignoresSafeArea())
            .navigationTitle("Filters")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Reset") {
                        resetFilters()
                    }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") {
                        model.profile.preferences.updatedAt = .now
                        dismiss()
                    }
                    .fontWeight(.semibold)
                }
            }
        }
        .tint(Color("HomeFinderAccent"))
        .presentationDetents([.medium, .large])
        .presentationDragIndicator(.visible)
    }

    private func filterSection<Content: View>(
        title: String,
        @ViewBuilder content: () -> Content
    ) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(title)
                .font(.headline)
                .foregroundStyle(Color("HomeFinderPrimaryText"))
            content()
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    /// Deselects every care/interest chip and widens the radius. Does not erase questionnaire answers.
    private func resetFilters() {
        model.profile.preferences.radius.km = SearchRadius.range.upperBound

        var deselected = Set<String>()
        for need in answeredCareNeeds {
            deselected.insert("care:" + need.rawValue)
        }
        for interest in answeredInterests {
            deselected.insert(interest.key)
        }
        model.inactiveFilters = deselected
        model.profile.preferences.updatedAt = .now
    }
}

#Preview {
    RecommendedHomesView(
        model: HomeFinderModel(profile: UserProfileSample, library: UserLibrarySample)
    )
}
