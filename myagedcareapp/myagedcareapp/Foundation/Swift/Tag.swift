// Tag.swift
// All 74 tags from Excel column L. rawValue is the exact Excel string.
// The app uses this enum plus `HomeSamples`; it does not decode tags from JSON at runtime.

import Foundation

enum TagGroup: String, Codable, CaseIterable, Sendable {
    case typeOfStay
    case careNeeds
    case clinicalSupport
    case roomType
    case funding
    case wellnessAndGrooming
    case socialAndDining
    case outdoorsAndHobbies
    case programsAndConnection
    case languages
    case communities
    case faithBased
    case starRating
    case compliance

    var title: String {
        switch self {
        case .typeOfStay: return "Type of stay"
        case .careNeeds: return "Care needs"
        case .clinicalSupport: return "Clinical support"
        case .roomType: return "Room type"
        case .funding: return "Funding"
        case .wellnessAndGrooming: return "Wellness and grooming"
        case .socialAndDining: return "Social and dining"
        case .outdoorsAndHobbies: return "Outdoors and hobbies"
        case .programsAndConnection: return "Programs and connection"
        case .languages: return "Languages"
        case .communities: return "Communities"
        case .faithBased: return "Faith-based"
        case .starRating: return "Star rating"
        case .compliance: return "Compliance"
        }
    }
}

enum Tag: String, Codable, CaseIterable, Hashable, Sendable {
    // Type of stay
    case permanentResidentialCare = "Permanent residential care"   // 368 of 368 homes
    case shortTermRespiteStay = "Short-term respite stay"   // 235 of 368 homes
    case transitionCare = "Transition care"   // 10 of 368 homes
    // Care needs
    case secureDementiaUnit = "Dementia Unit"   // 68 of 368 homes
    case wheelchairAccessible = "Wheelchair accessible"   // 5 of 368 homes
    case fullTransferSupport = "Full transfer support"   // 1 of 368 homes
    // Clinical support
    case palliativeEndOfLifeCare = "Palliative / end-of-life care"   // 264 of 368 homes
    case registeredNurse24x7 = "24/7 Registered Nurse"   // 64 of 368 homes
    case woundOrPressureCare = "Wound or pressure care"   // 6 of 368 homes
    // Room type
    case singleRoomPrivateEnsuite = "Single room with private ensuite"   // 199 of 368 homes
    case coupleCompanionSuite = "Couple / companion suite"   // 64 of 368 homes
    case sharedRoom = "Shared room"   // 28 of 368 homes
    case singleRoomSharedBathroom = "Single room with shared bathroom"   // 15 of 368 homes
    // Funding
    case governmentFunded = "Government-funded"   // 368 of 368 homes
    case selfFundedPrivate = "Self-funded / private"   // 4 of 368 homes
    // Wellness and grooming
    case hairSalon = "Hair salon"   // 225 of 368 homes
    case physiotherapy = "Physiotherapy"   // 100 of 368 homes
    case beautyClinic = "Beauty Clinic"   // 79 of 368 homes
    case gym = "Gym"   // 38 of 368 homes
    case musicTherapy = "Music therapy"   // 12 of 368 homes
    case indoorSpaPool = "Indoor spa pool"   // 8 of 368 homes
    case indoorSwimmingPool = "Indoor swimming pool"   // 7 of 368 homes
    case swimmingPool = "Swimming pool"   // 2 of 368 homes
    case hydrotherapyPool = "Hydrotherapy pool"   // 1 of 368 homes
    // Social and dining
    case cafe = "Cafe"   // 128 of 368 homes
    case residentLounge = "Resident lounge"   // 106 of 368 homes
    case privateDiningRoom = "Private dining room"   // 104 of 368 homes
    case barbecueFacilities = "Barbecue facilities"   // 89 of 368 homes
    case movieTheatre = "Movie theatre"   // 34 of 368 homes
    case billiards = "Billiards"   // 26 of 368 homes
    case onSiteShop = "On-site shop"   // 13 of 368 homes
    case residentBar = "Resident bar"   // 2 of 368 homes
    // Outdoors and hobbies
    case courtyard = "Courtyard"   // 187 of 368 homes
    case gardens = "Gardens"   // 144 of 368 homes
    case library = "Library"   // 142 of 368 homes
    case chapel = "Chapel"   // 85 of 368 homes
    case artsAndCrafts = "Arts and crafts"   // 87 of 368 homes
    case activityRooms = "Activity rooms"   // 48 of 368 homes
    case communalVegetableGardens = "Communal vegetable gardens"   // 21 of 368 homes
    case recreationalBowlingGreen = "Recreational bowling green"   // 18 of 368 homes
    case mensShed = "Men's shed"   // 15 of 368 homes
    case sensoryGarden = "Sensory garden"   // 13 of 368 homes
    case rooftopTerrace = "Rooftop terrace"   // 7 of 368 homes
    case residentWorkshop = "Resident workshop"   // 7 of 368 homes
    case terraceGreen = "Terrace green"   // 1 of 368 homes
    // Programs and connection
    case lifestyleProgram = "Lifestyle program"   // 214 of 368 homes
    case organisedOutingsAndActivities = "Organised outings and activities"   // 150 of 368 homes
    case petFriendly = "Pet friendly"   // 65 of 368 homes
    case petTherapy = "Pet therapy"   // 28 of 368 homes
    case communityBus = "Community bus"   // 11 of 368 homes
    case digitalCommunicationsPlatform = "Digital communications platform"   // 7 of 368 homes
    // Languages
    case languageMandarinCantonese = "Language: Mandarin / Cantonese"   // 2 of 368 homes
    case languageVietnamese = "Language: Vietnamese"   // 1 of 368 homes
    case languageAuslan = "Language: Auslan"   // 0 of 368 homes
    // Communities
    case lgbtiInclusive = "LGBTI-inclusive"   // 19 of 368 homes
    case veterans = "Veterans"   // 14 of 368 homes
    case cald = "CALD"   // 3 of 368 homes
    case aboriginalAndTorresStraitIslander = "Aboriginal and Torres Strait Islander"   // 0 of 368 homes
    // Faith-based
    case faithCatholic = "Faith-based (Catholic)"   // 51 of 368 homes
    case faithUnspecified = "Faith-based"   // 8 of 368 homes
    case faithBaptist = "Faith-based (Baptist)"   // 13 of 368 homes
    case faithUniting = "Faith-based (Uniting)"   // 12 of 368 homes
    case faithAnglican = "Faith-based (Anglican)"   // 9 of 368 homes
    case faithJewish = "Faith-based (Jewish)"   // 3 of 368 homes
    case faithChristian = "Faith-based (Christian)"   // 3 of 368 homes
    case faithSeventhDayAdventist = "Faith-based (Seventh-day Adventist)"   // 0 of 368 homes
    case faithSalvationArmy = "Faith-based (Salvation Army)"   // 0 of 368 homes
    case faithIslamic = "Faith-based (Islamic)"   // 0 of 368 homes
    case faithPresbyterian = "Faith-based (Presbyterian)"   // 1 of 368 homes
    // Star rating
    case stars5 = "5 Stars"   // 9 of 368 homes
    case stars4 = "4 Stars"   // 234 of 368 homes
    case stars3 = "3 Stars"   // 124 of 368 homes
    case stars2 = "2 Stars"   // 1 of 368 homes
    // Compliance
    case noCurrentComplianceNotices = "No current compliance notices"   // 368 of 368 homes

