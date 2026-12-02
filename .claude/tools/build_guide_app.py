"""Build the Mathpath guide as a desktop app: one offline HTML file from every GUIDE_*.md,
plus a desktop shortcut that opens it in its own window (Edge app mode, no tabs / address bar).

  python -I .claude/tools/build_guide_app.py              build guide_app/ (and the shortcut, if missing)
  python -I .claude/tools/build_guide_app.py --shortcut   also (re)create the desktop shortcut

Output: guide_app/index.html, guide_app/icon.ico, guide_app/icon.png
The app: guides and tasks in a sidebar, one task per page (like the PDFs: <!-- newpage -->),
search (/), tasks you mark as done (kept between runs), dark / light theme, text size,
copy buttons on code, GML colouring, arrow keys for previous / next.
md_to_pdf.py runs this too, so the app is rebuilt whenever the PDFs are.
"""
import base64
import html
import io
import json
import os
import re
import subprocess
import sys
from pathlib import Path

import markdown
from PIL import Image

PROJECT = Path(__file__).resolve().parents[2]
OUT = PROJECT / "guide_app"
sys.path.insert(0, str(Path(__file__).resolve().parent))
from md_to_pdf import preprocess  # noqa: E402  (the same Markdown fixes as the PDFs)

# order and look of the guides in the app (others are added after these, alphabetically)
GUIDES = {
    "GUIDE_world":    {"short": "Мир",          "sym": "ℝ²", "col": "#4f8be0"},
    "GUIDE_dialogue": {"short": "Диалоги",      "sym": "⟨⟩", "col": "#3fae7a"},
    "GUIDE_attacks":  {"short": "Бои и атаки",  "sym": "∇",  "col": "#d0567a"},
    "GUIDE_music":    {"short": "Музыка",       "sym": "♪",  "col": "#c99a2e"},
    "GUIDE_share":    {"short": "Делиться",     "sym": "↗",  "col": "#d07a3a"},
}


# ---------------------------------------------------------------- content
def slug(s):
    s = re.sub(r"[^\w\s-]", "", s.lower(), flags=re.U)
    return re.sub(r"\s+", "-", s.strip())[:60]


def plain(h):
    h = re.sub(r"</?(?:code|strong|em|b|i|a|span|kbd)\b[^>]*>", "", h)
    return html.unescape(re.sub(r"<[^>]+>", " ", h))


def clip(s, n):
    """At most n characters, cut at a word boundary."""
    if len(s) <= n:
        return s
    return s[:n].rsplit(" ", 1)[0].rstrip(",.;:—-") + "…"


def build_guides():
    files = sorted(PROJECT.glob("GUIDE_*.md"), key=lambda p: (list(GUIDES).index(p.stem) if p.stem in GUIDES else 99, p.stem))
    guides = []
    for gi, f in enumerate(files):
        text = f.read_text(encoding="utf-8")
        m = re.search(r"^#\s+(.+)$", text, re.M)
        title = m.group(1).strip() if m else f.stem
        meta = GUIDES.get(f.stem, {"short": title.split(":")[0], "sym": "∎", "col": "#8a78d0"})
        gid = f.stem.replace("GUIDE_", "").lower()
        pages = []
        for chunk in re.split(r"^\s*<!--\s*newpage\s*-->\s*$", text, flags=re.M):
            if not chunk.strip():
                continue
            body = markdown.markdown(preprocess(chunk), extensions=["tables", "fenced_code", "sane_lists"])
            h2 = re.search(r"<h2>(.*?)</h2>", body)
            if h2:
                ptitle = plain(h2.group(1)).strip()
            else:
                ptitle = "Введение"
                body = re.sub(r"<h1>.*?</h1>", "", body, count=1)   # the guide title is shown above
            num = re.match(r"Задача\s+(\d+)", ptitle)
            pages.append({
                "id": f"{gid}-{len(pages)}",
                "title": ptitle,
                "short": re.sub(r"^Задача\s+\d+\.\s*", "", ptitle),
                "num": num.group(1) if num else "",
                "html": body,
                "text": re.sub(r"\s+", " ", plain(body)).strip(),
            })
        intro = re.sub(r"\s+", " ", plain(markdown.markdown(text.split("\n\n", 2)[1] if text.count("\n\n") > 1 else ""))).strip()
        guides.append({"id": gid, "title": title, "short": meta["short"], "sym": meta["sym"], "col": meta["col"],
                       "intro": clip(intro, 200), "pages": pages, "pdf": f.with_suffix(".pdf").name})
    return guides


