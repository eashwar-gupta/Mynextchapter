import SwiftUI

struct TypeOfStayView: View {
    @Bindable var model: HomeFinderModel

    var body: some View {
        QuestionnaireChrome(
            step: 5,
            title: "What type of stay is \(model.preferredName) looking for?",
            buttonTitle: "Next"
        ) {
            model.profile.preferences.updatedAt = .now
            model.path.append(.resultsSummary)
        } content: {
            ForEach(StayType.allCases, id: \.self) { stay in
                SelectableChip(
                    stay.label,
                    systemImage: "house.fill",
                    isSelected: model.profile.preferences.stayType == stay
                ) {
                    model.profile.preferences.stayType = stay
                }
            }
        }
    }
}

#Preview {
    NavigationStack {
        TypeOfStayView(model: HomeFinderModel(profile: UserProfileSample))
    }
}
