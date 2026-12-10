import SwiftUI
import MapKit

struct HomesMapView: View {
    @Bindable var model: HomeFinderModel
    @State private var selectedHomeID: HomeID?
    @State private var saveToListHomeID: HomeID?
    @State private var position: MapCameraPosition

    init(model: HomeFinderModel) {
        self.model = model
        let center = model.profile.preferences.location.coordinate.clCoordinate
        let km = model.profile.preferences.radius.km
        let delta = max(km / 35.0, 0.05)
        _position = State(initialValue: .region(
            MKCoordinateRegion(
                center: center,
                span: MKCoordinateSpan(latitudeDelta: delta, longitudeDelta: delta)
            )
        ))
    }

    private var selectedHome: Home? {
        guard let selectedHomeID else { return nil }
        return model.home(for: selectedHomeID)
    }

    /// Include save state in identity so MapKit recreates pins when hearts change.
    private var pins: [MapHomePin] {
        HomeStore.all.map { home in
            let isSaved = model.isSaved(home.id)
            return MapHomePin(
                id: "\(home.id.rawValue)-\(isSaved ? "saved" : "all")",
                homeID: home.id,
                name: home.name,
                coordinate: home.coordinate.clCoordinate,
                isSaved: isSaved
            )
        }
    }

    var body: some View {
        NavigationStack {
            ZStack(alignment: .bottom) {
                Map(position: $position, selection: $selectedHomeID) {
                    MapCircle(
                        center: model.profile.preferences.location.coordinate.clCoordinate,
                        radius: model.profile.preferences.radius.isUnlimited
                            ? 50_000
                            : model.profile.preferences.radius.km * 1000
                    )
                    .foregroundStyle(Color("HomeFinderAccentFill"))
                    .stroke(Color("HomeFinderAccent"), lineWidth: 2)

                    ForEach(pins) { pin in
                        Annotation(pin.name, coordinate: pin.coordinate, anchor: .bottom) {
                            MapPinView(isSaved: pin.isSaved)
                        }
                        .tag(pin.homeID)
                    }
                }
                .mapStyle(.standard)
                .ignoresSafeArea(edges: .top)

                if let home = selectedHome, let match = model.match(for: home.id) {
                    NavigationLink(value: HomeFinderRoute.homeDetail(home.id)) {
                        HomeCardView(
                            home: home,
                            match: match,
                            isSaved: model.isSaved(home.id),
                            onToggleSave: { saveToListHomeID = home.id }
                        )
                    }
                    .buttonStyle(.plain)
                    .padding()
                }
            }
            .navigationTitle("Map")
            .navigationBarTitleDisplayMode(.inline)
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
}

private struct MapPinView: View {
    let isSaved: Bool

    var body: some View {
        Image(systemName: "house.fill")
            .font(.system(size: isSaved ? 21 : 16, weight: .semibold))
            .foregroundStyle(isSaved ? Color("HomeFinderAccent") : Color("HomeFinderPrimaryText"))
            .frame(width: 30, height: 30)
            .modifier(MapPinGlass())
            .contentShape(Circle())
    }
}

private struct MapPinGlass: ViewModifier {
    @ViewBuilder
    func body(content: Content) -> some View {
        if #available(iOS 26.0, *) {
            content.glassEffect(.regular, in: Circle())
        } else {
            content.background(.regularMaterial, in: Circle())
        }
    }
}

private struct MapHomePin: Identifiable {
    let id: String
    let homeID: HomeID
    let name: String
    let coordinate: CLLocationCoordinate2D
    let isSaved: Bool
}

#Preview {
    HomesMapView(
        model: HomeFinderModel(profile: UserProfileSample, library: UserLibrarySample)
    )
}
