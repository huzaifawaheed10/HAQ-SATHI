"""Copies published, reviewed content into the app for first use offline.

    python tool/bundle_content.py

Reads with the public key, so drafts can never be included.
"""
import json
import pathlib
import urllib.parse
import urllib.request

ROOT = pathlib.Path(__file__).resolve().parent.parent
config = json.loads((ROOT / "supabase.local.json").read_text(encoding="utf-8"))


def rows(table, **query):
    url = f"{config['SUPABASE_URL']}/rest/v1/{table}?{urllib.parse.urlencode(query)}"
    request = urllib.request.Request(
        url, headers={"apikey": config["SUPABASE_PUBLISHABLE_KEY"]}
    )
    with urllib.request.urlopen(request, timeout=30) as response:
        return json.load(response)


articles = rows(
    "article_versions",
    select="article_no,version,title,title_ur,official_text,summary_en,summary_ur,"
    "keywords_en,keywords_ur,source_page,amendment_label,reviewer_name,reviewed_at,status",
    status="eq.published",
)
guides = rows(
    "guide_versions",
    select="content_en,content_ur,reviewer_name",
    guide_key="eq.arrest",
    status="eq.published",
)
helplines = rows(
    "helplines",
    select="id,name_en,name_ur,phone,jurisdiction",
    active="is.true",
    verified_at="not.is.null",
    order="name_en",
)
for item in articles + guides:
    if not (item.get("reviewer_name") or "").strip():
        raise SystemExit("Published content without a reviewer: stopped.")
(ROOT / "assets/content/published.json").write_text(
    json.dumps(
        {
            "articles": articles,
            "guide": guides[0] if guides else None,
            "helplines": helplines,
        },
        ensure_ascii=False,
        indent=1,
    )
    + "\n",
    encoding="utf-8",
    newline="\n",
)
print(f"{len(articles)} articles, {len(guides)} guide, {len(helplines)} helplines")