# ---------------------------------------------------------------- icon
def draw_icon():
    """32x32 pixel art: an open notebook (lined page, red margin) with the gold Q.E.D. tombstone."""
    im = Image.new("RGBA", (32, 32), (0, 0, 0, 0))
    px = im.putpixel
    ink, cover, cover_d = (24, 18, 40, 255), (74, 56, 150, 255), (52, 38, 110, 255)
    paper, paper_d, rule, margin = (246, 240, 220, 255), (220, 210, 184, 255), (170, 192, 230, 255), (226, 104, 104, 255)
    gold, gold_l = (255, 206, 72, 255), (255, 240, 170, 255)
    for y in range(4, 29):                  # cover
        for x in range(2, 30):
            px((x, y), cover if y < 27 else cover_d)
    for y in range(5, 27):                  # two pages
        for x in range(4, 28):
            if x in (15, 16):
                continue
            px((x, y), paper_d if (x == 14 or x == 17 or y == 26) else paper)
    for y in range(9, 26, 3):               # lines
        for x in list(range(5, 14)) + list(range(18, 27)):
            px((x, y), rule)
    for y in range(5, 26):                  # margin on the right page
        px((20, y), margin)
    for y in range(5, 27):                  # spine
        px((15, y), cover_d); px((16, y), cover_d)
    for x in (6, 7, 9, 10, 11):             # a scribbled formula on the left page
        px((x, 8), (60, 60, 110, 255))
    for x in (6, 8, 9, 12):
        px((x, 11), (60, 60, 110, 255))
    for y in range(18, 25):                 # the Q.E.D. tombstone
        for x in range(21, 27):
            px((x, y), gold_l if (x == 21 or y == 18) else gold)
    src = im.copy()                         # dark outline
    for y in range(32):
        for x in range(32):
            if src.getpixel((x, y))[3]:
                continue
            if any(0 <= x + dx < 32 and 0 <= y + dy < 32 and src.getpixel((x + dx, y + dy))[3]
                   for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1))):
                px((x, y), ink)
    return im


