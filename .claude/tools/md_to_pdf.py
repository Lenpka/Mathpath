"""Turn the project's Markdown guides into styled PDFs (A4, page numbers).

  python -I .claude/tools/md_to_pdf.py                 all GUIDE_*.md in the project root
  python -I .claude/tools/md_to_pdf.py GUIDE_world.md  just these

Each GUIDE_x.md becomes GUIDE_x.pdf next to it, and the desktop guide app (build_guide_app.py) is rebuilt. The .md files stay the editable sources:
edit them, then run this again. A line  <!-- newpage -->  starts a new page.
Needs: markdown, PyMuPDF (fitz). Fonts: Segoe UI + Consolas from C:/Windows/Fonts.
"""
import io
import re
import sys
from pathlib import Path

import fitz
import markdown

PROJECT = Path(__file__).resolve().parents[2]
FONTS = Path("C:/Windows/Fonts")

CSS = """
@font-face { font-family: Body; src: url(segoeui.ttf); }
@font-face { font-family: Body; src: url(segoeuib.ttf); font-weight: bold; }
@font-face { font-family: Body; src: url(segoeuii.ttf); font-style: italic; }
@font-face { font-family: Mono; src: url(consola.ttf); }
@font-face { font-family: Mono; src: url(consolab.ttf); font-weight: bold; }
* { font-family: Body; }
body { font-size: 10pt; line-height: 1.35; color: #1d1d24; }
h1 { font-size: 22pt; color: #3a2a7a; margin: 0 0 6pt 0; padding-bottom: 4pt; border-bottom: 2px solid #3a2a7a; }
h2 { font-size: 14.5pt; color: #3a2a7a; margin: 16pt 0 4pt 0; }
h3 { font-size: 12pt; color: #4b3a96; margin: 12pt 0 3pt 0; }
p { margin: 3pt 0 5pt 0; }
ul, ol { margin: 2pt 0 6pt 0; }
li { margin: 1pt 0; }
code { font-family: Mono; font-size: 8.8pt; color: #7a1f4b; background-color: #f3eff8; }
div.code { background-color: #f4f3f8; border-left: 3px solid #8a78d0; border-top: 1px solid #f4f3f8;
           border-bottom: 1px solid #f4f3f8; padding: 0; margin: 4pt 0 8pt 0; }
pre { font-family: Mono; font-size: 8pt; line-height: 1.25; margin: 5pt 8pt; white-space: pre-wrap; }
pre code { color: #1d1d24; background-color: #f4f3f8; font-size: 8pt; }
table { border-spacing: 0; margin: 4pt 0 8pt 0; width: 100%; }
th { background-color: #3a2a7a; color: #ffffff; font-weight: bold; text-align: left; padding: 3pt 5pt; font-size: 9pt; }
td { border-bottom: 1px solid #d8d4e6; padding: 3pt 5pt; font-size: 9pt; vertical-align: top; }
td code, th code { font-size: 8.2pt; }
th code { color: #ffffff; background-color: #3a2a7a; }
hr { border: 0; border-top: 1px solid #c9c3df; margin: 10pt 0; }
strong { font-weight: bold; }
em { font-style: italic; }
blockquote { margin: 4pt 0 8pt 0; padding: 3pt 8pt; border-left: 3px solid #4a9a5a; background-color: #eef7ef; color: #1d3a24; }
"""

MARGIN_X, MARGIN_TOP, MARGIN_BOTTOM = 50, 50, 56


LIST_ITEM = re.compile(r"^\s*(\d+\.|[-*+])\s")


def preprocess(text):
    """Accept GitHub-style Markdown that python-markdown reads differently:
    - a list right after a paragraph line (python-markdown needs a blank line first)
    - a fenced ``` block indented inside a list item (turned into an indented code block)
    """
    lines, out, i = text.split("\n"), [], 0
    while i < len(lines):
        ln = lines[i]
        m = re.match(r"^(\s+)```", ln)
        if m:
            ind = m.group(1)
            out.append("")
            i += 1
            while i < len(lines) and not re.match(r"^\s*```\s*$", lines[i]):
                body = lines[i][len(ind):] if lines[i].startswith(ind) else lines[i].lstrip()
                out.append(" " * 8 + body)   # list content (4) + code block (4)
                i += 1
            i += 1
            out.append("")
            continue
        prev = out[-1] if out else ""
        if LIST_ITEM.match(ln) and prev.strip() and not LIST_ITEM.match(prev) \
                and not prev.lstrip().startswith(("|", "#")):
            out.append("")
        out.append(ln)
        i += 1
    return "\n".join(out)


