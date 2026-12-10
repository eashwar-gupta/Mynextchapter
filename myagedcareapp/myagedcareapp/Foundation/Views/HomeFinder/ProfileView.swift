import SwiftUI

struct ProfileView: View {
    @Bindable var model: HomeFinderModel

    private enum Section: Hashable {
        case details, location, careNeeds, interests, stay
    }

    private var preferences: SearchPreferences { model.profile.preferences }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    Text("Profile")
                        .font(.largeTitle.bold())
                        .foregroundStyle(Color("HomeFinderPrimaryText"))

                    personCard

                    Text("YOUR ANSWERS")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(Color("HomeFinderSecondaryText"))
                        .padding(.top, 8)

                    answerLink("Edit details", value: model.profile.careRecipient.fullName.isEmpty ? "Add personal details" : model.profile.careRecipient.fullName, symbol: "person", section: .details)
                    answerLink("Location & distance", value: locationSummary, symbol: "mappin.and.ellipse", section: .location)
                    answerLink("Care needs", value: selectionSummary(preferences.careNeeds.count), symbol: "heart.text.square", section: .careNeeds)
                    answerLink("Interests", value: selectionSummary(preferences.interests.count + preferences.customInterests.count), symbol: "sparkles", section: .interests)
                    answerLink("Type of stay", value: preferences.stayType.label, symbol: "bed.double", section: .stay)

                    Text("Tap an answer to edit it.")
                        .font(.footnote)
                        .foregroundStyle(Color("HomeFinderSecondaryText"))
                }
                .padding(20)
            }
            .background(Color("HomeFinderPageBackground").ignoresSafeArea())
            .navigationBarTitleDisplayMode(.inline)
            .navigationDestination(for: Section.self) { section in
                Group {
                    switch section {
                    case .details: AboutThemView(model: model)
                    case .location: LocationSearchView(model: model)
                    case .careNeeds: CareNeedsView(model: model)
                    case .interests: InterestsView(model: model)
                    case .stay: TypeOfStayView(model: model)
                    }
                }
                .environment(\.profileEditing, true)
            }
        }
    }

    private var personCard: some View {
        HStack(spacing: 14) {
            Image(systemName: "person.fill")
                .font(.title3.weight(.semibold))
                .foregroundStyle(Color("HomeFinderAccent"))
                .frame(width: 52, height: 52)
                .background(Color("HomeFinderAccentSoft"), in: Circle())

            VStack(alignment: .leading, spacing: 4) {
                Text("Your profile")
                    .font(.headline)
                    .foregroundStyle(Color("HomeFinderPrimaryText"))
                Text(model.profile.careRecipient.fullName.isEmpty ? "Name not set" : model.profile.careRecipient.fullName)
                    .font(.subheadline)
                    .foregroundStyle(Color("HomeFinderSecondaryText"))
            }
            Spacer()
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color("HomeFinderSurface"), in: RoundedRectangle(cornerRadius: 18))
    }

    private var locationSummary: String {
        let location = preferences.location.label
        return location.isEmpty ? "Not set" : "\(location) · \(preferences.radius.label)"
    }

    private func selectionSummary(_ count: Int) -> String {
        count == 0 ? "None selected" : "\(count) selected"
    }

    private func answerLink(_ title: String, value: String, symbol: String, section: Section) -> some View {
        NavigationLink(value: section) {
            HStack(spacing: 14) {
                Image(systemName: symbol)
                    .font(.title3.weight(.medium))
                    .foregroundStyle(Color("HomeFinderAccent"))
                    .frame(width: 44, height: 44)
                    .background(Color("HomeFinderAccentSoft"), in: RoundedRectangle(cornerRadius: 13))
                VStack(alignment: .leading, spacing: 4) {
                    Text(title)
                        .font(.headline)
                        .foregroundStyle(Color("HomeFinderPrimaryText"))
                    Text(value)
                        .font(.subheadline)
                        .foregroundStyle(Color("HomeFinderSecondaryText"))
                }
                Spacer(minLength: 4)
                Image(systemName: "chevron.right")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(Color("HomeFinderSecondaryText"))
            }
            .padding(16)
            .frame(maxWidth: .infinity, minHeight: 76, alignment: .leading)
            .background(Color("HomeFinderSurface"), in: RoundedRectangle(cornerRadius: 18))
        }
        .buttonStyle(.plain)
    }
}

struct EditAnswersView: View {
    @Bindable var model: HomeFinderModel
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        Form {
            Section("Location") {
                TextField("Suburb label", text: $model.profile.preferences.location.label)
                Slider(value: $model.profile.preferences.radius.km, in: SearchRadius.range, step: 1)
                Text(model.profile.preferences.radius.label)
            }

            Section("Care needs") {
                ForEach(CareNeed.allCases, id: \.self) { need in
                    Toggle(need.title, isOn: Binding(
                        get: { model.profile.preferences.careNeeds.contains(need) },
                        set: { on in
                            if on { model.profile.preferences.careNeeds.insert(need) }
                            else { model.profile.preferences.careNeeds.remove(need) }
                        }
                    ))
                }
            }

            Section("Interests") {
                ForEach(InterestChip.allCases, id: \.self) { chip in
                    Toggle(chip.label, isOn: Binding(
                        get: { model.profile.preferences.interests.contains(chip) },
                        set: { on in
                            if on {
                                if !model.profile.preferences.interests.contains(chip) {
                                    model.profile.preferences.interests.append(chip)
                                }
                            } else {
                                model.profile.preferences.interests.removeAll { $0 == chip }
                            }
                        }
                    ))
                }
            }

            Section("Stay type") {
                Picker("Stay type", selection: $model.profile.preferences.stayType) {
                    ForEach(StayType.allCases, id: \.self) {
                        Text($0.label).tag($0)
                    }
                }
            }
        }
        .navigationTitle("Edit answers")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .confirmationAction) {
                Button("Save changes") {
                    model.profile.preferences.updatedAt = .now
                    dismiss()
                }
            }
        }
    }
}

#Preview("Profile") {
    ProfileView(
        model: HomeFinderModel(profile: UserProfileSample, library: UserLibrarySample)
    )
}

#Preview("Edit answers") {
    NavigationStack {
        EditAnswersView(
            model: HomeFinderModel(profile: UserProfileSample, library: UserLibrarySample)
        )
    }
}
