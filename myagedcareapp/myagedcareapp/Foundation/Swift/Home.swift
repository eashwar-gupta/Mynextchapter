// Home.swift
// One aged care home. The app uses the static `HomeSamples` array (see HomeSamples.swift),
// not homes.json.

import Foundation
import CoreLocation

/// ACQSC site ID from column AT, e.g. "ARCH-03300". Unique across all 368 rows.
/// Saved homes, notes, share links and the widget all point at a home by this ID.
struct HomeID: RawRepresentable, Hashable, CustomStringConvertible, Codable {
    let rawValue: String
    init(rawValue: String) { self.rawValue = rawValue }
    init(_ value: String) { self.rawValue = value }
    var description: String { rawValue }
}

struct Home: Identifiable, Hashable {
    let id: HomeID                  // AT  Home ID
    let name: String                // A   ARCH/Branch name
    let providerName: String?       // AI  Registered Provider name (optional; for share text / Read more)
    let programType: ProgramType    // M   Program payment type
    let starRating: StarRating      // AP  Star Rating ("4 Stars" -> 4)
    let phone: String               // AR  Phone, as written e.g. "(03) 9413 1777"
    let website: URL                // B   Website (target of "Read more")
    let about: String?              // AS  About this home (blank on 49 homes)
    let address: Address            // N, P, Q, R
    let coordinate: Coordinate      // S, T
    /// Paths relative to the bundled `HomePhotos` folder, e.g. "01.jpg".
    /// There are 40 photos (`01.jpg`…`40.jpg`). Homes reuse them. Each home keeps its photo *count*
    /// from the Excel (0–6); the 11 homes with no photos stay empty. The app does not use remote image URLs.
    let photoFileNames: [String]
    let tags: Set<Tag>              // L   Tags, minus the star and compliance tags

    /// Folder to add to the Xcode target. Files sit directly in `HomePhotos/` (`01.jpg`…`40.jpg`).
    static let photosFolderName = "HomePhotos"

    // MARK: Derived, never stored

    var hasPhotos: Bool { !photoFileNames.isEmpty }

    /// File URL of the first photo in the app bundle. Nil when the home has no photos.
    func heroImageURL(in bundle: Bundle = .main) -> URL? { galleryURLs(in: bundle).first }
    var heroImageURL: URL? { heroImageURL() }
    var heroImage: URL? { heroImageURL }

    /// Every local photo, in gallery order, as bundle file URLs.
    func galleryURLs(in bundle: Bundle = .main) -> [URL] {
        photoFileNames.compactMap { photoURL(for: $0, in: bundle) }
    }

    /// Resolves one `photoFileNames` entry from the app bundle.
    /// Xcode often copies `HomePhotos/01.jpg` as a flat `01.jpg` resource, so we check both.
    func photoURL(for fileName: String, in bundle: Bundle = .main) -> URL? {
        let ns = fileName as NSString
        let name = ns.deletingPathExtension
        let ext = ns.pathExtension.isEmpty ? nil : ns.pathExtension

        if let root = bundle.resourceURL?.appendingPathComponent(Self.photosFolderName, isDirectory: true) {
            let url = root.appendingPathComponent(fileName)
            if FileManager.default.fileExists(atPath: url.path) { return url }
        }

        let dir = ns.deletingLastPathComponent
        let homePhotosSub = dir.isEmpty ? Self.photosFolderName : "\(Self.photosFolderName)/\(dir)"
        if let url = bundle.url(forResource: name, withExtension: ext, subdirectory: homePhotosSub) {
            return url
        }

        // Flat copy into the app bundle root (common with folder references).
        if let url = bundle.url(forResource: name, withExtension: ext) {
            return url
        }

        if let root = bundle.resourceURL {
            let url = root.appendingPathComponent(fileName)
            if FileManager.default.fileExists(atPath: url.path) { return url }
        }

        return nil
    }

    /// 1300 / 1800 / 13xxxx numbers are usually the provider's central line, not the home.
    var phoneIsProviderLine: Bool {
        let digits = phone.filter(\.isNumber)
        return digits.hasPrefix("1300") || digits.hasPrefix("1800") || (digits.hasPrefix("13") && digits.count == 6)
    }
    var telURL: URL? { URL(string: "tel:" + phone.filter { $0.isNumber || $0 == "+" }) }

    func tags(in group: TagGroup) -> [Tag] {
        Tag.allCases.filter { $0.group == group && tags.contains($0) }
    }
}

struct Address: Hashable {
    let line1: String       // N  e.g. "22 Verona LANE" (Excel casing kept)
    let suburb: String      // P  e.g. "EAST MELBOURNE"
    let state: String       // Q  always "VIC" in this data set
    let postcode: String    // R  stored as text, e.g. "3002"

    // Display formatting is an app concern; the Excel stays ALL CAPS.
    var displayLine1: String { line1.displayCased }
    var displaySuburb: String { suburb.displayCased }
    /// "East Melbourne VIC 3002" (cards on 08, Map card on 11)
    var suburbLine: String { "\(displaySuburb) \(state) \(postcode)" }
    /// "22 Verona Lane, East Melbourne VIC 3002" (09 header, share sheet)
    var fullLine: String { "\(displayLine1), \(suburbLine)" }
}

struct Coordinate: Hashable, Codable {
    let latitude: Double    // S
    let longitude: Double   // T
    var clLocation: CLLocation { CLLocation(latitude: latitude, longitude: longitude) }
    var clCoordinate: CLLocationCoordinate2D { .init(latitude: latitude, longitude: longitude) }

    /// Straight-line km from the user's chosen location. Column AO is NOT used.
    func distanceKm(from other: Coordinate) -> Double {
        clLocation.distance(from: other.clLocation) / 1000
    }
}

/// Column M. All 368 current homes are Residential Care; the other cases are kept for later data.
enum ProgramType: String, CaseIterable {
    case residentialCare = "residentialCare"            // Excel "Residential Care"
    case transitionCareProgram = "transitionCareProgram" // Excel "Transition Care Program"
    case natsifacProgram = "natsifacProgram"            // Excel "NATSIFAC Program"

    init?(excelValue: String) {
        switch excelValue {
        case "Residential Care": self = .residentialCare
        case "Transition Care Program": self = .transitionCareProgram
        case "NATSIFAC Program": self = .natsifacProgram
        default: return nil
        }
    }

    /// Pill on 09.
    var label: String {
        switch self {
        case .residentialCare: return "Residential aged care"
        case .transitionCareProgram: return "Transition care"
        case .natsifacProgram: return "NATSIFAC program"
        }
    }
}

/// Column AP. Official star rating; required on every row (5: 9, 4: 234, 3: 124, 2: 1).
enum StarRating: Int, CaseIterable, Comparable {
    case one = 1, two, three, four, five

    init?(excelValue: String) {            // "4 Stars"
        guard let n = Int(excelValue.split(separator: " ").first ?? ""), let r = StarRating(rawValue: n) else { return nil }
        self = r
    }
    var label: String { "\(rawValue) stars" }   // "4 stars · 2.1 km"
    static func < (a: StarRating, b: StarRating) -> Bool { a.rawValue < b.rawValue }
}

extension String {
    /// "EAST MELBOURNE" -> "East Melbourne", "22 Verona LANE" -> "22 Verona Lane".
    var displayCased: String {
        let small: Set<String> = ["of", "and", "the"]
        return lowercased().split(separator: " ").enumerated().map { i, w in
            let s = String(w)
            return (i > 0 && small.contains(s)) ? s : s.prefix(1).uppercased() + s.dropFirst()
        }.joined(separator: " ")
    }
}