def number_continued_lists(html):
    """MuPDF ignores <ol start="5"> (a list continued after a table): write the numbers in by hand."""
    def fix(m):
        n = int(m.group(1))
        out = []
        for part in re.split(r"(<li>\s*(?:<p>)?)", m.group(2)):
            if re.fullmatch(r"<li>\s*(?:<p>)?", part):
                part = part + f"{n}. "
                n += 1
            out.append(part)
        return '<ol style="list-style-type: none">' + "".join(out) + "</ol>"
    return re.sub(r'<ol start="(\d+)">(.*?)</ol>', fix, html, flags=re.S)


def md_to_html(text):
    body = markdown.markdown(preprocess(text), extensions=["tables", "fenced_code", "sane_lists"])
    # code blocks: background on a wrapper <div> (a <pre> background leaks onto the next page in MuPDF)
    body = re.sub(r"<pre>(.*?)</pre>", r'<div class="code"><pre>\1</pre></div>', body, flags=re.S)
    return "<html><body>" + number_continued_lists(body) + "</body></html>"


def convert(src: Path) -> Path:
    text = src.read_text(encoding="utf-8")
    m = re.search(r"^#\s+(.+)$", text, re.M)
    title = m.group(1).strip() if m else src.stem
    out = src.with_suffix(".pdf")

    page_rect = fitz.paper_rect("a4")
    where = page_rect + (MARGIN_X, MARGIN_TOP, -MARGIN_X, -MARGIN_BOTTOM)
    buf = io.BytesIO()
    writer = fitz.DocumentWriter(buf)
    # a line <!-- newpage --> starts a new page (one task per page)
    for chunk in re.split(r"^\s*<!--\s*newpage\s*-->\s*$", text, flags=re.M):
        if not chunk.strip():
            continue
        story = fitz.Story(html=md_to_html(chunk), user_css=CSS, archive=fitz.Archive(str(FONTS)))
        more = True
        while more:
            dev = writer.begin_page(page_rect)
            more, _ = story.place(where)
            story.draw(dev)
            writer.end_page()
    writer.close()

    # footer: guide title + page numbers, and PDF metadata
    doc = fitz.open("pdf", buf.getvalue())
    font = fitz.Font(fontfile=str(FONTS / "segoeui.ttf"))
    n = len(doc)
    for i, page in enumerate(doc):
        y = page.rect.height - 28
        page.draw_line((MARGIN_X, y - 10), (page.rect.width - MARGIN_X, y - 10), color=(0.79, 0.76, 0.87), width=0.6)
        tw = fitz.TextWriter(page.rect)
        tw.append((MARGIN_X, y), "Mathpath  -  " + title, font=font, fontsize=8)
        label = f"{i + 1} / {n}"
        tw.append((page.rect.width - MARGIN_X - font.text_length(label, 8), y), label, font=font, fontsize=8)
        tw.write_text(page, color=(0.45, 0.42, 0.55))
    doc.subset_fonts()  # embed only the characters used (keeps the files small)
    doc.set_metadata({"title": title, "subject": "Mathpath guide", "creator": "md_to_pdf.py"})
    doc.save(str(out), garbage=3, deflate=True)
    doc.close()
    return out


if __name__ == "__main__":
    srcs = [PROJECT / a for a in sys.argv[1:]] or sorted(PROJECT.glob("GUIDE_*.md"))
    for s in srcs:
        o = convert(s)
        print(f"{s.name} -> {o.name} ({len(fitz.open(str(o)))} pages)")
    # the desktop guide app (guide_app/index.html) is built from the same guides
    sys.path.insert(0, str(Path(__file__).resolve().parent))   # (python -I leaves this folder out)
    import build_guide_app
    build_guide_app.build()
