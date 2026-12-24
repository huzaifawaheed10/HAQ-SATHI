"""Create a review-only Pakistan populated-place snapshot from GeoNames ZIPs.

Usage: python build_candidate.py <gazetteer.zip> <alternatenames.zip> <output.gz>
No network access or application data is used by this script.
"""

import collections
import gzip
import hashlib
import json
import math
import sys
import zipfile
from pathlib import Path


def digest(path):
    return hashlib.sha256(path.read_bytes()).hexdigest()


def build(gazetteer, alternates, output):
    places = {}
    with zipfile.ZipFile(gazetteer) as archive, archive.open('PK.txt') as data:
        for raw in data:
            row = raw.decode('utf-8').rstrip('\n').split('\t')
            if len(row) != 19:
                raise ValueError('Unexpected gazetteer field count')
            if row[6] != 'P' or row[8] != 'PK':
                continue
            latitude, longitude = float(row[4]), float(row[5])
            if not (math.isfinite(latitude) and math.isfinite(longitude) and
                    -90 <= latitude <= 90 and -180 <= longitude <= 180):
                raise ValueError('Invalid source coordinate')
            if row[0] in places:
                raise ValueError('Duplicate GeoNames identifier')
            places[row[0]] = {
                'id': int(row[0]), 'source_name': row[1], 'ascii_name': row[2],
                'latitude': latitude, 'longitude': longitude,
                'feature_code': row[7], 'country': row[8],
                'admin1': row[10], 'admin2': row[11],
                'source_modified': row[18], 'aliases': [],
                # Include untyped names as collision blockers, never reviewed aliases.
                'collision_names': [name for name in row[3].split(',') if name],
            }
    with zipfile.ZipFile(alternates) as archive, archive.open('PK.txt') as data:
        for raw in data:
            row = raw.decode('utf-8').rstrip('\n').split('\t')
            if len(row) != 10:
                raise ValueError('Unexpected alternate-name field count')
            if row[1] not in places:
                continue
            if row[2] not in ('en', 'ur'):
                if row[3]:
                    places[row[1]]['collision_names'].append(row[3])
                continue
            places[row[1]]['aliases'].append({
                'id': int(row[0]), 'language': row[2], 'name': row[3],
                'preferred': row[4] == '1', 'short': row[5] == '1',
                'colloquial': row[6] == '1', 'historical': row[7] == '1',
                'valid_from': row[8], 'valid_to': row[9],
            })
    counts = collections.Counter(p['feature_code'] for p in places.values())
    admins = collections.Counter(p['admin1'] or '(missing)' for p in places.values())
    languages = {language: sum(any(a['language'] == language for a in p['aliases'])
                               for p in places.values()) for language in ('en', 'ur')}
    with output.open('wb') as raw, gzip.GzipFile(fileobj=raw, mode='wb', filename='', mtime=0) as result:
        for place in sorted(places.values(), key=lambda p: p['id']):
            place['aliases'].sort(key=lambda a: a['id'])
            place['collision_names'] = sorted(set(place['collision_names']))
            result.write((json.dumps(place, ensure_ascii=False, separators=(',', ':')) + '\n').encode('utf-8'))
    print(json.dumps({'records': len(places), 'feature_codes': dict(sorted(counts.items())),
                      'admin1_codes': dict(sorted(admins.items())), 'with_language_alias': languages,
                      'gazetteer_sha256': digest(gazetteer), 'alternate_sha256': digest(alternates),
                      'output_sha256': digest(output), 'output_bytes': output.stat().st_size}, indent=2))


if __name__ == '__main__':
    if len(sys.argv) != 4:
        raise SystemExit(__doc__)
    build(*(Path(value) for value in sys.argv[1:]))
