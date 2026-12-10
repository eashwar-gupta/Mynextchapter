import SwiftUI

struct SavedHomesView: View {
    @Bindable var model: HomeFinderModel
    @State private var showCreateList = false
    @State private var newListName = ""
    @State private var listPendingRename: SavedHomeList?
    @State private var renameText = ""

    private let columns = [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)]

    var body: some View {
        NavigationStack {
            Group {
                if model.library.lists.isEmpty {
                    ContentUnavailableView(
                        "No saved lists yet",
                        systemImage: "heart",
                        description: Text("Tap the heart on a home to create a list, or start one here.")
                    )
                } else {
                    ScrollView {
                        LazyVGrid(columns: columns, spacing: 12) {
                            ForEach(model.library.lists) { list in
                                NavigationLink(value: list.id) {
                                    listCard(list)
                                }
                                .buttonStyle(.plain)
                                .contextMenu {
                                    Button("Rename") {
                                        listPendingRename = list
                                        renameText = list.name
                                    }
                                    Button("Delete", role: .destructive) {
                                        model.deleteList(list.id)
                                    }
                                }
                            }
                        }
                        .padding()
                    }
                }
            }
            .background(Color("HomeFinderPageBackground").ignoresSafeArea())
            .navigationTitle("Saved")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        newListName = ""
                        showCreateList = true
                    } label: {
                        Image(systemName: "plus")
                    }
                    .accessibilityLabel("Create list")
                }
            }
            .navigationDestination(for: UUID.self) { listID in
                if let list = model.library.list(id: listID) {
                    SavedHomeListDetailView(model: model, listID: list.id)
                }
            }
            .navigationDestination(for: HomeFinderRoute.self) { route in
                if case .homeDetail(let id) = route, let home = model.home(for: id) {
                    HomeDetailsView(model: model, home: home)
                }
            }
            .alert("Create a list", isPresented: $showCreateList) {
                TextField("List name", text: $newListName)
                Button("Cancel", role: .cancel) {}
                Button("Create") {
                    model.createList(name: newListName)
                }
            }
            .alert(
                "Rename list",
                isPresented: Binding(
                    get: { listPendingRename != nil },
                    set: { if !$0 { listPendingRename = nil } }
                )
            ) {
                TextField("List name", text: $renameText)
                Button("Cancel", role: .cancel) {
                    listPendingRename = nil
                }
                Button("Save") {
                    if let list = listPendingRename {
                        model.renameList(list.id, to: renameText)
                    }
                    listPendingRename = nil
                }
            }
        }
    }

    private func listCard(_ list: SavedHomeList) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            listCover(list)

            VStack(alignment: .leading, spacing: 4) {
                Text(list.name)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Color("HomeFinderPrimaryText"))
                    .lineLimit(2)
                    .multilineTextAlignment(.leading)
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                Text("\(list.count) \(list.count == 1 ? "home" : "homes")")
                    .font(.caption)
                    .foregroundStyle(Color("HomeFinderSecondaryText"))
                    .lineLimit(1)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            .padding(.horizontal, 10)
            .padding(.vertical, 10)
            .frame(height: 72)
        }
        .frame(maxWidth: .infinity)
        .frame(height: 192)
        .background(Color("HomeFinderSurface"), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        .shadow(color: Color("HomeFinderShadow"), radius: 6, y: 2)
    }

    private func listCover(_ list: SavedHomeList) -> some View {
        let homes = list.homeIDs.prefix(4).compactMap { model.home(for: $0) }

        return Group {
            if homes.isEmpty {
                Color("HomeFinderAccentSoft")
                    .overlay {
                        Image(systemName: "heart.fill")
                            .font(.title2)
                            .foregroundStyle(Color("HomeFinderAccent"))
                    }
            } else if homes.count == 1 {
                HomeHeroImage(home: homes[0], height: 120)
            } else {
                coverCollage(Array(homes))
            }
        }
        .frame(maxWidth: .infinity)
        .frame(height: 120)
        .clipped()
    }

    private func coverCollage(_ homes: [Home]) -> some View {
        VStack(spacing: 2) {
            HStack(spacing: 2) {
                coverTile(homes[safe: 0])
                coverTile(homes[safe: 1])
            }
            HStack(spacing: 2) {
                coverTile(homes[safe: 2])
                coverTile(homes[safe: 3])
            }
        }
    }

    @ViewBuilder
    private func coverTile(_ home: Home?) -> some View {
        Group {
            if let home {
                HomeHeroImage(home: home, height: 59)
            } else {
                Color("HomeFinderAccentSoft")
            }
        }
        .frame(maxWidth: .infinity)
        .frame(height: 59)
        .clipped()
    }
}

