// Questionnaire.swift
// Everything the person enters on screens 02-06. Editable later ("Change my answers"
// on 07, and the Edit answers screen from Profile).
// For the happy flow with no login, start from `UserProfileSample` in HappyFlowSamples.swift.

import Foundation

// MARK: 02 About them

/// The person the home is for ("Anna"). Screen copy uses `preferredName`.
struct CareRecipient: Hashable, Codable {
    var relationship: WhoFor?      // "This is for..."
    var fullName: String           // "Anna ..." on 02
    var dateOfBirth: Date?         // "12 March 1941"
    var gender: Gender?

    /// First word of the full name, used in "Where would Anna like to live?"
    var preferredName: String { fullName.split(separator: " ").first.map(String.init) ?? fullName }
}

enum WhoFor: String, CaseIterable, Codable {
    case myself, parent, partner
    /// Option labels on 02. `parent` = "Dad or Mum".
    var label: String {
        switch self {
        case .myself: return "Myself"
        case .parent: return "Dad or Mum"
        case .partner: return "Partner"
        }
    }
}

/// Options not confirmed from the design; adjust to match 02.
enum Gender: String, CaseIterable, Codable {
    case female, male, nonBinary, preferNotToSay
}

// MARK: 03 Location

struct SearchLocation: Hashable, Codable {
    var label: String               // "Camberwell VIC 3124" or "Current location"
    var postcode: String?           // "3124" when picked from suburb search
    var coordinate: Coordinate      // from MapKit search or Core Location
    var source: Source
    enum Source: String, Codable { case suburbSearch, currentLocation }
}

/// Draggable radius, 1 km to "50+ km". 50+ means no distance limit.
struct SearchRadius: Hashable, Codable {
    static let range: ClosedRange<Double> = 1...50
    var km: Double
    var isUnlimited: Bool { km >= Self.range.upperBound }
    var label: String { isUnlimited ? "50+ km" : "\(Int(km.rounded())) km" }
}

// MARK: 04 Care needs

enum CareNeed: String, CaseIterable, Codable {
    case personalCare, medication, memorySupport, mobility, nursingCare

    var title: String {
        switch self {
        case .personalCare: return "Personal care"
        case .medication: return "Medication"
        case .memorySupport: return "Memory support"
        case .mobility: return "Mobility"
        case .nursingCare: return "Nursing Care"
        }
    }
    var subtitle: String {
        switch self {
        case .personalCare: return "Showering and dressing"
        case .medication: return "Reminders and dosing"
        case .memorySupport: return "Dementia Unit"
        case .mobility: return "Walking and transfers"
        case .nursingCare: return "24/7 Registered Nurse"
        }
    }
    /// Existing tags that satisfy this need. Empty = every residential home provides it,
    /// so the answer is kept for the summary but never scores.
    var matchingTags: Set<Tag> {
        switch self {
        case .personalCare, .medication: return []
        case .memorySupport: return [.secureDementiaUnit]                       // 68 homes
        case .mobility: return [.wheelchairAccessible, .fullTransferSupport]    // 6 homes
        case .nursingCare: return [.registeredNurse24x7]                        // 64 homes
        }
    }
    var canScore: Bool { !matchingTags.isEmpty }
}

// MARK: 05 Interests

/// Chips on 05. Each maps to EXISTING tags only (no new tag types).
enum InterestChip: String, CaseIterable, Codable {
    case gardening, familyConnection, faithSupport, music, cafe, library,
         petTherapy, hairSalon, bowlingGreen, artsAndCrafts, outings

    var label: String {
        switch self {
        case .gardening: return "Gardening"
        case .familyConnection: return "Family connection"
        case .faithSupport: return "Faith support"
        case .music: return "Music"
        case .cafe: return "Cafe"
        case .library: return "Library"
        case .petTherapy: return "Pet therapy"
        case .hairSalon: return "Hair salon"
        case .bowlingGreen: return "Bowling green"
        case .artsAndCrafts: return "Arts & crafts"
        case .outings: return "Outings"
        }
    }