    var group: TagGroup {
        switch self {
        case .permanentResidentialCare, .shortTermRespiteStay, .transitionCare:
            return .typeOfStay
        case .secureDementiaUnit, .wheelchairAccessible, .fullTransferSupport:
            return .careNeeds
        case .palliativeEndOfLifeCare, .registeredNurse24x7, .woundOrPressureCare:
            return .clinicalSupport
        case .singleRoomPrivateEnsuite, .coupleCompanionSuite, .sharedRoom, .singleRoomSharedBathroom:
            return .roomType
        case .governmentFunded, .selfFundedPrivate:
            return .funding
        case .hairSalon, .physiotherapy, .beautyClinic, .gym, .musicTherapy, .indoorSpaPool, .indoorSwimmingPool, .swimmingPool, .hydrotherapyPool:
            return .wellnessAndGrooming
        case .cafe, .residentLounge, .privateDiningRoom, .barbecueFacilities, .movieTheatre, .billiards, .onSiteShop, .residentBar:
            return .socialAndDining
        case .courtyard, .gardens, .library, .chapel, .artsAndCrafts, .activityRooms, .communalVegetableGardens, .recreationalBowlingGreen, .mensShed, .sensoryGarden, .rooftopTerrace, .residentWorkshop, .terraceGreen:
            return .outdoorsAndHobbies
        case .lifestyleProgram, .organisedOutingsAndActivities, .petFriendly, .petTherapy, .communityBus, .digitalCommunicationsPlatform:
            return .programsAndConnection
        case .languageMandarinCantonese, .languageVietnamese, .languageAuslan:
            return .languages
        case .lgbtiInclusive, .veterans, .cald, .aboriginalAndTorresStraitIslander:
            return .communities
        case .faithCatholic, .faithUnspecified, .faithBaptist, .faithUniting, .faithAnglican, .faithJewish, .faithChristian, .faithSeventhDayAdventist, .faithSalvationArmy, .faithIslamic, .faithPresbyterian:
            return .faithBased
        case .stars5, .stars4, .stars3, .stars2:
            return .starRating
        case .noCurrentComplianceNotices:
            return .compliance
        }
    }

