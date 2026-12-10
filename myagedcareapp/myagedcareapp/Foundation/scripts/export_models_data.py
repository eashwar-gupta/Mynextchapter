#!/usr/bin/env python3
"""Read-only export: Excel -> JSON seed data + generated Tag.swift.
Never writes to the Excel file (opened read_only)."""
import json, re, collections, pathlib
import openpyxl

ROOT = pathlib.Path(__file__).resolve().parent.parent
XLSX = pathlib.Path('/workspace/aged-care-homes-within-100km-melbourne-3000.xlsx')
SOURCE_IMAGES = pathlib.Path('/workspace/aged-care-home-images')
PROGRESS = SOURCE_IMAGES / '_progress.json'
PHOTOS_DIR = ROOT / 'HomePhotos'
IMAGE_EXTS = {'.jpg', '.jpeg', '.png', '.webp'}
EXT_PREF = {'.jpg': 0, '.jpeg': 1, '.png': 2, '.webp': 3}

# (exact Excel string, swift case, group, display label)
TAGS = [
 ("Permanent residential care","permanentResidentialCare","typeOfStay","Permanent residential care"),
 ("Short-term respite stay","shortTermRespiteStay","typeOfStay","Short-term respite stay"),
 ("Transition care","transitionCare","typeOfStay","Transition care"),
 ("Dementia Unit","secureDementiaUnit","careNeeds","Dementia Unit"),
 ("Wheelchair accessible","wheelchairAccessible","careNeeds","Wheelchair accessible"),
 ("Full transfer support","fullTransferSupport","careNeeds","Full transfer support"),
 ("Palliative / end-of-life care","palliativeEndOfLifeCare","clinicalSupport","Palliative / end-of-life care"),
 ("24/7 Registered Nurse","registeredNurse24x7","clinicalSupport","24/7 Registered Nurse"),
 ("Wound or pressure care","woundOrPressureCare","clinicalSupport","Wound or pressure care"),
 ("Single room with private ensuite","singleRoomPrivateEnsuite","roomType","Single room with private ensuite"),
 ("Couple / companion suite","coupleCompanionSuite","roomType","Couple / companion suite"),
 ("Shared room","sharedRoom","roomType","Shared room"),
 ("Single room with shared bathroom","singleRoomSharedBathroom","roomType","Single room with shared bathroom"),
 ("Government-funded","governmentFunded","funding","Government-funded"),
 ("Self-funded / private","selfFundedPrivate","funding","Self-funded / private"),
 ("Hair salon","hairSalon","wellnessAndGrooming","Hair salon"),
 ("Physiotherapy","physiotherapy","wellnessAndGrooming","Physiotherapy"),
 ("Beauty Clinic","beautyClinic","wellnessAndGrooming","Beauty clinic"),
 ("Gym","gym","wellnessAndGrooming","Gym"),
 ("Music therapy","musicTherapy","wellnessAndGrooming","Music therapy"),
 ("Indoor spa pool","indoorSpaPool","wellnessAndGrooming","Indoor spa pool"),
 ("Indoor swimming pool","indoorSwimmingPool","wellnessAndGrooming","Indoor swimming pool"),
 ("Swimming pool","swimmingPool","wellnessAndGrooming","Swimming pool"),
 ("Hydrotherapy pool","hydrotherapyPool","wellnessAndGrooming","Hydrotherapy pool"),
 ("Cafe","cafe","socialAndDining","Cafe"),
 ("Resident lounge","residentLounge","socialAndDining","Resident lounge"),
 ("Private dining room","privateDiningRoom","socialAndDining","Private dining room"),
 ("Barbecue facilities","barbecueFacilities","socialAndDining","Barbecue facilities"),
 ("Movie theatre","movieTheatre","socialAndDining","Movie theatre"),
 ("Billiards","billiards","socialAndDining","Billiards"),
 ("On-site shop","onSiteShop","socialAndDining","On-site shop"),
 ("Resident bar","residentBar","socialAndDining","Resident bar"),
 ("Courtyard","courtyard","outdoorsAndHobbies","Courtyard"),
 ("Gardens","gardens","outdoorsAndHobbies","Gardens"),
 ("Library","library","outdoorsAndHobbies","Library"),
 ("Chapel","chapel","outdoorsAndHobbies","Chapel"),
 ("Arts and crafts","artsAndCrafts","outdoorsAndHobbies","Arts and crafts"),
 ("Activity rooms","activityRooms","outdoorsAndHobbies","Activity rooms"),
 ("Communal vegetable gardens","communalVegetableGardens","outdoorsAndHobbies","Communal vegetable gardens"),
 ("Recreational bowling green","recreationalBowlingGreen","outdoorsAndHobbies","Bowling green"),
 ("Men's shed","mensShed","outdoorsAndHobbies","Men's shed"),
 ("Sensory garden","sensoryGarden","outdoorsAndHobbies","Sensory garden"),
 ("Rooftop terrace","rooftopTerrace","outdoorsAndHobbies","Rooftop terrace"),
 ("Resident workshop","residentWorkshop","outdoorsAndHobbies","Resident workshop"),
 ("Terrace green","terraceGreen","outdoorsAndHobbies","Terrace green"),
 ("Lifestyle program","lifestyleProgram","programsAndConnection","Lifestyle program"),
 ("Organised outings and activities","organisedOutingsAndActivities","programsAndConnection","Outings and activities"),
 ("Pet friendly","petFriendly","programsAndConnection","Pet friendly"),
 ("Pet therapy","petTherapy","programsAndConnection","Pet therapy"),
 ("Community bus","communityBus","programsAndConnection","Community bus"),
 ("Digital communications platform","digitalCommunicationsPlatform","programsAndConnection","Digital family updates"),
 ("Language: Mandarin / Cantonese","languageMandarinCantonese","languages","Mandarin / Cantonese"),
 ("Language: Vietnamese","languageVietnamese","languages","Vietnamese"),
 ("Language: Auslan","languageAuslan","languages","Auslan"),
 ("LGBTI-inclusive","lgbtiInclusive","communities","LGBTI-inclusive"),
 ("Veterans","veterans","communities","Veterans"),
 ("CALD","cald","communities","Culturally and linguistically diverse"),
 ("Aboriginal and Torres Strait Islander","aboriginalAndTorresStraitIslander","communities","Aboriginal and Torres Strait Islander"),
 ("Faith-based (Catholic)","faithCatholic","faithBased","Catholic"),
 ("Faith-based","faithUnspecified","faithBased","Faith-based"),
 ("Faith-based (Baptist)","faithBaptist","faithBased","Baptist"),
 ("Faith-based (Uniting)","faithUniting","faithBased","Uniting"),
 ("Faith-based (Anglican)","faithAnglican","faithBased","Anglican"),
 ("Faith-based (Jewish)","faithJewish","faithBased","Jewish"),
 ("Faith-based (Christian)","faithChristian","faithBased","Christian"),
 ("Faith-based (Seventh-day Adventist)","faithSeventhDayAdventist","faithBased","Seventh-day Adventist"),
 ("Faith-based (Salvation Army)","faithSalvationArmy","faithBased","Salvation Army"),
 ("Faith-based (Islamic)","faithIslamic","faithBased","Islamic"),
 ("Faith-based (Presbyterian)","faithPresbyterian","faithBased","Presbyterian"),
 ("5 Stars","stars5","starRating","5 stars"),
 ("4 Stars","stars4","starRating","4 stars"),
 ("3 Stars","stars3","starRating","3 stars"),
 ("2 Stars","stars2","starRating","2 stars"),
 ("No current compliance notices","noCurrentComplianceNotices","compliance","No current compliance notices"),
]
GROUPS = [
 ("typeOfStay","Type of stay"),("careNeeds","Care needs"),("clinicalSupport","Clinical support"),
 ("roomType","Room type"),("funding","Funding"),("wellnessAndGrooming","Wellness and grooming"),
 ("socialAndDining","Social and dining"),("outdoorsAndHobbies","Outdoors and hobbies"),
 ("programsAndConnection","Programs and connection"),("languages","Languages"),("communities","Communities"),
 ("faithBased","Faith-based"),("starRating","Star rating"),("compliance","Compliance"),
]
FAITH = [t[0] for t in TAGS if t[2]=="faithBased"]
# Interest chip (screen 05) -> existing tags. No new tags.
INTEREST_LOOKUP = [
 ("gardening","Gardening",["Gardens","Communal vegetable gardens","Sensory garden","Courtyard"]),
 ("familyConnection","Family connection",[]),
 ("faithSupport","Faith support",["Chapel"]+FAITH),
 ("music","Music",["Music therapy"]),
 ("cafe","Cafe",["Cafe"]),
 ("library","Library",["Library"]),
 ("petTherapy","Pet therapy",["Pet therapy","Pet friendly"]),
 ("hairSalon","Hair salon",["Hair salon"]),
 ("bowlingGreen","Bowling green",["Recreational bowling green"]),
 ("artsAndCrafts","Arts & crafts",["Arts and crafts"]),
 ("outings","Outings",["Organised outings and activities","Community bus"]),
]
CARE_LOOKUP = [
 ("personalCare","Personal care","Showering and dressing",[]),
 ("medication","Medication","Reminders and dosing",[]),
 ("memorySupport","Memory support","Dementia Unit",["Dementia Unit"]),
 ("mobility","Mobility","Walking and transfers",["Wheelchair accessible","Full transfer support"]),
 ("nursingCare","Nursing Care","24/7 Registered Nurse",["24/7 Registered Nurse"]),
]
STAY_LOOKUP = [("permanent","Permanent","Permanent residential care"),
               ("respite","Respite","Short-term respite stay"),
               ("transition","Transition","Transition care")]

