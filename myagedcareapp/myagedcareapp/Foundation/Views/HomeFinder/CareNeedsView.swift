import SwiftUI

struct CareNeedsView: View {
    @Bindable var model: HomeFinderModel

    var body: some View {
        QuestionnaireChrome(
            step: 3,
            title: "What help does \(model.preferredName) need day to day?",
            buttonTitle: "Next"
        ) {
            model.path.append(.interests)
        } content: {
            Text("Select all that apply")
                .font(.subheadline)
                .foregroundStyle(Color("HomeFinderSecondaryText"))

            ForEach(CareNeed.allCases, id: \.self) { need in
                SelectableChip(
                    need.title,
                    subtitle: need.subtitle,
                    systemImage: need.systemImage,
                    isSelected: model.profile.preferences.careNeeds.contains(need)
                ) {
                    if model.profile.preferences.careNeeds.contains(need) {
                        model.profile.preferences.careNeeds.remove(need)
                    } else {
                        model.profile.preferences.careNeeds.insert(need)
                    }
                }
            }
        }
    }
}

#Preview {
    NavigationStack {
        CareNeedsView(model: HomeFinderModel(profile: UserProfileSample))
    }
}
