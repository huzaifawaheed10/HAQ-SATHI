"""Conservative review-only name matching, not connected to HaqSathi."""

import collections
import gzip
import json
import unicodedata
from pathlib import Path

SOURCE_CHECKED_TYPES = frozenset({'PPLA', 'PPLC'})


def normalize(value):
    # No transliteration, punctuation/diacritic removal or fuzzy matching.
    return ' '.join(unicodedata.normalize('NFKC', value).casefold().split())


def collision_index(places):
    index = collections.defaultdict(set)
    for place in places:
        # Include all source records and all source aliases as collision blockers,
        # even historical or unreviewed records. A non-match is safer than a guess.
        names = [place['source_name'], place['ascii_name']]
        names.extend(alias['name'] for alias in place['aliases'])
        names.extend(place['collision_names'])
        for name in names:
            key = normalize(name)
            if key:
                index[key].add(place['id'])
    return index


def resolve_reviewed(name, index, reviewed):
    """Return a source-checked ID only on one exact, non-colliding match.

    Callers must display distance unavailable when this returns None. This is
    a review prototype, not approved or connected to application logic.
    """
    key = normalize(name)
    ids = index.get(key, set())
    if len(ids) != 1:
        return None
    place_id = next(iter(ids))
    if any(row['id'] == place_id and row.get('feature_code') in SOURCE_CHECKED_TYPES
           and key in (normalize(row['en']), normalize(row['ur']))
           for row in reviewed):
        return place_id
    return None


def load_places(path):
    with gzip.open(path, 'rt', encoding='utf-8') as data:
        return [json.loads(line) for line in data]


if __name__ == '__main__':
    root = Path(__file__).resolve().parent
    places = load_places(root / 'geonames-pk-populated-2026-12-20.jsonl.gz')
    reviewed = json.loads((root / 'reviewed_aliases.json').read_text(encoding='utf-8'))['aliases']
    index = collision_index(places)
    for row in reviewed:
        for language in ('en', 'ur'):
            result = resolve_reviewed(row[language], index, reviewed)
            print(f"{row['id']} {language}: {'unique source-checked match' if result == row['id'] else 'unavailable (collision or missing)'}")