def slug(name: str) -> str:
    return re.sub(r"[^a-z0-9]+", "-", name.lower()).strip("-")

def excel_image_urls(g):
    urls = []
    for h in ("Image 1 URL", "Image 2 URL", "Image 3 URL"):
        v = g(h)
        if v and str(v).strip():
            urls.append(str(v).strip())
    for part in str(g("More Image URLs") or "").split(" | "):
        part = part.strip()
        if part:
            urls.append(part)
    return urls

def source_folders_by_slug():
    out = {}
    for p in SOURCE_IMAGES.iterdir():
        if not p.is_dir() or p.name.startswith("_"):
            continue
        m = re.match(r"^(\d+)-(.+)$", p.name)
        if m:
            out[m.group(2)] = p
    return out

def progress_path_for_url(entry, url):
    if not entry:
        return None
    for im in entry.get("images") or []:
        if im.get("url") == url and im.get("path"):
            return pathlib.Path(im["path"])
    return None

def pick_slot_file(src_folder, slot, excel_url, progress_entry, decisions, home_id, home_name):
    """One file per slot. Prefer the scrape path for the Excel URL; else .jpg, then .jpeg, .png, .webp."""
    candidates = []
    for f in src_folder.iterdir():
        if not f.is_file() or f.suffix.lower() not in IMAGE_EXTS:
            continue
        m = re.match(rf"^0*{slot}\.(jpg|jpeg|png|webp)$", f.name, re.I)
        if m:
            candidates.append(f)
    if not candidates:
        return None
    preferred = None
    prog_path = progress_path_for_url(progress_entry, excel_url) if excel_url else None
    if prog_path is not None:
        for f in candidates:
            if f.resolve() == prog_path.resolve() or f.name == prog_path.name:
                preferred = f
                break
    if preferred is None:
        preferred = sorted(candidates, key=lambda f: (EXT_PREF.get(f.suffix.lower(), 9), f.name))[0]
    skipped = [f.name for f in candidates if f != preferred]
    if skipped:
        decisions.append({
            "homeID": home_id,
            "name": home_name,
            "slot": slot,
            "kept": preferred.name,
            "skipped": skipped,
            "reason": (
                "Both " + " and ".join(sorted(f.name for f in candidates)) +
                " were in the source folder. " +
                ("The Excel URL for this slot was saved as " + preferred.name +
                 " in the scrape, so that file was kept." if prog_path is not None and preferred.name == (prog_path.name if prog_path else "")
                 else "Preferred .jpg over the other format for the same slot.")
            ),
        })
    return preferred

