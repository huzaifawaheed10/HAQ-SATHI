"""Makes the Word files for the lawyer and the Urdu reader from docs/review/,
the privacy policy and the terms of use. No packages needed.
usage: python tool/make_review_documents.py [4] [5]
With numbers it makes only those parts and leaves the others untouched.
Word can save each file as PDF (tool/docx_to_pdf.ps1)."""
import csv
import json
import os
import re
import subprocess
import sys
import zipfile
from xml.sax.saxutils import escape

OUT = 'docs/review/print'
FIRST = ['9', '10', '10A', '13', '14']


def read(path):
    with open(path, encoding='utf-8-sig') as f:
        return f.read().replace('\r\n', '\n')


# Word building blocks. Sizes are in half points.
def paragraph(text, size=22, bold=False, urdu=False, keep=False, indent=0,
              colour=None, before=0, after=80, new_page=False):
    props = ''
    if keep:
        props += '<w:keepNext/>'
    if new_page:
        props += '<w:pageBreakBefore/>'
    if urdu:
        props += '<w:bidi/>'
    props += f'<w:spacing w:before="{before}" w:after="{after}"/>'
    if indent:
        props += f'<w:ind w:start="{indent}"/>'
    run = '<w:rFonts w:ascii="Calibri" w:hAnsi="Calibri" w:cs="Arial"/>'
    if bold:
        run += '<w:b/><w:bCs/>'
    if colour:
        run += f'<w:color w:val="{colour}"/>'
    run += f'<w:sz w:val="{size}"/><w:szCs w:val="{size + (2 if urdu else 0)}"/>'
    if urdu:
        run += '<w:rtl/><w:lang w:bidi="ur-PK"/>'
    return (f'<w:p><w:pPr>{props}</w:pPr><w:r><w:rPr>{run}</w:rPr>'
            f'<w:t xml:space="preserve">{escape(text)}</w:t></w:r></w:p>')


def title(text, new_page=False):
    return paragraph(text, size=34, bold=True, colour='134E3A', keep=True,
                     after=160, new_page=new_page)


def heading(text):
    return paragraph(text, size=26, bold=True, colour='134E3A', keep=True,
                     before=240)


def label(text):
    return paragraph(text, size=17, bold=True, colour='777777', keep=True,
                     after=20)


def borders(colour='888888'):
    sides = ''.join(
        f'<w:{s} w:val="single" w:sz="6" w:space="0" w:color="{colour}"/>'
        for s in ('top', 'left', 'bottom', 'right', 'insideH', 'insideV'))
    return f'<w:tblBorders>{sides}</w:tblBorders>'


def table(widths, rows, header=False):
    """rows: lists of cell contents (paragraph XML)."""
    grid = ''.join(f'<w:gridCol w:w="{w}"/>' for w in widths)
    xml = (f'<w:tbl><w:tblPr><w:tblW w:w="{sum(widths)}" w:type="dxa"/>'
           f'{borders()}<w:tblLayout w:type="fixed"/>'
           '<w:tblCellMar><w:left w:w="100" w:type="dxa"/>'
           '<w:right w:w="100" w:type="dxa"/></w:tblCellMar></w:tblPr>'
           f'<w:tblGrid>{grid}</w:tblGrid>')
    for index, row in enumerate(rows):
        flags = '<w:cantSplit/>'
        if header and index == 0:
            flags += '<w:tblHeader/>'
        cells = ''.join(
            f'<w:tc><w:tcPr><w:tcW w:w="{w}" w:type="dxa"/></w:tcPr>{c}</w:tc>'
            for w, c in zip(widths, row))
        xml += f'<w:tr><w:trPr>{flags}</w:trPr>{cells}</w:tr>'
    return xml + '</w:tbl>'


PAGE = 9600  # text width, in twentieths of a point


def answer_box(text='☐ Correct          ☐ Change to:'):
    inside = (paragraph(text, after=40)
              + paragraph('', after=0) * 3)
    return table([PAGE], [[inside]]) + paragraph('', size=8, after=0)


def both(english, urdu):
    # The two languages and the box for the answer stay on one page.
    xml = ''
    if english:
        xml += label('English') + paragraph(english, keep=True)
    if urdu:
        xml += label('Urdu') + paragraph(urdu, urdu=True, keep=True)
    return xml


