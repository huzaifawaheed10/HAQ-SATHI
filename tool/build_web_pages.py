"""Builds store/web/privacy.html and delete-account.html from the app's text.

Google Play needs both as public web pages:
    python tool/build_web_pages.py --email support@example.com --developer "Name"
"""
import argparse
import html
import pathlib

ROOT = pathlib.Path(__file__).resolve().parent.parent
parser = argparse.ArgumentParser()
parser.add_argument("--email", default="SUPPORT_EMAIL_HERE")
parser.add_argument("--developer", default="DEVELOPER_NAME_HERE")
parser.add_argument("--date", default="1 January 2027")
args = parser.parse_args()

text = {}
for line in (ROOT / "tool/strings.txt").read_text(encoding="utf-8").splitlines():
    if line.strip() and not line.startswith("#"):
        key, english, urdu = line.split("|")
        text[key] = (english, urdu)

STYLE = (
    "body{font:17px/1.6 system-ui,sans-serif;max-width:720px;margin:auto;"
    "padding:24px 16px;color:#16241d;background:#fff}h1,h2{color:#134e3a;"
    "line-height:1.3}h2{font-size:1.15em;margin-top:1.6em}[dir=rtl]{"
    "font-family:'Noto Sans Arabic',Tahoma,Arial,sans-serif;"
    "line-height:2.2}hr{margin:40px 0;border:0;border-top:1px solid #d5e3dc}"
)


def page(name, title_key, build):
    sections = []
    for index, attributes in enumerate(('lang="en"', 'lang="ur" dir="rtl"')):
        def t(key, i=index):
            return html.escape(text[key][i], quote=False)
        sections.append(
            f"<section {attributes}>\n<h1>HaqSathi: {t(title_key)}</h1>\n"
            f"{build(t, index)}\n</section>"
        )
    path = ROOT / "store/web" / name
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(
        '<!DOCTYPE html>\n<html lang="en">\n<head>\n<meta charset="utf-8">\n'
        '<meta name="viewport" content="width=device-width, initial-scale=1">\n'
        f"<title>HaqSathi: {html.escape(text[title_key][0])}</title>\n"
        f"<style>{STYLE}</style>\n</head>\n<body>\n"
        + "\n<hr>\n".join(sections)
        + "\n</body>\n</html>\n",
        encoding="utf-8",
        newline="\n",
    )
    print("wrote", path.relative_to(ROOT))


email = html.escape(args.email)
LINK = f'<a href="mailto:{email}">{email}</a>'


def privacy(t, index):
    intro = (
        f"<p>Developer: {html.escape(args.developer)}. Last updated: {args.date}. "
        f"Contact: {LINK}</p>",
        f"<p>تیار کنندہ: {html.escape(args.developer)}۔ رابطہ: {LINK}</p>",
    )[index]
    names = "Collect Use Share Location Voice Store Delete Legal".split()
    return intro + "\n".join(
        f"<h2>{t(f'policy{n}Title')}</h2>\n<p>{t(f'policy{n}')}</p>" for n in names
    )


def items(t, *keys):
    return "<ul>" + "".join(f"<li>{t(key)}</li>" for key in keys) + "</ul>"


def deletion(t, index):
    how = (
        "<h2>In the app</h2><p>Sign in, open Profile, tap Delete account, read the "
        "page, tick the box and confirm. Deletion happens at once.</p>"
        f"<h2>Without the app</h2><p>Email {LINK} from the address you sign in with "
        "and write “Delete my HaqSathi account”. We may ask you to confirm that the "
        "account is yours. To delete only your saved questions, use Delete saved "
        "questions in Profile, or ask by email.</p>",
        "<h2>ایپ میں</h2><p>سائن اِن کریں، پروفائل کھولیں، اکاؤنٹ حذف کریں دبائیں، "
        "صفحہ پڑھیں، نشان لگائیں اور تصدیق کریں۔ اکاؤنٹ فوراً حذف ہو جاتا ہے۔</p>"
        f"<h2>ایپ کے بغیر</h2><p>جس ای میل سے سائن اِن کرتے ہیں اسی سے {LINK} پر "
        "لکھیں کہ میرا حق ساتھی اکاؤنٹ حذف کریں۔ ہم تصدیق کے لیے پوچھ سکتے ہیں کہ "
        "اکاؤنٹ آپ کا ہے۔ صرف محفوظ سوالات حذف کرنے کے لیے پروفائل استعمال کریں یا "
        "ای میل سے کہیں۔</p>",
    )[index]
    return (
        f"<p>{t('deleteForever')}</p>{how}"
        f"<h2>{t('deleteRemovedTitle')}</h2>"
        + items(t, "deleteRemoved1", "deleteRemoved2", "deleteRemoved3",
                "deleteRemovedLawyer")
        + f"<h2>{t('deleteKeptTitle')}</h2>"
        + items(t, "deleteKept1", "deleteKept2", "deleteKeptLawyer")
    )


page("privacy.html", "privacyPolicy", privacy)
page("delete-account.html", "deleteAccount", deletion)
