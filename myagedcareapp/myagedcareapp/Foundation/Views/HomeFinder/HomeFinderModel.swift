import Foundation
import Observation

enum HomeFinderRoute: Hashable, Codable {
    case aboutThem
    case location
    case careNeeds
    case interests
    case typeOfStay
    case resultsSummary
    case homeDetail(HomeID)
    case editAnswers
}

/// One suburb option derived from `HomeSamples` addresses (not Figma mock places).
struct SuburbOption: Identifiable, Hashable {
    var id: String { "\(postcode)-\(label)" }
    let label: String
    let postcode: String
    let coordinate: Coordinate

    /// Unique suburbs/postcodes from the real 368 homes.
    static let fromHomeSamples: [SuburbOption] = {
        var seen = Set<String>()
        var options: [SuburbOption] = []

        for home in HomeStore.all {
            let key = home.address.postcode
            guard seen.insert(key).inserted else { continue }
            options.append(
                SuburbOption(
                    label: home.address.suburbLine,
                    postcode: home.address.postcode,
                    coordinate: home.coordinate
                )
            )
        }

        return options.sorted { $0.label.localizedCaseInsensitiveCompare($1.label) == .orderedAscending }
    }()
}

@Observable
final class HomeFinderModel {
    var profile: UserProfile { didSet { saveState() } }
    var library: UserLibrary { didSet { saveState() } }
    var path: [HomeFinderRoute] = [] { didSet { saveState() } }
    var hasEnteredMain: Bool = false { didSet { saveState() } }
    var selectedMainTab: MainTab = .recommended { didSet { saveState() } }

    var inactiveFilters: Set<String> = [] { didSet { saveState() } }

    private let persistsState: Bool
    private static let storageKey = "homeFinderState"

    private struct StoredState: Codable {
        var profile: UserProfile
        var library: UserLibrary
        var path: [HomeFinderRoute]
        var hasEnteredMain: Bool
        var selectedMainTab: MainTab
        var inactiveFilters: Set<String>?
    }

    enum MainTab: String, Hashable, Codable {
        case recommended, saved, map, profile
    }

    init(
        profile: UserProfile? = nil,
        library: UserLibrary? = nil
    ) {
        persistsState = profile == nil && library == nil
        let data = persistsState ? UserDefaults.standard.data(forKey: Self.storageKey) : nil
        let stored = data.flatMap { try? JSONDecoder().decode(StoredState.self, from: $0) }
        self.profile = profile ?? stored?.profile ?? .empty
        self.library = library ?? stored?.library ?? UserLibrary()
        self.path = stored?.path ?? []
        self.hasEnteredMain = stored?.hasEnteredMain ?? false
        self.selectedMainTab = stored?.selectedMainTab ?? .recommended
        self.inactiveFilters = stored?.inactiveFilters ?? []
    }

    private func saveState() {
        guard persistsState else { return }
        let state = StoredState(
            profile: profile,
            library: library,
            path: path,
            hasEnteredMain: hasEnteredMain,
            selectedMainTab: selectedMainTab,
            inactiveFilters: inactiveFilters
        )
        if let data = try? JSONEncoder().encode(state) {
            UserDefaults.standard.set(data, forKey: Self.storageKey)
        }
    }

    var preferredName: String {
        let name = profile.careRecipient.preferredName
        return name.isEmpty ? "they" : name
    }

    /// Live ranking of `HomeSamples` for the current answers (same as `RecommendedHomeSamples` when preferences match the sample).
    var matchingPreferences: SearchPreferences {
        var preferences = profile.preferences
        preferences.careNeeds = preferences.careNeeds.filter { !inactiveFilters.contains("care:" + $0.rawValue) }
        preferences.interests.removeAll { inactiveFilters.contains("interest:" + $0.rawValue) }
        preferences.customInterests.removeAll { inactiveFilters.contains("custom:" + $0.text) }
        return preferences
    }

    func toggleFilter(_ key: String) {
        if inactiveFilters.contains(key) { inactiveFilters.remove(key) }
        else { inactiveFilters.insert(key) }
    }

    var matches: [MatchResult] {
        Matcher.rank(HomeStore.all, for: matchingPreferences)
    }

    func home(for id: HomeID) -> Home? {
        HomeStore.all.first { $0.id == id }
    }

    func match(for id: HomeID) -> MatchResult? {
        if let ranked = matches.first(where: { $0.homeID == id }) {
            return ranked
        }
        guard let home = home(for: id) else { return nil }
        let km = home.coordinate.distanceKm(from: profile.preferences.location.coordinate)
        return Matcher.score(home, prefs: matchingPreferences, distanceKm: km)
    }

    func isSaved(_ id: HomeID) -> Bool {
        library.isSaved(id)
    }

    func listsContaining(_ id: HomeID) -> [SavedHomeList] {
        library.listsContaining(id)
    }

    /// Reassign so @Observable always publishes library changes to map pins.
    private func updateLibrary(_ mutate: (inout UserLibrary) -> Void) {
        var updated = library
        mutate(&updated)
        library = updated
    }

    func setListMembership(homeID: HomeID, listIDs: Set<UUID>) {
        updateLibrary { $0.setMembership(homeID: homeID, in: listIDs) }
    }

    @discardableResult
    func createList(name: String, including homeID: HomeID? = nil) -> SavedHomeList {
        var created: SavedHomeList!
        updateLibrary { created = $0.createList(name: name, including: homeID) }
        return created
    }

    func renameList(_ id: UUID, to name: String) {
        updateLibrary { $0.renameList(id, to: name) }
    }

    func deleteList(_ id: UUID) {
        updateLibrary { $0.deleteList(id) }
    }

    func remove(_ homeID: HomeID, from listID: UUID) {
        updateLibrary { $0.remove(homeID, from: listID) }
    }

    func note(for id: HomeID) -> HomeNote? {
        library.notes[id]
    }

    func saveNote(for id: HomeID, text: String) {
        updateLibrary {
            $0.notes[id] = HomeNote(homeID: id, text: text, updatedAt: .now)
        }
    }

    func goToMain() {
        hasEnteredMain = true
        path.removeAll()
        selectedMainTab = .recommended
    }

    func restartQuestionnaire() {
        profile = .empty
        inactiveFilters = []
        hasEnteredMain = false
        path = [.aboutThem]
    }
}
