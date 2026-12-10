import SwiftUI
import MapKit

struct HomeDetailsView: View {
    @Bindable var model: HomeFinderModel
    let home: Home

    @Environment(\.openURL) private var openURL
    @State private var noteText = ""
    @State private var showLookAround = false
    @State private var mapPosition: MapCameraPosition
    @State private var showAllAmenities = false
    @State private var noteSaved = false
    @State private var showSaveToList = false
    @FocusState private var isNotesFocused: Bool

    init(model: HomeFinderModel, home: Home) {
        self.model = model
        self.home = home
        _mapPosition = State(initialValue: .region(
            MKCoordinateRegion(
                center: home.coordinate.clCoordinate,
                span: MKCoordinateSpan(latitudeDelta: 0.02, longitudeDelta: 0.02)
            )
        ))
    }

    private var match: MatchResult? { model.match(for: home.id) }

    private var careTags: [Tag] {
        home.tags(in: .typeOfStay) + home.tags(in: .careNeeds) + home.tags(in: .clinicalSupport)
    }

    private var amenityTags: [Tag] {
        (
            home.tags(in: .wellnessAndGrooming)
                + home.tags(in: .socialAndDining)
                + home.tags(in: .outdoorsAndHobbies)
                + home.tags(in: .programsAndConnection)
        )
        .filter { $0 != .chapel }
    }

    private var shareText: String {
        var lines = [home.name, home.address.fullLine, home.phone]
        if let provider = home.providerName {
            lines.insert(provider, at: 1)
        }
        return lines.joined(separator: "\n")
    }