private extension Array {
    subscript(safe index: Int) -> Element? {
        indices.contains(index) ? self[index] : nil
    }
}

struct SavedHomeListDetailView: View {
    @Bindable var model: HomeFinderModel
    let listID: UUID

    @State private var saveToListHomeID: HomeID?

    private let columns = [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)]

    private var list: SavedHomeList? {
        model.library.list(id: listID)
    }

    var body: some View {
        Group {
            if let list {
                if list.homeIDs.isEmpty {
                    ContentUnavailableView(
                        "No homes in this list",
                        systemImage: "heart",
                        description: Text("Tap the heart on a home and choose “\(list.name)”.")
                    )
                } else {
                    ScrollView {
                        LazyVGrid(columns: columns, spacing: 12) {
                            ForEach(list.homeIDs, id: \.self) { homeID in
                                if let home = model.home(for: homeID),
                                   let match = model.match(for: homeID) {
                                    NavigationLink(value: HomeFinderRoute.homeDetail(home.id)) {
                                        VStack(alignment: .leading, spacing: 0) {
                                            ZStack(alignment: .topTrailing) {
                                                HomeHeroImage(home: home, height: 110)
                                                    .frame(maxWidth: .infinity)
                                                    .clipped()
                                                MatchBadge(percent: match.percent)
                                                    .padding(8)
                                            }
                                            .frame(maxWidth: .infinity)
                                            .frame(height: 110)
                                            .clipped()

                                            VStack(alignment: .leading, spacing: 4) {
                                                Text(home.name)
                                                    .font(.subheadline.weight(.semibold))
                                                    .lineLimit(2)
                                                    .multilineTextAlignment(.leading)
                                                    .foregroundStyle(Color("HomeFinderPrimaryText"))
                                                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                                                Text(match.primaryReason ?? " ")
                                                    .font(.caption2)
                                                    .foregroundStyle(Color("HomeFinderAccent"))
                                                    .lineLimit(1)
                                                    .opacity(match.primaryReason == nil ? 0 : 1)
                                            }
                                            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                                            .padding(.horizontal, 10)
                                            .padding(.vertical, 10)
                                            .frame(height: 72)
                                        }
                                        .frame(maxWidth: .infinity)
                                        .frame(height: 182)
                                        .background(Color("HomeFinderSurface"), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                                        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                                        .shadow(color: Color("HomeFinderShadow"), radius: 6, y: 2)
                                    }
                                    .buttonStyle(.plain)
                                    .contextMenu {
                                        Button("Save to…") {
                                            saveToListHomeID = home.id
                                        }
                                        Button("Remove from list", role: .destructive) {
                                            model.remove(home.id, from: listID)
                                        }
                                    }
                                }
                            }
                        }
                        .padding()
                    }
                }
            } else {
                ContentUnavailableView(
                    "List unavailable",
                    systemImage: "heart.slash",
                    description: Text("This list may have been deleted.")
                )
            }
        }
        .background(Color("HomeFinderPageBackground").ignoresSafeArea())
        .navigationTitle(list?.name ?? "List")
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: Binding(
            get: { saveToListHomeID != nil },
            set: { if !$0 { saveToListHomeID = nil } }
        )) {
            if let homeID = saveToListHomeID {
                SaveToListSheet(model: model, homeID: homeID)
            }
        }
    }
}

#Preview {
    SavedHomesView(
        model: HomeFinderModel(profile: UserProfileSample, library: UserLibrarySample)
    )
}