# ---------------------------------------------------------------- page
TEMPLATE = r"""<!doctype html>
<html lang="ru">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>Mathpath — Гайд</title>
<link rel="icon" type="image/png" href="data:image/png;base64,__ICON__">
<style>
:root {
  --bg: #f4f2fa; --panel: #ffffff; --side: #ece8f6; --line: #dcd6ec; --text: #1d1b2b; --muted: #6a6684;
  --accent: #4a36a8; --on-accent: #ffffff; --accent-soft: #e6e0fa; --gold: #d9a61e; --gold-soft: #fff3cc;
  --code-bg: #f6f4fb; --code-line: #8a78d0; --ok: #2f9a5f; --ok-soft: #e7f6ec; --ok-text: #1d4a30;
  --kw: #7b3fc9; --str: #b5502a; --num: #1d7f8c; --com: #8a8aa0; --fn: #2c62c9;
  --shadow: 0 1px 2px rgba(30,20,70,.06), 0 6px 24px rgba(30,20,70,.06);
  --fs: 16px;
}
:root[data-theme="dark"] {
  --bg: #15131f; --panel: #1d1a2b; --side: #191726; --line: #2f2b45; --text: #e9e6f6; --muted: #9a95b8;
  --accent: #a596ff; --on-accent: #15131f; --accent-soft: #2c2750; --gold: #f2c14e; --gold-soft: #3a3120;
  --code-bg: #232036; --code-line: #7f6fe0; --ok: #5ccf8d; --ok-soft: #1c3428; --ok-text: #bfeccf;
  --kw: #c79bff; --str: #ffa27a; --num: #6fd6e0; --com: #77739a; --fn: #8ab4ff;
  --shadow: 0 1px 2px rgba(0,0,0,.3), 0 8px 28px rgba(0,0,0,.35);
}
@media (prefers-color-scheme: dark) {
  :root:not([data-theme="light"]) {
    --bg: #15131f; --panel: #1d1a2b; --side: #191726; --line: #2f2b45; --text: #e9e6f6; --muted: #9a95b8;
    --accent: #a596ff; --on-accent: #15131f; --accent-soft: #2c2750; --gold: #f2c14e; --gold-soft: #3a3120;
    --code-bg: #232036; --code-line: #7f6fe0; --ok: #5ccf8d; --ok-soft: #1c3428; --ok-text: #bfeccf;
    --kw: #c79bff; --str: #ffa27a; --num: #6fd6e0; --com: #77739a; --fn: #8ab4ff;
    --shadow: 0 1px 2px rgba(0,0,0,.3), 0 8px 28px rgba(0,0,0,.35);
  }
}
* { box-sizing: border-box; }
html, body { margin: 0; height: 100%; }
body { background: var(--bg); color: var(--text); font: var(--fs)/1.6 "Segoe UI", system-ui, sans-serif;
       display: grid; grid-template-rows: 56px 1fr; grid-template-columns: 300px 1fr; overflow: hidden; }
button { font: inherit; color: inherit; cursor: pointer; }
:focus-visible { outline: 2px solid var(--accent); outline-offset: 2px; }

/* ---------- top bar ---------- */
header { grid-column: 1 / -1; display: flex; align-items: center; gap: 14px; padding: 0 16px;
         background: var(--panel); border-bottom: 1px solid var(--line); z-index: 3; }
.brand { display: flex; align-items: center; gap: 10px; font-weight: 700; font-size: 17px; cursor: pointer;
         white-space: nowrap; background: none; border: 0; padding: 4px 6px; border-radius: 8px; }
.brand img { width: 28px; height: 28px; image-rendering: pixelated; }
.brand small { font-weight: 400; color: var(--muted); }
.search { flex: 1; max-width: 520px; margin: 0 auto; position: relative; }
.search input { width: 100%; height: 36px; border-radius: 10px; border: 1px solid var(--line); background: var(--bg);
                color: var(--text); padding: 0 12px 0 36px; font: inherit; font-size: 14px; }
.search svg { position: absolute; left: 11px; top: 10px; color: var(--muted); }
.search kbd { position: absolute; right: 10px; top: 8px; }
kbd { font: 12px Consolas, monospace; border: 1px solid var(--line); border-bottom-width: 2px; border-radius: 5px;
      padding: 0 5px; color: var(--muted); background: var(--panel); }
.tools { display: flex; gap: 6px; }
.tool { height: 34px; min-width: 34px; border-radius: 9px; border: 1px solid var(--line); background: var(--panel);
        display: grid; place-items: center; padding: 0 8px; font-size: 13px; }
.tool:hover { background: var(--accent-soft); }
#menuBtn { display: none; }

/* ---------- sidebar ---------- */
aside { background: var(--side); border-right: 1px solid var(--line); overflow-y: auto; padding: 14px 10px 30px; }
.nav-home { display: flex; align-items: center; gap: 10px; width: 100%; text-align: left; border: 0; background: none;
            padding: 8px 10px; border-radius: 9px; font-weight: 600; }
.nav-home:hover, .nav-home.on { background: var(--accent-soft); color: var(--accent); }
.g { margin-top: 10px; }
.g-head { display: flex; align-items: center; gap: 10px; width: 100%; border: 0; background: none; text-align: left;
          padding: 8px 10px; border-radius: 9px; font-weight: 600; }
.g-head:hover { background: var(--accent-soft); }
.sym { width: 28px; height: 28px; border-radius: 8px; display: grid; place-items: center; color: #fff;
       font: 700 14px "Cambria Math", "Segoe UI Symbol", serif; flex: none; }
.g-head .count { margin-left: auto; font-size: 12px; color: var(--muted); font-weight: 400; }
.chev { transition: transform .15s; color: var(--muted); flex: none; }
.g.open .chev { transform: rotate(90deg); }
.g ul { list-style: none; margin: 2px 0 0; padding: 0 0 0 20px; display: none; }
.g.open ul { display: block; }
.g li button { display: flex; gap: 9px; align-items: flex-start; width: 100%; text-align: left; border: 0;
               background: none; padding: 6px 10px; border-radius: 8px; font-size: 14px; line-height: 1.35; color: var(--muted); }
.g li button:hover { background: var(--accent-soft); color: var(--text); }
.g li button.on { background: var(--panel); color: var(--text); box-shadow: var(--shadow); font-weight: 600; }
.dot { width: 16px; height: 16px; border-radius: 50%; border: 2px solid var(--line); flex: none; margin-top: 1px;
       display: grid; place-items: center; }
.done .dot { background: var(--ok); border-color: var(--ok); }
.done .dot::after { content: ""; width: 7px; height: 4px; border: 2px solid #fff; border-top: 0; border-right: 0;
                    transform: rotate(-45deg) translate(1px, -1px); }
.bar { height: 5px; border-radius: 5px; background: var(--line); overflow: hidden; }
.bar i { display: block; height: 100%; background: var(--ok); width: 0; transition: width .3s; }

/* ---------- main ---------- */
main { overflow-y: auto; scroll-behavior: smooth; }
.wrap { max-width: 860px; margin: 0 auto; padding: 28px 32px 60px; }
.crumbs { font-size: 13px; color: var(--muted); display: flex; gap: 8px; align-items: center; margin-bottom: 10px; }
.crumbs button { border: 0; background: none; padding: 0; color: var(--accent); }
.card { background: var(--panel); border: 1px solid var(--line); border-radius: 16px; box-shadow: var(--shadow);
        padding: 30px 40px 34px; }
.card h2 { font-size: 1.7em; line-height: 1.25; margin: 0 0 14px; }
.card h3 { font-size: 1.2em; margin: 26px 0 8px; }
.card p { margin: 8px 0 12px; }
.card ol, .card ul { padding-left: 1.5em; }
.card li { margin: 6px 0; }
.card li > p { margin: 4px 0; }
.card a { color: var(--accent); }
.card code { font: .86em Consolas, "Cascadia Mono", monospace; background: var(--code-bg); padding: 1px 5px; border-radius: 5px; }
.card pre { position: relative; background: var(--code-bg); border-left: 3px solid var(--code-line); border-radius: 10px;
            padding: 14px 16px; overflow-x: auto; margin: 10px 0 14px; }
.card pre code { background: none; padding: 0; font-size: .84em; line-height: 1.55; display: block; white-space: pre; }
.copy { position: absolute; top: 8px; right: 8px; border: 1px solid var(--line); background: var(--panel); border-radius: 7px;
        font-size: 12px; padding: 2px 9px; opacity: 0; transition: opacity .15s; }
.card pre:hover .copy, .copy:focus-visible { opacity: 1; }
.copy.ok { color: var(--ok); border-color: var(--ok); opacity: 1; }
.tok-kw { color: var(--kw); font-weight: 600; } .tok-str { color: var(--str); } .tok-num { color: var(--num); }
.tok-com { color: var(--com); font-style: italic; } .tok-fn { color: var(--fn); }
.card table { border-collapse: collapse; width: 100%; margin: 10px 0 16px; font-size: .92em; display: block; overflow-x: auto; }
.card th { background: var(--accent); color: var(--on-accent); text-align: left; padding: 7px 10px; font-weight: 600; }
.card th code { background: rgba(255,255,255,.2); color: inherit; }
.card td { border-bottom: 1px solid var(--line); padding: 7px 10px; vertical-align: top; }
.card tr:nth-child(even) td { background: color-mix(in srgb, var(--accent-soft) 35%, transparent); }
.card blockquote { margin: 14px 0; padding: 12px 16px 12px 46px; border-radius: 12px; background: var(--ok-soft);
                   color: var(--ok-text); border: 1px solid color-mix(in srgb, var(--ok) 35%, transparent); position: relative; }
.card blockquote::before { content: "✓"; position: absolute; left: 14px; top: 11px; width: 22px; height: 22px; border-radius: 50%;
                           background: var(--ok); color: #fff; display: grid; place-items: center; font-size: 13px; font-weight: 700; }
.card blockquote p { margin: 2px 0; }
mark { background: var(--gold-soft); color: inherit; border-bottom: 2px solid var(--gold); border-radius: 2px; }

.pager { display: flex; gap: 12px; margin-top: 18px; align-items: stretch; }
.pager button { flex: 1; border: 1px solid var(--line); background: var(--panel); border-radius: 12px; padding: 10px 16px;
                text-align: left; box-shadow: var(--shadow); min-height: 62px; }
.pager button:hover { border-color: var(--accent); }
.pager .next { text-align: right; }
.pager small { display: block; color: var(--muted); font-size: 12px; }
.pager button:disabled { visibility: hidden; }
.doneBtn { flex: none !important; text-align: center !important; min-width: 190px; font-weight: 600; }
.doneBtn.is { background: var(--ok); color: #fff; border-color: var(--ok); }

/* ---------- home ---------- */
.hero { display: flex; gap: 24px; align-items: center; margin-bottom: 22px; }
.hero img { width: 96px; height: 96px; image-rendering: pixelated; flex: none; }
.hero h1 { margin: 0 0 4px; font-size: 2em; line-height: 1.2; }
.hero p { margin: 0; color: var(--muted); }
.cont { display: flex; align-items: center; gap: 14px; background: var(--gold-soft); border: 1px solid var(--gold);
        border-radius: 14px; padding: 14px 18px; margin-bottom: 22px; }
.cont .q { width: 14px; height: 18px; background: var(--gold); flex: none; }
.cont div { flex: 1; } .cont small { display: block; color: var(--muted); font-size: 12px; }
.cont button { border: 0; background: var(--accent); color: var(--on-accent); border-radius: 10px; padding: 8px 16px; font-weight: 600; }
.cards { display: grid; grid-template-columns: repeat(auto-fill, minmax(320px, 1fr)); gap: 16px; }
.gcard { text-align: left; border: 1px solid var(--line); background: var(--panel); border-radius: 16px; padding: 18px 20px;
         box-shadow: var(--shadow); display: flex; flex-direction: column; gap: 10px; transition: transform .12s, border-color .12s; }
.gcard:hover { transform: translateY(-2px); border-color: var(--accent); }
.gcard .top { display: flex; gap: 12px; align-items: center; }
.gcard .sym { width: 40px; height: 40px; border-radius: 11px; font-size: 18px; }
.gcard b { font-size: 1.05em; } .gcard p { margin: 0; color: var(--muted); font-size: 14px; line-height: 1.45; }
.gcard .meta { display: flex; justify-content: space-between; font-size: 12px; color: var(--muted); }
.keys { margin-top: 26px; color: var(--muted); font-size: 13px; display: flex; flex-wrap: wrap; gap: 6px 18px; }

/* ---------- search results ---------- */
.res { display: flex; flex-direction: column; gap: 10px; }
.res button { text-align: left; border: 1px solid var(--line); background: var(--panel); border-radius: 12px; padding: 12px 16px; }
.res button:hover { border-color: var(--accent); }
.res small { color: var(--muted); display: flex; gap: 8px; align-items: center; font-size: 12px; }
.res .sym { width: 18px; height: 18px; border-radius: 5px; font-size: 10px; }
.res p { margin: 4px 0 0; color: var(--muted); font-size: 14px; }
.empty { color: var(--muted); padding: 30px 0; text-align: center; }

@media (max-width: 860px) {
  body { grid-template-columns: 1fr; }
  aside { position: fixed; top: 56px; bottom: 0; left: 0; width: 300px; transform: translateX(-100%); transition: transform .2s; z-index: 4;
          box-shadow: var(--shadow); }
  body.menu aside { transform: none; }
  #menuBtn { display: grid; }
  .brand small { display: none; }
  .wrap { padding: 16px 16px 40px; }
  .card { padding: 20px 18px; }
  .pager { flex-wrap: wrap; } .doneBtn { order: -1; flex-basis: 100% !important; }
}
@media print { header, aside, .pager, .copy { display: none !important; } body { display: block; overflow: visible; } main { overflow: visible; } }
</style>
</head>
<body>
<header>
  <button class="tool" id="menuBtn" aria-label="Меню">☰</button>
  <button class="brand" id="brand" title="Главная"><img src="data:image/png;base64,__ICON__" alt="">Mathpath <small>· гайд разработчика</small></button>
  <div class="search">
    <svg width="16" height="16" viewBox="0 0 16 16" fill="none" stroke="currentColor" stroke-width="2"><circle cx="7" cy="7" r="5"/><path d="M11 11l4 4"/></svg>
    <input id="q" type="search" placeholder="Поиск по всем гайдам…" autocomplete="off" spellcheck="false">
    <kbd>/</kbd>
  </div>
  <div class="tools">
    <button class="tool" id="smaller" title="Мельче">A−</button>
    <button class="tool" id="bigger" title="Крупнее">A+</button>
    <button class="tool" id="theme" title="Тема"></button>
  </div>
</header>
<aside id="side"></aside>
<main id="main"><div class="wrap" id="view"></div></main>

<script id="data" type="application/json">__DATA__</script>
<script>
"use strict";
const DATA = JSON.parse(document.getElementById("data").textContent);
const ICON = document.querySelector(".brand img").src;
const $ = (s, el = document) => el.querySelector(s);
const esc = s => s.replace(/[&<>"]/g, c => ({ "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;" }[c]));

// ---------- storage (works without it, e.g. in a private window) ----------
const store = {
  get(k, d) { try { const v = localStorage.getItem("mathpath-guide:" + k); return v === null ? d : JSON.parse(v); } catch (e) { return d; } },
  set(k, v) { try { localStorage.setItem("mathpath-guide:" + k, JSON.stringify(v)); } catch (e) {} }
};
let done = new Set(store.get("done", []));
let open = new Set(store.get("open", [DATA.guides[0] && DATA.guides[0].id]));

const PAGES = [], BYID = {};
DATA.guides.forEach(g => g.pages.forEach((p, i) => { p.g = g; p.i = i; PAGES.push(p); BYID[p.id] = p; }));

// ---------- theme and text size ----------
function applyTheme(t) {
  if (t) document.documentElement.dataset.theme = t; else delete document.documentElement.dataset.theme;
  const dark = t ? t === "dark" : matchMedia("(prefers-color-scheme: dark)").matches;
  $("#theme").textContent = dark ? "☀" : "☾";
  $("#theme").title = dark ? "Светлая тема" : "Тёмная тема";
}
applyTheme(store.get("theme", null));
$("#theme").onclick = () => {
  const dark = document.documentElement.dataset.theme ? document.documentElement.dataset.theme === "dark"
                                                       : matchMedia("(prefers-color-scheme: dark)").matches;
  const t = dark ? "light" : "dark"; store.set("theme", t); applyTheme(t);
};
let fs = store.get("fs", 16);
const setFs = v => { fs = Math.max(13, Math.min(22, v)); document.documentElement.style.setProperty("--fs", fs + "px"); store.set("fs", fs); };
setFs(fs);
$("#smaller").onclick = () => setFs(fs - 1);
$("#bigger").onclick = () => setFs(fs + 1);

// ---------- sidebar ----------
function progress(g) { return g.pages.filter(p => done.has(p.id)).length; }
function renderSide(cur) {
  const side = $("#side");
  let h = `<button class="nav-home ${cur ? "" : "on"}" data-go="home"><span class="sym" style="background:var(--gold)">∎</span>Главная</button>`;
  for (const g of DATA.guides) {
    const isOpen = open.has(g.id) || (cur && cur.g === g);
    h += `<div class="g ${isOpen ? "open" : ""}" data-g="${g.id}">
      <button class="g-head" data-toggle="${g.id}"><svg class="chev" width="10" height="10" viewBox="0 0 10 10"><path d="M3 1l4 4-4 4" stroke="currentColor" stroke-width="1.8" fill="none"/></svg>
      <span class="sym" style="background:${g.col}">${g.sym}</span>${esc(g.short)}<span class="count">${progress(g)}/${g.pages.length}</span></button>
      <ul>${g.pages.map(p => `<li><button class="${cur === p ? "on" : ""} ${done.has(p.id) ? "done" : ""}" data-go="${p.id}">
        <span class="dot"></span><span>${p.num ? p.num + ". " : ""}${esc(p.short)}</span></button></li>`).join("")}</ul></div>`;
  }
  side.innerHTML = h;
  const on = $("li button.on", side);
  if (on) on.scrollIntoView({ block: "nearest" });
}
$("#side").addEventListener("click", e => {
  const t = e.target.closest("[data-toggle]");
  if (t) {
    const id = t.dataset.toggle;
    open.has(id) ? open.delete(id) : open.add(id);
    store.set("open", [...open]);
    t.parentElement.classList.toggle("open");
    return;
  }
  const go = e.target.closest("[data-go]");
  if (go) { location.hash = go.dataset.go === "home" ? "" : go.dataset.go; document.body.classList.remove("menu"); }
});
$("#menuBtn").onclick = () => document.body.classList.toggle("menu");
$("#brand").onclick = () => { $("#q").value = ""; location.hash = ""; route(); };

// ---------- GML colouring ----------
const KW = new Set("function var if else return static new case switch for while do break continue exit with default true false undefined noone self other global repeat try catch constructor".split(" "));
function highlight(code) {
  const src = code.textContent;
  const re = /(\/\/[^\n]*)|("(?:\\.|[^"\\\n])*")|(\b\d+(?:\.\d+)?\b)|([A-Za-z_]\w*)(\s*\()?|([\s\S])/g;
  let out = "", m;
  while ((m = re.exec(src))) {
    if (m[1]) out += `<span class="tok-com">${esc(m[1])}</span>`;
    else if (m[2]) out += `<span class="tok-str">${esc(m[2])}</span>`;
    else if (m[3]) out += `<span class="tok-num">${m[3]}</span>`;
    else if (m[4]) out += (KW.has(m[4]) ? `<span class="tok-kw">${m[4]}</span>` : m[5] ? `<span class="tok-fn">${m[4]}</span>` : m[4]) + (m[5] ? esc(m[5]) : "");
    else out += esc(m[6]);
  }
  code.innerHTML = out;
}
function decorate(root) {
  root.querySelectorAll("pre").forEach(pre => {
    const code = pre.querySelector("code");
    if (code) highlight(code);
    const b = document.createElement("button");
    b.className = "copy"; b.textContent = "Копировать";
    b.onclick = () => {
      const t = (code || pre).textContent;
      const ok = () => { b.textContent = "Скопировано"; b.classList.add("ok"); setTimeout(() => { b.textContent = "Копировать"; b.classList.remove("ok"); }, 1400); };
      if (navigator.clipboard) navigator.clipboard.writeText(t).then(ok, () => fallbackCopy(t, ok)); else fallbackCopy(t, ok);
    };
    pre.appendChild(b);
  });
  root.querySelectorAll("table").forEach(t => t.setAttribute("tabindex", "0"));
}
function fallbackCopy(t, ok) {
  const a = document.createElement("textarea"); a.value = t; document.body.appendChild(a); a.select();
  try { document.execCommand("copy"); ok(); } catch (e) {} a.remove();
}
function markTerms(root, terms) {
  if (!terms.length) return;
  const re = new RegExp("(" + terms.map(t => t.replace(/[.*+?^${}()|[\]\\]/g, "\\$&")).join("|") + ")", "gi");
  const walk = document.createTreeWalker(root, NodeFilter.SHOW_TEXT, { acceptNode: n => n.parentElement.closest(".copy") ? 2 : 1 });
  const nodes = []; while (walk.nextNode()) nodes.push(walk.currentNode);
  let first = null;
  for (const n of nodes) {
    if (!re.test(n.nodeValue)) continue; re.lastIndex = 0;
    const span = document.createElement("span");
    span.innerHTML = esc(n.nodeValue).replace(re, "<mark>$1</mark>");
    n.replaceWith(span); if (!first) first = span.querySelector("mark");
  }
  if (first) setTimeout(() => first.scrollIntoView({ block: "center" }), 60);
}

// ---------- views ----------
function viewHome() {
  renderSide(null);
  const last = BYID[store.get("last", "")];
  const total = PAGES.length, nd = PAGES.filter(p => done.has(p.id)).length;
  let h = `<div class="hero"><img src="${ICON}" alt=""><div><h1>Гайд разработчика Mathpath</h1>
    <p>Пошаговые задачи: как строить мир, диалоги, бои и музыку. Выполнено ${nd} из ${total}.</p>
    <div class="bar" style="margin-top:10px;max-width:360px"><i style="width:${total ? nd / total * 100 : 0}%"></i></div></div></div>`;
  if (last) h += `<div class="cont"><span class="q"></span><div><small>Продолжить с места, где остановились</small>
    <b>${esc(last.g.short)} · ${esc(last.title)}</b></div><button data-go="${last.id}">Открыть</button></div>`;
  h += `<div class="cards">` + DATA.guides.map(g => {
    const p = progress(g);
    return `<button class="gcard" data-go="${g.pages[0].id}"><div class="top"><span class="sym" style="background:${g.col}">${g.sym}</span>
      <b>${esc(g.title)}</b></div><p>${esc(g.intro)}</p>
      <div class="bar"><i style="width:${p / g.pages.length * 100}%"></i></div>
      <div class="meta"><span>${g.pages.length} стр.</span><span>${p === g.pages.length ? "Всё готово ✓" : "Выполнено " + p}</span></div></button>`;
  }).join("") + `</div>`;
  h += `<div class="keys"><span><kbd>/</kbd> поиск</span><span><kbd>←</kbd> <kbd>→</kbd> страницы</span>
    <span><kbd>D</kbd> отметить выполненным</span><span><kbd>Esc</kbd> на главную</span></div>`;
  $("#view").innerHTML = h;
  document.title = "Mathpath — Гайд";
}

function viewPage(p, terms = []) {
  store.set("last", p.id);
  renderSide(p);
  const prev = PAGES[PAGES.indexOf(p) - 1], next = PAGES[PAGES.indexOf(p) + 1];
  const isDone = done.has(p.id);
  $("#view").innerHTML = `<div class="crumbs"><button data-go="home">Главная</button>›<span class="sym" style="background:${p.g.col};width:18px;height:18px;border-radius:5px;font-size:10px">${p.g.sym}</span>
      <span>${esc(p.g.title)}</span><span style="margin-left:auto">${p.i + 1} / ${p.g.pages.length}</span></div>
    <article class="card">${p.title === "Введение" ? `<h2>${esc(p.g.title)}</h2>` : ""}${p.html}</article>
    <div class="pager">
      <button class="prev" ${prev ? `data-go="${prev.id}"` : "disabled"}><small>← Назад</small>${prev ? esc(prev.title) : ""}</button>
      <button class="doneBtn ${isDone ? "is" : ""}" id="doneBtn">${isDone ? "✓ Выполнено" : "Отметить выполненным"}</button>
      <button class="next" ${next ? `data-go="${next.id}"` : "disabled"}><small>Дальше →</small>${next ? esc(next.title) : ""}</button>
    </div>`;
  decorate($("#view"));
  markTerms($(".card"), terms);
  $("#doneBtn").onclick = () => toggleDone(p);
  document.title = p.title + " — Mathpath";
  if (!terms.length) $("#main").scrollTo({ top: 0, behavior: "instant" });
}

function toggleDone(p) {
  done.has(p.id) ? done.delete(p.id) : done.add(p.id);
  store.set("done", [...done]);
  const y = $("#main").scrollTop;
  viewPage(p);
  $("#main").scrollTo({ top: y, behavior: "instant" });
}

function viewSearch(q) {
  const terms = q.toLowerCase().split(/\s+/).filter(t => t.length > 1);
  renderSide(null);
  const hits = [];
  for (const p of PAGES) {
    const t = (p.title + " " + p.text).toLowerCase();
    if (!terms.every(w => t.includes(w))) continue;
    let score = 0; for (const w of terms) { score += p.title.toLowerCase().includes(w) ? 10 : 0; score += t.split(w).length - 1; }
    const at = Math.max(0, p.text.toLowerCase().indexOf(terms[0]) - 60);
    hits.push({ p, score, snip: (at ? "…" : "") + p.text.slice(at, at + 190) + "…" });
  }
  hits.sort((a, b) => b.score - a.score);
  const hl = s => { let r = esc(s); for (const w of terms) r = r.replace(new RegExp("(" + esc(w).replace(/[.*+?^${}()|[\]\\]/g, "\\$&") + ")", "gi"), "<mark>$1</mark>"); return r; };
  $("#view").innerHTML = `<div class="crumbs">Поиск: «${esc(q)}» · ${hits.length ? "найдено " + hits.length : "ничего"}</div>` +
    (hits.length ? `<div class="res">` + hits.map(h => `<button data-go="${h.p.id}" data-terms="${esc(terms.join(" "))}">
      <small><span class="sym" style="background:${h.p.g.col}">${h.p.g.sym}</span>${esc(h.p.g.short)}</small>
      <b>${hl(h.p.title)}</b><p>${hl(h.snip)}</p></button>`).join("") + `</div>`
      : `<div class="empty">Ничего не нашлось. Попробуйте другое слово — например <b>fight</b>, <b>портал</b>, <b>flag</b>.</div>`);
}

// ---------- routing ----------
let pendingTerms = [];
function route() {
  const id = decodeURIComponent(location.hash.slice(1));
  const p = BYID[id];
  if (p) { viewPage(p, pendingTerms); pendingTerms = []; }
  else viewHome();
}
window.addEventListener("hashchange", route);
document.addEventListener("click", e => {
  const go = e.target.closest("#view [data-go]");
  if (!go) return;
  if (go.dataset.terms) { pendingTerms = go.dataset.terms.split(" "); $("#q").value = ""; }
  if (go.dataset.go === "home") location.hash = "";
  else if (location.hash.slice(1) === go.dataset.go) route();
  else location.hash = go.dataset.go;
});
let st;
$("#q").addEventListener("input", e => {
  clearTimeout(st);
  const q = e.target.value.trim();
  st = setTimeout(() => q.length > 1 ? viewSearch(q) : route(), 120);
});
$("#q").addEventListener("keydown", e => {
  if (e.key === "Enter") { const b = $(".res button"); if (b) b.click(); }
  if (e.key === "Escape") { e.target.value = ""; e.target.blur(); route(); }
});
document.addEventListener("keydown", e => {
  if (e.target.matches("input, textarea") || e.ctrlKey || e.altKey || e.metaKey) return;
  const p = BYID[decodeURIComponent(location.hash.slice(1))];
  if (e.key === "/") { e.preventDefault(); $("#q").focus(); }
  else if (e.key === "Escape") location.hash = "";
  else if (p && e.key === "ArrowRight" && PAGES[PAGES.indexOf(p) + 1]) location.hash = PAGES[PAGES.indexOf(p) + 1].id;
  else if (p && e.key === "ArrowLeft" && PAGES[PAGES.indexOf(p) - 1]) location.hash = PAGES[PAGES.indexOf(p) - 1].id;
  else if (p && (e.key === "d" || e.key === "D" || e.key === "в" || e.key === "В")) toggleDone(p);
});
route();
</script>
</body>
</html>
"""


