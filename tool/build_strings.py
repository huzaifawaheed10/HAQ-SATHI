"""Builds lib/l10n/app_en.arb and app_ur.arb from tool/strings.txt."""
import json
import pathlib
import re

ROOT = pathlib.Path(__file__).resolve().parent.parent
ENGLISH, URDU = {"@@locale": "en"}, {"@@locale": "ur"}

for number, line in enumerate(
    (ROOT / "tool/strings.txt").read_text(encoding="utf-8").splitlines(), 1
):
    if not line.strip() or line.startswith("#"):
        continue
    parts = line.split("|")
    if len(parts) != 3 or not all(part.strip() for part in parts):
        raise SystemExit(f"strings.txt:{number}: expected key|English|Urdu")
    key, english, urdu = parts
    if key in ENGLISH:
        raise SystemExit(f"strings.txt:{number}: duplicate key {key}")
    # A brace after `=1` or `other` opens a plural branch, not a placeholder.
    names = [re.findall(r"(?<!=\d)(?<!other)\{(\w+)(?=[,}])", text) for text in (english, urdu)]
    # `km` takes preformatted text although its placeholder is a number.
    names = [
        list(dict.fromkeys(n for n in found if not n.isdigit())) for found in names
    ]
    if set(names[0]) != set(names[1]):
        raise SystemExit(f"strings.txt:{number}: placeholders differ in {key}")
    ENGLISH[key], URDU[key] = english, urdu
    if names[0]:
        ENGLISH[f"@{key}"] = {
            "placeholders": {
                name: {
                    "type": "int" if name in ("n", "m") and key != "km" else "String"
                }
                for name in names[0]
            }
        }

for name, data in (("en", ENGLISH), ("ur", URDU)):
    path = ROOT / f"lib/l10n/app_{name}.arb"
    path.write_text(
        json.dumps(data, ensure_ascii=False, indent=2) + "\n",
        encoding="utf-8",
        newline="\n",
    )
print(len(URDU) - 1, "strings")