def signature():
    lines = ['Name', 'Bar council and licence number', 'Date', 'Signature']
    # Each line stays with the next one, so the table is never split.
    rows = [[paragraph(name, bold=True, after=0, keep=name != lines[-1]),
             paragraph('', after=240, keep=name != lines[-1])]
            for name in lines]
    return heading('Reviewer') + table([3600, 6000], rows)


def save(name, body):
    body += signature()
    section = ('<w:sectPr><w:footerReference w:type="default" r:id="rId1"/>'
               '<w:pgSz w:w="11906" w:h="16838"/>'
               '<w:pgMar w:top="1000" w:right="1100" w:bottom="1000" '
               'w:left="1100" w:header="500" w:footer="500" w:gutter="0"/>'
               '</w:sectPr>')
    w = 'xmlns:w="http://schemas.openxmlformats.org/wordprocessingml/2006/main"'
    r = 'xmlns:r="http://schemas.openxmlformats.org/officeDocument/2006/relationships"'
    head = '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
    types = 'application/vnd.openxmlformats-officedocument.wordprocessingml'
    rel = 'http://schemas.openxmlformats.org/officeDocument/2006/relationships'
    files = {
        '[Content_Types].xml': (
            f'{head}<Types xmlns="http://schemas.openxmlformats.org/package/2006/content-types">'
            '<Default Extension="rels" ContentType="application/vnd.openxmlformats-package.relationships+xml"/>'
            '<Default Extension="xml" ContentType="application/xml"/>'
            f'<Override PartName="/word/document.xml" ContentType="{types}.document.main+xml"/>'
            f'<Override PartName="/word/footer1.xml" ContentType="{types}.footer+xml"/>'
            '</Types>'),
        '_rels/.rels': (
            f'{head}<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">'
            f'<Relationship Id="rId1" Type="{rel}/officeDocument" Target="word/document.xml"/>'
            '</Relationships>'),
        'word/_rels/document.xml.rels': (
            f'{head}<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">'
            f'<Relationship Id="rId1" Type="{rel}/footer" Target="footer1.xml"/>'
            '</Relationships>'),
        'word/footer1.xml': (
            f'{head}<w:ftr {w}><w:p><w:pPr><w:jc w:val="center"/></w:pPr>'
            '<w:r><w:t xml:space="preserve">HaqSathi review. Page </w:t></w:r>'
            '<w:fldSimple w:instr="PAGE"><w:r><w:t>1</w:t></w:r></w:fldSimple>'
            '</w:p></w:ftr>'),
        'word/document.xml': f'{head}<w:document {w} {r}><w:body>{body}{section}</w:body></w:document>',
    }
    os.makedirs(OUT, exist_ok=True)
    with zipfile.ZipFile(f'{OUT}/{name}.docx', 'w', zipfile.ZIP_DEFLATED) as z:
        for path, xml in files.items():
            z.writestr(path, xml)


# The articles and the guide, from the review file.
def articles():
    found = {}
    text = read('docs/review/legal_review.md')
    part_a = text.split('## Part A')[1].split('## Part B')[0]
    for block in part_a.split('\n### Article ')[1:]:
        number, rest = block.split(':', 1)
        name = rest.split('\n')[0].replace('(new)', '').strip()
        official = [re.sub(r'\s+$', '', line[1:].strip())
                    for line in block.split('\n') if line.startswith('>')]
        english = re.search(r'^English: (.+)$', block, re.M).group(1)
        urdu = re.search(r'^Urdu: (.+)$', block, re.M).group(1)
        found[number] = (name, official, english, urdu)
    assert len(found) == 25, len(found)
    return found


def article(number, entry):
    name, official, english, urdu = entry
    xml = heading(f'Article {number}: {name}') + label('Official wording')
    for line in official:
        if line:
            xml += paragraph(line, size=20, indent=300, after=20)
    return xml + both(english, urdu) + answer_box()


def guide():
    part_b = read('docs/review/legal_review.md').split('## Part B')[1]
    part_b = part_b.split('## Reviewer')[0]
    xml = title('Emergency Guide') + paragraph(
        'What the app tells a person during a police stop or arrest.')
    count = 0
    for block in part_b.split('\n### ')[1:]:
        name = block.split('\n')[0]
        steps = re.findall(r'^\d+\. (.+)\n\n\s*Urdu: (.+)$', block, re.M)
        if not steps:
            continue
        xml += heading(name)
        for english, urdu in steps:
            xml += both(english, urdu) + answer_box()
            count += 1
    assert count == 11, count
    return xml + paragraph('The guide also opens Articles 9, 10, 13 and 14, above.')


