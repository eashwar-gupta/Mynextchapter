import SwiftUI

struct HomeCardView: View {
    let home: Home
    let match: MatchResult
    let isSaved: Bool
    let onToggleSave: () -> Void
    var showsPhotoGallery = false

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            ZStack(alignment: .topTrailing) {
                if showsPhotoGallery {
                    photoGallery
                } else {
                    HomeHeroImage(home: home, height: 170)
                }

                HStack {
                    MatchBadge(percent: match.percent)
                    Spacer()
                    Button(action: onToggleSave) {
                        Image(systemName: isSaved ? "heart.fill" : "heart")
                            .font(.body.weight(.semibold))
                            .foregroundStyle(isSaved ? Color("HomeFinderDanger") : Color("HomeFinderOnAccent"))
                            .padding(10)
                            .background(.ultraThinMaterial, in: Circle())
                    }
                }
                .padding(12)
            }

            if showsPhotoGallery {
                NavigationLink(value: HomeFinderRoute.homeDetail(home.id)) {
                    cardDetails
                }
                .buttonStyle(.plain)
            } else {
                cardDetails
            }
        }
        .background(Color("HomeFinderSurface"), in: RoundedRectangle(cornerRadius: 20, style: .continuous))
        .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
        .shadow(color: Color("HomeFinderShadow"), radius: 10, y: 4)
    }

    private var cardDetails: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(home.name)
                .font(.headline)
                .lineLimit(2)

            Text(home.address.suburbLine)
                .font(.subheadline)
                .foregroundStyle(Color("HomeFinderSecondaryText"))

            StarDistanceLabel(stars: match.starRating, distanceKm: match.distanceKm)

            if match.reasons.isEmpty {
                Text(match.cardSummary(home: home))
                    .font(.caption)
                    .foregroundStyle(Color("HomeFinderSecondaryText"))
                    .lineLimit(2)
            } else {
                FlowLayout(spacing: 8) {
                    ForEach(Array(match.reasons.prefix(4).enumerated()), id: \.offset) { _, reason in
                        Group {
                            if case .careNeed(let need) = reason.source {
                                Label(need.title, systemImage: need.systemImage)
                            } else {
                                Text(reason.text)
                            }
                        }
                            .font(.caption.weight(.medium))
                            .foregroundStyle(Color("HomeFinderOnAccent"))
                            .padding(.horizontal, 12)
                            .padding(.vertical, 8)
                            .background(Color("HomeFinderAccent"), in: Capsule())
                    }
                }
            }
        }
        .padding()
    }

    private var photoGallery: some View {
        let urls = home.galleryURLs()
        return Group {
            if urls.isEmpty {
                NavigationLink(value: HomeFinderRoute.homeDetail(home.id)) {
                    HomeHeroImage(home: home, height: 170)
                }
                .buttonStyle(.plain)
            } else {
                TabView {
                    ForEach(urls, id: \.self) { url in
                        NavigationLink(value: HomeFinderRoute.homeDetail(home.id)) {
                            GeometryReader { geometry in
                                if let image = BundledHomePhoto.image(at: url) {
                                    Image(uiImage: image)
                                        .resizable()
                                        .scaledToFill()
                                        .frame(width: geometry.size.width, height: geometry.size.height)
                                        .clipped()
                                } else {
                                    Color("HomeFinderAccentSoft")
                                }
                            }
                        }
                        .buttonStyle(.plain)
                    }
                }
                .tabViewStyle(.page(indexDisplayMode: urls.count > 1 ? .automatic : .never))
                .frame(height: 170)
            }
        }
    }
}

#Preview {
    HomeCardView(
        home: HomeSamples[0],
        match: Matcher.score(HomeSamples[0], prefs: UserProfileSample.preferences, distanceKm: 2.1),
        isSaved: true,
        onToggleSave: {}
    )
    .padding()
    .background(Color("HomeFinderPageBackground"))
}
