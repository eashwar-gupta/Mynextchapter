import SwiftUI

/// Airbnb-style sheet: pick one or more lists (or create a new one) for a home.
struct SaveToListSheet: View {
    @Bindable var model: HomeFinderModel
    let homeID: HomeID

    @Environment(\.dismiss) private var dismiss
    @State private var selectedListIDs: Set<UUID> = []
    @State private var isCreatingList = false
    @State private var newListName = ""

    private var home: Home? {
        model.home(for: homeID)
    }

    var body: some View {
        NavigationStack {
            List {
                if let home {
                    Section {
                        HStack(spacing: 12) {
                            HomeHeroImage(home: home, height: 56)
                                .frame(width: 72, height: 56)
                                .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))

                            VStack(alignment: .leading, spacing: 4) {
                                Text(home.name)
                                    .font(.subheadline.weight(.semibold))
                                    .foregroundStyle(Color("HomeFinderPrimaryText"))
                                    .lineLimit(2)
                                Text(home.address.suburbLine)
                                    .font(.caption)
                                    .foregroundStyle(Color("HomeFinderSecondaryText"))
                                    .lineLimit(1)
                            }
                        }
                        .listRowBackground(Color("HomeFinderSurface"))
                    }
                }

                Section {
                    Button {
                        newListName = ""
                        isCreatingList = true
                    } label: {
                        Label("Create new list", systemImage: "plus.circle.fill")
                            .font(.body.weight(.semibold))
                            .foregroundStyle(Color("HomeFinderAccent"))
                    }
                    .listRowBackground(Color("HomeFinderSurface"))

                    if model.library.lists.isEmpty {
                        Text("No lists yet. Create one to save this home.")
                            .font(.subheadline)
                            .foregroundStyle(Color("HomeFinderSecondaryText"))
                            .listRowBackground(Color("HomeFinderSurface"))
                    } else {
                        ForEach(model.library.lists) { list in
                            Button {
                                toggle(list.id)
                            } label: {
                                HStack(spacing: 12) {
                                    listThumbnail(list)
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(list.name)
                                            .font(.body.weight(.medium))
                                            .foregroundStyle(Color("HomeFinderPrimaryText"))
                                        Text("\(list.count) \(list.count == 1 ? "home" : "homes")")
                                            .font(.caption)
                                            .foregroundStyle(Color("HomeFinderSecondaryText"))
                                    }
                                    Spacer()
                                    Image(systemName: selectedListIDs.contains(list.id) ? "checkmark.circle.fill" : "circle")
                                        .foregroundStyle(
                                            selectedListIDs.contains(list.id)
                                                ? Color("HomeFinderAccent")
                                                : Color("HomeFinderSecondaryText")
                                        )
                                }
                            }
                            .listRowBackground(Color("HomeFinderSurface"))
                        }
                    }
                } header: {
                    Text("Save to")
                }
            }
            .scrollContentBackground(.hidden)
            .background(Color("HomeFinderPageBackground").ignoresSafeArea())
            .navigationTitle("Save home")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") {
                        model.setListMembership(homeID: homeID, listIDs: selectedListIDs)
                        dismiss()
                    }
                    .fontWeight(.semibold)
                }
            }
            .alert("Name your list", isPresented: $isCreatingList) {
                TextField("List name", text: $newListName)
                Button("Cancel", role: .cancel) {
                    newListName = ""
                }
                Button("Create") {
                    let list = model.createList(name: newListName, including: nil)
                    selectedListIDs.insert(list.id)
                    newListName = ""
                }
            } message: {
                Text("You can save this home to as many lists as you like.")
            }
            .onAppear {
                selectedListIDs = Set(model.listsContaining(homeID).map(\.id))
            }
        }
        .tint(Color("HomeFinderAccent"))
        .presentationDetents([.medium, .large])
        .presentationDragIndicator(.visible)
    }

    private func toggle(_ id: UUID) {
        if selectedListIDs.contains(id) {
            selectedListIDs.remove(id)
        } else {
            selectedListIDs.insert(id)
        }
    }

    @ViewBuilder
    private func listThumbnail(_ list: SavedHomeList) -> some View {
        if let firstID = list.homeIDs.first,
           let home = model.home(for: firstID) {
            HomeHeroImage(home: home, height: 44)
                .frame(width: 44, height: 44)
                .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
        } else {
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .fill(Color("HomeFinderAccentSoft"))
                .frame(width: 44, height: 44)
                .overlay {
                    Image(systemName: "heart.fill")
                        .foregroundStyle(Color("HomeFinderAccent"))
                }
        }
    }
}

#Preview {
    SaveToListSheet(
        model: HomeFinderModel(profile: UserProfileSample, library: UserLibrarySample),
        homeID: HomeID("ARCH-03300")
    )
}