def numbered(block):
    return re.findall(r'^\d+\. (.+)$', block, re.M)


def privacy_text():
    text = read('docs/review/privacy_text_v2.md')
    english = numbered(text.split('## English')[1].split('## ')[0])
    urdu = numbered(text.split('## اردو')[1])
    assert len(english) == len(urdu) == 8
    xml = title('Privacy and safety text: the new version', new_page=True)
    xml += paragraph('A person must accept this text before using an account. '
                     'It is a draft. The app still shows the old text.')
    for index, (en, ur) in enumerate(zip(english, urdu), 1):
        xml += heading(f'Point {index}') + both(en, ur) + answer_box()
    return xml


def privacy_policy():
    policy = json.loads(read('assets/content/privacy_policy.json'))
    xml = title('Privacy policy', new_page=True)
    xml += paragraph('Shown in the app and meant for a web page. Words in square '
                     'brackets are not filled in yet.')
    assert len(policy['en']) == len(policy['ur'])
    for en, ur in zip(policy['en'], policy['ur']):
        xml += heading(en['title']) + label('English')
        for text in en['paragraphs']:
            xml += paragraph(text)
        xml += label('Urdu') + paragraph(ur['title'], urdu=True, bold=True)
        for text in ur['paragraphs']:
            xml += paragraph(text, urdu=True)
        xml += answer_box()
    return xml


def two_year_rule():
    english = (
        'When a person deletes their account, the reports they made or that were '
        'made about them, and the administrators’ decisions, are kept without '
        'their name for 2 years. If a lawyer had been suspended, the licence '
        'number and the reason are kept for 2 years too, and an administrator '
        'sees them if the same licence number is sent again.')
    urdu = (
        'جب کوئی شخص اپنا اکاؤنٹ حذف کرتا ہے تو اس کی کی ہوئی یا اس کے بارے میں '
        'کی گئی رپورٹیں، اور ایڈمن کے فیصلے، اس کے نام کے بغیر 2 سال تک رکھے '
        'جاتے ہیں۔ اگر وکیل معطل تھا تو لائسنس نمبر اور وجہ بھی 2 سال تک رکھے '
        'جاتے ہیں، اور وہی لائسنس نمبر دوبارہ بھیجا جائے تو ایڈمن انہیں دیکھتا ہے۔')
    xml = title('The 2-year rule', new_page=True) + both(english, urdu)
    xml += paragraph(
        'How it works today: old records are erased the next time somebody deletes '
        'an account or an administrator opens a licence check, not on a fixed day. '
        'Please also say whether 2 years is a lawful and reasonable time, and '
        'whether a record may be kept longer than the text says.')
    return xml + answer_box()


def app_texts():
    with open('docs/review/urdu_review.csv', encoding='utf-8-sig', newline='') as f:
        rows = list(csv.DictReader(f))
    groups = {}
    for row in rows:
        screen = re.sub(r'\bS\d\d ', '', row['screen'].split(';')[0].strip())
        if (screen in ('Not used in the app now', 'Lawyer review file')
                or '.searchWords' in row['key']):  # search words are not shown
            continue
        groups.setdefault(screen, []).append(row)
    xml = title('The words on the app’s screens') + paragraph(
        'For the Urdu reader. Tick “Correct”, or write the better Urdu. '
        'Words in curly brackets, such as {name}, are filled in by the app: '
        'please keep them.')
    widths = [3300, 3300, 3000]
    for screen, group in groups.items():
        xml += heading(screen)
        table_rows = [[paragraph(h, bold=True, after=0)
                       for h in ('English', 'Urdu', 'Correct / Change to')]]
        for row in group:
            table_rows.append([
                paragraph(row['English'], size=19, after=20),
                paragraph(row['Urdu'], size=19, urdu=True, after=20),
                paragraph('☐', after=0),
            ])
        xml += table(widths, table_rows, header=True)
    return xml


def intro(text):
    return paragraph(
        text + ' Tick “Correct” under each text, or “Change to” and write the '
        'wording you suggest. These are drafts: nobody has approved them yet.')


# The policy as parts 1 to 3 of the papers hold it.
SENT_POLICY = '57e717a:assets/content/privacy_policy.json'


