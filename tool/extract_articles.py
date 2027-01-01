"""Extract Articles 8-28 verbatim from the official PDF into a review file.

Usage: python tool/extract_articles.py
Needs Xpdf `pdftotext` 4.x (for its crop margins) on PATH.

Editorial marks are removed (footnote numbers, amendment square brackets and the
footnotes themselves) and line-end hyphenation is joined. Nothing else changes.
The output is UNREVIEWED: a qualified person must compare it with the PDF.
"""
import json
import pathlib
import re
import subprocess

ROOT = pathlib.Path(__file__).resolve().parent.parent
SOURCE = ROOT / "content/sources/CoP27thA.pdf"
SUMMARIES = ROOT / "content/summaries_draft_UNREVIEWED.json"
OUTPUT = ROOT / "content/articles_extracted_UNREVIEWED.json"
ARTICLES = ["8", "9", "9A", "10", "10A", *map(str, range(11, 20)), "19A",
            *map(str, range(20, 26)), "25A", "26", "27", "28"]
# Words the PDF splits only because the line ended, and compounds that keep "-".
COMPOUNDS = ("twenty", "non", "under", "self", "anti", "re", "care")


def page_lines(page):
    text = subprocess.run(
        ["pdftotext", "-layout", "-enc", "UTF-8", "-f", str(page), "-l", str(page),
         "-marginl", "158", "-marginr", "158", str(SOURCE), "-"],
        check=True, capture_output=True).stdout.decode("utf-8")
    body = re.split(r"^\s*[_\-\u2013\u2014]{20,}\s*$", text, maxsplit=1, flags=re.M)[0]
    for line in body.splitlines():
        line = re.sub(r"\s+", " ", line).strip()
        if line and not re.fullmatch(r"(\d+ )?CONSTITUTION OF PAKISTAN( \d+)?|\d+", line):
            yield page, line


def clean(text):
    text = re.sub(r"\d+\s*\[", "", text).replace("[", "").replace("]", "")
    text = re.sub(r"(?<=[a-z])\d\*", "", text)
    text = re.sub(r"``|‘‘", "“", re.sub(r"''|’’", "”", text))
    return re.sub(r"\s+", " ", text).replace(" :", ":").replace(" ;", ";").replace(" ,", ",").strip()


def main():
    lines = [item for page in range(29, 39) for item in page_lines(page)]
    found, current, wanted = {}, None, 0
    for page, line in lines:
        if wanted < len(ARTICLES):
            number = ARTICLES[wanted]
            match = re.match(rf"(?:\d+\s*\[)?{number}\. *(.*)", line)
            if match:
                current = {"no": number, "pdfPage": page, "lines": []}
                found[number] = current
                wanted += 1
                line = match.group(1)
        if current:
            current["lines"].append(line)
    assert list(found) == ARTICLES, set(ARTICLES) - set(found)

    summaries = {item["no"]: item for item in json.loads(SUMMARIES.read_text("utf-8"))}
    start = re.compile(r"(?:\d+\s*\[)?(\(\w{1,3}\) |Provided |Explanation|and no such law nor )")
    result = []
    for number, item in found.items():
        paragraphs = []
        for line in item["lines"]:
            # "paragraph / (b) of clause (3)" is a cross-reference, not a new item.
            reference = re.match(r"\(\w\) of clause", line)
            if paragraphs and (reference or not start.match(line)):
                last = paragraphs[-1]
                tail = re.search(r"(\w+)-$", last)
                if tail:
                    keep = tail.group(1).lower() in COMPOUNDS
                    paragraphs[-1] = (last if keep else last[:-1]) + line
                else:
                    paragraphs[-1] = f"{last} {line}"
            else:
                paragraphs.append(line)
        draft = summaries[number]
        result.append({
            "no": number, "titleEn": draft["titleEn"], "titleUr": draft["titleUr"],
            "official": "\n".join(filter(None, map(clean, paragraphs))),
            "summaryEn": draft["summaryEn"], "summaryUr": draft["summaryUr"],
            "keywordsEn": draft["keywordsEn"], "keywordsUr": draft["keywordsUr"],
            "sourceFile": SOURCE.name, "pdfPage": item["pdfPage"],
            "amendment": "27th Amendment (edition of 21 November 2025)",
            "reviewedBy": None, "reviewedOn": None,
        })
    OUTPUT.write_text(json.dumps(result, ensure_ascii=False, indent=1) + "\n", "utf-8")
    print(f"{len(result)} articles written to {OUTPUT.relative_to(ROOT)}")


if __name__ == "__main__":
    main()
