import SwiftUI
import UIKit

struct PrimaryButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.headline)
            .foregroundStyle(Color("HomeFinderOnAccent"))
            .frame(maxWidth: .infinity)
            .padding(.vertical, 16)
            .background(
                configuration.isPressed ? Color("HomeFinderAccentPressed") : Color("HomeFinderAccent"),
                in: RoundedRectangle(cornerRadius: 16, style: .continuous)
            )
    }
}

struct SecondaryButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.headline)
            .foregroundStyle(Color("HomeFinderAccent"))
            .frame(maxWidth: .infinity)
            .padding(.vertical, 16)
            .background(Color("HomeFinderAccentSoft"), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            .opacity(configuration.isPressed ? 0.7 : 1)
    }
}

struct FlowProgressBar: View {
    let step: Int
    let total: Int

    var body: some View {
        HStack(spacing: 6) {
            ForEach(1...total, id: \.self) { index in
                Capsule()
                    .fill(index <= step ? Color("HomeFinderAccent") : Color("HomeFinderProgressInactive"))
                    .frame(height: 4)
            }
        }
    }
}

private struct ProfileEditingKey: EnvironmentKey {
    static let defaultValue = false
}

extension EnvironmentValues {
    var profileEditing: Bool {
        get { self[ProfileEditingKey.self] }
        set { self[ProfileEditingKey.self] = newValue }
    }
}

struct QuestionnaireChrome<Content: View>: View {
    @Environment(\.profileEditing) private var profileEditing
    @Environment(\.dismiss) private var dismiss
    let step: Int
    let title: String
    let buttonTitle: String
    let action: () -> Void
    @ViewBuilder var content: () -> Content

    var body: some View {
        VStack(spacing: 0) {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    if !profileEditing {
                        FlowProgressBar(step: step, total: 5)
                    }
                    if !title.isEmpty {
                        Text(title)
                            .font(.largeTitle.bold())
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    content()
                }
                .padding()
                .padding(.bottom, 88)
            }

            Button(profileEditing ? "Done" : buttonTitle) {
                if profileEditing { dismiss() } else { action() }
            }
                .buttonStyle(PrimaryButtonStyle())
                .padding()
                .background(.ultraThinMaterial)
        }
        .background(Color("HomeFinderPageBackground").ignoresSafeArea())
        .navigationBarTitleDisplayMode(.inline)
    }
}

struct SelectableChip: View {
    let title: String
    let subtitle: String?
    let systemImage: String?
    let isSelected: Bool
    let action: () -> Void

    init(
        _ title: String,
        subtitle: String? = nil,
        systemImage: String? = nil,
        isSelected: Bool,
        action: @escaping () -> Void
    ) {
        self.title = title
        self.subtitle = subtitle
        self.systemImage = systemImage
        self.isSelected = isSelected
        self.action = action
    }

    var body: some View {
        Button(action: action) {
            HStack(spacing: 14) {
                if let systemImage {
                    Image(systemName: systemImage)
                        .font(.title3)
                        .foregroundStyle(isSelected ? Color("HomeFinderOnAccent") : Color("HomeFinderAccent"))
                        .frame(width: 28)
                }
                VStack(alignment: .leading, spacing: 4) {
                    Text(title)
                        .font(.headline)
                        .foregroundStyle(isSelected ? Color("HomeFinderOnAccent") : Color("HomeFinderPrimaryText"))
                    if let subtitle {
                        Text(subtitle)
                            .font(.caption)
                            .foregroundStyle(isSelected ? Color("HomeFinderOnAccentMuted") : Color("HomeFinderSecondaryText"))
                    }
                }
                Spacer(minLength: 0)
                Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                    .foregroundStyle(isSelected ? Color("HomeFinderOnAccent") : Color("HomeFinderSecondaryText"))
            }
            .padding()
            .background(
                isSelected ? Color("HomeFinderAccent") : Color("HomeFinderSurface"),
                in: RoundedRectangle(cornerRadius: 16, style: .continuous)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .stroke(isSelected ? Color("HomeFinderAccent") : Color("HomeFinderBorder"), lineWidth: 1)
            )
        }
        .buttonStyle(.plain)
    }
}

struct PillChip: View {
    let title: String
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.subheadline.weight(.semibold))
                .padding(.horizontal, 14)
                .padding(.vertical, 10)
                .foregroundStyle(isSelected ? Color("HomeFinderOnAccent") : Color("HomeFinderPrimaryText"))
                .background(isSelected ? Color("HomeFinderAccent") : Color("HomeFinderSurface"), in: Capsule())
                .overlay(Capsule().stroke(isSelected ? Color("HomeFinderAccent") : Color("HomeFinderBorderStrong")))
        }
        .buttonStyle(.plain)
    }
}

