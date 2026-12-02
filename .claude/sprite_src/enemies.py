"""Hand-drawn enemy sprites for Mathpath (replace the procedural draw() stubs; those stay as fallback).

Canvas: 64x52 for every enemy, origin = centre (32, 26), ground at y ~ 49.
Overworld: 1 sprite pixel = 1 room pixel (like the hero). Battle: 2 room pixels per sprite pixel.

Random math enemies (spr_me_<shape>) keep their seeded colours: every animation frame is stored
as THREE sub-images:  A (grey, tinted with the enemy's col), B (grey, tinted with col2),
F (fixed colours: outline, eyes, text). Sub-image = ((variant * frames) + frame) * 3 + layer.
Story enemies (spr_enemy_*) are full colour, one sub-image per frame.

Technique (as young_man.py): parts in z-order -> shading (light from upper-left) -> contour
lines where a front part touches a back one -> dark outline -> hand-placed eyes and details.

Run: python enemies.py  ->  frames/enemies/*.png, enemies_preview.png, enemies_story_preview.png
     python enemies.py --register   also adds/replaces the sprites in the GameMaker project.
"""
import colorsys
import math
import os
import subprocess
import sys

from PIL import Image, ImageDraw

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
from pixel_font import G as FONT  # noqa: E402

W, H = 64, 52
CX, CY = 32, 26
GROUND = 49
INK = (22, 17, 34, 255)
WHITE = (242, 242, 250, 255)
EYE_SH = (196, 198, 218, 255)
SHADOW = (8, 6, 18, 80)

# material -> (layer, (hi, base, shadow, deep))
def _grey(*v):
    return tuple((g, g, g) for g in v)


MAT = {
    "a":  ("A", _grey(255, 214, 158, 108)),
    "a2": ("A", _grey(222, 180, 130, 92)),
    "b":  ("B", _grey(255, 214, 158, 108)),
    "b2": ("B", _grey(222, 180, 130, 92)),
    "white": ("F", ((255, 255, 255), (232, 232, 242), (190, 192, 212), (120, 120, 140))),
    "ink":   ("F", ((60, 54, 78), (40, 34, 56), (28, 22, 40), (22, 17, 34))),
    "paper": ("F", ((255, 250, 230), (238, 228, 198), (204, 190, 152), (140, 124, 92))),
    # story enemies
    "purple":  ("F", ((214, 160, 255), (166, 98, 236), (118, 62, 186), (76, 36, 128))),
    "purple2": ("F", ((190, 132, 248), (140, 76, 212), (98, 48, 160), (64, 28, 108))),
    "lav":     ("F", ((246, 226, 255), (220, 190, 250), (176, 140, 222), (124, 94, 172))),
    "gold":    ("F", ((255, 244, 160), (246, 206, 84), (204, 150, 48), (140, 96, 30))),
    "gold2":   ("F", ((250, 226, 120), (226, 178, 60), (182, 128, 38), (124, 82, 24))),
    "iron":    ("F", ((176, 178, 198), (130, 132, 152), (92, 94, 114), (60, 60, 80))),
    "iron2":   ("F", ((150, 152, 172), (108, 110, 130), (76, 78, 98), (50, 50, 68))),
    "plate":   ("F", ((222, 222, 232), (196, 196, 210), (160, 160, 178), (110, 110, 130))),
    "red":     ("F", ((255, 140, 140), (230, 70, 70), (170, 40, 50), (110, 20, 34))),
}


def rgba(c, a=255):
    return tuple(c[:3]) + (a,)


