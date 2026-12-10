import SwiftUI

struct WelcomeView: View {
    @Bindable var model: HomeFinderModel

    var body: some View {
        VStack(spacing: 0) {
            Spacer()

            Image("MascotSmile")
                .resizable()
                .scaledToFit()
                .frame(width: 140, height: 140)
                .padding(.bottom, 20)

            Text("Find My Next Home")
                .font(.largeTitle.bold())
                .multilineTextAlignment(.center)

            Text("Let’s find the right aged care home for your loved one together.")
                .font(.body)
                .foregroundStyle(Color("HomeFinderSecondaryText"))
                .multilineTextAlignment(.center)
                .padding(.top, 10)
                .padding(.horizontal, 28)

            VStack(alignment: .leading, spacing: 16) {
                featureRow(icon: "heart.text.square.fill", title: "Matched Care", detail: "Homes ranked according to your preferences")
                featureRow(icon: "star.fill", title: "Star rated", detail: "Official star ratings.")
                featureRow(icon: "mappin.and.ellipse", title: "Your Preferred Area", detail: "Choose where would you like to live")
            }
            .padding(.top, 36)
            .padding(.horizontal, 28)

            Spacer()

            Button("Get started") {
                model.profile = .empty
                model.library = UserLibrary()
                model.path.append(.aboutThem)
            }
            .buttonStyle(PrimaryButtonStyle())
            .padding(.horizontal)
            .padding(.bottom, 24)
        }
        .background(Color("HomeFinderPageBackground").ignoresSafeArea())
        .navigationBarBackButtonHidden(true)
    }

    private func featureRow(icon: String, title: String, detail: String) -> some View {
        HStack(spacing: 14) {
            Image(systemName: icon)
                .font(.title3)
                .foregroundStyle(Color("HomeFinderAccent"))
                .frame(width: 36, height: 36)
                .background(Color("HomeFinderAccentSoft"), in: RoundedRectangle(cornerRadius: 10))

            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.headline)
                Text(detail).font(.caption).foregroundStyle(Color("HomeFinderSecondaryText"))
            }
        }
    }
}

#Preview {
    NavigationStack {
        WelcomeView(model: HomeFinderModel())
    }
}
