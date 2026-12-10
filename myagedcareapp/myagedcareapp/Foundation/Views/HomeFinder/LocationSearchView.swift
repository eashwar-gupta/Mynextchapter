import SwiftUI
import MapKit
import CoreLocation

struct LocationSearchView: View {
    @Bindable var model: HomeFinderModel
    @State private var query = ""
    @State private var isLocating = false
    @State private var locationError: String?
    @State private var locationTask: Task<Void, Never>?
    @State private var mapPosition: MapCameraPosition = .automatic

    private var suggestions: [SuburbOption] {
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard trimmed.count >= 2 else { return [] }
        // Hide predictions once the typed text already matches the selected suburb.
        if trimmed.caseInsensitiveCompare(model.profile.preferences.location.label) == .orderedSame {
            return []
        }
        return SuburbOption.fromHomeSamples
            .filter {
                $0.label.localizedCaseInsensitiveContains(trimmed)
                    || $0.postcode.localizedCaseInsensitiveContains(trimmed)
            }
            .prefix(8)
            .map { $0 }
    }

    private func cameraPosition(
        for location: SearchLocation,
        radiusKm: Double
    ) -> MapCameraPosition {
        let delta = max(radiusKm / 40.0, 0.04)
        return .region(
            MKCoordinateRegion(
                center: location.coordinate.clCoordinate,
                span: MKCoordinateSpan(latitudeDelta: delta, longitudeDelta: delta)
            )
        )
    }

    var body: some View {
        QuestionnaireChrome(
            step: 2,
            title: "Where would \(model.preferredName) like to live?",
            buttonTitle: "Next"
        ) {
            model.path.append(.careNeeds)
        } content: {
            Text("Search suburb")
                .font(.headline)

            TextField("Suburb or postcode", text: $query)
                .textFieldStyle(.roundedBorder)
                .padding(12)
                .background(Color("HomeFinderSurface"), in: RoundedRectangle(cornerRadius: 12))

            if !suggestions.isEmpty {
                VStack(alignment: .leading, spacing: 0) {
                    ForEach(suggestions) { suburb in
                        Button {
                            select(suburb)
                        } label: {
                            HStack {
                                Image(systemName: "mappin.circle.fill")
                                    .foregroundStyle(Color("HomeFinderAccent"))
                                Text(suburb.label)
                                    .foregroundStyle(Color("HomeFinderPrimaryText"))
                                Spacer()
                            }
                            .padding(.horizontal, 14)
                            .padding(.vertical, 12)
                        }
                        .buttonStyle(.plain)

                        if suburb.id != suggestions.last?.id {
                            Divider()
                        }
                    }
                }
                .background(Color("HomeFinderSurface"), in: RoundedRectangle(cornerRadius: 12))
                .overlay(
                    RoundedRectangle(cornerRadius: 12)
                        .stroke(Color("HomeFinderBorder"))
                )
            } else if query.trimmingCharacters(in: .whitespacesAndNewlines).count >= 2 {
                Text("No matching suburbs")
                    .font(.caption)
                    .foregroundStyle(Color("HomeFinderSecondaryText"))
            }

            Button {
                useCurrentLocation()
            } label: {
                HStack(spacing: 10) {
                    if isLocating {
                        ProgressView()
                    } else {
                        Image(systemName: "location.fill")
                    }
                    Text(isLocating ? "Getting location…" : "Use my current location")
                }
            }
            .buttonStyle(SecondaryButtonStyle())
            .disabled(isLocating)

            if let locationError {
                Text(locationError)
                    .font(.caption)
                    .foregroundStyle(Color("HomeFinderDanger"))
            }

            Text(
                model.profile.preferences.location.label.isEmpty
                    ? "No suburb selected yet"
                    : "Selected: \(model.profile.preferences.location.label)"
            )
                .font(.subheadline)
                .foregroundStyle(Color("HomeFinderSecondaryText"))

            Text("Search radius: \(model.profile.preferences.radius.label)")
                .font(.headline)
                .padding(.top, 8)

            Slider(value: $model.profile.preferences.radius.km, in: SearchRadius.range, step: 1)
                .tint(Color("HomeFinderAccent"))
                .onChange(of: model.profile.preferences.radius.km) { _, km in
                    mapPosition = cameraPosition(
                        for: model.profile.preferences.location,
                        radiusKm: km
                    )
                }

            Map(position: $mapPosition, interactionModes: []) {
                MapCircle(
                    center: model.profile.preferences.location.coordinate.clCoordinate,
                    radius: model.profile.preferences.radius.isUnlimited
                        ? 50_000
                        : model.profile.preferences.radius.km * 1000
                )
                .foregroundStyle(Color("HomeFinderAccentFill"))
                .stroke(Color("HomeFinderAccent"), lineWidth: 2)

                if !model.profile.preferences.location.label.isEmpty {
                    Marker(
                        model.profile.preferences.location.label,
                        coordinate: model.profile.preferences.location.coordinate.clCoordinate
                    )
                }
            }
            .frame(height: 220)
            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
            .allowsHitTesting(false)
        }
        .onAppear {
            query = model.profile.preferences.location.label
            mapPosition = cameraPosition(
                for: model.profile.preferences.location,
                radiusKm: model.profile.preferences.radius.km
            )
        }
        .onDisappear {
            locationTask?.cancel()
        }
    }