struct MatchBadge: View {
    let percent: Int

    var body: some View {
        Text("\(percent)% match")
            .font(.caption.weight(.bold))
            .foregroundStyle(Color("HomeFinderOnAccent"))
            .padding(.horizontal, 10)
            .padding(.vertical, 5)
            .background(Color("HomeFinderMatchBadge"), in: Capsule())
    }
}

struct StarDistanceLabel: View {
    let stars: StarRating
    let distanceKm: Double

    var body: some View {
        HStack(spacing: 4) {
            Image(systemName: "star.fill")
                .foregroundStyle(Color("HomeFinderStar"))
            Text("\(stars.rawValue) stars · \(String(format: "%.1f", distanceKm)) km")
        }
        .font(.subheadline)
        .foregroundStyle(Color("HomeFinderSecondaryText"))
    }
}

struct HomeHeroImage: View {
    let home: Home
    var height: CGFloat = 180

    var body: some View {
        GeometryReader { geometry in
            Group {
                if let image = BundledHomePhoto.image(at: home.heroImageURL) {
                    Image(uiImage: image)
                        .resizable()
                        .scaledToFill()
                        .frame(width: geometry.size.width, height: geometry.size.height)
                        .clipped()
                } else {
                    placeholder
                }
            }
        }
        .frame(height: height)
        .clipped()
    }

    private var placeholder: some View {
        ZStack {
            Color("HomeFinderAccentSoft")
            Image(systemName: "house.fill")
                .font(.largeTitle)
                .foregroundStyle(Color("HomeFinderAccent"))
        }
    }
}

enum BundledHomePhoto {
    /// `AsyncImage` is unreliable for local `file://` bundle URLs; load from disk instead.
    static func image(at url: URL?) -> UIImage? {
        guard let url else { return nil }
        return UIImage(contentsOfFile: url.path)
    }
}

struct FlowLayout: Layout {
    var spacing: CGFloat = 8

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        arrange(proposal: proposal, subviews: subviews).size
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let result = arrange(proposal: proposal, subviews: subviews)
        for (index, point) in result.positions.enumerated() {
            subviews[index].place(
                at: CGPoint(x: bounds.minX + point.x, y: bounds.minY + point.y),
                proposal: .unspecified
            )
        }
    }

    private func arrange(proposal: ProposedViewSize, subviews: Subviews) -> (size: CGSize, positions: [CGPoint]) {
        let maxWidth = proposal.width ?? .infinity
        var positions: [CGPoint] = []
        var x: CGFloat = 0
        var y: CGFloat = 0
        var rowHeight: CGFloat = 0
        var width: CGFloat = 0

        for subview in subviews {
            let size = subview.sizeThatFits(.unspecified)
            if x + size.width > maxWidth, x > 0 {
                x = 0
                y += rowHeight + spacing
                rowHeight = 0
            }
            positions.append(CGPoint(x: x, y: y))
            rowHeight = max(rowHeight, size.height)
            x += size.width + spacing
            width = max(width, x - spacing)
        }

        return (CGSize(width: width, height: y + rowHeight), positions)
    }
}

extension Gender {
    var label: String {
        switch self {
        case .female: return "Female"
        case .male: return "Male"
        case .nonBinary: return "Non-binary"
        case .preferNotToSay: return "Prefer not to say"
        }
    }
}

extension CareNeed {
    var systemImage: String {
        switch self {
        case .personalCare: return "figure.stand"
        case .medication: return "pills.fill"
        case .memorySupport: return "brain.head.profile"
        case .mobility: return "figure.walk"
        case .nursingCare: return "cross.case.fill"
        }
    }
}

extension InterestChip {
    var systemImage: String {
        switch self {
        case .gardening: return "leaf.fill"
        case .familyConnection: return "person.3.fill"
        case .faithSupport: return "building.columns.fill"
        case .music: return "music.note"
        case .cafe: return "cup.and.saucer.fill"
        case .library: return "books.vertical.fill"
        case .petTherapy: return "pawprint.fill"
        case .hairSalon: return "scissors"
        case .bowlingGreen: return "circle.circle"
        case .artsAndCrafts: return "paintpalette.fill"
        case .outings: return "bus.fill"
        }
    }
}
