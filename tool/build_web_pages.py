"""Makes the web pages in docs/web from the policy that comes with the app.
Nothing is published by running it. usage: python tool/build_web_pages.py"""
import html
import json

EMAIL = '[CONTACT EMAIL]'
policy = json.load(open('assets/content/privacy_policy.json', encoding='utf-8'))


def esc(text):
    # As Dart's HtmlEscape, so that the test can compare.
    return (html.escape(text, quote=False).replace('"', '&quot;')
            .replace("'", '&#39;').replace('/', '&#47;'))


def page(name, title, body):
    out = f'''<!doctype html>
<html lang="en">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>{title} - HaqSathi</title>
<style>
body {{ font-family: sans-serif; max-width: 40rem; margin: 2rem auto; padding: 0 1rem; line-height: 1.6; }}
[dir=rtl] {{ line-height: 2.2; }}
nav a {{ margin-right: 1rem; }}
</style>
</head>
<body>
<nav><a href="privacy.html">Privacy policy</a><a href="delete-account.html">Delete account</a><a href="contact.html">Contact</a></nav>
<p><strong>Draft for legal review.</strong> HaqSathi is not a government app.</p>
<p>An account is for people aged 18 or older. Anyone may read Ask Rights and the Emergency Guide.</p>
<p lang="ur" dir="rtl">اکاؤنٹ 18 سال یا اس سے زیادہ عمر کے لوگوں کے لیے ہے۔ حقوق کے سوال اور ہنگامی رہنمائی ہر کوئی پڑھ سکتا ہے۔</p>
{body}
</body>
</html>
'''
    open(f'docs/web/{name}', 'w', encoding='utf-8', newline='\n').write(out)


def both(language):
    attrs = ' lang="ur" dir="rtl"' if language == 'ur' else ''
    parts = [f'<section{attrs}>']
    for part in policy[language]:
        parts.append(f'<h2>{esc(part["title"])}</h2>')
        parts += [f'<p>{esc(p)}</p>' for p in part['paragraphs']]
    parts.append('</section>')
    return '\n'.join(parts)


page('privacy.html', 'Privacy policy',
     f'<h1>Privacy policy</h1>\n<p>Updated {policy["updated"]}</p>\n{both("en")}\n<hr>\n{both("ur")}')

page('delete-account.html', 'Delete your account', f'''<h1>Delete your HaqSathi account</h1>
<h2>In the app</h2>
<p>Open Profile, then Settings, then Delete my account, and confirm twice.</p>
<h2>Without the app</h2>
<p>Write to {EMAIL} from the email address you sign in with, with the subject "Delete my HaqSathi account". We delete it within 30 days and reply when it is done.</p>
<h2>What is deleted</h2>
<p>Your profile, phone numbers, requests, notices, consent records, accepted terms of use and blocks. For a lawyer also the public profile, licence details, private cases, notes and fees.</p>
<h2>What is kept</h2>
<p>Updates a lawyer shared with a client stay with the client. A lawyer keeps their own record of a case, without a link to the deleted account. Reports and administrators' decisions are kept for 2 years without the name. For a suspended lawyer, the licence number and the reason are kept for 2 years. If a suspended citizen deletes the account, or if somebody had blocked the deleted account, a code of the Google sign-in is kept for 2 years with the reason and the blocks. It is used only to recognise the same Google account if it signs up again.</p>
<section lang="ur" dir="rtl">
<h2>اپنا اکاؤنٹ حذف کریں</h2>
<p>ایپ میں: پروفائل، پھر ترتیبات، پھر "میرا اکاؤنٹ حذف کریں"، اور دو بار تصدیق کریں۔</p>
<p>ایپ کے بغیر: جس ای میل سے آپ سائن ان کرتے ہیں اسی سے {EMAIL} کو لکھیں۔ ہم 30 دن کے اندر حذف کر کے آپ کو جواب دیں گے۔</p>
</section>''')

page('contact.html', 'Contact', f'''<h1>Contact</h1>
<p>Email: {EMAIL}</p>
<p>Developer: HaqSathi</p>
<p>In an emergency do not write to us. Call the police on 15.</p>
<p lang="ur" dir="rtl">ہنگامی صورت میں ہمیں نہ لکھیں۔ پولیس کو 15 پر کال کریں۔</p>''')
