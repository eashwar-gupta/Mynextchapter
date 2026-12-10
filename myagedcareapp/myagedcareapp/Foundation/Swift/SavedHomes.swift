// SavedHomes.swift
// Screen 10 (Saved homes) and "My notes" on 09. Stored on device.
// Airbnb-style wishlists: a home can belong to many named lists.

import Foundation

/// One named collection of saved homes (e.g. "Near Mum", "To visit").
struct SavedHomeList: Hashable, Identifiable, Codable {
    var id: UUID
    var name: String
    /// Newest first.
    var homeIDs: [HomeID]
    var createdAt: Date
    var updatedAt: Date

    var count: Int { homeIDs.count }

    func contains(_ homeID: HomeID) -> Bool {
        homeIDs.contains(homeID)
    }
}

/// Legacy flat save used before lists. Kept only for decoding migration.
struct SavedHome: Hashable, Identifiable, Codable {
    var id: HomeID { homeID }
    let homeID: HomeID
    let savedAt: Date
}

/// "Notes are specific to this home." One note per home, kept even if the home is unsaved.
struct HomeNote: Hashable, Identifiable, Codable {
    var id: HomeID { homeID }
    let homeID: HomeID
    var text: String
    var updatedAt: Date
}

/// Saved home lists and notes. For the happy flow, start from `UserLibrarySample`.
struct UserLibrary: Codable {
    var lists: [SavedHomeList] = []
    var notes: [HomeID: HomeNote] = [:]

    /// Flat membership across every list. Heart is filled when this is true.
    func isSaved(_ id: HomeID) -> Bool {
        lists.contains { $0.contains(id) }
    }

    func listsContaining(_ id: HomeID) -> [SavedHomeList] {
        lists.filter { $0.contains(id) }
    }

    func list(id: UUID) -> SavedHomeList? {
        lists.first { $0.id == id }
    }

    /// Replaces which lists contain `homeID`. Empty set removes the home from every list.
    mutating func setMembership(homeID: HomeID, in listIDs: Set<UUID>, now: Date = .now) {
        for index in lists.indices {
            let shouldContain = listIDs.contains(lists[index].id)
            let currentlyContains = lists[index].contains(homeID)

            if shouldContain && !currentlyContains {
                lists[index].homeIDs.insert(homeID, at: 0)
                lists[index].updatedAt = now
            } else if !shouldContain && currentlyContains {
                lists[index].homeIDs.removeAll { $0 == homeID }
                lists[index].updatedAt = now
            }
        }
    }

    @discardableResult
    mutating func createList(name: String, including homeID: HomeID? = nil, now: Date = .now) -> SavedHomeList {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        let list = SavedHomeList(
            id: UUID(),
            name: trimmed.isEmpty ? "Untitled list" : trimmed,
            homeIDs: homeID.map { [$0] } ?? [],
            createdAt: now,
            updatedAt: now
        )
        lists.insert(list, at: 0)
        return list
    }

    mutating func renameList(_ id: UUID, to name: String, now: Date = .now) {
        guard let index = lists.firstIndex(where: { $0.id == id }) else { return }
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        lists[index].name = trimmed
        lists[index].updatedAt = now
    }

    mutating func deleteList(_ id: UUID) {
        lists.removeAll { $0.id == id }
    }

    mutating func remove(_ homeID: HomeID, from listID: UUID, now: Date = .now) {
        guard let index = lists.firstIndex(where: { $0.id == listID }) else { return }
        lists[index].homeIDs.removeAll { $0 == homeID }
        lists[index].updatedAt = now
    }

    // MARK: Codable migration from pre-list `saved` array

    private enum CodingKeys: String, CodingKey {
        case lists, notes, saved
    }

    init(lists: [SavedHomeList] = [], notes: [HomeID: HomeNote] = [:]) {
        self.lists = lists
        self.notes = notes
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        notes = try container.decodeIfPresent([HomeID: HomeNote].self, forKey: .notes) ?? [:]

        if let decodedLists = try container.decodeIfPresent([SavedHomeList].self, forKey: .lists),
           !decodedLists.isEmpty {
            lists = decodedLists
        } else if let legacy = try container.decodeIfPresent([SavedHome].self, forKey: .saved),
                  !legacy.isEmpty {
            let now = Date()
            lists = [
                SavedHomeList(
                    id: UUID(),
                    name: "Saved homes",
                    homeIDs: legacy.map(\.homeID),
                    createdAt: legacy.last?.savedAt ?? now,
                    updatedAt: legacy.first?.savedAt ?? now
                )
            ]
        } else {
            lists = try container.decodeIfPresent([SavedHomeList].self, forKey: .lists) ?? []
        }
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(lists, forKey: .lists)
        try container.encode(notes, forKey: .notes)
    }
}
