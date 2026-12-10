// Matching.swift
// Match % and reasons, computed from the answers vs the home's tags.
// Happy flow: Matcher.rank(HomeSamples, for: UserProfileSample.preferences)

import Foundation

struct MatchReason: Hashable, Sendable {
    enum Source: Hashable, Sendable {
        case careNeed(CareNeed), interest(InterestChip), custom(String), stayType(StayType)
    }
    let source: Source
    let text: String          // "Garden access for daily gardening"
    let matchedTags: [Tag]    // the home's tags that earned it
}

struct MatchResult: Identifiable, Hashable, Sendable {
    var id: HomeID { homeID }
    let homeID: HomeID
    let percent: Int                  // 0...100, the "95% match" badge
    let distanceKm: Double            // from SearchLocation, not column AO
    let starRating: StarRating        // copied from Home for sorting and the card
    let reasons: [MatchReason]        // "Why this home suits Anna"
    let missed: [MatchReason.Source]  // answers this home does not meet (scorable ones only)

    /// One-line summary on the 08 card, e.g. "Dementia Unit · 24/7 RN · Gardens".
    func cardSummary(home: Home, limit: Int = 3) -> String {
        let fromReasons = reasons.flatMap(\.matchedTags)
        let fallback = home.tags.filter { !$0.isOnEveryHome && $0.isStoredOnHome }.sorted { $0.rawValue < $1.rawValue }
        var seen = Set<Tag>(), picked: [Tag] = []
        for t in fromReasons + fallback where !seen.contains(t) { seen.insert(t); picked.append(t) }
        return picked.prefix(limit).map(\.label).joined(separator: " · ")
    }
    /// Chip on Saved homes (10), e.g. "Garden access".
    var primaryReason: String? { reasons.first?.text }
}

enum Matcher {
    /// Weights per answer type. Unscorable answers (Personal care, Medication,
    /// Family connection, timing) are left out of the denominator.
    static let careWeight = 3.0
    static let interestWeight = 1.0
    static let stayWeight = 2.0

    /// Homes inside the radius whose stay type matches, best first.
    static func rank(_ homes: [Home], for prefs: SearchPreferences) -> [MatchResult] {
        homes.compactMap { home -> MatchResult? in
            let km = home.coordinate.distanceKm(from: prefs.location.coordinate)
            guard prefs.radius.isUnlimited || km <= prefs.radius.km else { return nil }
            guard home.tags.contains(prefs.stayType.matchingTag) else { return nil }   // hard filter
            return score(home, prefs: prefs, distanceKm: km)
        }
        // Best match first, then higher star rating, then nearer.
        .sorted {
            ($0.percent, $0.starRating.rawValue, -$0.distanceKm) > ($1.percent, $1.starRating.rawValue, -$1.distanceKm)
        }
    }

    static func score(_ home: Home, prefs: SearchPreferences, distanceKm: Double) -> MatchResult {
        var earned = 0.0, possible = 0.0
        var reasons: [MatchReason] = [], missed: [MatchReason.Source] = []

        func check(_ source: MatchReason.Source, tags: Set<Tag>, weight: Double, text: String) {
            guard !tags.isEmpty else { return }          // cannot score
            possible += weight
            let hit = tags.intersection(home.tags)
            if hit.isEmpty { missed.append(source) }
            else {
                earned += weight
                reasons.append(.init(source: source, text: text, matchedTags: hit.sorted { $0.rawValue < $1.rawValue }))
            }
        }

        for need in CareNeed.allCases where prefs.careNeeds.contains(need) {
            check(.careNeed(need), tags: need.matchingTags, weight: careWeight, text: need.subtitle)
        }
        for chip in prefs.interests {
            check(.interest(chip), tags: chip.matchingTags, weight: interestWeight, text: chip.reasonText)
        }
        for c in prefs.customInterests {
            check(.custom(c.text), tags: c.matchingTags, weight: interestWeight, text: c.text)
        }
        // Stay type is already a hard filter, so it adds to both sides (always a hit).
        possible += stayWeight; earned += stayWeight

        let pct = possible == 0 ? 100 : Int((earned / possible * 100).rounded())
        return MatchResult(homeID: home.id, percent: pct, distanceKm: distanceKm, starRating: home.starRating, reasons: reasons, missed: missed)
    }
}