    /// Short label for chips and lists.
    var label: String {
        switch self {
        case .permanentResidentialCare: return "Permanent residential care"
        case .shortTermRespiteStay: return "Short-term respite stay"
        case .transitionCare: return "Transition care"
        case .secureDementiaUnit: return "Dementia Unit"
        case .wheelchairAccessible: return "Wheelchair accessible"
        case .fullTransferSupport: return "Full transfer support"
        case .palliativeEndOfLifeCare: return "Palliative / end-of-life care"
        case .registeredNurse24x7: return "24/7 Registered Nurse"
        case .woundOrPressureCare: return "Wound or pressure care"
        case .singleRoomPrivateEnsuite: return "Single room with private ensuite"
        case .coupleCompanionSuite: return "Couple / companion suite"
        case .sharedRoom: return "Shared room"
        case .singleRoomSharedBathroom: return "Single room with shared bathroom"
        case .governmentFunded: return "Government-funded"
        case .selfFundedPrivate: return "Self-funded / private"
        case .hairSalon: return "Hair salon"
        case .physiotherapy: return "Physiotherapy"
        case .beautyClinic: return "Beauty clinic"
        case .gym: return "Gym"
        case .musicTherapy: return "Music therapy"
        case .indoorSpaPool: return "Indoor spa pool"
        case .indoorSwimmingPool: return "Indoor swimming pool"
        case .swimmingPool: return "Swimming pool"
        case .hydrotherapyPool: return "Hydrotherapy pool"
        case .cafe: return "Cafe"
        case .residentLounge: return "Resident lounge"
        case .privateDiningRoom: return "Private dining room"
        case .barbecueFacilities: return "Barbecue facilities"
        case .movieTheatre: return "Movie theatre"
        case .billiards: return "Billiards"
        case .onSiteShop: return "On-site shop"
        case .residentBar: return "Resident bar"
        case .courtyard: return "Courtyard"
        case .gardens: return "Gardens"
        case .library: return "Library"
        case .chapel: return "Chapel"
        case .artsAndCrafts: return "Arts and crafts"
        case .activityRooms: return "Activity rooms"
        case .communalVegetableGardens: return "Communal vegetable gardens"
        case .recreationalBowlingGreen: return "Bowling green"
        case .mensShed: return "Men's shed"
        case .sensoryGarden: return "Sensory garden"
        case .rooftopTerrace: return "Rooftop terrace"
        case .residentWorkshop: return "Resident workshop"
        case .terraceGreen: return "Terrace green"
        case .lifestyleProgram: return "Lifestyle program"
        case .organisedOutingsAndActivities: return "Outings and activities"
        case .petFriendly: return "Pet friendly"
        case .petTherapy: return "Pet therapy"
        case .communityBus: return "Community bus"
        case .digitalCommunicationsPlatform: return "Digital family updates"
        case .languageMandarinCantonese: return "Mandarin / Cantonese"
        case .languageVietnamese: return "Vietnamese"
        case .languageAuslan: return "Auslan"
        case .lgbtiInclusive: return "LGBTI-inclusive"
        case .veterans: return "Veterans"
        case .cald: return "Culturally and linguistically diverse"
        case .aboriginalAndTorresStraitIslander: return "Aboriginal and Torres Strait Islander"
        case .faithCatholic: return "Catholic"
        case .faithUnspecified: return "Faith-based"
        case .faithBaptist: return "Baptist"
        case .faithUniting: return "Uniting"
        case .faithAnglican: return "Anglican"
        case .faithJewish: return "Jewish"
        case .faithChristian: return "Christian"
        case .faithSeventhDayAdventist: return "Seventh-day Adventist"
        case .faithSalvationArmy: return "Salvation Army"
        case .faithIslamic: return "Islamic"
        case .faithPresbyterian: return "Presbyterian"
        case .stars5: return "5 stars"
        case .stars4: return "4 stars"
        case .stars3: return "3 stars"
        case .stars2: return "2 stars"
        case .noCurrentComplianceNotices: return "No current compliance notices"
        }
    }

    /// Star and compliance tags duplicate AP/AQ. Home.tags never stores them; star comes from AP.
    var isStoredOnHome: Bool { group != .starRating && group != .compliance }

    /// On every home in the current data, so it cannot tell homes apart.
    var isOnEveryHome: Bool { self == .governmentFunded || self == .permanentResidentialCare }
}