def sync_home_photos(homes_meta):
    """Copy (never move or delete) source photos into HomePhotos/ARCH-xxxxx/.
    Only the 368 current homes. Skips _thumbs and folders for dropped rows."""
    import shutil
    folders = source_folders_by_slug()
    progress = json.loads(PROGRESS.read_text()) if PROGRESS.exists() else {}
    # progress is keyed by original Excel row number (string)
    progress_by_name = {v["name"]: v for v in progress.values()}
    PHOTOS_DIR.mkdir(parents=True, exist_ok=True)
    decisions = []
    manifest_homes = {}
    for meta in homes_meta:
        hid, name, urls = meta["id"], meta["name"], meta["excelURLs"]
        src = folders.get(slug(name))
        if src is None:
            raise SystemExit(f"No source folder for {hid} {name!r} slug={slug(name)!r}")
        dest = PHOTOS_DIR / hid
        dest.mkdir(parents=True, exist_ok=True)
        entry = progress_by_name.get(name)
        # Discover slot numbers actually present (and any implied by Excel URL count)
        slots = set()
        for f in src.iterdir():
            m = re.match(r"^(\d+)\.(jpg|jpeg|png|webp)$", f.name, re.I)
            if m:
                slots.add(int(m.group(1)))
        for i in range(1, len(urls) + 1):
            slots.add(i)
        photo_names = []
        for slot in sorted(slots):
            excel_url = urls[slot - 1] if slot - 1 < len(urls) else None
            chosen = pick_slot_file(src, slot, excel_url, entry, decisions, hid, name)
            if chosen is None:
                continue
            dest_name = f"{slot:02d}{chosen.suffix.lower()}"
            dest_path = dest / dest_name
            if not dest_path.exists() or dest_path.stat().st_size != chosen.stat().st_size:
                shutil.copy2(chosen, dest_path)
            photo_names.append(f"{hid}/{dest_name}")
        # Remove leftover dest files that we did not choose (e.g. a previous 02.webp)
        keep = {pathlib.Path(p).name for p in photo_names}
        for f in list(dest.iterdir()):
            if f.is_file() and f.name not in keep:
                # Only clean files we ourselves may have copied earlier; never touch the source.
                f.unlink()
        manifest_homes[hid] = {
            "name": name,
            "sourceFolder": src.name,
            "photoFileNames": photo_names,
            "scrapeImageURLs": urls,  # scrape source only; the app does not use these
        }
    manifest = {
        "_note": (
            "Local photos for the 368 current homes, in Excel column order "
            "(C, D, E, then F split on ' | '). Paths are relative to this HomePhotos folder's parent "
            "(or to the HomePhotos folder itself as ARCH-xxxxx/01.jpg). "
            "scrapeImageURLs are the original remote URLs from the Excel and are not used by the app. "
            "Source files were copied from /workspace/aged-care-home-images; that folder was not moved or deleted. "
            "_thumbs and folders for dropped rows were not included."
        ),
        "decisions": decisions,
        "homes": manifest_homes,
    }
    (PHOTOS_DIR / "manifest.json").write_text(json.dumps(manifest, indent=2, ensure_ascii=False))
    return manifest