# =====================================================================
#  Canvas
# =====================================================================
class Canvas:
    def __init__(self):
        self.pid = [[-1] * W for _ in range(H)]
        self.parts = []
        self.pre = {L: {} for L in "ABF"}   # raw paint before outline (counts as body)
        self.out = None
        self.shadow_e = None

    # ---------- parts ----------
    def _part(self, mat, rim=1, hl=True, contour=True, ball=None, cast=True):
        self.parts.append(dict(mat=mat, rim=rim, hl=hl, contour=contour, ball=ball, cast=cast))
        return len(self.parts) - 1

    def fill(self, mat, test, **kw):
        p = self._part(mat, **kw)
        for y in range(H):
            for x in range(W):
                if test(x, y):
                    self.pid[y][x] = p
        return p

    def ellipse(self, mat, cx, cy, rx, ry=None, ball=True, **kw):
        ry = rx if ry is None else ry
        if ball is True:
            ball = (cx, cy, max(rx, ry))
        return self.fill(mat, lambda x, y: ((x - cx) / rx) ** 2 + ((y - cy) / ry) ** 2 <= 1.0, ball=ball, **kw)

    def poly(self, mat, pts, **kw):
        m = Image.new("1", (W, H), 0)
        ImageDraw.Draw(m).polygon([(float(x), float(y)) for x, y in pts], fill=1, outline=1)
        px = m.load()
        return self.fill(mat, lambda x, y: px[x, y], **kw)

    def rect(self, mat, x0, y0, x1, y1, **kw):
        return self.fill(mat, lambda x, y: x0 <= x <= x1 and y0 <= y <= y1, **kw)

    def tube(self, mat, pts, widths, **kw):
        """Polyline with round joints; widths per point (or one number)."""
        if not isinstance(widths, (list, tuple)):
            widths = [widths] * len(pts)

        def test(x, y):
            for i in range(len(pts) - 1):
                (x0, y0), (x1, y1) = pts[i], pts[i + 1]
                dx, dy = x1 - x0, y1 - y0
                l2 = dx * dx + dy * dy or 1e-9
                t = max(0.0, min(1.0, ((x - x0) * dx + (y - y0) * dy) / l2))
                w = widths[i] + (widths[i + 1] - widths[i]) * t
                if math.hypot(x - (x0 + t * dx), y - (y0 + t * dy)) <= w / 2:
                    return True
            return False
        return self.fill(mat, test, **kw)

    def arrow(self, mat, x0, y0, x1, y1, w=2, head=4, **kw):
        a = math.atan2(y1 - y0, x1 - x0)
        bx, by = x1 - math.cos(a) * head * 0.8, y1 - math.sin(a) * head * 0.8
        self.tube(mat, [(x0, y0), (bx, by)], w, hl=False, **kw)
        nx, ny = -math.sin(a) * head * 0.75, math.cos(a) * head * 0.75
        self.poly(mat, [(x1 + math.cos(a) * 0.5, y1 + math.sin(a) * 0.5), (bx + nx, by + ny), (bx - nx, by - ny)],
                  hl=False, **kw)

    def paint(self, layer, x, y, c):
        if 0 <= x < W and 0 <= y < H:
            self.pre[layer][(x, y)] = c

    def shadow(self, cx, rx, cy=GROUND, ry=2):
        self.shadow_e = (cx, cy, rx, ry)

    def at(self, x, y):
        return self.pid[y][x] if 0 <= x < W and 0 <= y < H else -1

    # ---------- shading + outline ----------
    def done(self, outline=True):
        at = self.at
        out = {L: {} for L in "ABF"}
        for y in range(H):
            for x in range(W):
                p = self.pid[y][x]
                if p < 0:
                    continue
                part = self.parts[p]
                layer, tones = MAT[part["mat"]]
                if part["ball"]:
                    bx, by, br = part["ball"]
                    hx, hy = bx - 0.38 * br, by - 0.42 * br
                    d = math.hypot(x - hx, y - hy) / (1.42 * br)
                    t = 0 if d < 0.24 else 1 if d < 0.66 else 2
                    if any(at(x + k, y + j) != p for k, j in ((1, 0), (0, 1))) and d > 0.7:
                        t = 3 if part["rim"] else 2
                else:
                    t = 1
                    if part["hl"] and (at(x - 1, y) != p or at(x, y - 1) != p):
                        t = 0
                    r = part["rim"]
                    if r and any(at(x + k, y) != p or at(x, y + k) != p for k in range(1, r + 1)):
                        t = 2
                ab = at(x, y - 1)
                if part["cast"] and ab > p:
                    t = max(t, 2)
                if part["contour"]:
                    for k, j in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                        q = at(x + k, y + j)
                        if q > p:
                            t = 3
                            break
                out[layer][(x, y)] = rgba(tones[t])
        for L in "ABF":
            out[L].update(self.pre[L])
        occ = {(x, y) for y in range(H) for x in range(W) if self.pid[y][x] >= 0}
        for L in "ABF":
            occ |= {k for k, v in self.pre[L].items() if v[3] > 0}
        if outline:
            for y in range(H):
                for x in range(W):
                    if (x, y) in occ:
                        continue
                    if any((x + k, y + j) in occ for k, j in ((1, 0), (-1, 0), (0, 1), (0, -1))):
                        out["F"][(x, y)] = INK
                        occ_line = True  # noqa: F841
        if self.shadow_e:
            sx, sy, rx, ry = self.shadow_e
            for y in range(H):
                for x in range(W):
                    if ((x - sx) / rx) ** 2 + ((y - sy) / ry) ** 2 <= 1 and (x, y) not in occ \
                            and (x, y) not in out["F"]:
                        out["F"][(x, y)] = SHADOW
        self.out = out
        return self

    # ---------- details (after done) ----------
    def px(self, x, y, c, layer="F"):
        x, y = int(round(x)), int(round(y))
        if 0 <= x < W and 0 <= y < H:
            self.out[layer][(x, y)] = rgba(c, c[3] if len(c) > 3 else 255)

    def line(self, x0, y0, x1, y1, c, layer="F"):
        x0, y0, x1, y1 = int(round(x0)), int(round(y0)), int(round(x1)), int(round(y1))
        dx, dy = abs(x1 - x0), -abs(y1 - y0)
        sx, sy = (1 if x0 < x1 else -1), (1 if y0 < y1 else -1)
        err = dx + dy
        while True:
            self.px(x0, y0, c, layer)
            if x0 == x1 and y0 == y1:
                break
            e2 = 2 * err
            if e2 >= dy:
                err += dy
                x0 += sx
            if e2 <= dx:
                err += dx
                y0 += sy

    def text(self, x, y, s, c=INK):
        for ch in s.upper():
            g = FONT.get(ch, FONT[" "])
            for j, row in enumerate(g):
                for i, v in enumerate(row):
                    if v == "#":
                        self.px(x + i, y + j, c)
            x += 4

    def eye(self, x, y, size="m", look=(0, 0), blink=False, pupil=INK, ring=True):
        """x, y: top-left of the white."""
        sw, sh = {"s": (2, 3), "m": (3, 4), "l": (4, 5), "xl": (5, 6)}[size]
        if blink:
            for i in range(-1, sw + 1):
                self.px(x + i, y + sh // 2, INK)
            return
        if ring:
            for i in range(sw):
                self.px(x + i, y - 1, INK)
                self.px(x + i, y + sh, INK)
            for j in range(sh):
                self.px(x - 1, y + j, INK)
                self.px(x + sw, y + j, INK)
        for j in range(sh):
            for i in range(sw):
                self.px(x + i, y + j, WHITE if j < sh - 1 else EYE_SH)
        pw, ph = {"s": (1, 2), "m": (2, 2), "l": (2, 3), "xl": (3, 3)}[size]
        px0 = x + (sw - pw) // 2 + max(-1, min(1, look[0])) * (1 if sw - pw >= 1 else 0)
        py0 = y + (sh - ph + 1) // 2 + max(-1, min(1, look[1]))
        px0 = max(x, min(x + sw - pw, px0))
        py0 = max(y, min(y + sh - ph, py0))
        for j in range(ph):
            for i in range(pw):
                self.px(px0 + i, py0 + j, pupil)
        if size in ("l", "xl"):
            self.px(px0, py0, (255, 255, 255))

    def eyes(self, cx, y, d=6, size="m", look=(0, 0), blink=False, brows=None, pupil=INK):
        sw = {"s": 2, "m": 3, "l": 4, "xl": 5}[size]
        lx = int(round(cx - d / 2 - sw / 2))
        rx = int(round(cx + d / 2 - sw / 2))
        for ex in (lx, rx):
            self.eye(ex, y, size, look, blink, pupil)
        if brows == "angry":
            self.line(lx - 1, y - 3, lx + sw, y - 1, INK)
            self.line(rx + sw, y - 3, rx - 1, y - 1, INK)
        elif brows == "sad":
            self.line(lx - 1, y - 1, lx + sw - 1, y - 3, INK)
            self.line(rx + sw, y - 1, rx, y - 3, INK)
        return lx, rx

    def happy_eyes(self, cx, y, d=6, w=3):
        for ex in (cx - d / 2, cx + d / 2):
            x0 = int(round(ex - w / 2))
            self.px(x0, y + 1, INK)
            for i in range(1, w - 1):
                self.px(x0 + i, y, INK)
            self.px(x0 + w - 1, y + 1, INK)

    # ---------- new faces: every feature sits where it means something ----------
    def clear(self, x, y, layers="BF"):
        for L in layers:
            self.out[L].pop((x, y), None)

    def oeye(self, cx, cy, rx, ry=None, look=(0, 0), blink=False, iris="B", ir=None, pupil="round",
             lid=None, outline=True, glow=None):
        """Round eye centred on (cx, cy). iris: "B" (tinted with col2), an RGB tuple, or None.
        lid: None | "angry" | "sad" | "half" | "wide".  pupil: "round" | "slit" | "dot".
        look: (-1..1, -1..1) direction of the gaze."""
        ry = rx if ry is None else ry
        x0, x1 = int(math.floor(cx - rx)), int(math.ceil(cx + rx))
        y0, y1 = int(math.floor(cy - ry)), int(math.ceil(cy + ry))
        inside = {(x, y) for y in range(y0, y1 + 1) for x in range(x0, x1 + 1)
                  if ((x - cx) / (rx + 0.35)) ** 2 + ((y - cy) / (ry + 0.35)) ** 2 <= 1.0}
        if not inside:
            return
        top = min(y for _, y in inside)
        bot = max(y for _, y in inside)
        # which pixels the lid hides
        def lid_cut(x, y):
            u = (x - cx) / max(rx, 1)
            if lid == "angry":       # the corner nearer the nose is pushed down (_lid_side: -1 left eye, 1 right)
                return y < top + ry * (0.35 - 0.45 * self._lid_side * u)
            if lid == "sad":
                return y < top + ry * (0.35 + 0.45 * self._lid_side * u)
            if lid == "half":
                return y < cy - 0.2
            return False
        if blink:
            for x, y in inside:
                self.clear(x, y, "F")
            ys = int(round(cy + ry * 0.25))
            xs = sorted({x for x, _ in inside})
            for x in range(xs[0] - (1 if outline else 0), xs[-1] + (2 if outline else 1)):
                u = (x - cx) / max(rx, 1)
                self.px(x, ys - (1 if abs(u) < 0.55 else 0), INK)
            return
        vis = {p for p in inside if not lid_cut(*p)}
        if glow:
            for x in range(x0 - 2, x1 + 3):
                for y in range(y0 - 2, y1 + 3):
                    if (x, y) not in inside and ((x - cx) / (rx + 2.2)) ** 2 + ((y - cy) / (ry + 2.2)) ** 2 <= 1:
                        if (x, y) not in self.out["F"]:
                            self.px(x, y, glow)
        if outline:
            for (x, y) in inside:
                for k, j in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                    q = (x + k, y + j)
                    if q not in inside:
                        self.clear(*q)
                        self.px(q[0], q[1], INK)
        for (x, y) in inside:
            self.clear(x, y)
            if (x, y) in vis:
                self.px(x, y, EYE_SH if y == bot or (x, y + 1) not in inside else WHITE)
        # lid line + skin above it
        if lid in ("angry", "sad", "half"):
            for (x, y) in inside - vis:
                self.px(x, y, INK)
        # iris + pupil
        ir = (min(rx, ry) * 0.62) if ir is None else ir
        ix = cx + look[0] * max(0.0, rx - ir - 0.3)
        iy = cy + look[1] * max(0.0, ry - ir - 0.3) + (0.4 if lid else 0)
        if iris is not None:
            for (x, y) in vis:
                if (x - ix) ** 2 + (y - iy) ** 2 <= (ir + 0.25) ** 2:
                    if iris == "B":
                        self.clear(x, y, "F")
                        self.out["B"][(x, y)] = (235, 235, 235, 255) if (x - ix) + (y - iy) < 0 else (170, 170, 170, 255)
                    else:
                        self.px(x, y, iris)
        pr = ir * 0.55
        for (x, y) in vis:
            dx, dy = x - ix, y - iy
            if (pupil == "round" and dx * dx + dy * dy <= (pr + 0.2) ** 2) or \
               (pupil == "slit" and abs(dx) <= 0.5 and abs(dy) <= ir) or \
               (pupil == "dot" and abs(dx) <= 0.5 and abs(dy) <= 0.5):
                self.clear(x, y, "B")
                self.px(x, y, INK)
        hx, hy = int(math.floor(ix - ir * 0.45)), int(math.floor(iy - ir * 0.5))
        if (hx, hy) in vis:
            self.clear(hx, hy, "B")
            self.px(hx, hy, (255, 255, 255))

    _lid_side = 1

    def oeyes(self, cx, cy, d, rx, ry=None, **kw):
        """A pair of round eyes; lids mirror so "angry" slants toward the nose."""
        lid = kw.get("lid")
        for sgn in (-1, 1):
            self._lid_side = sgn if lid else 1
            self.oeye(cx + sgn * d / 2, cy, rx, ry, **kw)
        self._lid_side = 1

    def mouth(self, cx, y, kind="smile", w=4, c=INK):
        x0 = int(round(cx - w / 2))
        x1 = x0 + w - 1
        if kind == "smile":
            self.px(x0, y - 1, c); self.px(x1, y - 1, c)
            for x in range(x0 + 1, x1):
                self.px(x, y, c)
        elif kind == "frown":
            self.px(x0, y + 1, c); self.px(x1, y + 1, c)
            for x in range(x0 + 1, x1):
                self.px(x, y, c)
        elif kind == "flat":
            for x in range(x0, x1 + 1):
                self.px(x, y, c)
        elif kind == "smirk":
            for x in range(x0, x1):
                self.px(x, y, c)
            self.px(x1, y - 1, c)
        elif kind == "o":
            for x in range(x0, x1 + 1):
                self.px(x, y - 1, c); self.px(x, y + 2, c)
            self.px(x0 - 1, y, c); self.px(x0 - 1, y + 1, c); self.px(x1 + 1, y, c); self.px(x1 + 1, y + 1, c)
            for x in range(x0, x1 + 1):
                self.px(x, y, (90, 20, 40)); self.px(x, y + 1, (150, 40, 60))
        elif kind == "grin":      # open mouth with a row of teeth
            for x in range(x0, x1 + 1):
                self.px(x, y - 1, c); self.px(x, y + 2, c)
            self.px(x0 - 1, y, c); self.px(x0 - 1, y + 1, c); self.px(x1 + 1, y, c); self.px(x1 + 1, y + 1, c)
            for x in range(x0, x1 + 1):
                self.px(x, y, WHITE if (x - x0) % 2 == 0 else EYE_SH)
                self.px(x, y + 1, (90, 20, 40))
        elif kind == "fangs":
            for x in range(x0, x1 + 1):
                self.px(x, y, c)
            self.px(x0 + 1, y + 1, WHITE); self.px(x1 - 1, y + 1, WHITE)
        elif kind == "w":
            self.px(x0, y - 1, c); self.px(x0 + 1, y, c); self.px(x0 + 2, y - 1, c); self.px(x0 + 3, y, c)
            self.px(x0 + 4, y - 1, c)

    def images(self):
        ims = []
        for L in "ABF":
            im = Image.new("RGBA", (W, H), (0, 0, 0, 0))
            for (x, y), c in self.out[L].items():
                im.putpixel((x, y), c)
            ims.append(im)
        return ims


# ---------- small helpers ----------
def wave(i, n, amp=1.0, ph=0.0):
    return amp * math.sin(2 * math.pi * i / n + ph)


def bob(i, n, amp=1.0, ph=0.0):
    return int(round(-amp * math.sin(2 * math.pi * i / n + ph)))


LOOK4 = [(0, 0), (1, 0), (0, 0), (-1, 0)]
LOOK8 = [(0, 0), (0, 0), (1, 0), (1, 0), (0, 0), (0, 0), (-1, 0), (-1, 1)]


def look(i, n):
    return (LOOK4 if n == 4 else LOOK8)[i % len(LOOK4 if n == 4 else LOOK8)]


def blink_at(i, n):
    return i == n - 1


# =====================================================================
#  STATISTICS
# =====================================================================
def me_bell(i, n, v):
    c = Canvas()
    hh = 28 + wave(i, n, 1.5)
    w, sig, base = 26, 0.42, 46

    def top(x):
        return base - hh * math.exp(-((x - CX) / (w * sig)) ** 2 / 2)
    c.fill("a", lambda x, y: 6 <= x <= 58 and top(x + 0.5) <= y <= base, ball=(CX, base - 12, 20))
    # sigma bands: faint stripes under the curve
    c.rect("b", 4, base, 60, base + 1, hl=False)
    c.done()
    for dx in (-11, 11):
        for y in range(int(top(CX + dx)) + 3, base, 2):
            c.px(CX + dx, y, (255, 255, 255, 70))
    for x in range(8, 58, 6):
        c.px(x, base + 2, INK)
    # one eye, sitting exactly on the mean (the peak); the dashed line drops from it to the axis = mu
    ey = int(round(base - hh)) + 8
    for y in range(ey + 6, base, 2):
        c.px(CX, y, (30, 22, 46, 150))
    c.px(CX - 1, base + 2, (255, 255, 255)); c.px(CX, base + 2, (255, 255, 255)); c.px(CX + 1, base + 2, (255, 255, 255))
    lk = look(i, n)
    c.oeye(CX, ey, 5, 4.5, look=(lk[0] * 0.8, 0.2), blink=blink_at(i, n))
    return c


def me_histogram(i, n, v):
    c = Canvas()
    hs = [11, 19, 30, 25, 15, 8]
    bw, x0, base = 8, 8, 45
    tops = []
    for k, h0 in enumerate(hs):
        h = h0 + int(round(wave(i, n, 1.2, k * 1.1)))
        tops.append(base - h)
        c.rect("a" if k % 2 == 0 else "b", x0 + k * bw, base - h, x0 + k * bw + bw - 2, base, rim=1)
    c.rect("b2", 5, base + 1, 58, base + 2, hl=False)
    # the MODE (tallest bar) wears the crown and is the only one with a face
    tx = x0 + 2 * bw
    crown_y = tops[2] - 1
    c.poly("gold", [(tx - 1, crown_y), (tx - 1, crown_y - 5), (tx + 1, crown_y - 2), (tx + 3, crown_y - 6),
                    (tx + 5, crown_y - 2), (tx + 7, crown_y - 5), (tx + 7, crown_y)], hl=True, rim=0, contour=False)
    c.done()
    c.px(tx + 3, crown_y - 2, (255, 80, 110))
    c.oeye(tx + 3, tops[2] + 6, 2.6, 3.2, look=look(i, n), blink=blink_at(i, n))
    c.mouth(tx + 3, tops[2] + 12, "smirk", 3)
    for k in range(len(hs)):
        if k != 2:
            c.px(x0 + k * bw + 1, tops[k] + 1, (255, 255, 255, 120))
    for x in range(8, 57, 4):
        c.px(x, base + 3, INK)
    return c


def me_boxplot(i, n, v):
    c = Canvas()
    dy = bob(i, n, 1.5)
    y = 24 + dy
    c.tube("b", [(14, y), (50, y)], 2, hl=False)                # whiskers
    c.rect("b", 12, y - 6, 14, y + 6)                             # caps (hands)
    c.rect("b", 49, y - 6, 51, y + 6)
    c.rect("a", 21, y - 10, 42, y + 10, rim=2)                  # the box (Q1..Q3)
    # the OUTLIERS are its eyes: they float beyond the whiskers, watching you
    oy = [y - 2 + bob(i, n, 1.5, 0.0), y - 2 + bob(i, n, 1.5, math.pi)]
    c.ellipse("b2", 5, oy[0], 4.2)
    c.ellipse("b2", 58, oy[1], 4.2)
    c.shadow(31, 16)
    c.done()
    for yy in range(y - 9, y + 10):                               # median, off-centre like a real one
        c.px(34, yy, INK)
    c.mouth(31, y + 4, "grin", 12)
    lk = look(i, n)
    c.oeye(5, oy[0], 3, 3, look=(max(0.4, lk[0]), 0.3), blink=blink_at(i, n))
    c.oeye(58, oy[1], 3, 3, look=(min(-0.4, lk[0]), 0.3), blink=blink_at(i, n))
    return c


def me_scatter(i, n, v):
    c = Canvas()
    m = 0.38
    c.tube("b", [(5, CY + 26 * m), (59, CY - 26 * m)], 2, hl=False)
    pts = [(-24, 6), (-19, -3), (-15, 10), (-12, 2), (-9, -6), (-21, 13), (12, -2), (15, -11),
           (19, -4), (23, -14), (10, -14), (17, 5), (-5, 14), (6, -19), (25, -3), (-26, -2)]
    for k, (dx, dyy) in enumerate(pts):
        jx = int(round(wave(i, n, 1, k * 1.7)))
        jy = int(round(wave(i, n, 1, k * 2.3 + 1)))
        c.rect("b" if k % 3 else "a", CX + dx + jx, CY + dyy + jy, CX + dx + jx + 1, CY + dyy + jy + 1, hl=False, rim=0)
    # the regression line always passes through the CENTROID (x-bar, y-bar): that point is its eye
    c.ellipse("a", CX, CY, 8.5)
    c.shadow(CX, 10)
    c.done()
    lk = look(i, n)
    c.oeye(CX, CY, 5.5, 5, look=(lk[0], 0.1), blink=blink_at(i, n), lid="half" if i % 4 == 1 else None)
    return c


def me_pie(i, n, v):
    c = Canvas()
    fr = [0.22, 0.24, 0.34, 0.20]     # slice 1 = jaw (right), slice 2 = the majority (top, has the eye)
    mats = ["a2", "b", "a", "b2"]
    r, cy = 18, 25
    pop = 1 + 3.5 * (0.5 + 0.5 * math.sin(2 * math.pi * i / n))
    a0 = -43.0 - fr[0] * 360   # slice 1 (24%) points right: the missing wedge is its mouth
    for k, f in enumerate(fr):
        a1 = a0 + f * 360
        ox = oy = 0.0
        if k == 1:  # the popped slice: an open jaw
            am = math.radians((a0 + a1) / 2)
            ox, oy = math.cos(am) * pop, -math.sin(am) * pop

        def test(x, y, a0=a0, a1=a1, ox=ox, oy=oy):
            dx, dy = x - CX - ox, -(y - cy - oy)
            if dx * dx + dy * dy > r * r:
                return False
            ang = math.degrees(math.atan2(dy, dx))
            while ang < a0:
                ang += 360
            return ang <= a1
        c.fill(mats[k], test, ball=(CX + ox, cy + oy, r))
        a0 = a1
    c.shadow(CX, 14)
    c.done()
    # the eye sits in the biggest slice (the majority), above the jaw
    c.oeye(CX + 1, cy - 9, 3.6, 3.8, look=(0.6, 0.1), blink=blink_at(i, n), lid="angry")
    return c


# =====================================================================
#  LOGIC
# =====================================================================
GATES = ["AND", "OR", "XOR", "NOT"]


def me_gate(i, n, v):
    typ = GATES[v]
    combos = [(0, 0), (0, 1), (1, 1), (1, 0)]
    b1, b2 = combos[(i // 2) % 4]
    out = {"AND": b1 and b2, "OR": b1 or b2, "XOR": b1 != b2, "NOT": not b1}[typ]
    c = Canvas()
    cx, cy = 33, 23
    ys = [cy] if typ == "NOT" else [cy - 7, cy + 7]
    for yy in ys:
        c.rect("b", 8, yy, 20, yy + 1, hl=False)
    c.rect("b", 48, cy, 57, cy + 1, hl=False)
    # little legs
    c.rect("a2", cx - 7, cy + 12, cx - 5, GROUND - 1)
    c.rect("a2", cx + 3, cy + 12, cx + 5, GROUND - 1)
    if typ == "AND":
        c.fill("a", lambda x, y: (19 <= x <= cx and abs(y - cy) <= 13) or
               (x > cx and (x - cx) ** 2 + (y - cy) ** 2 <= 13.5 ** 2), ball=(cx - 2, cy, 15))
    elif typ == "NOT":
        c.poly("a", [(19, cy - 14), (19, cy + 14), (44, cy)], ball=(28, cy, 14))
        c.ellipse("a", 47, cy + 0.5, 2.5)
    else:
        def shield(x, y):
            u = (x - 18) / 30.0
            if not 0 <= u <= 1:
                return False
            back = 18 + 6 * math.sin(math.pi * (y - cy + 14) / 28) if abs(y - cy) <= 14 else 99
            return x >= back and abs(y - cy) <= 14 * (1 - u * u) + 0.5
        c.fill("a", shield, ball=(cx - 2, cy, 15))
        if typ == "XOR":
            c.tube("b", [(14 + 6 * math.sin(math.pi * k / 8), cy - 14 + k * 3.5) for k in range(9)], 2, hl=False)
    c.shadow(cx - 1, 9)
    c.done()
    on, off_ = (140, 255, 120, 255), (255, 90, 90, 255)
    for yy, b in zip(ys, (b1, b2)):
        c.text(3, yy - 2, "1" if b else "0", WHITE)
    c.text(59, cy - 2, "1" if out else "0", on if out else off_)
    # one LED eye = the OUTPUT: open and glowing green on 1, shut on 0
    ex = cx - 6 if typ == "NOT" else cx - 2
    if out:
        c.oeye(ex, cy - 6, 4.5, 4, iris=(110, 240, 110), look=(0.5, 0), glow=(150, 255, 140, 90))
    else:
        c.oeye(ex, cy - 6, 4.5, 4, blink=True)
    tw = len(typ) * 4 - 1
    c.text(cx - (7 if typ == "NOT" else 3) - tw // 2, cy + 3, typ, INK)
    return c


def me_venn(i, n, v):
    k_n = 2 + v
    c = Canvas()
    r, sep = 13, 8
    rot = 90 + wave(i, n, 14)
    cent = []
    for k in range(k_n):
        a = math.radians(rot + k * 360 / k_n)
        cent.append((CX + math.cos(a) * sep, 24 - math.sin(a) * sep))
    layers = ["A", "B", "A"]
    greys = [214, 214, 150]
    for y in range(H):
        for x in range(W):
            inside = [((x - cx_) ** 2 + (y - cy_) ** 2) <= r * r for cx_, cy_ in cent]
            cnt = sum(inside)
            if not cnt:
                continue
            for k in range(k_n):  # circle 0 wins the A layer over circle 2
                if not inside[k]:
                    continue
                L = layers[k]
                if L in ("A",) and (x, y) in c.pre["A"]:
                    continue
                rim = abs(math.hypot(x - cent[k][0], y - cent[k][1]) - r) < 0.8
                g = 255 if rim else greys[k]
                a = 255 if (rim or cnt > 1) else 140
                c.pre[L][(x, y)] = (g, g, g, a)
    c.shadow(CX, 13)
    c.done()
    for k, (cx_, cy_) in enumerate(cent):
        dx, dy = cx_ - CX, cy_ - 24
        ln = math.hypot(dx, dy) or 1
        tx, ty = cx_ + dx / ln * 7, cy_ + dy / ln * 7
        c.text(int(tx) - 1, int(ty) - 2, "ABC"[k], WHITE)
    # the INTERSECTION is the eye (two circles overlap in an eye-shaped lens: the vesica piscis)
    rr = r - 1.0
    lens = {(x, y) for y in range(H) for x in range(W)
            if all((x - a_) ** 2 + (y - b_) ** 2 <= rr * rr for a_, b_ in cent)}
    mx = sum(x for x, _ in lens) / len(lens)
    my = sum(y for _, y in lens) / len(lens)
    lk = look(i, n)
    for (x, y) in lens:
        if any((x + k, y + j) not in lens for k, j in ((1, 0), (-1, 0), (0, 1), (0, -1))):
            c.clear(x, y); c.px(x, y, INK)
        elif blink_at(i, n):
            c.clear(x, y, "F")
        else:
            c.clear(x, y, "B")
            c.px(x, y, EYE_SH if (x, y + 1) in lens and (x, y + 2) not in lens else WHITE)
    if blink_at(i, n):
        for (x, y) in lens:
            if abs(y - my) < 0.5:
                c.px(x, y, INK)
    else:
        px_, py_ = mx + lk[0] * 1.5, my + 0.3
        for (x, y) in lens:
            d2 = (x - px_) ** 2 + (y - py_) ** 2
            if d2 <= 2.6 ** 2 and c.out["F"].get((x, y)) != INK:
                c.clear(x, y, "F")
                c.out["B"][(x, y)] = (200, 200, 200, 255)
                if d2 <= 1.3 ** 2:
                    c.px(x, y, INK)
        c.px(int(math.floor(px_ - 1)), int(math.floor(py_ - 1)), (255, 255, 255))
    return c


TABLE_OPS = ["AND", "OR", "XOR", "=>", "NAND", "<=>"]


def me_table(i, n, v):
    op = TABLE_OPS[v]
    c = Canvas()
    dy = bob(i, n, 1)
    x0, x1, y0 = 10, 54, 11 + dy
    y1 = y0 + 6 + 4 * 7
    c.ellipse("a", CX, y0 - 2, 9, 6)                 # head bump
    c.rect("a", x0, y0, x1, y1, rim=2, contour=False)
    c.shadow(CX, 18)
    c.done()
    grid = (90, 84, 110, 255)
    for x in range(x0 + 1, x1):
        c.px(x, y0 + 6, grid)
    for xx in (x0 + 11, x0 + 22):
        for y in range(y0 + 1, y1):
            c.px(xx, y, grid)
    c.text(x0 + 4, y0 + 1, "P")
    c.text(x0 + 15, y0 + 1, "Q")
    c.text(x0 + 22 + (22 - (len(op) * 4 - 1)) // 2 + 1, y0 + 1, op)
    for r in range(4):
        P, Q = r < 2, r % 2 == 0
        V = {"AND": P and Q, "OR": P or Q, "XOR": P != Q, "=>": (not P) or Q,
             "NAND": not (P and Q), "<=>": P == Q}[op]
        yy = y0 + 8 + r * 7
        c.text(x0 + 4, yy, "T" if P else "F")
        c.text(x0 + 15, yy, "T" if Q else "F")
        c.text(x0 + 31, yy, "T" if V else "F", WHITE if V else INK)
    # a bored clerk peeking over its own table; the row it is "reading" (the result cell) glows
    lk = look(i, n)
    c.oeyes(CX, y0 - 4, 7, 2.2, 2.6, look=(lk[0], 0.6), blink=blink_at(i, n), lid="half", iris=None)
    r = i % 4
    yy = y0 + 8 + r * 7
    for x in range(x0 + 23, x1):
        for y in (yy - 2, yy + 6):
            c.px(x, y, (255, 255, 160, 200))
    return c


def me_quantifier(i, n, v):
    c = Canvas()
    dy = bob(i, n, 1.5)
    if v == 0:  # for all
        strokes = [[(16, 8), (32, 44)], [(32, 44), (48, 8)], [(22, 25), (42, 25)]]
    else:       # there exists
        strokes = [[(19, 8), (46, 8)], [(24, 26), (46, 26)], [(19, 44), (46, 44)], [(46, 8), (46, 44)]]
    strokes = [[(x, y + dy - 2) for x, y in s] for s in strokes]
    # FOR ALL: one all-seeing eye held in the open V.  THERE EXISTS: one eye searching
    # left and right between the bars for a witness.
    ex, ey = (CX, 13 + dy) if v == 0 else (31, 15 + dy)
    c.ellipse("b2", ex, ey, 6.5, 5.5, ball=True)
    for s in strokes:
        c.tube("a", s, 7, rim=1)
    for s in strokes:
        c.tube("b", s, 2, hl=False, rim=0, contour=False, cast=False)
    c.shadow(CX if v == 0 else 33, 9)
    c.done()
    if v == 0:
        lk = (look(i, n)[0] * 0.5, 0.4)
    else:
        lk = [(-1, 0), (-1, 0.3), (1, 0.3), (1, 0)][i % 4]
    c.oeye(ex, ey, 5, 4, look=lk, blink=blink_at(i, n) and v == 0, lid="angry" if v == 1 else None)
    return c


# =====================================================================
#  LINEAR ALGEBRA
# =====================================================================
MATS = {2: [[2, -1], [3, 4]], 3: [[1, 0, 2], [-3, 5, 1], [4, -2, 7]]}


def me_matrix(i, n, v):
    nn = 2 + v
    c = Canvas()
    dy = bob(i, n, 1)
    cs = 14 if nn == 2 else 11
    mw = nn * cs
    x0, x1 = CX - mw // 2, CX + mw // 2
    y0 = 8 + dy
    y1 = y0 + 8 + mw
    c.rect("a", x0, y0, x1, y1, rim=2, contour=False)
    for sx, d in ((x0 - 5, 1), (x1 + 2, -1)):          # brackets as arms
        c.rect("b", sx, y0 - 2, sx + 2, y1 + 2)
        c.rect("b", sx if d > 0 else sx - 2, y0 - 2, sx + 4 if d > 0 else sx + 2, y0)
        c.rect("b", sx if d > 0 else sx - 2, y1, sx + 4 if d > 0 else sx + 2, y1 + 2)
    c.rect("a2", CX - 7, y1 + 1, CX - 5, GROUND - 1)
    c.rect("a2", CX + 5, y1 + 1, CX + 7, GROUND - 1)
    c.shadow(CX, 14)
    c.done()
    for x in range(x0 + 2, x1 - 1):                     # visor
        for y in range(y0 + 2, y0 + 7):
            c.px(x, y, INK)
    lk = look(i, n)
    for ex in (CX - 6, CX + 3):
        for k in range(3):
            c.px(ex + k + lk[0], y0 + 4, (255, 255, 150, 255) if not blink_at(i, n) else (120, 110, 90, 255))
        if not blink_at(i, n):
            c.px(ex + 1 + lk[0], y0 + 3, (255, 255, 230, 255))
    for r in range(nn):
        for q in range(nn):
            s = str(MATS[nn][r][q])
            tw = len(s) * 4 - 1
            wob = int(round(wave(i, n, 1, r * 1.7 + q)))
            c.text(x0 + q * cs + (cs - tw) // 2 + 1, y0 + 9 + r * cs + (cs - 5) // 2 + wob, s, WHITE)
    return c


def me_vectors(i, n, v):
    c = Canvas()
    rot = 120 * i / n
    lens = [21, 14, 21, 14, 21, 14]
    for k, ln in enumerate(lens):
        a = math.radians(rot + k * 60)
        c.arrow("b" if k % 2 == 0 else "b2", CX, 24, CX + math.cos(a) * ln, 24 - math.sin(a) * ln, w=2, head=5)
    c.ellipse("a", CX, 24, 8)
    c.shadow(CX, 12)
    c.done()
    # every vector starts at the ORIGIN, and the origin is its eye
    lk = look(i, n)
    c.oeye(CX, 24, 5, 5, look=(lk[0], 0.2), blink=blink_at(i, n))
    return c


def me_parallelogram(i, n, v):
    c = Canvas()
    vx = 10 + wave(i, n, 3)
    u, vv = (28, -6), (vx, -28)
    ox, oy = CX - (u[0] + vv[0]) / 2, 26 - (u[1] + vv[1]) / 2
    P = [(ox, oy), (ox + u[0], oy + u[1]), (ox + u[0] + vv[0], oy + u[1] + vv[1]), (ox + vv[0], oy + vv[1])]
    c.poly("a", P, rim=2)
    c.arrow("b", ox, oy, ox + u[0] + 4, oy + u[1] - 0.8, w=2, head=5)
    c.arrow("b", ox, oy, ox + vv[0] * 1.15, oy + vv[1] * 1.15, w=2, head=5)
    c.shadow(CX, 15)
    c.done()
    # the two DIAGONALS bisect each other; the eye sits where they cross
    c.line(P[0][0] + 2, P[0][1] - 1, P[2][0] - 2, P[2][1] + 1, (255, 255, 255, 90))
    c.line(P[1][0] - 2, P[1][1] - 1, P[3][0] + 2, P[3][1] + 1, (255, 255, 255, 90))
    mx, my = (P[0][0] + P[2][0]) / 2, (P[0][1] + P[2][1]) / 2
    lk = look(i, n)
    c.oeye(mx, my, 4.5, 4, look=(lk[0], 0.2), blink=blink_at(i, n))
    return c


def me_eigen(i, n, v):
    c = Canvas()
    rot = math.radians(180 * i / n + 20)
    a, b = 20, 10
    ca, sa = math.cos(rot), math.sin(rot)

    def inside(x, y, a=a, b=b):
        dx, dy = x - CX, -(y - 24)
        u, w = dx * ca + dy * sa, -dx * sa + dy * ca
        return (u / a) ** 2 + (w / b) ** 2 <= 1
    for sgn in (1, -1):
        c.arrow("b", CX, 24, CX + sgn * ca * (a + 6), 24 - sgn * sa * (a + 6), w=2, head=5)
        c.arrow("b2", CX, 24, CX - sgn * sa * (b + 6), 24 - sgn * ca * (b + 6), w=2, head=4)
    c.fill("a", inside, ball=(CX, 24, 16))
    c.shadow(CX, 14)
    c.done()
    # EIGEN-eye: it turns, but its eigenvector arrows only stretch, never turn off their lines.
    # The pupil is a slit along the main eigenvector.
    lk = look(i, n)
    if blink_at(i, n):
        c.line(CX - 5, 24, CX + 5, 24, INK)
    else:
        c.oeye(CX, 24, 5.5, 5.5, look=(lk[0] * 0.4, 0), iris="B", ir=4.2, pupil="dot")
        for t_ in range(-3, 4):
            c.px(int(round(CX + lk[0] * 0.6 + ca * t_ * 0.8)), int(round(24 - sa * t_ * 0.8)), INK)
    return c


# =====================================================================
#  ANALYSIS
# =====================================================================
def me_surface(i, n, v):
    c = Canvas()
    N = 7
    t = 2 * math.pi * i / n
    pts = {}
    for a in range(N):
        for b in range(N):
            u, w = a / (N - 1) * 2 - 1, b / (N - 1) * 2 - 1
            z = math.sin(u * 3 + t) * math.cos(w * 2.5)
            pts[(a, b)] = (CX + (u - w) * 22, 32 + (u + w) * 9 - z * 8, z)
    # cells back to front, shaded by their slope toward the light
    order = sorted(((a, b) for a in range(N - 1) for b in range(N - 1)), key=lambda ab: ab[0] + ab[1])
    for a, b in order:
        q = [pts[(a, b)], pts[(a + 1, b)], pts[(a + 1, b + 1)], pts[(a, b + 1)]]
        zc = sum(p[2] for p in q) / 4
        slope = (q[1][2] - q[3][2])
        c.poly("a", [(p[0], p[1]) for p in q], hl=False, rim=0, contour=False, cast=False)
        c.parts[-1]["tone"] = slope
    c.shadow(CX, 20, cy=GROUND - 1)
    c.done()
    # retone cells by slope (light from upper-left)
    for y in range(H):
        for x in range(W):
            p = c.pid[y][x]
            if p >= 0:
                part = c.parts[p]
                layer, tones = MAT[part["mat"]]
                s = part.get("tone", 0)
                t_ = 0 if s > 0.5 else 1 if s > -0.3 else 2
                c.out[layer][(x, y)] = rgba(tones[t_])
    for (a, b), (x, y, z) in pts.items():
        if a < N - 1:
            x2, y2, _ = pts[(a + 1, b)]
            c.line(x, y, x2, y2, (255, 255, 255, 255), "B")
        if b < N - 1:
            x2, y2, _ = pts[(a, b + 1)]
            c.line(x, y, x2, y2, (255, 255, 255, 255), "B")
    # the eye rides the MAXIMUM of z = sin(3u + t) cos(2.5w): w = 0, 3u + t = pi/2 (mod 2 pi)
    u = (math.pi / 2 - t) / 3
    while u < -1.0:
        u += 2 * math.pi / 3
    while u > 1.0:
        u -= 2 * math.pi / 3
    u = max(-1.0, u)
    ex, ey = CX + u * 22, 32 + u * 9 - 8
    c.oeye(ex, ey - 3, 3.5, 3.5, look=(look(i, n)[0], 0.3), blink=blink_at(i, n),
           glow=(255, 255, 255, 60))
    return c


def me_contour(i, n, v):
    c = Canvas()
    rot = math.radians(25)
    ratio = 0.68
    mats = ["b2", "a2", "b", "a"]
    for k in range(3, -1, -1):
        r = (7 + k * 6) * (1 + 0.04 * math.sin(2 * math.pi * i / n + k))
        ca, sa = math.cos(rot), math.sin(rot)

        def inside(x, y, r=r):
            dx, dy = x - CX, -(y - 25)
            u, w = dx * ca + dy * sa, -dx * sa + dy * ca
            return (u / r) ** 2 + (w / (r * ratio)) ** 2 <= 1
        c.fill(mats[k], inside, hl=True, rim=1)
    c.shadow(CX, 18)
    c.done()
    a = 2 * math.pi * i / n
    c.line(CX + math.cos(a) * 9, 25 - math.sin(a) * 6, CX + math.cos(a) * 23, 25 - math.sin(a) * 16,
           (255, 255, 255, 200))
    # seen from above, a hill IS an eye: the level rings are the iris, the SUMMIT is the pupil
    lk = look(i, n)
    pr = 2.6 + 0.6 * math.sin(2 * math.pi * i / n)
    for y in range(18, 33):
        for x in range(CX - 8, CX + 9):
            if ((x - CX - lk[0]) / (pr * 1.35)) ** 2 + ((y - 25) / pr) ** 2 <= 1:
                c.clear(x, y)
                c.px(x, y, INK)
    c.px(CX - 2 + lk[0], 24, (255, 255, 255)); c.px(CX - 1 + lk[0], 23, (255, 255, 255))
    return c


def me_integral(i, n, v):
    c = Canvas()
    dy = bob(i, n, 1)
    sx = 16
    S = [(sx + 9, 6), (sx + 6, 4), (sx + 2, 5), (sx, 9), (sx - 1, 16), (sx - 2, 26), (sx - 3, 36), (sx - 5, 43),
         (sx - 8, 45), (sx - 11, 43)]
    S = [(x, y + dy) for x, y in S]
    base = 44
    ph = 2 * math.pi * i / n

    def fy(x):
        return base - (13 + 5 * math.sin((x - 26) * 0.2 + ph))
    c.fill("b", lambda x, y: 27 <= x <= 58 and fy(x) <= y <= base and x % 2 == 0, hl=False, rim=0,
           contour=False, cast=False)
    c.tube("a", [(x, fy(x)) for x in range(26, 60, 2)], 3, hl=True, rim=0)
    c.rect("a2", 25, base, 59, base + 1, hl=False)
    c.tube("a", S, [4, 5, 5, 6, 6, 6, 6, 5, 5, 4], rim=1)
    c.tube("b", S[3:9], 2, hl=False, rim=0, contour=False, cast=False)
    c.ellipse("a", sx + 5, 7 + dy, 6, 5)
    c.shadow(sx - 4, 7)
    c.done()
    c.text(sx + 13, 10 + dy, "B", WHITE)
    c.text(2, 38 + dy, "A", WHITE)
    # the integral sign is a serpent: snake eye with a slit, tongue flicking toward the area it eats
    c.oeye(sx + 6, 6 + dy, 3, 3, look=(0.6, 0.3), iris=(255, 210, 70), ir=2.3, pupil="slit",
           blink=blink_at(i, n))
    if i % 2 == 0:
        tx, ty = sx + 11, 9 + dy
        for k, (a_, b_) in enumerate(((0, 0), (1, 0), (2, 0), (3, -1), (3, 1))):
            c.px(tx + a_, ty + b_, (255, 70, 110))
    return c


def me_field(i, n, v):
    c = Canvas()
    # a curl field: two rings of arrows swirling around the core (loops: 6- and 10-fold symmetry)
    for cnt, rx, ry, ln, mat, step in ((10, 24, 18, 4.5, "a2", 36), (6, 14, 10, 4, "b", 60)):
        for k in range(cnt):
            a = math.radians(k * 360 / cnt + step * i / n)
            fx, fy = CX + math.cos(a) * rx, 25 - math.sin(a) * ry
            d = a + math.pi / 2
            dx, dy = math.cos(d) * ln, -math.sin(d) * ln
            c.arrow(mat, fx - dx, fy - dy, fx + dx, fy + dy, w=2, head=4, rim=0)
    c.ellipse("a", CX, 25, 7.5)
    c.shadow(CX, 18)
    c.done()
    # the curl's centre is the EYE OF THE STORM: calm, wide open, while everything spins round it
    c.oeye(CX, 25, 5, 5, look=(look(i, n)[0] * 0.5, 0), blink=blink_at(i, n), ir=3.4)
    return c


# =====================================================================
#  COMPLEX
# =====================================================================
def me_spiral(i, n, v):
    c = Canvas()
    rot = 120 * i / n
    for arm in range(3):
        pts, ws = [], []
        for k in range(1, 26):
            th = math.radians(rot + arm * 120) + k * 0.24
            r = 3.5 * math.exp(k * 0.072)
            pts.append((CX + r * math.cos(th), 24 - r * math.sin(th) * 0.85))
            ws.append(max(1.2, 4.2 - k * 0.13))
        c.tube("b" if arm != 1 else "b2", pts[:13], ws[:13], hl=False, rim=0)
        c.tube("a2" if arm != 1 else "a", pts[12:], ws[12:], hl=False, rim=0)
    c.ellipse("a", CX, 24, 6)
    c.shadow(CX, 14)
    c.done()
    # no face: a galaxy. Its core burns white-hot and stars twinkle in its arms
    for y in range(17, 32):
        for x in range(CX - 7, CX + 8):
            d = math.hypot(x - CX, (y - 24) * 1.1)
            if d <= 1.5:
                c.px(x, y, (255, 255, 255))
            elif d <= 3.2:
                c.px(x, y, (255, 255, 230, 200))
            elif d <= 5.2:
                c.px(x, y, (255, 255, 255, 90))
    rng = [(9, 12), (52, 16), (14, 38), (48, 40), (24, 8), (42, 34), (6, 26), (57, 30)]
    for k, (x, y) in enumerate(rng):
        if (i + k) % 3 == 0:
            c.px(x, y, (255, 255, 255)); c.px(x - 1, y, (255, 255, 255, 120)); c.px(x + 1, y, (255, 255, 255, 120))
            c.px(x, y - 1, (255, 255, 255, 120)); c.px(x, y + 1, (255, 255, 255, 120))
        elif (i + k) % 3 == 1:
            c.px(x, y, (255, 255, 255, 160))
    return c


ROOT_N = [3, 4, 5, 6, 7, 8]


def me_roots(i, n, v):
    k_n = ROOT_N[v]
    c = Canvas()
    r, cy = 16, 22
    rot = (360 / k_n) * i / n + 90
    pts = [(CX + r * math.cos(math.radians(rot + 360 * k / k_n)), cy - r * math.sin(math.radians(rot + 360 * k / k_n)))
           for k in range(k_n)]
    for k in range(k_n):
        c.tube("a2", [pts[k], pts[(k + 1) % k_n]], 1.6, hl=False, rim=0)
    er = 3.0 if k_n <= 5 else 2.6
    for p_ in pts:
        c.ellipse("b", p_[0], p_[1], er + 0.8)
    c.ellipse("a", CX, cy, 3.5)
    c.shadow(CX, 12)
    c.done()
    for k in range(64):  # faint unit circle
        a = 2 * math.pi * k / 64
        x, y = int(round(CX + (r + 0.0) * math.cos(a))), int(round(cy - r * math.sin(a)))
        if c.pid[y][x] < 0 and (x, y) not in c.out["F"]:
            c.px(x, y, (255, 255, 255, 60))
    # every ROOT is an eye; they all stare at the origin (0, the one point none of them can be)
    # and blink one after another around the circle
    for k, (x, y) in enumerate(pts):
        dx, dy = CX - x, cy - y
        ln = math.hypot(dx, dy) or 1
        c.oeye(x, y, er, er, look=(dx / ln, dy / ln), iris=None, ir=er * 0.75,
               blink=(i % 2 == 1 and k == (i // 2) % k_n))
    s = "Z^%d=1" % k_n
    c.text(CX - (len(s) * 4 - 1) // 2, 42, s, WHITE)
    return c


def me_cardioid(i, n, v):
    c = Canvas()
    a = 13.5 * (1 + 0.04 * math.sin(2 * math.pi * i / n))
    top = 10

    def inside(x, y):
        dx, dy = x - CX, -(y - top)
        rr = math.hypot(dx, dy)
        if rr == 0:
            return True
        th = math.atan2(dy, dx)
        return rr <= a * (1 - math.sin(th))
    c.fill("a", inside, ball=(CX, top + a, a * 1.1))
    c.shadow(CX, 14)
    c.done()
    for k in range(0, 40, 4):  # twinkles on the boundary
        th = 2 * math.pi * k / 40
        rr = a * (1 - math.sin(th)) + 1.5
        if math.sin(k * 1.7 + i * 2.1) > 0.2:
            x, y = int(round(CX + rr * math.cos(th))), int(round(top - rr * math.sin(th)))
            c.px(x, y, (255, 255, 255, 220))
    for y in range(top - 1, top + 3):  # the cusp: a visible crease at the top
        c.px(CX, y, INK)
        if y > top:
            c.px(CX - 1, y - 2, (255, 255, 255, 90))
    # the cardioid is a heart, so it gets the softest face: big shiny eyes, blush, a small smile
    ey = top + int(a) + 1
    c.oeyes(CX, ey, 10, 2.8, 3.4, look=(look(i, n)[0] * 0.6, 0.3), blink=blink_at(i, n))
    c.mouth(CX, ey + 6, "w", 5)
    for dx in (-10, 9):
        c.px(CX + dx, ey + 4, (255, 120, 150, 170))
        c.px(CX + dx + 1, ey + 4, (255, 120, 150, 170))
    return c


def me_imag(i, n, v):
    c = Canvas()
    q = i // 2
    ease = min(1.0, (i % 2) * 0.35)
    ang = math.radians(90 * (q + ease) + 15)
    ox, oy = CX, 28
    r = 19
    tip = (ox + math.cos(ang) * r, oy - math.sin(ang) * r)
    behind = math.sin(ang) > 0.3
    if behind:
        c.arrow("b", ox, oy, tip[0], tip[1], w=2, head=5)
    c.rect("a", CX - 4, 20, CX + 4, 44, rim=2)     # stem
    c.rect("a2", CX - 7, 43, CX - 1, 46)           # foot
    c.rect("a2", CX + 1, 43, CX + 7, 46)
    c.ellipse("a", CX, 11, 6.5)                    # the dot (head)
    if not behind:
        c.arrow("b", ox, oy, tip[0], tip[1], w=2, head=5)
    c.shadow(CX, 10)
    c.done()
    for k in range(48):
        a = 2 * math.pi * k / 48
        x, y = int(round(ox + r * math.cos(a))), int(round(oy - r * math.sin(a)))
        if c.pid[y][x] < 0 and (x, y) not in c.out["F"]:
            c.px(x, y, (255, 255, 255, 55))
    # the dot of the i is its head; the eyes follow the arrow as it turns by 90 degrees (times i)
    c.oeyes(CX, 10, 6, 1.8, 2.3, look=(math.cos(ang), -math.sin(ang)), blink=blink_at(i, n), iris=None,
            ir=1.6)
    c.mouth(CX, 14, "o", 2)
    return c


# =====================================================================
#  CALCULUS
# =====================================================================
def me_tangent(i, n, v):
    c = Canvas()
    amp, k = 9, 1.7

    def f(u):
        return 32 - amp * math.sin(k * u)
    pts = [(CX + u / 10 * 17, f(u / 10)) for u in range(-17, 18)]
    c.tube("a", pts, 3, rim=1)
    u0 = 1.15 * math.sin(2 * math.pi * i / n)
    x0, y0 = CX + u0 * 17, f(u0)
    sl = -(amp * k * math.cos(k * u0)) / 17
    nrm = math.hypot(1, sl)
    ux, uy = 1 / nrm, sl / nrm
    bx, by = x0 - uy * -4, y0 - 4 * (1 / nrm)   # rider sits above the curve along its normal
    c.tube("b2", [(x0 - ux * 11, y0 - uy * 11 - 2), (x0 + ux * 11, y0 + uy * 11 - 2)], 2, hl=False)
    rx, ry = x0 + uy * 6, y0 - ux * 6 - 1
    c.ellipse("b", rx, ry, 5)
    c.shadow(CX, 20, cy=GROUND - 3)
    c.done()
    # a surfer: the TANGENT line is its board, and it looks the way the slope runs downhill
    dirx = 1 if sl > 0 else -1
    c.oeyes(rx, ry - 1, 4.5, 1.6, 2.1, look=(dirx, 0.3), blink=blink_at(i, n), iris=None, ir=1.5)
    c.mouth(rx + dirx, ry + 2.5, "smile" if abs(sl) < 0.5 else "o", 2)
    return c


def me_limit(i, n, v):
    c = Canvas()
    amp, cy = 23, 40

    def f(u):
        return cy - amp * math.sin(3 * u) / (3 * u) - wave(i, n, 1.2, u * 3)
    left = [(CX + u / 10 * 13, f(u / 10)) for u in range(-23, -1)]
    right = [(CX + u / 10 * 13, f(u / 10)) for u in range(2, 24)]
    c.tube("a", left, [2.0 + k * 0.12 for k in range(len(left))], rim=1)
    c.tube("a", right, [2.0 + (len(right) - k) * 0.12 for k in range(len(right))], rim=1)
    hy = cy - amp
    c.ellipse("b", CX, hy, 6.5)
    c.done()
    # the curve never reaches x = 0: the value there is a HOLE (an open circle) and something looks out of it
    lk = look(i, n)
    for y in range(hy - 4, hy + 5):
        for x in range(CX - 4, CX + 5):
            if (x - CX) ** 2 + (y - hy) ** 2 <= 17:
                c.clear(x, y)
                c.px(x, y, (10, 8, 20, 255))
    if not blink_at(i, n):
        ex = CX + lk[0]
        for y in range(hy - 1, hy + 2):
            for x in range(ex - 1, ex + 2):
                if abs(x - ex) + abs(y - hy) <= 1:
                    c.clear(x, y, "F")
                    c.out["B"][(x, y)] = (255, 255, 255, 255)
        c.px(ex, hy, INK)
        c.px(ex - 1, hy - 1, (255, 255, 255))
    c.text(CX - 5, 44, "LIM", WHITE)
    return c


def me_series(i, n, v):
    c = Canvas()
    y = GROUND - 1
    tops = []
    for k in range(6):
        sh = max(3, int(round(13 * 0.64 ** k)))
        sw = 42 * 0.78 ** k
        sxo = int(round(wave(i, n, 0.6 * k, k * 0.9)))
        c.rect("a" if k % 2 == 0 else "b", CX - sw / 2 + sxo, y - sh + 1, CX + sw / 2 + sxo, y, rim=1)
        tops.append((y - sh + 1, sxo))
        y -= sh + 1
    c.done()
    # the first term carries the face; the tower converges to a twinkling point: the SUM
    c.oeyes(CX, GROUND - 8, 11, 2.6, 2.8, look=(look(i, n)[0], 0.2), blink=blink_at(i, n), lid="half")
    c.mouth(CX, GROUND - 4, "smirk", 5)
    top_y, top_x = tops[-1][0] - 3, CX + tops[-1][1]
    star = (255, 250, 200)
    c.px(top_x, top_y, star)
    if i % 2 == 0:
        for a_, b_ in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            c.px(top_x + a_, top_y + b_, star + (170,))
    else:
        for a_, b_ in ((1, 1), (-1, -1), (1, -1), (-1, 1)):
            c.px(top_x + a_, top_y + b_, star + (120,))
    return c


def me_slope(i, n, v):
    c = Canvas()
    segs = 8
    ph = 2 * math.pi * i / n
    pos = []
    for k in range(segs):
        x = 8 + k * 6
        y = 30 + 6 * math.sin(k * 0.75 - ph)
        r = 7 if k == segs - 1 else 3.6 + k * 0.32
        pos.append((x, y, r))
    for k, (x, y, r) in enumerate(pos):   # legs
        if k < segs - 1:
            c.rect("a2", x - 1, y + r - 1, x, y + r + 2, hl=False, rim=0)
    for k, (x, y, r) in enumerate(pos):
        c.ellipse("a" if k % 2 == 0 or k == segs - 1 else "b", x, y, r)
    c.shadow(CX, 26, cy=GROUND - 6)
    c.done()
    for k, (x, y, r) in enumerate(pos[:-1]):
        ds = 6 * 0.75 / 6 * math.cos(k * 0.75 - ph)
        c.line(x - 2, y + 2 * ds, x + 2, y - 2 * ds, (255, 255, 255, 170))
    # a caterpillar made of slope-field segments; antennae = the tangent direction at its head
    hx, hy, _ = pos[-1]
    hs = 6 * 0.75 / 6 * math.cos((segs - 1) * 0.75 - ph)
    for sgn in (-1, 1):
        bx, by = hx + sgn * 2.5, hy - 6
        c.line(bx, by, bx + 2 + sgn, by - 3 - 2 * hs * sgn, INK)
        c.px(int(round(bx + 2 + sgn)), int(round(by - 4 - 2 * hs * sgn)), (255, 255, 255))
    c.oeyes(hx + 1, hy - 1, 6, 2.0, 2.5, look=(1, 0.2) if i % 4 else (0, 0.2), blink=blink_at(i, n), iris=None,
            ir=1.8)
    c.mouth(hx + 2, hy + 3, "smile", 4)
    return c


# shape -> (render, frames, fps, variants)
MATH = {
    "bell": (me_bell, 4, 5, 1), "histogram": (me_histogram, 4, 5, 1), "boxplot": (me_boxplot, 4, 5, 1),
    "scatter": (me_scatter, 4, 5, 1), "pie": (me_pie, 4, 5, 1),
    "gate": (me_gate, 8, 4, 4), "venn": (me_venn, 8, 6, 2), "table": (me_table, 4, 4, 6),
    "quantifier": (me_quantifier, 4, 5, 2),
    "matrix": (me_matrix, 4, 5, 2), "vectors": (me_vectors, 8, 6, 1), "parallelogram": (me_parallelogram, 4, 5, 1),
    "eigen": (me_eigen, 8, 6, 1),
    "surface": (me_surface, 8, 6, 1), "contour": (me_contour, 8, 6, 1), "integral": (me_integral, 4, 5, 1),
    "field": (me_field, 8, 6, 1),
    "spiral": (me_spiral, 8, 8, 1), "roots": (me_roots, 8, 6, 6), "cardioid": (me_cardioid, 4, 5, 1),
    "imag": (me_imag, 8, 5, 1),
    "tangent": (me_tangent, 8, 6, 1), "limit": (me_limit, 4, 5, 1), "series": (me_series, 4, 5, 1),
    "slope": (me_slope, 8, 8, 1),
}


# =====================================================================
#  STORY ENEMIES (full colour)
# =====================================================================
POLY_FORMS = ["cubic", "quartic", "parabola", "line", "const"]


def polynomius(i, n, form):
    c = Canvas()
    f = {"cubic": lambda u: u ** 3 - 3 * u, "quartic": lambda u: u ** 4 / 4 - 1.5 * u ** 2,
         "parabola": lambda u: 3 * u * u - 3, "line": lambda u: 6 * u, "const": lambda u: 0.0}[form]
    calm = form == "const"
    mx = max(0.5, max(abs(f(-2.2 + 4.4 * k / 40)) for k in range(41)))
    amp = 15
    cy = 36 if calm else 26
    dense = []
    for j in range(301):
        u = -2.2 + 4.4 * j / 300
        x = 7 + 50 * j / 300
        y = cy - f(u) / mx * amp + math.sin(2 * math.pi * i / n + j / 300 * 8.4) * (0.8 if calm else 1.5)
        dense.append((x, y))
    pts, acc = [dense[0]], 0.0
    for (x0, y0), (x1, y1) in zip(dense, dense[1:]):
        acc += math.hypot(x1 - x0, y1 - y0)
        if acc >= 2.4:
            pts.append((x1, y1))
            acc = 0.0
    m = len(pts) - 1
    body = ("gold", "gold2") if calm else ("purple", "purple2")
    # tail to head: beads, thinning toward the tail; head drawn last
    for j in range(m, 0, -1):
        r = 2.6 + (m - j) / m * 2.6
        c.ellipse(body[(j // 2) % 2], pts[j][0], pts[j][1], r, ball=(pts[j][0], pts[j][1], r + 1))
    hx, hy = pts[0]
    c.ellipse(body[0], hx, hy - 1, 6.8, 6.0)
    c.shadow(CX, 26, cy=GROUND, ry=1.5)
    c.done()
    # belly dots along the body
    for j in range(2, m, 3):
        c.px(int(round(pts[j][0])), int(round(pts[j][1])) + 1, (250, 236, 255, 150) if not calm else (255, 250, 210, 170))
    ex, ey = int(round(hx)), int(round(hy)) - 4
    if calm:
        c.happy_eyes(ex, ey + 1, d=5, w=3)
        c.px(ex - 1, ey + 5, INK); c.px(ex, ey + 6, INK); c.px(ex + 1, ey + 5, INK)
    else:
        # snake eyes: gold iris, slit pupil, angry lids
        c.oeyes(ex, ey + 1, 7, 2.0, 2.2, look=(-0.6 if i % 2 == 0 else 0, 0), blink=(i == n - 1),
                iris=(255, 214, 80), ir=1.5, pupil="slit")
        for sgn in (-1, 1):   # a sharp brow over each eye
            c.line(ex + sgn * 6, ey - 3, ex + sgn * 3, ey - 1, INK)
        if i % 2 == 0:  # forked tongue flicks
            tx, ty = ex - 6, int(round(hy)) + 2
            c.px(tx, ty, (255, 70, 110)); c.px(tx - 1, ty, (255, 70, 110))
            c.px(tx - 2, ty - 1, (255, 70, 110)); c.px(tx - 2, ty + 1, (255, 70, 110))
        else:
            c.px(ex - 2, int(round(hy)) + 2, INK); c.px(ex - 1, int(round(hy)) + 2, INK)
    return c


def heavy_myth(i, n, rage, calm):
    c = Canvas()
    r = 14 + rage
    if calm:
        lift, squash = 0, int(round(0.5 + 0.5 * math.sin(2 * math.pi * i / n)))
    else:
        lift = [0, 3, 5, 5, 3, 0][i]
        squash = 1 if i == 0 else 0
    rx, ry = r + squash, r - squash
    cy = GROUND - 2 - ry - lift
    mat, mat2 = ("gold", "gold2") if calm else ("iron", "iron2")
    # feet
    c.ellipse(mat2, CX - 7, GROUND - 2 - lift + (0 if lift else 0), 3.2, 2.2)
    c.ellipse(mat2, CX + 7, GROUND - 2 - lift, 3.2, 2.2)
    # handle (kettlebell)
    hy = cy - ry + 1
    c.fill(mat2, lambda x, y: 4.5 ** 2 <= (x - CX) ** 2 + ((y - hy) * 1.15) ** 2 <= 8.0 ** 2 and y <= hy + 1,
           ball=None, rim=1)
    # arms
    if calm:
        c.ellipse(mat2, CX - rx - 1, cy + 4, 3, 4)
        c.ellipse(mat2, CX + rx + 1, cy + 4, 3, 4)
    else:
        flex = -2 if i in (2, 3) else 0
        for sgn in (-1, 1):
            c.tube(mat2, [(CX + sgn * (rx - 2), cy + 3), (CX + sgn * (rx + 4), cy + 1), (CX + sgn * (rx + 5), cy - 5 + flex)],
                   [4, 5, 4])
            c.ellipse(mat2, CX + sgn * (rx + 5), cy - 6 + flex, 3.2)
    c.ellipse(mat, CX, cy, rx, ry)
    # name plate
    c.rect("plate", CX - 11, cy + 3, CX + 11, cy + 10, rim=1, contour=False)
    c.shadow(CX, 13 - lift, cy=GROUND, ry=2)
    c.done()
    s = "%d KG" % (10 + rage * 10)
    c.text(CX - (len(s) * 4 - 1) // 2 + 1, cy + 4, s, (40, 40, 56, 255))
    ey = cy - 7
    if calm:
        c.happy_eyes(CX, ey + 1, d=10, w=4)
        c.px(CX - 1, ey + 6, INK); c.px(CX, ey + 7, INK); c.px(CX + 1, ey + 6, INK); c.px(CX + 2, ey + 6, INK)
        c.px(CX - 9, ey + 5, (255, 140, 120, 170)); c.px(CX + 9, ey + 5, (255, 140, 120, 170))
    else:
        c.oeyes(CX, ey + 2, 11, 3.2, 3.4, look=(0, 0.8) if lift else (0, 0.2), lid="angry", iris=None, ir=2.4)
        c.mouth(CX, ey + 7, "grin" if lift else "frown", 8 if lift else 7)
    return c


# =====================================================================
#  Output
# =====================================================================
def tint(im, col):
    out = Image.new("RGBA", im.size, (0, 0, 0, 0))
    src, dst = im.load(), out.load()
    for y in range(im.height):
        for x in range(im.width):
            r, g, b, a = src[x, y]
            if a:
                dst[x, y] = (r * col[0] // 255, g * col[1] // 255, b * col[2] // 255, a)
    return out


def compose(layers, c1, c2):
    out = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    out.alpha_composite(tint(layers[0], c1))
    out.alpha_composite(tint(layers[1], c2))
    out.alpha_composite(layers[2])
    return out


def hsv(h, s, v):
    r, g, b = colorsys.hsv_to_rgb(h / 255, s / 255, v / 255)
    return int(r * 255), int(g * 255), int(b * 255)


def palette(h):
    return hsv(h, 190, 240), hsv((h + 90) % 256, 160, 255)


def build_math():
    """{shape: [[A,B,F] per sub-frame in sprite order]}"""
    out = {}
    for shape, (fn, n, fps, nv) in MATH.items():
        seq = []
        for v in range(nv):
            for i in range(n):
                seq.append(fn(i, n, v).images())
        out[shape] = seq
    return out


def build_story():
    poly = []
    for form in POLY_FORMS:
        for i in range(4):
            poly.append(compose(polynomius(i, 4, form).images(), (255, 255, 255), (255, 255, 255)))
    heavy = []
    for rage in range(4):
        for i in range(6):
            heavy.append(compose(heavy_myth(i, 6, rage, False).images(), (255,) * 3, (255,) * 3))
        for i in range(4):
            heavy.append(compose(heavy_myth(i, 4, rage, True).images(), (255,) * 3, (255,) * 3))
    return {"enemy_polynomius": (poly, 6), "enemy_heavy_myth": (heavy, 7)}


def bg(im, scale, col=(34, 40, 66)):
    b = Image.new("RGBA", im.size, col + (255,))
    b.alpha_composite(im)
    return b.resize((im.width * scale, im.height * scale), Image.NEAREST)


def previews(mathf, story):
    names = list(MATH)
    cols = 5
    rows = (len(names) + cols - 1) // cols
    hues = [200, 20, 110]
    sheet = Image.new("RGBA", (cols * len(hues) * (W + 2), rows * (H + 2)), (20, 20, 30, 255))
    for k, name in enumerate(names):
        r, cc = divmod(k, cols)
        for hi, h in enumerate(hues):
            c1, c2 = palette(h + k * 37)
            fr = mathf[name][0]
            im = compose(fr, c1, c2)
            b = Image.new("RGBA", (W, H), (34, 40, 66, 255))
            b.alpha_composite(im)
            sheet.paste(b, ((cc * len(hues) + hi) * (W + 2), r * (H + 2)))
    sheet = sheet.resize((sheet.width * 2, sheet.height * 2), Image.NEAREST)
    sheet.save(os.path.join(HERE, "enemies_preview.png"))
    rowsS = []
    for name, (frames, fps) in story.items():
        rowsS.append(frames)
    wmax = max(len(f) for f in rowsS)
    per = 20
    s2 = Image.new("RGBA", (per * (W + 2), sum((len(f) + per - 1) // per for f in rowsS) * (H + 2)), (20, 20, 30, 255))
    y = 0
    for frames in rowsS:
        for k, im in enumerate(frames):
            r, cc = divmod(k, per)
            b = Image.new("RGBA", (W, H), (34, 40, 66, 255))
            b.alpha_composite(im)
            s2.paste(b, (cc * (W + 2), (y + r) * (H + 2)))
        y += (len(frames) + per - 1) // per
    s2.resize((s2.width * 2, s2.height * 2), Image.NEAREST).save(os.path.join(HERE, "enemies_story_preview.png"))


def save_and_register(mathf, story, register):
    fdir = os.path.join(HERE, "frames", "enemies")
    os.makedirs(fdir, exist_ok=True)
    for fn in os.listdir(fdir):
        os.remove(os.path.join(fdir, fn))
    tool = os.path.join(HERE, "..", "tools", "add_gm_sprite.py")
    project = os.path.abspath(os.path.join(HERE, "..", ".."))
    jobs = []
    for shape, seq in mathf.items():
        paths = []
        for k, layers in enumerate(seq):
            for L, im in zip("ABF", layers):
                p = os.path.join(fdir, "me_%s_%03d_%s.png" % (shape, k, L))
                im.save(p)
                paths.append(p)
        jobs.append(("spr_me_" + shape, paths, MATH[shape][2]))
    for name, (frames, fps) in story.items():
        paths = []
        for k, im in enumerate(frames):
            p = os.path.join(fdir, "%s_%03d.png" % (name, k))
            im.save(p)
            paths.append(p)
        jobs.append(("spr_" + name, paths, fps))
    if register:
        for name, paths, fps in jobs:
            subprocess.run([sys.executable, "-I", tool, name] + paths + ["--origin", "4", "--fps", str(fps)],
                           cwd=project, check=True, stdout=subprocess.DEVNULL)
            print("registered", name, len(paths), "sub-images")
    return jobs


if __name__ == "__main__":
    mathf = build_math()
    story = build_story()
    previews(mathf, story)
    jobs = save_and_register(mathf, story, "--register" in sys.argv)
    print("ok:", len(jobs), "sprites")
