// HappyFlowSamples.swift
// Static samples for the happy flow. There is no login, account, or password model.
// After Welcome, the app can skip the questions and show results from
// `UserProfileSample` + `HomeSamples`, or still walk through 02–06 starting
// from this already-filled profile.

import Foundation

private enum SampleDates {
    static let today: Date = {
        var c = DateComponents()
        c.calendar = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(identifier: "Australia/Melbourne")
        c.year = 2026; c.month = 12; c.day = 2
        c.hour = 11; c.minute = 0
        return c.date!
    }()

    /// "12 March 1941" on screen 02.
    static let annaDateOfBirth: Date = {
        var c = DateComponents()
        c.calendar = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(identifier: "Australia/Melbourne")
        c.year = 1941; c.month = 3; c.day = 12
        return c.date!
    }()
}

/// Care recipient Anna, with screens 03–06 already answered (Camberwell, 5 km,
/// personal care + medication + memory support, gardening + family + faith,
/// permanent stay, in 3–6 months). Matches the Figma happy-path copy.
let UserProfileSample = UserProfile(
    careRecipient: CareRecipient(
        relationship: .parent,          // "Dad or Mum"
        fullName: "Anna",
        dateOfBirth: SampleDates.annaDateOfBirth,
        gender: .female
    ),
    preferences: SearchPreferences(
        location: SearchLocation(
            label: "Camberwell VIC 3124",
            postcode: "3124",
            coordinate: Coordinate(latitude: -37.8318, longitude: 145.0570),
            source: .suburbSearch
        ),
        radius: SearchRadius(km: 5),
        careNeeds: [.personalCare, .medication, .memorySupport],
        otherCareNeed: nil,
        interests: [.gardening, .familyConnection, .faithSupport],
        customInterests: [],
        timing: .inThreeToSixMonths,
        stayType: .permanent,
        updatedAt: SampleDates.today
    ),
    createdAt: SampleDates.today
)

/// Two lists and a note, so screen 10 is not empty in the happy flow.
let UserLibrarySample = UserLibrary(
    lists: [
        SavedHomeList(
            id: UUID(uuidString: "A1111111-1111-1111-1111-111111111111")!,
            name: "Near Mum",
            homeIDs: [HomeID("ARCH-03300"), HomeID("ARCH-04502")],
            createdAt: SampleDates.today,
            updatedAt: SampleDates.today
        ),
        SavedHomeList(
            id: UUID(uuidString: "A2222222-2222-2222-2222-222222222222")!,
            name: "To visit",
            homeIDs: [HomeID("ARCH-03300")],
            createdAt: SampleDates.today,
            updatedAt: SampleDates.today
        ),
    ],
    notes: [
        HomeID("ARCH-03300"): HomeNote(
            homeID: HomeID("ARCH-03300"),
            text: "Anna liked the gardens and the chapel.",
            updatedAt: SampleDates.today
        )
    ]
)

/// Recommended homes for the happy flow: `UserProfileSample` answers ranked against `HomeSamples`.
var RecommendedHomeSamples: [MatchResult] {
    Matcher.rank(HomeSamples, for: UserProfileSample.preferences)
}