    /// Same table as data/questionnaire-tag-lookup.json.
    var matchingTags: Set<Tag> {
        switch self {
        case .gardening: return [.gardens, .communalVegetableGardens, .sensoryGarden, .courtyard]
        case .familyConnection: return []   // no tag in the data; kept as an answer, cannot score
        case .faithSupport: return Set(Tag.allCases.filter { $0.group == .faithBased }).union([.chapel])
        case .music: return [.musicTherapy]
        case .cafe: return [.cafe]
        case .library: return [.library]
        case .petTherapy: return [.petTherapy, .petFriendly]
        case .hairSalon: return [.hairSalon]
        case .bowlingGreen: return [.recreationalBowlingGreen]
        case .artsAndCrafts: return [.artsAndCrafts]
        case .outings: return [.organisedOutingsAndActivities, .communityBus]
        }
    }
    var canScore: Bool { !matchingTags.isEmpty }

    /// Line used in "Why this home suits Anna" when the chip hits.
    var reasonText: String {
        switch self {
        case .gardening: return "Garden access for daily gardening"
        case .familyConnection: return "Spaces for family visits"
        case .faithSupport: return "Faith support on site"
        case .music: return "Music therapy"
        case .cafe: return "On-site cafe"
        case .library: return "Library"
        case .petTherapy: return "Pets welcome"
        case .hairSalon: return "Hair salon"
        case .bowlingGreen: return "Bowling green"
        case .artsAndCrafts: return "Arts and crafts"
        case .outings: return "Regular outings"
        }
    }
}

/// "Add an interest" free text. Matched against tag labels at runtime; never creates a tag.
struct CustomInterest: Hashable, Codable {
    var text: String
    /// Tags whose label contains the typed text, e.g. "pool" -> the four pool tags.
    var matchingTags: Set<Tag> {
        let q = text.trimmingCharacters(in: .whitespaces).lowercased()
        guard q.count >= 3 else { return [] }
        return Set(Tag.allCases.filter { $0.isStoredOnHome && $0.label.lowercased().contains(q) })
    }
}

// MARK: 06 Timing & stay

/// Kept for the summary and future use. No availability feature, so it does not filter or score.
enum MoveTiming: String, CaseIterable, Codable {
    case asSoonAsPossible, withinThreeMonths, inThreeToSixMonths, justExploring
    var label: String {
        switch self {
        case .asSoonAsPossible: return "As soon as possible"
        case .withinThreeMonths: return "Within 3 months"
        case .inThreeToSixMonths: return "In 3-6 Months"
        case .justExploring: return "Just exploring"
        }
    }
}

enum StayType: String, CaseIterable, Codable {
    case permanent, respite, transition
    var label: String {
        switch self {
        case .permanent: return "Permanent"
        case .respite: return "Respite"
        case .transition: return "Transition"
        }
    }
    var matchingTag: Tag {
        switch self {
        case .permanent: return .permanentResidentialCare   // 368 of 368 homes
        case .respite: return .shortTermRespiteStay         // 235 homes
        case .transition: return .transitionCare            // 10 homes in the current 368
        }
    }
}

// MARK: All answers together

struct SearchPreferences: Hashable, Codable {
    var location: SearchLocation
    var radius: SearchRadius
    var careNeeds: Set<CareNeed>
    var otherCareNeed: String?          // "Something else" free text; shown, not scored
    var interests: [InterestChip]       // order kept: first picks show first on 07 and 08
    var customInterests: [CustomInterest]
    var timing: MoveTiming
    var stayType: StayType
    var updatedAt: Date
}

/// Who the home is for, plus the 03-06 answers.
/// There is no login in this model. Use `UserProfileSample` for the happy flow.
struct UserProfile: Codable {
    var careRecipient: CareRecipient
    var preferences: SearchPreferences
    var createdAt: Date

    /// Blank questionnaire state (no prefilled answers).
    static var empty: UserProfile {
        UserProfile(
            careRecipient: CareRecipient(
                relationship: nil,
                fullName: "",
                dateOfBirth: nil,
                gender: nil
            ),
            preferences: SearchPreferences(
                location: SearchLocation(
                    label: "",
                    postcode: nil,
                    coordinate: Coordinate(latitude: -37.8136, longitude: 144.9631),
                    source: .suburbSearch
                ),
                radius: SearchRadius(km: 10),
                careNeeds: [],
                otherCareNeed: nil,
                interests: [],
                customInterests: [],
                timing: .justExploring,
                stayType: .permanent,
                updatedAt: .now
            ),
            createdAt: .now
        )
    }
}
