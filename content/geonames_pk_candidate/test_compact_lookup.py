import json
import sqlite3
import tempfile
import unittest
from pathlib import Path

from compact_lookup import build, lookup
from matching_review import normalize


ROOT = Path(__file__).resolve().parent


class CompactLookupTest(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.temp = tempfile.TemporaryDirectory()
        cls.path = Path(cls.temp.name) / 'lookup.sqlite'
        build(ROOT / 'geonames-pk-populated-2026-12-20.jsonl.gz', ROOT / 'reviewed_aliases.json', cls.path)
        cls.db = sqlite3.connect(cls.path)

    @classmethod
    def tearDownClass(cls):
        cls.db.close()
        cls.temp.cleanup()

    def test_nationwide_snapshot_is_retained_and_indexed(self):
        self.assertEqual(self.db.execute('SELECT count(*) FROM places').fetchone()[0], 150427)
        self.assertIn('SEARCH', str(self.db.execute('EXPLAIN QUERY PLAN SELECT id FROM names WHERE name=?', ('lahore',)).fetchall()))

    def test_collisions_require_explicit_reviewed_selection(self):
        for name, identifier in [('Islamabad', 1176615), ('Lahore', 1172451)]:
            self.assertIsNone(lookup(self.db, name))
            self.assertEqual(lookup(self.db, name, identifier)[0], identifier)
            other = self.db.execute('SELECT id FROM names WHERE name=? AND id<>? LIMIT 1', (name.lower(), identifier)).fetchone()[0]
            self.assertIsNone(lookup(self.db, name, other))

    def test_four_english_and_urdu_aliases_and_unknown(self):
        aliases = json.loads((ROOT / 'reviewed_aliases.json').read_text(encoding='utf-8'))['aliases']
        for item in aliases:
            for lang in ('en', 'ur'):
                self.assertEqual(lookup(self.db, item[lang], item['id'])[0], item['id'])
        self.assertIsNone(lookup(self.db, 'nonexistent place'))
        self.assertIsNone(lookup(self.db, 'nonexistent place', 1172451))

    def test_unicode_normalization_urdu_and_ambiguity(self):
        self.assertEqual(normalize('  Straße  '), 'strasse')
        self.assertNotEqual(normalize('لاہور'), normalize('لاهور'))
        self.assertNotEqual(normalize('لاہور'), normalize('لاہور\u200d'))
        self.assertEqual(lookup(self.db, '  پشاور  ')[0], 1168197)
        self.assertEqual(lookup(self.db, ' Ｐｅｓｈａｗａｒ ')[0], 1168197)
        self.assertIsNone(lookup(self.db, 'لاہور', 1176615))
        self.assertIsNone(lookup(self.db, 'لاهور', 1172451))
        self.assertIsNone(lookup(self.db, 'Ｌａｈｏｒｅ'))
        self.assertEqual(lookup(self.db, 'Ｌａｈｏｒｅ', 1172451)[0], 1172451)
        self.assertIsNone(lookup(self.db, 'لاہور\u200d', 1172451))


if __name__ == '__main__':
    unittest.main()