    var body: some View {
        VStack(spacing: 0) {
            ScrollView {
                VStack(alignment: .leading, spacing: 24) {
                    gallery

                    headerBlock
                        .padding(.horizontal, 20)

                    if let about = home.about, !about.isEmpty {
                        detailSection(title: "About this home") {
                            Text(about)
                                .font(.body)
                                .foregroundStyle(Color("HomeFinderPrimaryText"))
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    }

                    if let match, !match.reasons.isEmpty {
                        detailSection(title: "Why this home suits \(model.preferredName)") {
                            checklist(match.reasons.map(\.text))
                        }
                    }

                    if !careTags.isEmpty {
                        detailSection(title: "Care & services") {
                            checklist(careTags.map(\.label))
                        }
                    }

                    if !amenityTags.isEmpty {
                        detailSection(title: "Amenities") {
                            amenityColumns(amenityTags.prefix(6).map(\.label))
                            if amenityTags.count > 6 {
                                Button("Show all \(amenityTags.count) amenities") {
                                    showAllAmenities = true
                                }
                                .buttonStyle(SecondaryButtonStyle())
                            }
                        }
                    }

                    detailSection(title: "Location") {
                        VStack(alignment: .leading, spacing: 12) {
                            locationMap
                                .frame(height: 220)
                                .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))

                            Button {
                                showLookAround = true
                            } label: {
                                Label("Look Around", systemImage: "binoculars.fill")
                            }
                            .buttonStyle(SecondaryButtonStyle())
                        }
                    }

                    detailSection(title: "My notes") {
                        VStack(alignment: .leading, spacing: 12) {
                            HStack {
                                Text("Notes are specific to this home.")
                                    .font(.caption)
                                    .foregroundStyle(Color("HomeFinderSecondaryText"))
                                Spacer()
                                if noteSaved {
                                    Label("Saved", systemImage: "checkmark.circle.fill")
                                        .font(.caption.weight(.semibold))
                                        .foregroundStyle(Color("HomeFinderAccent"))
                                        .transition(.opacity.combined(with: .scale))
                                }
                            }

                            TextEditor(text: $noteText)
                                .focused($isNotesFocused)
                                .frame(minHeight: 110)
                                .padding(12)
                                .scrollContentBackground(.hidden)
                                .background(Color("HomeFinderPageBackground"), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                                .overlay(
                                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                                        .stroke(Color("HomeFinderBorder"), lineWidth: 1)
                                )

                        }
                    }

                    Link(destination: home.website) {
                        Label("Visit website", systemImage: "safari")
                    }
                    .buttonStyle(SecondaryButtonStyle())
                    .padding(.horizontal, 20)
                    .padding(.bottom, 28)
                }
                .padding(.bottom, 88)
            }

            if !isNotesFocused {
                Button(home.phoneIsProviderLine ? "Call provider line" : "Call now") {
                    if let tel = home.telURL {
                        openURL(tel)
                    }
                }
                .buttonStyle(PrimaryButtonStyle())
                .padding()
                .background(.ultraThinMaterial)
                .transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
        .animation(.easeInOut(duration: 0.2), value: isNotesFocused)
        .background(Color("HomeFinderPageBackground").ignoresSafeArea())
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItemGroup(placement: .topBarTrailing) {
                ShareLink(item: shareText) {
                    Image(systemName: "square.and.arrow.up")
                }
                Button {
                    showSaveToList = true
                } label: {
                    Image(systemName: model.isSaved(home.id) ? "heart.fill" : "heart")
                        .foregroundStyle(
                            model.isSaved(home.id)
                                ? Color("HomeFinderDanger")
                                : Color("HomeFinderAccent")
                        )
                }
            }

            ToolbarItemGroup(placement: .keyboard) {
                Spacer()
                Button {
                    isNotesFocused = false
                } label: {
                    Image(systemName: "keyboard.chevron.compact.down")
                }
                .accessibilityLabel("Dismiss keyboard")
            }
        }
        .onAppear {
            noteText = model.note(for: home.id)?.text ?? ""
        }
        .onChange(of: noteText) { _, text in
            if text != model.note(for: home.id)?.text {
                model.saveNote(for: home.id, text: text)
                withAnimation(.easeInOut(duration: 0.2)) {
                    noteSaved = true
                }
            }
        }
        .sheet(isPresented: $showAllAmenities) {
            AmenitiesSheet(amenities: amenityTags)
        }
        .sheet(isPresented: $showSaveToList) {
            SaveToListSheet(model: model, homeID: home.id)
        }
        .sheet(isPresented: $showLookAround) {
            NavigationStack {
                LookAroundView(
                    coordinate: home.coordinate.clCoordinate,
                    homeName: home.name
                )
            }
        }
    }

    private var locationMap: some View {
        Map(position: $mapPosition, interactionModes: [.pan, .zoom]) {
            Marker(home.name, coordinate: home.coordinate.clCoordinate)
                .tint(Color("HomeFinderAccent"))
        }
        .mapStyle(.standard)
    }

    private var headerBlock: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .top, spacing: 12) {
                Text(home.name)
                    .font(.title.bold())
                    .foregroundStyle(Color("HomeFinderPrimaryText"))
                    .fixedSize(horizontal: false, vertical: true)

                Spacer(minLength: 8)

                if let match {
                    MatchBadge(percent: match.percent)
                }
            }

            Label(home.address.fullLine, systemImage: "mappin.and.ellipse")
                .font(.subheadline)
                .foregroundStyle(Color("HomeFinderSecondaryText"))
                .fixedSize(horizontal: false, vertical: true)

            if let match {
                StarDistanceLabel(stars: match.starRating, distanceKm: match.distanceKm)
            } else {
                Label(home.starRating.label, systemImage: "star.fill")
                    .font(.subheadline)
                    .foregroundStyle(Color("HomeFinderStar"))
            }

            Divider()
                .overlay(Color("HomeFinderBorder"))

