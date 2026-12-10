import SwiftUI

struct AboutThemView: View {
    @Bindable var model: HomeFinderModel

    var body: some View {
        QuestionnaireChrome(step: 1, title: "Who are we finding a home for?", buttonTitle: "Next") {
            model.path.append(.location)
        } content: {
            Text("This is for")
                .font(.headline)

            ForEach(WhoFor.allCases, id: \.self) { option in
                SelectableChip(
                    option.label,
                    systemImage: option == .myself ? "person.fill" : (option == .parent ? "figure.2" : "heart.fill"),
                    isSelected: model.profile.careRecipient.relationship == option
                ) {
                    model.profile.careRecipient.relationship = option
                }
            }

            Text("Their name")
                .font(.headline)
                .padding(.top, 8)

            TextField("First name", text: $model.profile.careRecipient.fullName)
                .textFieldStyle(.roundedBorder)
                .padding(12)
                .background(Color("HomeFinderSurface"), in: RoundedRectangle(cornerRadius: 12))

            DatePicker(
                "Date of birth",
                selection: Binding(
                    get: { model.profile.careRecipient.dateOfBirth ?? Date() },
                    set: { model.profile.careRecipient.dateOfBirth = $0 }
                ),
                displayedComponents: .date
            )
            .padding()
            .background(Color("HomeFinderSurface"), in: RoundedRectangle(cornerRadius: 12))

            Text("Gender")
                .font(.headline)

            FlowLayout(spacing: 10) {
                ForEach([Gender.female, .male, .preferNotToSay], id: \.self) { option in
                    PillChip(
                        title: option.label,
                        isSelected: model.profile.careRecipient.gender == option
                    ) {
                        model.profile.careRecipient.gender = option
                    }
                }
            }
        }
    }
}

#Preview {
    NavigationStack {
        AboutThemView(model: HomeFinderModel(profile: UserProfileSample))
    }
}