def build():
    OUT.mkdir(exist_ok=True)
    icon = draw_icon()
    big = icon.resize((256, 256), Image.NEAREST)
    big.save(OUT / "icon.png")
    big.save(OUT / "icon.ico", sizes=[(16, 16), (24, 24), (32, 32), (48, 48), (64, 64), (128, 128), (256, 256)])
    buf = io.BytesIO()
    icon.resize((64, 64), Image.NEAREST).save(buf, "PNG")
    icon64 = base64.b64encode(buf.getvalue()).decode()

    guides = build_guides()
    data = json.dumps({"guides": guides}, ensure_ascii=False).replace("</", "<\\/")
    page = TEMPLATE.replace("__ICON__", icon64).replace("__DATA__", data)
    (OUT / "index.html").write_text(page, encoding="utf-8", newline="\n")
    n = sum(len(g["pages"]) for g in guides)
    print(f"guide_app/index.html: {len(guides)} guides, {n} pages")
    return OUT / "index.html"


def edge_path():
    for p in (r"C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe",
              r"C:\Program Files\Microsoft\Edge\Application\msedge.exe"):
        if os.path.exists(p):
            return p
    return None


def make_shortcut(index):
    """Desktop shortcut 'Mathpath Guide' -> Edge in app mode (its own window, the notebook icon)."""
    edge = edge_path()
    url = index.resolve().as_uri()
    ps = (
        "$d = [Environment]::GetFolderPath('Desktop');"
        "$s = (New-Object -ComObject WScript.Shell).CreateShortcut((Join-Path $d 'Mathpath Guide.lnk'));"
        + (f"$s.TargetPath = '{edge}';"
           f"$s.Arguments = '--app=\"{url}\" --window-size=1280,880';" if edge else
           f"$s.TargetPath = '{index.resolve()}';")
        + f"$s.IconLocation = '{(OUT / 'icon.ico').resolve()},0';"
        "$s.Description = 'Mathpath: the developer guide';"
        f"$s.WorkingDirectory = '{OUT.resolve()}';"
        "$s.Save(); Write-Output (Join-Path $d 'Mathpath Guide.lnk')"
    )
    r = subprocess.run(["powershell", "-NoProfile", "-Command", ps], capture_output=True, text=True)
    print("shortcut:", r.stdout.strip() or r.stderr.strip())


def shortcut_exists():
    r = subprocess.run(["powershell", "-NoProfile", "-Command",
                        "Test-Path (Join-Path ([Environment]::GetFolderPath('Desktop')) 'Mathpath Guide.lnk')"],
                       capture_output=True, text=True)
    return r.stdout.strip() == "True"


if __name__ == "__main__":
    idx = build()
    if "--shortcut" in sys.argv or not shortcut_exists():
        make_shortcut(idx)
