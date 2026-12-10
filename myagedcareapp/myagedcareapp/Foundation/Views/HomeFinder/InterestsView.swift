import SwiftUI

struct InterestsView: View {
    @Bindable var model: HomeFinderModel
    @State private var searchText = ""
    @State private var expandedCategory: InterestBrowseCategory?

    private var query: String {
        searchText.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private var isSearching: Bool { query.count >= 2 }

    private var allTags: [Tag] {
        InterestBrowseCategory.allCases.flatMap(\.tags)
    }

    private var selectedTags: [Tag] {
        let selected = Set(model.profile.preferences.customInterests.map(\.text))
        return allTags.filter { selected.contains($0.label) }
    }

    /// Prefix matches first, then other contains matches. Caps list for a prediction dropdown.
    private var predictions: [Tag] {
        guard isSearching else { return [] }
        let q = query.lowercased()
        return Array(
            allTags
                .filter { $0.label.lowercased().contains(q) }
                .sorted {
                    let a = $0.label.lowercased(), b = $1.label.lowercased()
                    let ap = a.hasPrefix(q), bp = b.hasPrefix(q)
                    if ap != bp { return ap }
                    return a.localizedCaseInsensitiveCompare(b) == .orderedAscending
                }
                .prefix(8)
        )
    }

    var body: some View {
        QuestionnaireChrome(step: 4, title: "", buttonTitle: "Next") {
            model.path.append(.typeOfStay)
        } content: {
            HStack(alignment: .center, spacing: 12) {
                Text("What matters to \(model.preferredName)?")
                    .font(.largeTitle.bold())
                    .foregroundStyle(Color("HomeFinderPrimaryText"))
                    .fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: 0)
                Image("MascotThinking")
                    .resizable()
                    .scaledToFit()
                    .frame(width: 100, height: 100)
            }

            searchField

            if isSearching { predictionList }

            Text("Your interests").font(.headline)
            Text("Choose interests from the suggestions below.")
                .font(.subheadline)
                .foregroundStyle(Color("HomeFinderSecondaryText"))

            if !selectedTags.isEmpty {
                tagChips(selectedTags, selected: true)
            }

            if !isSearching { browseSection }
        }
    }