    private func select(_ suburb: SuburbOption) {
        locationTask?.cancel()
        isLocating = false
        locationError = nil
        query = suburb.label
        let location = SearchLocation(
            label: suburb.label,
            postcode: suburb.postcode,
            coordinate: suburb.coordinate,
            source: .suburbSearch
        )
        model.profile.preferences.location = location
        mapPosition = cameraPosition(
            for: location,
            radiusKm: model.profile.preferences.radius.km
        )
    }

    private func useCurrentLocation() {
        locationTask?.cancel()
        locationTask = Task {
            isLocating = true
            locationError = nil
            defer { isLocating = false }

            do {
                for try await update in CLLocationUpdate.liveUpdates() {
                    if Task.isCancelled { return }

                    if update.authorizationDenied || update.authorizationDeniedGlobally {
                        locationError = "Location access is turned off. Enable it in Settings."
                        return
                    }
                    if update.authorizationRestricted {
                        locationError = "Location access is restricted on this device."
                        return
                    }
                    if update.locationUnavailable {
                        locationError = "Couldn't get your location. Try again."
                        return
                    }

                    if let location = update.location {
                        await applyCurrentLocation(location)
                        return
                    }
                }
            } catch {
                if !Task.isCancelled {
                    locationError = "Couldn't get your location. Try again."
                }
            }
        }
    }

    @MainActor
    private func applyCurrentLocation(_ location: CLLocation) async {
        var label = "Current location"
        var postcode: String?

        if let request = MKReverseGeocodingRequest(location: location) {
            do {
                let mapItems = try await request.mapItems
                if let mapItem = mapItems.first {
                    let representations = mapItem.addressRepresentations
                    let addressLine = representations?.fullAddress(includingRegion: false, singleLine: true)
                        ?? mapItem.address?.fullAddress
                    postcode = australianPostcode(in: addressLine)

                    let cityWithContext = representations?.cityWithContext
                    let city = representations?.cityName

                    switch (cityWithContext ?? city, postcode) {
                    case let (place?, postcode?):
                        label = "\(place) \(postcode)"
                    case let (place?, _):
                        label = place
                    default:
                        break
                    }
                }
            } catch {
                // Keep the fallback label if reverse geocoding fails.
            }
        }

        query = label
        let searchLocation = SearchLocation(
            label: label,
            postcode: postcode,
            coordinate: Coordinate(
                latitude: location.coordinate.latitude,
                longitude: location.coordinate.longitude
            ),
            source: .currentLocation
        )
        model.profile.preferences.location = searchLocation
        mapPosition = cameraPosition(
            for: searchLocation,
            radiusKm: model.profile.preferences.radius.km
        )
    }

    /// Australian postcodes are four digits; MapKit no longer exposes postalCode as a structured field.
    private func australianPostcode(in addressLine: String?) -> String? {
        guard let addressLine else { return nil }
        guard let match = addressLine.range(of: #"\b\d{4}\b"#, options: .regularExpression) else {
            return nil
        }
        return String(addressLine[match])
    }
}

#Preview {
    NavigationStack {
        LocationSearchView(model: HomeFinderModel(profile: UserProfileSample))
    }
}
