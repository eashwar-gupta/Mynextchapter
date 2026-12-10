import SwiftUI

struct ResultsSummaryView: View {
    @Bindable var model: HomeFinderModel

    private var prefs: SearchPreferences { model.profile.preferences }

    var body: some View {
        VStack(spacing: 0) {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    ResultsSummaryHeading(
                        matchCount: model.matches.count,
                        preferredName: model.preferredName
                    )

                    Text("Your answers")
                        .font(.headline)
                        .foregroundStyle(Color("HomeFinderPrimaryText"))

                    ResultsAnswersCard(preferences: prefs)

                    Button("Change my answers") {
                        model.path = [.aboutThem]
                    }
                    .buttonStyle(SecondaryButtonStyle())
                }
                .padding()
                .padding(.bottom, 88)
            }

            Button("Find my homes") {
                model.goToMain()
            }
            .buttonStyle(PrimaryButtonStyle())
            .padding()
            .background(.ultraThinMaterial)
        }
        .background(Color("HomeFinderPageBackground").ignoresSafeArea())
        .navigationTitle("Results summary")
        .navigationBarTitleDisplayMode(.inline)
    }
}

private struct ResultsSummaryHeading: View {
    let matchCount: Int
    let preferredName: String

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var celebrationTrigger = false

    var body: some View {
        VStack(spacing: 16) {
            Image("Mascotcelebrating")
                .resizable()
                .scaledToFit()
                .frame(width: 120, height: 120)
                .padding(12)
                .background(Color("HomeFinderSurface"), in: Circle())
                .keyframeAnimator(initialValue: 1.0, trigger: celebrationTrigger) { content, scale in
                    content.scaleEffect(reduceMotion ? 1 : scale)
                } keyframes: { _ in
                    SpringKeyframe(1.08, duration: 0.25)
                    SpringKeyframe(1.0, duration: 0.45)
                }
                .accessibilityHidden(true)

            VStack(spacing: 4) {
                Text("We found \(matchCount) homes")
                    .font(.largeTitle.bold())
                    .foregroundStyle(Color("HomeFinderOnAccent"))
                Text("for \(preferredName)")
                    .font(.title3.weight(.semibold))
                    .foregroundStyle(Color("HomeFinderOnAccentMuted"))
            }
        }
        .multilineTextAlignment(.center)
        .fixedSize(horizontal: false, vertical: true)
        .padding(24)
        .frame(maxWidth: .infinity)
        .background(
            LinearGradient(
                colors: [Color("HomeFinderHeroPurple"), Color("HomeFinderAccent")],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            ),
            in: RoundedRectangle(cornerRadius: 20, style: .continuous)
        )
        .overlay {
            if !reduceMotion {
                KeyframeAnimator(initialValue: 0.0, trigger: celebrationTrigger) { progress in
                    ResultsConfettiBurst(progress: progress)
                } keyframes: { _ in
                    MoveKeyframe(0.0)
                    LinearKeyframe(1.0, duration: 1.6)
                }
                .allowsHitTesting(false)
                .accessibilityHidden(true)
            }
        }
        .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
        .task {
            guard !reduceMotion else { return }
            do {
                try await Task.sleep(for: .milliseconds(200))
                celebrationTrigger.toggle()
            } catch {
                // Leaving the screen cancels the pending celebration.
            }
        }
    }
}

private struct ResultsConfettiBurst: View {
    let progress: Double

    var body: some View {
        GeometryReader { geometry in
            ZStack {
                ForEach(0..<24, id: \.self) { index in
                    ResultsConfettiPiece(index: index, progress: progress)
                        .position(x: geometry.size.width / 2, y: 96)
                }
            }
        }
    }
}

private struct ResultsConfettiPiece: View {
    let index: Int
    let progress: Double

    private let colors: [Color] = [
        Color("HomeFinderOnAccent"),
        Color("HomeFinderMatchBadge"),
        Color("HomeFinderStar"),
        Color("HomeFinderOnAccentMuted"),
    ]

    var body: some View {
        let angle = Double(index) * .pi * 2 / 24
        let reach = Double(90 + (index % 5) * 22)
        let x = sin(angle) * reach * progress
        let y = -cos(angle) * reach * progress + 180 * progress * progress

        RoundedRectangle(cornerRadius: index.isMultiple(of: 3) ? 4 : 1)
            .fill(colors[index % colors.count])
            .frame(width: 6, height: index.isMultiple(of: 3) ? 6 : 10)
            .rotationEffect(.degrees(Double(index * 27) + 300 * progress))
            .offset(x: x, y: y)
            .opacity(min(progress * 12, 1) * max(0, 1 - progress))
    }
}

private struct ResultsAnswersCard: View {
    let preferences: SearchPreferences

    private var rows: [(title: String, symbol: String, value: String)] {
        let care = CareNeed.allCases
            .filter { preferences.careNeeds.contains($0) }
            .map(\.title)
        let interests = preferences.interests.map(\.label) + preferences.customInterests.map(\.text)
        let area = preferences.radius.isUnlimited
            ? "50+ km"
            : "Within \(preferences.radius.label)"

        return [
            ("Location", "mappin.and.ellipse", preferences.location.label),
            ("Search area", "location.circle", area),
            ("Care needs", "cross.case.fill", summary(care)),
            ("Interests", "heart.fill", summary(interests)),
            ("Stay type", "house.fill", preferences.stayType.label),
        ]
    }

    private func summary(_ answers: [String]) -> String {
        let values = answers
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
        return values.isEmpty ? "Not set" : values.joined(separator: ", ")
    }

    var body: some View {
        VStack(spacing: 0) {
            ForEach(Array(rows.enumerated()), id: \.offset) { index, row in
                VStack(spacing: 0) {
                    ResultsAnswerRow(title: row.title, symbol: row.symbol, value: row.value)
                    if index < rows.count - 1 {
                        Divider().padding(.leading, 56)
                    }
                }
            }
        }
        .background(Color("HomeFinderSurface"), in: RoundedRectangle(cornerRadius: 20, style: .continuous))
    }
}

private struct ResultsAnswerRow: View {
    let title: String
    let symbol: String
    let value: String

    var body: some View {
        HStack(alignment: .center, spacing: 16) {
            Image(systemName: symbol)
                .font(.title3)
                .foregroundStyle(Color("HomeFinderAccent"))
                .frame(width: 24)
                .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: 5) {
                Text(title)
                    .font(.subheadline)
                    .foregroundStyle(Color("HomeFinderSecondaryText"))
                Text(value.isEmpty ? "Not set" : value)
                    .font(.body.weight(.medium))
                    .foregroundStyle(Color("HomeFinderPrimaryText"))
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
    }
}

#Preview {
    NavigationStack {
        ResultsSummaryView(model: HomeFinderModel(profile: UserProfileSample))
    }
}