def policy_changes():
    old = json.loads(subprocess.check_output(['git', 'show', SENT_POLICY]))
    new = json.loads(read('assets/content/privacy_policy.json'))
    xml = title('Changed lines of the privacy policy', new_page=True)
    xml += paragraph('Every line that changed since part 3 was made. The rest '
                     'of the policy is as in part 3.')
    count = 0
    for index, part in enumerate(new['en']):
        for place, english in enumerate(part['paragraphs']):
            if english in old['en'][index]['paragraphs']:
                continue
            urdu = new['ur'][index]['paragraphs'][place]
            xml += heading(part['title']) + both(english, urdu) + answer_box()
            count += 1
    assert count, 'no changed lines'
    xml += heading('Two questions about these lines')
    xml += paragraph(
        'When a suspended or blocked account is deleted, the app keeps a code of '
        'the Google sign-in for 2 years. Is that lawful and reasonable, and do '
        'the lines above say it clearly enough?')
    xml += paragraph(
        'Part 3 says that old records are erased the next time somebody deletes '
        'an account. That has changed: a daily task now erases everything that '
        'is older than 2 years. Does this change your answer about the 2-year '
        'rule?', keep=True)
    return xml + answer_box('Your answers:')


def terms_paper():
    terms = json.loads(read('assets/content/terms.json'))
    assert len(terms['en']) == len(terms['ur'])
    body = title('HaqSathi legal review, part 5: terms of use')
    body += intro('The terms of use that every account holder accepts, and '
                  'the changed lines of the privacy policy.')
    for en, ur in zip(terms['en'], terms['ur']):
        body += heading(en['title']) + label('English')
        for text in en['paragraphs']:
            body += paragraph(text)
        body += label('Urdu') + paragraph(ur['title'], urdu=True, bold=True,
                                          keep=True)
        for text in ur['paragraphs']:
            body += paragraph(text, urdu=True, keep=text == ur['paragraphs'][-1])
        body += answer_box()
    save('5-terms-of-use', body + policy_changes())


def screen_paper():
    save('4-urdu-screen-texts', app_texts())


def main():
    if sys.argv[1:]:
        for part in sys.argv[1:]:
            {'4': screen_paper, '5': terms_paper}[part]()
        return
    found = articles()
    body = title('HaqSathi legal review, part 1: the most urgent texts')
    body += intro('Articles 9, 10, 10A, 13 and 14 and the Emergency Guide.')
    for number in FIRST:
        body += article(number, found[number])
    save('1-urgent-articles-and-emergency-guide', body + guide())

    body = title('HaqSathi legal review, part 2: the other rights')
    body += intro('The other 20 articles from 8 to 28.')
    for number, entry in found.items():
        if number not in FIRST:
            body += article(number, entry)
    save('2-other-articles', body)

    body = title('HaqSathi legal review, part 3: privacy')
    body += intro('The new privacy text, the privacy policy and the 2-year rule.')
    save('3-privacy', body + privacy_text() + privacy_policy() + two_year_rule())

    screen_paper()
    save_letter()


def save_letter():
    lines = [
        'To: ______________________ (advocate)',
        'Date: ______________',
        'Subject: Request to review the legal texts of HaqSathi',
        'Dear Advocate,',
        'I am building HaqSathi, a mobile app that explains the fundamental '
        'rights in the Constitution of Pakistan in plain English and Urdu and '
        'helps people find a lawyer. It is a student project. It is not a '
        'government app, and it tells its users that it gives legal information, '
        'not legal advice.',
        'Before anyone outside the project uses it, I would like a qualified '
        'lawyer to check what it says. May I ask you to do this?',
        'The texts are in three parts, and part 1 matters most:',
        '1. Articles 9, 10, 10A, 13 and 14, and the guide for a police stop or arrest.',
        '2. The other 20 articles from 8 to 28.',
        '3. The privacy text, the privacy policy and how long records are kept.',
        'For each text, please tick “Correct” or write what it should say. '
        'Please look for a wrong statement, a missing exception, and anything '
        'that could mislead a person in trouble with the police. At the end of '
        'each part, please add your name, licence number, the date and your '
        'signature. A part that you have not signed will not be published as '
        'reviewed.',
        'Please tell me if you would charge a fee, and how long you would need. '
        'I will ask separately before naming you anywhere.',
        'Thank you,',
        '',
        'Name: ______________________',
        'Contact: ______________________',
    ]
    body = ''.join(paragraph(line, after=160) for line in lines)
    global signature
    keep, signature = signature, lambda: ''
    save('0-letter-to-the-lawyer', body)
    signature = keep


main()
