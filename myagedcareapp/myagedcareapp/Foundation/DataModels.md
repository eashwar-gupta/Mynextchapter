# Aged care home finder: data models

These models are for the purple-branded iOS app (the "User Flow – Apple HIG" page, screens 01–11 plus the Profile and Edit answers screens that were taken off the page). They're built from the current Excel, `aged-care-homes-within-100km-melbourne-3000.xlsx`, which has **368 homes**. Every home has a phone number, a star rating and a unique Home ID. Neither the Excel nor Figma was edited.

**The app uses static Swift samples, not JSON.** There is **no login**, no account, and no password. After Welcome, start from `UserProfileSample` (Anna's answers already filled) and `HomeSamples`, or walk through questions 02–06 from that profile. `data/*.json` files may still be in the folder as reference only; do not load them with `JSONDecoder` at runtime.

## Files

| File | What it is |
|---|---|
| `DataModels.md` | This document |
| `Swift/Home.swift` | `Home`, `HomeID`, `Address`, `Coordinate`, `ProgramType`, `StarRating`. Photos are local `photoFileNames` (`01.jpg`…`40.jpg`). |
| `Swift/HomeSamples.swift` | Static `let HomeSamples: [Home]` — all 368 homes. **This is what the app uses.** |
| `Swift/Tag.swift` | `Tag` (all 74 tags, rawValue = exact Excel text) and `TagGroup` (14 groups). |
| `Swift/Questionnaire.swift` | `CareRecipient`, `WhoFor`, `Gender`, `SearchLocation`, `SearchRadius`, `CareNeed`, `InterestChip`, `CustomInterest`, `MoveTiming`, `StayType`, `SearchPreferences`, `UserProfile` |
| `Swift/HappyFlowSamples.swift` | `UserProfileSample`, `UserLibrarySample`, `RecommendedHomeSamples`. No login. |
| `Swift/SavedHomes.swift` | `SavedHome`, `HomeNote`, `UserLibrary` |
| `Swift/Matching.swift` | `MatchResult`, `MatchReason`, `Matcher` (match %, ranking, reasons) |
| `Swift/HomeStore.swift` | `HomeStore.all` returns `HomeSamples`. Does not load JSON. |
| `data/homes.json` | Reference only. Not the app data source. |
| `data/sample-homes.json` | Reference only. 2 real rows with display formatting shown separately. |
| `data/home.schema.json` | Reference only. JSON Schema for one home. |
| `data/tags.json` | Reference only. The 74 tags by group. |
| `data/questionnaire-tag-lookup.json` | Reference only. Answer → tag lookup. |
| `HomePhotos/` | `01.jpg`–`40.jpg` (reused across homes) plus `manifest.json`. |
| `scripts/generate_home_samples.py` | Regenerates `HomeSamples.swift` from `data/homes.json`. Does not touch the Excel or photos. |

The Swift compiles (Swift 6 toolchain, Swift 5 mode, with a stand-in for CoreLocation on Linux). `HomeSamples` holds all 368 homes and can be ranked with `Matcher`.

---

## 1. Entities and relationships

```
UserProfileSample          happy-flow profile (Anna, answers already filled; no login)
 ├── CareRecipient         02 About them
 └── SearchPreferences     03–06 answers (editable via 07 / Profile → Edit answers)
        ├── SearchLocation + SearchRadius   03
        ├── Set<CareNeed>                   04  ──► CareNeed.matchingTags ──► Tag
        ├── [InterestChip] + [CustomInterest] 05 ──► InterestChip.matchingTags ──► Tag
        ├── MoveTiming                      06  (stored, not used for matching)
        └── StayType                        06  ──► StayType.matchingTag ──► Tag

UserLibrarySample          happy-flow saved homes + a note
 ├── [SavedHome]  ──► HomeID
 └── [HomeID: HomeNote]

HomeSamples: [Home]        all 368 homes (static Swift; not JSON)
 ├── photoFileNames  ──► HomePhotos/01.jpg … 40.jpg (app bundle, no network)
 └── Set<Tag>        ──► TagGroup

RecommendedHomeSamples = Matcher.rank(HomeSamples, for: UserProfileSample.preferences)
```

- A `Home` has many `Tag`s. Each `Tag` belongs to exactly one `TagGroup`.
- Questionnaire answers point at existing tags through a fixed lookup. No new tag types are added.
- `SavedHome` and `HomeNote` refer to a home by `HomeID` (column AT). A note can exist for a home that isn't saved.
- `MatchResult` is worked out on the device every time the answers or location change. Saved homes show the live match %.
- Share sheet, widget, call confirmation and Look Around need no extra stored fields. They use `Home.id`, `name`, `address.fullLine`, `phone`, `heroImageURL` (local bundle file) and `coordinate`.
- There is **no login**. `UserProfileSample` is a ready-made care recipient + answers so the happy flow can go Welcome → results (or still show 02–06 with those answers). Login, signup and auth will be added later if needed; they are not in this model.
- The current Figma Profile header shows the care recipient ("Anna").

---

## 2. Fields

### Home (one Excel row)

| Field | Type | Optional | Source | Notes |
|---|---|---|---|---|
| `id` | `HomeID` (String) | No | **AT** Home ID | `ARCH-03300`. Unique in all 368 rows. |
| `name` | String | No | **A** ARCH/Branch name | |
| `providerName` | String | Yes | **AI** Registered Provider name | Optional. For share text and "Read more". *Confirm.* |
| `programType` | `ProgramType` | No | **M** Program payment type | All 368 are Residential Care → pill "Residential aged care". |
| `starRating` | `StarRating` (1–5) | No | **AP** Star Rating | "4 Stars" → 4. 5★ 9, 4★ 234, 3★ 124, 2★ 1. |
| `phone` | String | No | **AR** Phone | Kept as written. 66 are 1300/1800/13 lines (`phoneIsProviderLine`). |
| `website` | URL | No | **B** Website | "Read more" on 09. Some are still a provider page. |
| `about` | String | Yes | **AS** About this home | Blank on 49 homes (including Mercy Place East Melbourne). |
| `address.line1` | String | No | **N** | Excel casing ("22 Verona LANE"). |
| `address.suburb` | String | No | **P** | ALL CAPS ("EAST MELBOURNE"). |
| `address.state` | String | No | **Q** | Always "VIC". |
| `address.postcode` | String | No | **R** | Number in Excel, stored as text. |
| `coordinate.latitude` / `.longitude` | Double | No | **S** / **T** | Map pins, radius, distance, Look Around. |
| `photoFileNames` | [String] (0–6) | No (can be empty) | Local files under `HomePhotos/` | e.g. `"01.jpg"`. There are **40 photos**, `01.jpg`–`40.jpg`, reused across homes. Each home keeps the same *count* as Excel **G** (327 have 6, 11 have 0). Max is still 6. The app does not use remote image URLs. |
| `tags` | Set<`Tag`> | No | **L** Tags | Comma-separated in the Excel. Star and compliance tags are dropped (star comes from AP). |

Computed on `Home` (not stored): `hasPhotos`, `heroImage` / `heroImageURL` (bundle file URL under `HomePhotos`, no network), `galleryURLs`, `phoneIsProviderLine`, `telURL`, `tags(in:)`, `address.suburbLine` ("East Melbourne VIC 3002"), `address.fullLine` ("22 Verona Lane, East Melbourne VIC 3002"). **Title-casing is done by the app for display only. The Excel stays ALL CAPS.**

### Home photos (local folder)

Echo asked for **40 photos, reused** (2 Dec). `HomePhotos/` holds `01.jpg`–`40.jpg` (about 11 MB) plus `manifest.json`, which records which real home each photo was taken from. They are real scraped facility photos, spread across different homes. They are **not** each home's own gallery anymore.

Each of the 368 homes still has the same number of photo slots as before (0–6, from Excel **G**). Those slots point at the 40 files, cycling so neighbouring cards don't all show the same picture. The 11 homes with no photos stay empty. Mercy Place East Melbourne's first photo is still its own (`01.jpg`).

**Import into Xcode:** add the `HomePhotos` folder to the app target. Paths are `HomePhotos/01.jpg` and so on, resolved with `Home.photosFolderName`.

Counts: 0 photos × 11, 1 × 9, 2 × 7, 3 × 4, 4 × 2, 5 × 8, 6 × 327. **40 files**. Max per home is 6.

### Tag and TagGroup

| Field | Type | Source |
|---|---|---|
| `Tag.rawValue` | String | Exact Excel text, e.g. `"Faith-based (Catholic)"`, `"24/7 Registered Nurse"` |
| `Tag.group` | `TagGroup` | Fixed (14 groups) |
| `Tag.label` | String | Short display text, e.g. "Catholic", "Bowling green" |
| `Tag.isStoredOnHome` | Bool | False for star and compliance tags |
| `Tag.isOnEveryHome` | Bool | Government-funded and Permanent residential care. These are on all 368 homes, so they never set homes apart. |

The full list with counts is in `data/tags.json` and in the comments in `Tag.swift`.

### CareRecipient (02)

| Field | Type | Optional | Source |
|---|---|---|---|
| `relationship` | `WhoFor` (myself / parent ["Dad or Mum"] / partner) | No | User input |
| `fullName` | String | No | User input |
| `preferredName` | String | computed | First word of `fullName` ("Anna"), used in screen copy |
| `dateOfBirth` | Date | Yes | User input |
| `gender` | `Gender` | Yes | User input |

### SearchPreferences (03–06)

| Field | Type | Optional | Source | Used for |
|---|---|---|---|---|
| `location.label` | String | No | 03 search / current location | "Camberwell VIC 3124" |
| `location.postcode` | String | Yes | 03 | |
| `location.coordinate` | `Coordinate` | No | MapKit search or Core Location | Distance to each home (**not AO**) |
| `location.source` | suburbSearch / currentLocation | No | 03 | |
| `radius.km` | Double 1…50 (50 = "50+ km", no limit) | No | 03 slider | Hard filter |
| `careNeeds` | Set<`CareNeed`> | No (can be empty) | 04 | Scoring |
| `otherCareNeed` | String | Yes | 04 "Something else" | Shown only, not scored |
| `interests` | [`InterestChip`] (ordered) | No (can be empty) | 05 picks and popular chips | Scoring, 08 filter chips |
| `customInterests` | [`CustomInterest`] | No (can be empty) | 05 "Add an interest" | Matched against tag labels |
| `timing` | `MoveTiming` | No | 06 | 07 summary only. No availability feature. |
| `stayType` | `StayType` | No | 06 | Hard filter |
| `updatedAt` | Date | No | App | |

`UserProfile` = `careRecipient` + `preferences` + `createdAt`. Use `UserProfileSample` for the happy flow. There is no account or login.

### Happy-flow samples (no login)

The app does not model login, signup, or authentication. Use these static values, in the same style as `let StudentSamples: [Student]`:

| Name | Type | What it is |
|---|---|---|
| `HomeSamples` | `[Home]` | All 368 homes, in `HomeSamples.swift`. `HomeStore.all` is this array. |
| `UserProfileSample` | `UserProfile` | Anna (the daughter/son's parent), DOB 12 March 1941, Camberwell VIC 3124, 5 km, personal care + medication + memory support, gardening + family connection + faith support, permanent stay, in 3–6 months. |
| `UserLibrarySample` | `UserLibrary` | Mercy Place East Melbourne and Coppin Centre saved, plus a note on Mercy Place. |
| `RecommendedHomeSamples` | `[MatchResult]` | `Matcher.rank(HomeSamples, for: UserProfileSample.preferences)` |

**How to use it:** add the `Swift/` files and the `HomePhotos` folder (folder reference) to the Xcode target. After Welcome, either push Recommended with `RecommendedHomeSamples`, or start at 02 with `UserProfileSample` already filled. Look up a home by `HomeID` in `HomeSamples` (for example `HomeSamples.first { $0.id == HomeID("ARCH-03300") }` for Mercy Place East Melbourne). Photos are `HomePhotos/01.jpg`…`40.jpg`.

### SavedHome, HomeNote (09, 10)

| Entity | Field | Type | Source |
|---|---|---|---|
| SavedHome | `homeID` | HomeID | Heart on 08/09/11 |
| | `savedAt` | Date | App |
| HomeNote | `homeID` | HomeID | 09 "My notes" |
| | `text` | String | User input |
| | `updatedAt` | Date | App, on "Save notes" |

The match % and reason chip on Saved homes (10) are **not stored**. They're recomputed so they stay right after the answers change.

### MatchResult (computed)

| Field | Type | Shown on |
|---|---|---|
| `homeID` | HomeID | |
| `percent` | Int 0–100 | "95% match" badge on 08, 09, 10, 11 |
| `distanceKm` | Double | "2.1 km" on 08, 09, 11 |
| `starRating` | StarRating | Copied from Home for sorting |
| `reasons` | [`MatchReason`] (text + the tags that earned it) | 09 "Why this home suits Anna", 10 reason chip |
| `missed` | [answer] | Optional "doesn't have" display |
| `cardSummary(home:)` | String | 08 card line, e.g. "Dementia Unit · Chapel · Catholic" |

### Where each screen's data comes from

| Screen | Data |
|---|---|
| 01 Welcome | Static copy. "Star-rated" now fits, because star rating is required. |
| 02 About them | `CareRecipient` |
| 03 Location | `SearchLocation`, `SearchRadius` |
| 04 Care needs | `CareNeed`, `otherCareNeed` |
| 05 Interests | `InterestChip`, `CustomInterest` |
| 06 Timing & stay | `MoveTiming`, `StayType` |
| 07 Results summary | `SearchPreferences` + count of `Matcher.rank` results |
| 08 Recommended | `MatchResult` list + Home (`heroImageURL`, `name`, `address.suburbLine`, `starRating`, `distanceKm`, `percent`, `cardSummary`), `UserLibrary.isSaved` |
| 09 Home details | Home (all fields), `MatchResult.reasons`, Care & services = tags in Type of stay, Care needs and Clinical support. Rooms & amenities = Room type, Wellness, Social and dining, Outdoors, Programs, Languages, Communities and Faith-based. Map = `coordinate`. Notes = `HomeNote`. Call now = `telURL`. Read more = `website`. |
| 10 Saved homes | `UserLibrary.saved` + Home + live `MatchResult` |
| 11 Map | Homes' `coordinate`, `SearchLocation` + `SearchRadius`, selected Home card, Look Around from `coordinate` (MapKit `MKLookAroundSceneRequest`, nothing stored), Call now |
| Profile / Edit answers | `UserProfile` / `UserProfileSample` (care recipient + answers). No account or email. |
| Share / widget / call | `id`, `name`, `address.fullLine`, `phone`, local `heroImageURL` |

---

## 3. Not modelled (Excel columns left out)

| Column(s) | Why |
|---|---|
| **C–F** remote image URLs | Replaced in the app by local `photoFileNames`. The URLs are kept in the Excel and, as scrape source only, in `HomePhotos/manifest.json`. |
| **G** Image Count | Same as `photoFileNames.count` |
| **H** Image Source | Notes from the scrape |
| **I–K** embedded thumbnails | Only there for previewing in Excel. The app loads local files from `HomePhotos`. |
| **O** address line 2 | Empty |
| **Q** state | Always VIC. It's stored as a constant in `address.state` so display text can include it. |
| **U–AG** ACPR, MMM, remoteness, SA2/SA3, PHN, LGA | Government area codes. No screen uses them. |
| **AH** Organisation type | Not shown |
| **AJ–AN** beds and places | Not shown. Mostly 0. Not availability. |
| **AO** Distance from Melbourne 3000 | Distance is measured from the person's chosen location |
| **AQ** Compliance + "No current compliance notices" tag | The same on every row. No quality/compliance feature. |
| Star tags inside **L** ("4 Stars" etc.) | Duplicate AP. AP is the source. |
| **AU** Home ID Source, **AV** Previous Website, **AW** Data notes | Scrape notes |
| Move-in timing on Home | No availability feature |

---

## 4. Match % (high level)

1. **Hard filters.** These remove a home rather than scoring it.
   - Distance from `location.coordinate` to the home's S/T ≤ `radius.km` (skipped at 50+ km).
   - The home has the tag for the chosen `stayType`: Permanent → Permanent residential care (all 368), Respite → Short-term respite stay (235), Transition → Transition care (**0 homes now**).
2. **Scoring.** Each scorable answer adds its weight to "possible". If the home has **any** of the mapped tags, the weight is also added to "earned".
   - Care need: weight 3
   - Interest chip or custom interest: weight 1
   - Stay type: weight 2. It always counts as earned, because it's already a filter.
   - `percent = round(earned / possible × 100)`
3. **Answers that can't score are left out of "possible"**, so they never pull a home down:
   - **Personal care** and **Medication**: no tags, and every residential home provides them.
   - **Family connection**: no tag in the data.
   - "Something else" text and move-in timing.
   - **Government-funded** and **Permanent residential care** are on every home, so they never set homes apart.
4. **Order:** match % first, then star rating, then distance.
5. **Reasons:** each hit becomes a `MatchReason`, e.g. "Garden access for daily gardening" plus the tags behind it. The first one is the Saved homes chip.

Answer → tag lookup (also in `questionnaire-tag-lookup.json`). Counts are out of 368 homes.

| Answer | Tags | Homes with any |
|---|---|---|
| Memory support | Dementia Unit | 68 |
| Mobility | Wheelchair accessible, Full transfer support | 6 |
| Nursing Care | 24/7 Registered Nurse | 64 |
| Personal care, Medication | – (can't score) | – |
| Gardening | Gardens, Communal vegetable gardens, Sensory garden, Courtyard | 221 |
| Family connection | – (can't score) | – |
| Faith support | Chapel + all 11 Faith-based tags | 138 |
| Music | Music therapy | 12 |
| Cafe | Cafe | 128 |
| Library | Library | 142 |
| Pet therapy | Pet therapy, Pet friendly | 84 |
| Hair salon | Hair salon | 225 |
| Bowling green | Recreational bowling green | 18 |
| Arts & crafts | Arts and crafts | 87 |
| Outings | Organised outings and activities, Community bus | 153 |

Example run: Camberwell, 5 km, Memory support + Personal care + Medication, Gardening + Family connection + Faith support, Permanent. That gives 31 homes in range. The top two score 86% (Villa Maria Ashwood and Villa Maria St Catherine's, Balwyn).

---

## 5. Enums

- **Tag**: all 74, in 14 `TagGroup`s: Type of stay (3), Care needs (3), Clinical support (3), Room type (4), Funding (2), Wellness and grooming (9), Social and dining (8), Outdoors and hobbies (13), Programs and connection (6), Languages (3), Communities (4), Faith-based (11), Star rating (4), Compliance (1). Only 68 are used by the current 368 homes. **Not on any current home**: Transition care, Language: Auslan, Aboriginal and Torres Strait Islander, Faith-based (Seventh-day Adventist), Faith-based (Salvation Army), Faith-based (Islamic). They're kept so the full list stays intact.
- **ProgramType**: residentialCare, transitionCareProgram, natsifacProgram (only residentialCare appears now).
- **StarRating**: 1–5 (2–5 appear).
- **StayType**: permanent, respite, transition.
- **MoveTiming**: asSoonAsPossible, withinThreeMonths, inThreeToSixMonths, justExploring.
- **CareNeed**: personalCare, medication, memorySupport, mobility, nursingCare (+ `otherCareNeed` text).
- **InterestChip**: gardening, familyConnection, faithSupport, music, cafe, library, petTherapy, hairSalon, bowlingGreen, artsAndCrafts, outings (+ `CustomInterest` text).
- **WhoFor**: myself, parent ("Dad or Mum"), partner.
- **Gender**: female, male, nonBinary, preferNotToSay (placeholder, to be checked against 02).

---

## 6. Things to confirm

1. **Mapping choices.** Gardening includes Courtyard and Sensory garden. Pet therapy includes Pet friendly. Outings includes Community bus. Faith support covers Chapel + every faith tag. Mobility only matches 6 homes.
2. **Family connection** can't score. A possible stand-in from existing tags would be Private dining room, Resident lounge or Digital communications platform. Right now it's left empty.
3. **Transition** stay type matches 0 of the 368 homes. Hide that option, or keep it and show "no homes".
4. **Weights**: care 3, interest 1, stay type 2, as a starting point.
5. **providerName (AI)**: keep it for share and "Read more" text, or drop it.
6. **Gender options** on 02 weren't readable from the design, so the enum is a placeholder.
7. **Figma placeholder content doesn't match the real row for Mercy Place East Melbourne.**
   - The 08 card says "Dementia Unit · 24/7 RN". Mercy has neither tag.
   - 09 lists Gym, Cafe and Indoor Spa Pool. Mercy has none of these.
   - 09 shows "Hearing support available", "Allied health services" and "Hearing and accessibility support". None of those are tags.
   - 09 shows an About paragraph. Mercy's About is blank.
   - The gallery shows "1 / 8". The maximum in the data is still 6 photos.
   With real data these would show Mercy's actual tags (see `sample-homes.json`).
8. **Phone**: 66 numbers are 1300/1800/13 provider lines. The call confirmation could say "Provider line" using `phoneIsProviderLine`.
9. **No login** in this model. The happy flow uses `UserProfileSample` and `HomeSamples`. Login can be added later.
