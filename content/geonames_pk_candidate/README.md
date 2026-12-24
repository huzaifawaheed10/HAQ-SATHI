# Pakistan populated-place reference — review candidate

**The app does not use this data (since 2026-12-25).** The derived SQLite index
was bundled for a provisional Android-only local preview, which is removed. The
index is kept here as `geonames_pk_candidate.sqlite`; it is not approved for
production distance use. The original JSONL
snapshot remains a candidate for evaluation, not an authoritative or complete list of
Pakistani cities and not a collection of lawyer office locations. Its points are
approximate source-provided place coordinates; they have not been surveyed or
independently verified as city centres. No Citizen GPS data is present.

## Source, licence and attribution

GeoNames Pakistan gazetteer and Pakistan alternate-name extracts, downloaded
2026-12-20 from:

- https://download.geonames.org/export/dump/PK.zip
- https://download.geonames.org/export/dump/alternatenames/PK.zip
- Source readme and licence: https://download.geonames.org/export/dump/readme.txt

The gazetteer readme identifies **Creative Commons Attribution 4.0** and
provides the data as-is without warranties of accuracy, timeliness or
completeness. Attribution for any future redistribution should identify the
source, link the licence, identify modifications, and avoid implying GeoNames
endorsement. Proposed notice:

> Contains data from GeoNames (https://www.geonames.org/), licensed under
> CC BY 4.0 (https://creativecommons.org/licenses/by/4.0/). Modified by
> HaqSathi: selected Pakistan populated-place records, retained English and Urdu
> tagged aliases and other names for collision checks, and converted to JSONL.
> Source downloads: 2026-12-20. GeoNames does not endorse HaqSathi.

The separate GeoNames postal-code dataset is not used here. Licence review of
the actual distribution and final in-app attribution placement remains a gate.

## Version and contents

The snapshot version is the **download date**, not a GeoNames release tag. The
source archives are in ignored `build/geonames_research/` and are not required
at runtime. Downloaded file hashes:

| Input | SHA-256 |
| --- | --- |
| Pakistan gazetteer | `4fac04caee6622f0f970ca4c45869778ac8b8cca5b2af7d6edfaf5c55ea68f46` |
| Pakistan alternate names | `3f0946b1b5db1634454dd13d1233f09531e2804286b8732819e9194f6caefd79` |

`geonames-pk-populated-2026-12-20.jsonl.gz` is **4,389,470 bytes compressed**
(42,005,209 bytes uncompressed), SHA-256
`73b9b293500017582cf079f07bd28f084820c2763e3ecaf02c295431b5e3a26f`.
It has 150,427 records with GeoNames feature class `P` and country `PK`:

| Source admin1 code | Records |
| --- | ---: |
| 02 | 16,860 |
| 03 | 25,860 |
| 04 | 62,945 |
| 05 | 36,475 |
| 06 | 4,781 |
| 07 | 2,950 |
| 08 | 554 |
| Missing | 2 |

These are source codes and counts, not proof that all communities, disputed
areas, spellings or locally defined cities are covered. The extract includes
3,514 `PPLX` sections, 923 `PPLQ` abandoned places, 154 `PPLW` destroyed
places and other place subtypes. They are retained for coverage and collision
checking, **not approved as city-centre matches**. Selecting eligible feature
types and validating geographic coverage requires further review.

11,694 records contain an English-tagged alias and 678 contain an Urdu-tagged
alias; 11,691 and 672 respectively have at least one non-historical alias with
no `valid_to` value. Source flags do not prove a name is correct or current.
Most records lack a tagged Urdu alias; none is invented. Aliases and other
names in the snapshot are **source data, not individually reviewed**.

`reviewed_aliases.json` contains eight aliases for four design-example places
that were cross-checked against the GeoNames source. This is a source check,
not independent linguistic review or approval of a coordinate. The rest of
the nationwide aliases remain unreviewed. Coverage against an approved city
catalogue and representative local validation are still needed.

## Matching and limitations

`matching_review.py` is a review-only prototype. It normalizes Unicode with
NFKC, case-folds and collapses whitespace; it does not guess, transliterate,
remove punctuation/diacritics or use fuzzy matching. It checks collisions
across all retained source records and aliases, including historical and
unreviewed names. It returns an ID only when the exact normalized input maps
to one source record and the name is in the four-place source-checked overlay.
Only the source-checked `PPLA` and `PPLC` feature types used in that overlay
are eligible for this prototype; extending that set requires review.
Missing, ambiguous and unreviewed inputs return `None`: a future UI must show
distance unavailable. The separate Android local preview described below does
not use this Python prototype directly.

In this snapshot, **English “Islamabad” and “Lahore” collide** and the prototype
correctly returns unavailable even though the four-place overlay has entries
for them. An approved disambiguation design is necessary before broad use.
Current free-text profiles do not contain stable GeoNames IDs. Even a unique
name cannot prove that the intended city or a coordinate is correct.

Before connecting distance filtering, decide the supported catalogue and
feature types, source/alias review, multilingual disambiguation, city-centre
semantics, offline data size and memory strategy, and reproducible release
updates. Device-side distance filtering must see a complete eligible candidate
set before pagination and must not upload or store Citizen GPS coordinates.
The 42 MB uncompressed size and Python prototype's memory usage are not a
measured mobile footprint.

## Reproduce and check

With the two original ZIPs from the URLs above, run:

```powershell
python content/geonames_pk_candidate/build_candidate.py <gazetteer.zip> <alternatenames.zip> <output.jsonl.gz>
python content/geonames_pk_candidate/test_candidate.py -v
python content/geonames_pk_candidate/matching_review.py
```

The builder uses Python's standard library, selects class `P` / country `PK`,
validates coordinate ranges, preserves source IDs, admin codes, feature codes
and dates, adds language-tagged English/Urdu aliases with source flags, retains
other names only as collision blockers, and writes a deterministic gzip file.
The checks do not establish real-world coordinate accuracy or app integration.

## Compact indexed review prototype (2026-12-21)

`compact_lookup.py` streams the unchanged compressed snapshot into an indexed
SQLite file, retaining all 150,427 source places and their name collision keys.
The generated review file is 14,065,664 bytes in ignored `build/`; a copy was
packaged for the provisional Android preview described below. Lookups use
an indexed key and fetch at most two IDs to
detect ambiguity instead of loading the full 42 MB JSONL into memory. Actual
mobile disk, startup and peak-memory costs remain unmeasured; SQLite cache and
operating-system caching are not bounded by this prototype.

The original conservative rule still applies automatically: a normalized name
must be unique among **all** retained source names and must be in the
source-checked overlay. A collision returns unavailable. A proposed additional
path accepts an explicit `confirmed_id` only for a matching source-checked
alias. It requires a future, separately reviewed user selection and must never
be filled automatically from an unreviewed alias, population, feature type or
an assumed city. It does not validate the point or turn it into an office
location. Ambiguous, missing, unreviewed and cancelled choices show distance
unavailable. The prototype accepts no Citizen GPS coordinates.

See `COLLISIONS.md` for every matching source record: 54 for English
`Islamabad` and two for `Lahore` (including the intended capital and Punjab
capital respectively). `reviewed_aliases.json` retains the four example-city
English/Urdu pairs; these were source-cross-checked only, not independently
reviewed for geographic or linguistic accuracy. Nationwide names remain
unreviewed. The selection and city-centre rules need approval before any app
integration. Full nationwide coverage or accuracy is not claimed.

To generate a new review index without overwriting an existing file:

```powershell
python content/geonames_pk_candidate/compact_lookup.py content/geonames_pk_candidate/geonames-pk-populated-2026-12-20.jsonl.gz content/geonames_pk_candidate/reviewed_aliases.json build/geonames_research/another-review.sqlite
python content/geonames_pk_candidate/test_compact_lookup.py -v
```

## Android native benchmark (2026-12-21)

An isolated debug APK (`com.huzaifawaheed.haqsathi.geobenchmark`) was built
using the existing Android SDK, without new dependencies or Internet/location
permissions. It copied the candidate SQLite asset into its own app storage,
opened it read-only, and ran the same indexed queries and reviewed-name checks.
It does not use Flutter, the development account, a backend, or Citizen GPS.
The installed database SHA-256 matched the local index
`3d1e16b286b13cd3e2031ce8c98da80a43d3f62ebc9fafb309e58223d2e6f559`.
The original gzipped snapshot hash remained unchanged.

Device: Xiaomi 23129RN51X, Android 16 / API 36, `armeabi-v7a`. APK size was
6,283,676 bytes; its SQLite asset occupied 6,271,374 compressed bytes inside
the APK and 14,065,664 bytes after extraction. The first installed run spent
285.840 ms copying/decompressing the asset and 7.784 ms opening SQLite; a later
fresh-process run reused the extracted database and opened it in 7.870 ms.
A separate cold `am start -W` launch-only baseline took 783 ms (`TotalTime`),
without database initialization. It is not a Flutter startup measurement or a
combined first-install startup figure. The workload launch took 5,622 ms but
included all 4,500 synchronous timed lookups, so must not be treated as ordinary
startup time.

The following latest fresh-process run reports the first call for each case,
then the median and 95th percentile of 500 repeated calls per case, in
microseconds. Cases ran sequentially in the order shown, so later first calls
may benefit from warmed OS and SQLite caches. These are single-device debug
measurements, not cold-storage or production latency guarantees.

| Case | First µs | Repeat p50 µs | Repeat p95 µs | Outcome |
| --- | ---: | ---: | ---: | --- |
| Unique Peshawar | 6,971.8 | 2,525.3 | 4,015.8 | Source-checked match |
| Unique Karachi | 2,860.4 | 1,370.2 | 2,508.8 | Source-checked match |
| Unknown | 2,675.6 | 978.8 | 1,389.3 | Unavailable |
| Islamabad, ambiguous | 1,187.0 | 617.2 | 1,055.5 | Unavailable |
| Lahore, ambiguous | 1,163.3 | 537.5 | 963.6 | Unavailable |
| Unique unreviewed name | 2,243.1 | 1,344.9 | 1,826.7 | Unavailable |
| Explicit source-checked Islamabad ID | 939.1 | 556.5 | 916.3 | Source-checked match |
| Explicit source-checked Lahore ID | 865.8 | 540.8 | 901.2 | Source-checked match |
| Wrong Lahore ID | 861.8 | 497.5 | 805.2 | Unavailable |

At the end of that run, Android reported 35,759 KB PSS and Linux reported
112,388 KB `VmHWM` (process peak resident set). They cover the whole native
process, not just SQLite; PSS is a single end-of-run sample, not peak PSS.
The Java harness uses NFKC and lowercase for these ASCII inputs; it is not a
complete implementation or benchmark of Python's Unicode case-folding rules.
It asserts each expected result but does not validate actual city-centre
accuracy, user confirmation UI, real directory results or full app behavior.
Benchmark sources, APK and tag-filtered logs remain in ignored
`build/geonames_android_benchmark/`; no production app integration was made.

## Unicode and Urdu review (2026-12-21)

The Python SQLite prototype passed tests for source-checked Urdu names,
full-width Latin NFKC normalization, unknown variants, and ambiguous Lahore
requiring its exact source-checked ID. Arabic and Urdu heh variants and a
trailing zero-width joiner are not silently equated. These tests do not
approve the aliases or establish a safe nationwide disambiguation policy.

A local desktop Java probe confirmed that Java NFKC plus lowercase is not
equivalent to Python NFKC plus case-folding: for example, `Straße` retains
`ß` under Java lowercase but becomes `strasse` under Python case-folding.
The Android benchmark used the Java approach for ASCII examples only and is
not evidence of Unicode parity. A compatible, tested normalization strategy
and explicit review status are required before the app uses the index.

## Provisional local preview (2026-12-21, removed 2026-12-25)

The owner had the preview removed from the app. This section describes it as it
was.

The owner approved using the four source-cross-checked city aliases as
**provisional local choices**. The Screen 15 preview sends typed names only to
an Android platform channel, and accepts exactly the English or Urdu aliases
in the bundled source-check overlay. Unrecognized normalization variants fail
closed; the app does not reuse Java lowercase as a general Unicode case-fold.
The native lookup verifies the alias/ID pair in the read-only SQLite index and
requires an explicit user tap, including for colliding names. The preview
never returns coordinates, uses GPS, changes directory queries or enables
distance, sorting or distance pagination. Selection is discarded when the
sheet closes. Android extracts the public place index to app cache; no Citizen
coordinates are stored. Unsupported platforms show a safe error.

The final Android debug APK contains the 14,065,664-byte index as a
6,804,151-byte compressed asset and the alias overlay as a 385-byte compressed
asset. The total debug APK was 207,068,182 bytes; no baseline delta or release
size was measured. Flutter process memory impact is unmeasured. The earlier
native benchmark's PSS and VmHWM values describe its whole separate process,
not the Flutter app. Python tests cover NFKC, Urdu and ambiguous names; the
Flutter widget tests cover Urdu/RTL with a fake lookup. The offline Android
review app exercised native Lahore ambiguity, explicit choice and unavailable
distance, but Urdu text was not exercised through the actual Android channel.
Independent review of aliases and coordinates and broader Unicode support
remain open before distance integration.
