"""Lists what still blocks a public Google Play release. Changes nothing."""
import json
import pathlib
import re
import urllib.request

ROOT = pathlib.Path(__file__).resolve().parent.parent
problems = []


def need(ok, message):
    print("ok     " if ok else "MISSING", message)
    if not ok:
        problems.append(message)


config = json.loads((ROOT / "supabase.local.json").read_text(encoding="utf-8"))
content = json.loads(
    (ROOT / "assets/content/published.json").read_text(encoding="utf-8")
)
need((ROOT / "android/key.properties").exists(), "upload signing key")
need(bool(config.get("SUPPORT_EMAIL")), "SUPPORT_EMAIL in supabase.local.json")
policy = config.get("PRIVACY_POLICY_URL", "")
need(policy.startswith("https://"), "PRIVACY_POLICY_URL in supabase.local.json")
for name in ("privacy", "delete-account"):
    page = (ROOT / f"store/web/{name}.html").read_text(encoding="utf-8")
    need("_HERE" not in page, f"real contact details in store/web/{name}.html")
need(len(content["articles"]) >= 25, "25 reviewed articles in the app package")
need(content["guide"] is not None, "reviewed arrest guide in the app package")
need(bool(content["helplines"]), "checked helplines in the app package")
request = urllib.request.Request(
    f"{config['SUPABASE_URL']}/auth/v1/settings",
    headers={"apikey": config["SUPABASE_PUBLISHABLE_KEY"]},
)
with urllib.request.urlopen(request, timeout=30) as response:
    external = json.load(response)["external"]
need(external.get("google") is True, "Google sign-in switched on in Supabase")
need(external.get("facebook") is True, "Facebook sign-in switched on in Supabase")
version = re.search(
    r"^version: (\S+)$", (ROOT / "pubspec.yaml").read_text(encoding="utf-8"), re.M
)
print("version", version.group(1), "(the number after + must rise with every upload)")
print("\nReady." if not problems else f"\n{len(problems)} item(s) left.")
raise SystemExit(1 if problems else 0)