            VStack(alignment: .leading, spacing: 8) {
                if let provider = home.providerName {
                    Label(provider, systemImage: "building.2")
                        .font(.subheadline)
                        .foregroundStyle(Color("HomeFinderSecondaryText"))
                }

                Label(
                    home.phone,
                    systemImage: home.phoneIsProviderLine ? "phone.arrow.up.right" : "phone.fill"
                )
                .font(.subheadline)
                .foregroundStyle(Color("HomeFinderSecondaryText"))
            }
        }
    }

    private var gallery: some View {
        TabView {
            if home.hasPhotos {
                ForEach(Array(home.galleryURLs().enumerated()), id: \.offset) { index, url in
                    ZStack(alignment: .bottomTrailing) {
                        GeometryReader { geometry in
                            Group {
                                if let image = BundledHomePhoto.image(at: url) {
                                    Image(uiImage: image)
                                        .resizable()
                                        .scaledToFill()
                                        .frame(width: geometry.size.width, height: geometry.size.height)
                                        .clipped()
                                } else {
                                    Color("HomeFinderAccentSoft")
                                        .overlay {
                                            Image(systemName: "house.fill")
                                                .font(.largeTitle)
                                                .foregroundStyle(Color("HomeFinderAccent"))
                                        }
                                }
                            }
                        }
                        .frame(height: 280)
                        .clipped()

                        Text("\(index + 1) / \(home.photoFileNames.count)")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(Color("HomeFinderPrimaryText"))
                            .padding(.horizontal, 10)
                            .padding(.vertical, 6)
                            .background(.ultraThinMaterial, in: Capsule())
                            .padding(16)
                    }
                }
            } else {
                HomeHeroImage(home: home, height: 280)
            }
        }
        .frame(height: 280)
        .tabViewStyle(.page(indexDisplayMode: .never))
    }

    private func detailSection<Content: View>(
        title: String,
        @ViewBuilder content: () -> Content
    ) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            Text(title)
                .font(.title3.bold())
                .foregroundStyle(Color("HomeFinderPrimaryText"))
            content()
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(18)
        .background(Color("HomeFinderSurface"), in: RoundedRectangle(cornerRadius: 20, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .stroke(Color("HomeFinderBorder"), lineWidth: 1)
        )
        .padding(.horizontal, 20)
    }

    private func checklist(_ items: [String]) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            ForEach(items, id: \.self) { item in
                tickRow(item)
            }
        }
    }

    private func amenityColumns(_ items: [String]) -> some View {
        let columns = [
            GridItem(.flexible(), spacing: 16, alignment: .topLeading),
            GridItem(.flexible(), spacing: 16, alignment: .topLeading),
        ]

        return LazyVGrid(columns: columns, alignment: .leading, spacing: 12) {
            ForEach(items, id: \.self) { item in
                tickRow(item)
            }
        }
    }

    private func tickRow(_ text: String) -> some View {
        HStack(alignment: .top, spacing: 8) {
            Image(systemName: "checkmark.circle.fill")
                .foregroundStyle(Color("HomeFinderAccent"))
            Text(text)
                .font(.subheadline)
                .foregroundStyle(Color("HomeFinderPrimaryText"))
                .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
        }
    }
}

struct LookAroundView: View {
    let coordinate: CLLocationCoordinate2D
    let homeName: String
    @Environment(\.dismiss) private var dismiss
    @State private var scene: MKLookAroundScene?

    var body: some View {
        Group {
            if let scene {
                LookAroundPreview(initialScene: scene)
                    .ignoresSafeArea()
            } else {
                ContentUnavailableView(
                    "Look Around unavailable",
                    systemImage: "binoculars",
                    description: Text("Apple Look Around isn’t available for this location.")
                )
            }
        }
        .navigationTitle(homeName)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .cancellationAction) {
                Button("Done") { dismiss() }
            }
        }
        .task {
            scene = try? await MKLookAroundSceneRequest(coordinate: coordinate).scene
        }
    }
}

private struct AmenitiesSheet: View {
    let amenities: [Tag]
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List {
                ForEach(amenities, id: \.self) { amenity in
                    Label(amenity.label, systemImage: "checkmark.circle.fill")
                        .foregroundStyle(Color("HomeFinderPrimaryText"))
                        .listRowBackground(Color("HomeFinderSurface"))
                }
            }
            .scrollContentBackground(.hidden)
            .background(Color("HomeFinderPageBackground"))
            .navigationTitle("Amenities")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
        .tint(Color("HomeFinderAccent"))
    }
}

#Preview("Home details") {
    NavigationStack {
        HomeDetailsView(
            model: HomeFinderModel(profile: UserProfileSample, library: UserLibrarySample),
            home: HomeSamples[0]
        )
    }
}
