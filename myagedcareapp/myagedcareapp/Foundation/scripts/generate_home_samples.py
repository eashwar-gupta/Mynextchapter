#!/usr/bin/env python3
"""Generate Swift/HomeSamples.swift from data/homes.json (reference only).
Does not read or write the Excel, and does not change HomePhotos."""
import json, re, pathlib
ROOT = pathlib.Path(__file__).resolve().parent.parent

def swift_str(s: str) -> str:
    return '"' + s.replace('\\', '\\\\').replace('"', '\\"').replace('\n', '\\n').replace('\r', '') + '"'

def swift_opt_str(s):
    return 'nil' if s is None or s == '' else swift_str(s)

def main():
    homes = json.loads((ROOT / 'data' / 'homes.json').read_text())
    tag_text = (ROOT / 'Swift' / 'Tag.swift').read_text()
    tag_map = dict((excel, case) for case, excel in re.findall(r'case (\w+) = "([^"]+)"', tag_text))
    skip = {'2 Stars', '3 Stars', '4 Stars', '5 Stars', 'No current compliance notices'}
    star_case = {1: '.one', 2: '.two', 3: '.three', 4: '.four', 5: '.five'}
    prog_case = {
        'residentialCare': '.residentialCare',
        'transitionCareProgram': '.transitionCareProgram',
        'natsifacProgram': '.natsifacProgram',
    }
    lines = [
        '// HomeSamples.swift',
        '// Static sample homes for the happy flow. The app uses `HomeSamples`, not homes.json.',
        '// Generated from data/homes.json (reference only). Photo names are 01.jpg…40.jpg, reused.',
        '// Do not hand-edit; regenerate with scripts/generate_home_samples.py if the reference JSON changes.',
        '',
        'import Foundation',
        '',
        'let HomeSamples: [Home] = [',
    ]
    missing = set()
    for h in homes:
        tags = []
        for t in h['tags']:
            if t in skip:
                continue
            if t not in tag_map:
                missing.add(t)
                continue
            tags.append('.' + tag_map[t])
        photos = ', '.join(swift_str(p) for p in h['photoFileNames'])
        addr, coord = h['address'], h['coordinate']
        lines += [
            '    Home(',
            f'        id: HomeID({swift_str(h["id"])}),',
            f'        name: {swift_str(h["name"])},',
            f'        providerName: {swift_opt_str(h.get("providerName"))},',
            f'        programType: {prog_case[h["programType"]]},',
            f'        starRating: {star_case[int(h["starRating"])]},',
            f'        phone: {swift_str(h["phone"])},',
            f'        website: URL(string: {swift_str(h["website"])})!,',
            f'        about: {swift_opt_str(h.get("about"))},',
            f'        address: Address(line1: {swift_str(addr["line1"])}, suburb: {swift_str(addr["suburb"])}, state: {swift_str(addr["state"])}, postcode: {swift_str(addr["postcode"])}),',
            f'        coordinate: Coordinate(latitude: {repr(float(coord["latitude"]))}, longitude: {repr(float(coord["longitude"]))}),',
            f'        photoFileNames: [{photos}],',
            f'        tags: [{", ".join(tags)}]',
            '    ),',
        ]
    lines += [']', '']
    if missing:
        raise SystemExit(f'unmapped tags: {missing}')
    out = ROOT / 'Swift' / 'HomeSamples.swift'
    out.write_text('\n'.join(lines))
    print(f'wrote {out} ({len(homes)} homes)')

if __name__ == '__main__':
    main()