    private var searchField: some View {
        HStack(spacing: 10) {
            Image(systemName: "magnifyingglass")
                .foregroundStyle(Color("HomeFinderAccent"))
            TextField("Search interests", text: $searchText)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .foregroundStyle(Color("HomeFinderPrimaryText"))
            if !searchText.isEmpty {
                Button { searchText = "" } label: {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundStyle(Color("HomeFinderSecondaryText"))
                }
                .buttonStyle(.plain)
            }
        }
        .padding(14)
        .background(Color("HomeFinderSurface"), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        .shadow(color: Color("HomeFinderShadow"), radius: 6, y: 2)
    }

    private var predictionList: some View {
        Group {
            if predictions.isEmpty {
                Text("No matching interests")
                    .font(.caption)
                    .foregroundStyle(Color("HomeFinderSecondaryText"))
            } else {
                VStack(alignment: .leading, spacing: 0) {
                    ForEach(predictions, id: \.self) { tag in
                        Button { selectPrediction(tag) } label: {
                            HStack(spacing: 12) {
                                Image(systemName: isSelected(tag) ? "checkmark.circle.fill" : "plus.circle")
                                    .foregroundStyle(Color("HomeFinderAccent"))
                                Text(tag.label)
                                    .foregroundStyle(Color("HomeFinderPrimaryText"))
                                Spacer(minLength: 0)
                                Text(categoryTitle(for: tag))
                                    .font(.caption)
                                    .foregroundStyle(Color("HomeFinderSecondaryText"))
                            }
                            .padding(.horizontal, 14)
                            .padding(.vertical, 12)
                        }
                        .buttonStyle(.plain)

                        if tag != predictions.last { Divider() }
                    }
                }
                .background(Color("HomeFinderSurface"), in: RoundedRectangle(cornerRadius: 12))
                .overlay(RoundedRectangle(cornerRadius: 12).stroke(Color("HomeFinderBorder")))
            }
        }
    }

    private var browseSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Browse categories").font(.headline)

            ForEach(InterestBrowseCategory.allCases) { category in
                Button {
                    withAnimation(.snappy) {
                        expandedCategory = expandedCategory == category ? nil : category
                    }
                } label: {
                    HStack(spacing: 14) {
                        Image(systemName: category.systemImage)
                            .font(.title3)
                            .foregroundStyle(Color("HomeFinderAccent"))
                            .frame(width: 28)
                        Text(category.title)
                            .font(.body.weight(.semibold))
                            .foregroundStyle(Color("HomeFinderAccent"))
                        Spacer(minLength: 0)
                        Image(systemName: "chevron.right")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(Color("HomeFinderAccent"))
                            .rotationEffect(.degrees(expandedCategory == category ? 90 : 0))
                    }
                    .padding(16)
                    .background(Color("HomeFinderSurface"), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .stroke(Color("HomeFinderBorder"), lineWidth: 1)
                    )
                }
                .buttonStyle(.plain)

                if expandedCategory == category {
                    tagChips(category.tags, selected: nil)
                        .padding(.leading, 4)
                        .padding(.bottom, 4)
                }
            }
        }
    }

    private func tagChips(_ tags: [Tag], selected: Bool?) -> some View {
        FlowLayout(spacing: 10) {
            ForEach(tags, id: \.self) { tag in
                PillChip(title: tag.label, isSelected: selected ?? isSelected(tag)) {
                    toggle(tag)
                }
            }
        }
    }

    private func categoryTitle(for tag: Tag) -> String {
        if tag == .chapel { return InterestBrowseCategory.faith.title }
        return InterestBrowseCategory.allCases
            .first { $0.tagGroups.contains(tag.group) }?
            .title ?? ""
    }

    private func isSelected(_ tag: Tag) -> Bool {
        model.profile.preferences.customInterests.contains { $0.text == tag.label }
    }

    private func toggle(_ tag: Tag) {
        if let index = model.profile.preferences.customInterests.firstIndex(where: { $0.text == tag.label }) {
            model.profile.preferences.customInterests.remove(at: index)
        } else {
            model.profile.preferences.customInterests.append(CustomInterest(text: tag.label))
        }
    }

    private func selectPrediction(_ tag: Tag) {
        if !isSelected(tag) {
            model.profile.preferences.customInterests.append(CustomInterest(text: tag.label))
        }
        searchText = ""
    }
}

private enum InterestBrowseCategory: String, CaseIterable, Identifiable {
    case activitiesAndAmenities, faith, languagesAndCommunity

    var id: String { rawValue }

    var title: String {
        switch self {
        case .activitiesAndAmenities: "Activities and amenities"
        case .faith: "Faith"
        case .languagesAndCommunity: "Languages and community"
        }
    }

    var systemImage: String {
        switch self {
        case .activitiesAndAmenities: "sparkles"
        case .faith: "book.closed"
        case .languagesAndCommunity: "person.2"
        }
    }

    var tagGroups: [TagGroup] {
        switch self {
        case .activitiesAndAmenities:
            [.wellnessAndGrooming, .socialAndDining, .outdoorsAndHobbies, .programsAndConnection]
        case .faith: [.faithBased]
        case .languagesAndCommunity: [.languages, .communities]
        }
    }

    var tags: [Tag] {
        Tag.allCases.filter { tag in
            guard tag.isStoredOnHome else { return false }
            switch self {
            case .activitiesAndAmenities: return tagGroups.contains(tag.group) && tag != .chapel
            case .faith: return tag.group == .faithBased || tag == .chapel
            case .languagesAndCommunity: return tagGroups.contains(tag.group)
            }
        }
    }
}

#Preview {
    NavigationStack {
        InterestsView(model: HomeFinderModel(profile: UserProfileSample))
    }
}