def title_case(s):
    if not s: return s
    small = {"of","and","the"}
    out=[]
    for i,w in enumerate(str(s).lower().split()):
        out.append(w if (i and w in small) else w[:1].upper()+w[1:])
    return " ".join(out)

def main():
    tag_strings = {t[0] for t in TAGS}
    assert len(TAGS)==74 and len(tag_strings)==74
    wb = openpyxl.load_workbook(XLSX, read_only=True)
    rows = list(wb.active.iter_rows(values_only=True))
    hdr = list(rows[0]); col = {h:i for i,h in enumerate(hdr)}
    homes=[]; counts=collections.Counter(); unknown=collections.Counter()
    for r in rows[1:]:
        g=lambda h: r[col[h]]
        raw_tags=[t.strip() for t in (g("Tags") or "").split(",") if t.strip()]
        for t in raw_tags:
            counts[t]+=1
            if t not in tag_strings: unknown[t]+=1
        imgs = excel_image_urls(g)
        star=int(str(g("Star Rating")).split()[0])
        prog={"Residential Care":"residentialCare","Transition Care Program":"transitionCareProgram","NATSIFAC Program":"natsifacProgram"}[g("Program payment type")]
        homes.append({
          "id": g("Home ID"),
          "name": g("ARCH/Branch name"),
          "providerName": g("Registered Provider name"),
          "programType": prog,
          "starRating": star,
          "phone": str(g("Phone")),
          "website": g("Website"),
          "about": g("About this home") or None,
          "address": {"line1": g("ARCH/Branch physical address- line 1"),
                      "suburb": g("ARCH/Branch physical suburb"),
                      "state": g("ARCH/Branch physical state"),
                      "postcode": str(g("ARCH/Branch physical postcode"))},
          "coordinate": {"latitude": float(g("Latitude")), "longitude": float(g("Longitude"))},
          "photoFileNames": [],  # filled after local photos are resolved
          "tags": [t for t in raw_tags if t in tag_strings and not t.endswith(" Stars") and t!="No current compliance notices"],
        })
        homes[-1]["_excelImageURLs"] = imgs  # temporary, stripped before write
    assert not unknown, unknown
    assert len({h["id"] for h in homes})==len(homes)
    manifest = sync_home_photos([
        {"id": h["id"], "name": h["name"], "excelURLs": h.pop("_excelImageURLs")}
        for h in homes
    ])
    for h in homes:
        h["photoFileNames"] = manifest["homes"][h["id"]]["photoFileNames"]
    d=ROOT/"data"
    (d/"homes.json").write_text(json.dumps(homes,indent=1,ensure_ascii=False))
    pick=[h for h in homes if h["name"] in ("Mercy Place East Melbourne","Coppin Centre")]
    sample={"_note":"Real rows from the Excel (values unchanged) plus local photoFileNames under HomePhotos/. 'display' blocks show app-side title-casing only; the Excel stays ALL CAPS.",
            "homes":[dict(h, display={"addressLine":f'{title_case(h["address"]["line1"])}, {title_case(h["address"]["suburb"])} {h["address"]["state"]} {h["address"]["postcode"]}',
                                       "suburbLine":f'{title_case(h["address"]["suburb"])} {h["address"]["state"]} {h["address"]["postcode"]}'}) for h in pick]}
    (d/"sample-homes.json").write_text(json.dumps(sample,indent=2,ensure_ascii=False))
    gname=dict(GROUPS)
    (d/"tags.json").write_text(json.dumps({"groups":[{"id":g,"title":t,"tags":[{"id":c,"excelValue":s,"label":lab,"homeCount":counts.get(s,0)} for s,c,gg,lab in TAGS if gg==g]} for g,t in GROUPS]},indent=2))
    case={t[0]:t[1] for t in TAGS}
    (d/"questionnaire-tag-lookup.json").write_text(json.dumps({
      "_note":"Maps questionnaire answers to the existing 74 tags. Empty list = answer is kept but cannot score.",
      "interests":[{"id":i,"label":l,"tags":[case[t] for t in ts],"excelValues":ts,"homesWithAny":sum(1 for h in homes if set(ts)&set(h["tags"]))} for i,l,ts in INTEREST_LOOKUP],
      "careNeeds":[{"id":i,"label":l,"subtitle":s,"tags":[case[t] for t in ts],"excelValues":ts,"homesWithAny":sum(1 for h in homes if set(ts)&set(h["tags"]))} for i,l,s,ts in CARE_LOOKUP],
      "stayTypes":[{"id":i,"label":l,"tag":case[t],"excelValue":t,"homes":counts.get(t,0)} for i,l,t in STAY_LOOKUP],
    },indent=2))
    # Generated Swift
    sw=["// GENERATED by scripts/export_models_data.py from the Excel Tags column (L). Do not hand-edit.",
        "// rawValue == exact Excel string, so `Tag(rawValue:)` decodes the column directly.","",
        "import Foundation","","enum TagGroup: String, Codable, CaseIterable, Sendable {"]
    sw+= [f'    case {g}' for g,_ in GROUPS]
    sw+= ["","    var title: String {","        switch self {"]+[f'        case .{g}: return "{t}"' for g,t in GROUPS]+["        }","    }","}","",
          "enum Tag: String, Codable, CaseIterable, Hashable, Sendable {"]
    cur=None
    for s,c,g,lab in TAGS:
        if g!=cur: sw.append(f"    // {gname[g]}"); cur=g
        sw.append(f'    case {c} = "{s}"   // {counts.get(s,0)} of {len(homes)} homes')
    sw+= ["","    var group: TagGroup {","        switch self {"]
    for g,_ in GROUPS:
        cs=[f'.{c}' for s,c,gg,l in TAGS if gg==g]
        sw.append(f"        case {', '.join(cs)}:\n            return .{g}")
    sw+= ["        }","    }","","    /// Short label for chips and lists.","    var label: String {","        switch self {"]
    sw+= [f'        case .{c}: return "{l.replace(chr(34),chr(92)+chr(34))}"' for s,c,g,l in TAGS]
    sw+= ["        }","    }","","    /// Star and compliance tags duplicate AP/AQ. Home.tags never stores them; star comes from AP.",
          "    var isStoredOnHome: Bool { group != .starRating && group != .compliance }",
          "","    /// On every home in the current data, so it cannot tell homes apart.",
          "    var isOnEveryHome: Bool { self == .governmentFunded || self == .permanentResidentialCare }","}",""]
    (ROOT/"Swift"/"Tag.swift").write_text("\n".join(sw))
    print(len(homes),"homes;",len(counts),"distinct tags in use; zero-count:",[s for s,*_ in TAGS if not counts.get(s)])
    dist = collections.Counter(len(h["photoFileNames"]) for h in homes)
    print("photos", dict(sorted(dist.items())), "max", max(dist), "files", sum(len(h["photoFileNames"]) for h in homes), "decisions", manifest.get("decisions"))

if __name__=="__main__": main()
