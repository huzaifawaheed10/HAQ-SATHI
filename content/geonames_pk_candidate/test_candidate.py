"""Offline checks for the unbundled candidate and conservative matching prototype."""

import hashlib
import json
import unittest
from pathlib import Path

from matching_review import collision_index, load_places, normalize, resolve_reviewed


ROOT = Path(__file__).resolve().parent


class CandidateTest(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.path = ROOT / 'geonames-pk-populated-2026-12-20.jsonl.gz'
        cls.places = load_places(cls.path)
        cls.by_id = {place['id']: place for place in cls.places}
        cls.reviewed = json.loads((ROOT / 'reviewed_aliases.json').read_text(encoding='utf-8'))['aliases']

    def test_snapshot_integrity_and_scope(self):
        self.assertEqual(hashlib.sha256(self.path.read_bytes()).hexdigest(),
                         '73b9b293500017582cf079f07bd28f084820c2763e3ecaf02c295431b5e3a26f')
        self.assertEqual(len(self.places), 150427)
        self.assertEqual(len(self.by_id), len(self.places))
        self.assertTrue(all(p['country'] == 'PK' and p['feature_code'].startswith('PPL')
                            and -90 <= p['latitude'] <= 90 and -180 <= p['longitude'] <= 180
                            for p in self.places))
        self.assertTrue({'02', '03', '04', '05', '06', '07', '08'}.issubset(
            {p['admin1'] for p in self.places}))
        self.assertEqual(sum(not p['admin1'] for p in self.places), 2)

    def test_source_checked_aliases_exist_in_snapshot(self):
        for item in self.reviewed:
            place = self.by_id[item['id']]
            self.assertEqual(place['feature_code'], item['feature_code'])
            for language in ('en', 'ur'):
                self.assertIn((language, item[language]),
                              {(alias['language'], alias['name']) for alias in place['aliases']})
                self.assertTrue(any(alias['language'] == language and alias['name'] == item[language]
                                    and not alias['historical'] and not alias['valid_to']
                                    for alias in place['aliases']))

    def test_unreviewed_unknown_and_colliding_names_never_resolve(self):
        def place(identifier, name, *aliases):
            return {'id': identifier, 'source_name': name, 'ascii_name': name,
                    'aliases': [{'name': alias} for alias in aliases], 'collision_names': []}
        places = [place(1, 'Shared', 'Reviewed'), place(2, 'shared', 'Other'),
                  place(3, 'Unique'), place(4, 'Historical', 'Reviewed')]
        index = collision_index(places)
        reviewed = [{'id': 1, 'feature_code': 'PPLA', 'en': 'Reviewed', 'ur': 'مجاز'},
                    {'id': 3, 'feature_code': 'PPLA', 'en': 'Unique', 'ur': 'واحد'}]
        self.assertIsNone(resolve_reviewed(' shared ', index, reviewed))
        self.assertIsNone(resolve_reviewed('Reviewed', index, reviewed))
        self.assertIsNone(resolve_reviewed('Other', index, reviewed))
        self.assertIsNone(resolve_reviewed('Unknown', index, reviewed))
        self.assertEqual(resolve_reviewed(' UNIQUE ', index, reviewed), 3)
        self.assertEqual(normalize('  A\tB  '), 'a b')

    def test_real_source_collision_index_includes_all_names(self):
        index = collision_index(self.places)
        self.assertGreater(sum(len(ids) > 1 for ids in index.values()), 0)
        self.assertIsNone(resolve_reviewed('', index, self.reviewed))
        for row in self.reviewed:
            for language in ('en', 'ur'):
                result = resolve_reviewed(row[language], index, self.reviewed)
                if result is not None:
                    self.assertEqual(result, row['id'])
                    self.assertEqual(index[normalize(row[language])], {row['id']})


if __name__ == '__main__':
    unittest.main()
