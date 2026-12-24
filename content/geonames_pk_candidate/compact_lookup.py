"""Review-only indexed lookup; never connected to application or GPS data."""
import gzip
import json
import sqlite3
import sys
from pathlib import Path

from matching_review import normalize


def build(snapshot, reviewed_file, output):
    if output.exists():
        raise FileExistsError(output)
    db = sqlite3.connect(output)
    try:
        db.executescript('''
            PRAGMA journal_mode=DELETE;
            CREATE TABLE places(id INTEGER PRIMARY KEY, name TEXT NOT NULL,
              feature TEXT NOT NULL, admin1 TEXT NOT NULL, admin2 TEXT NOT NULL,
              latitude REAL NOT NULL, longitude REAL NOT NULL);
            CREATE TABLE names(name TEXT NOT NULL, id INTEGER NOT NULL,
              PRIMARY KEY(name,id)) WITHOUT ROWID;
            CREATE TABLE reviewed(name TEXT NOT NULL, id INTEGER NOT NULL,
              PRIMARY KEY(name,id)) WITHOUT ROWID;
        ''')
        with gzip.open(snapshot, 'rt', encoding='utf-8') as source, db:
            for line in source:
                p = json.loads(line)
                db.execute('INSERT INTO places VALUES(?,?,?,?,?,?,?)',
                           (p['id'], p['source_name'], p['feature_code'], p['admin1'], p['admin2'], p['latitude'], p['longitude']))
                names = [p['source_name'], p['ascii_name'], *p['collision_names'],
                         *(a['name'] for a in p['aliases'])]
                db.executemany('INSERT OR IGNORE INTO names VALUES(?,?)',
                               ((normalize(n), p['id']) for n in names if normalize(n)))
            overlay = json.loads(reviewed_file.read_text(encoding='utf-8'))['aliases']
            for item in overlay:
                row = db.execute('SELECT feature FROM places WHERE id=?', (item['id'],)).fetchone()
                if not row or row[0] != item['feature_code'] or row[0] not in ('PPLA', 'PPLC'):
                    raise ValueError('Reviewed overlay does not match snapshot')
                for lang in ('en', 'ur'):
                    key = normalize(item[lang])
                    if not db.execute('SELECT 1 FROM names WHERE name=? AND id=?', (key, item['id'])).fetchone():
                        raise ValueError('Reviewed name missing from snapshot')
                    db.execute('INSERT OR IGNORE INTO reviewed VALUES(?,?)', (key, item['id']))
        db.execute('VACUUM')
    finally:
        db.close()


def lookup(db, name, confirmed_id=None):
    """No automatic choice on collisions; confirmed ID must have reviewed alias."""
    key = normalize(name)
    if not key:
        return None
    ids = db.execute('SELECT id FROM names WHERE name=? LIMIT 2', (key,)).fetchall()
    if confirmed_id is None:
        if len(ids) != 1:
            return None
        confirmed_id = ids[0][0]
    # Explicit selection does not make an unreviewed alias trustworthy.
    return db.execute('''SELECT p.id,p.name,p.feature,p.admin1,p.admin2,p.latitude,p.longitude
        FROM places p JOIN reviewed r ON r.id=p.id
        WHERE r.name=? AND p.id=?''', (key, confirmed_id)).fetchone()


if __name__ == '__main__':
    if len(sys.argv) != 4:
        raise SystemExit('Usage: python compact_lookup.py <snapshot.gz> <reviewed.json> <new-output.sqlite>')
    build(*(Path(x) for x in sys.argv[1:]))
