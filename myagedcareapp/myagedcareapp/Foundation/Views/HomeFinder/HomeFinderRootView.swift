import SwiftUI

struct HomeFinderRootView: View {
    @State private var model = HomeFinderModel()

    var body: some View {
        Group {
            if model.hasEnteredMain {
                mainTabs
            } else {
                onboardingFlow
            }
        }
        .tint(Color("HomeFinderAccent"))
    }

    private var onboardingFlow: some View {
        NavigationStack(path: $model.path) {
            WelcomeView(model: model)
                .navigationDestination(for: HomeFinderRoute.self) { route in
                    switch route {
                    case .aboutThem:
                        AboutThemView(model: model)
                    case .location:
                        LocationSearchView(model: model)
                    case .careNeeds:
                        CareNeedsView(model: model)
                    case .interests:
                        InterestsView(model: model)
                    case .typeOfStay:
                        TypeOfStayView(model: model)
                    case .resultsSummary:
                        ResultsSummaryView(model: model)
                    case .homeDetail(let id):
                        if let home = model.home(for: id) {
                            HomeDetailsView(model: model, home: home)
                        }
                    case .editAnswers:
                        EditAnswersView(model: model)
                    }
                }
        }
    }

    private var mainTabs: some View {
        TabView(selection: $model.selectedMainTab) {
            Tab("Search", systemImage: "magnifyingglass", value: HomeFinderModel.MainTab.recommended) {
                RecommendedHomesView(model: model)
            }

            Tab("Saved", systemImage: "heart", value: HomeFinderModel.MainTab.saved) {
                SavedHomesView(model: model)
            }

            Tab("Map", systemImage: "map", value: HomeFinderModel.MainTab.map) {
                HomesMapView(model: model)
            }

            Tab("Profile", systemImage: "person", value: HomeFinderModel.MainTab.profile) {
                ProfileView(model: model)
            }
        }
    }
}

#Preview {
    HomeFinderRootView()
}
