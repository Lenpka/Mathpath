"""Hand-drawn 32x32 top-down tilesets: university + the math, physics and chemistry dimensions.

Every tileset uses the same 8x6 layout (256x192 px) so rooms can be built the same way:
  row 0  floors:  0 (empty: GameMaker reserves tile 0 as the eraser) | 1 variant | 2 accent | 3 path/carpet | 4 main + wall shadow | 5 special | 6 ceiling | 7 ceiling edge
  rows 1-2 walls (each column is one 1x2 wall piece: row 1 upper face, row 2 lower face):
          0 plain | 1 plain variant | 2 window | 3-4 big board (2 wide) | 5 door | 6 decoration | 7 decoration 2
  rows 3-4 props on transparent background (row 3 top half, row 4 bottom half; some columns hold two 1x1 props)
  row 5  0 main floor (moved here because tile 0 is never drawn) | 1-7 free for future tiles

Run: python tilesets.py -> tilesets/<name>.png, tilesets/<name>_preview.png (x3 with grid), tilesets/<name>_room.png
"""
import os
import random
from PIL import Image, ImageDraw

TS = 32
COLS, ROWS = 8, 6
HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, "tilesets")


# ------------------------------------------------------------------ drawing helpers
def rgba(c):
    return tuple(c) if len(c) == 4 else tuple(c) + (255,)


def mix(a, b, t):
    return tuple(int(a[i] + (b[i] - a[i]) * t) for i in range(3))


def dark(c, f=0.7):
    return tuple(int(v * f) for v in c[:3])


FONT = {
    "0": ["111", "101", "101", "101", "111"], "1": ["010", "110", "010", "010", "111"],
    "2": ["111", "001", "111", "100", "111"], "3": ["111", "001", "111", "001", "111"],
    "4": ["101", "101", "111", "001", "001"], "5": ["111", "100", "111", "001", "111"],
    "6": ["111", "100", "111", "101", "111"], "7": ["111", "001", "010", "010", "010"],
    "8": ["111", "101", "111", "101", "111"], "9": ["111", "101", "111", "001", "111"],
    "+": ["000", "010", "111", "010", "000"], "-": ["000", "000", "111", "000", "000"],
    "=": ["000", "111", "000", "111", "000"], "x": ["000", "101", "010", "101", "000"],
    "/": ["001", "001", "010", "100", "100"], "^": ["010", "101", "000", "000", "000"],
    "p": ["11111", "01010", "01010", "01010", "01011"],  # pi
    "S": ["111", "100", "010", "100", "111"],            # sigma
    "r": ["0001", "0001", "0010", "1010", "0100"],       # square root
    "i": ["011", "010", "010", "010", "110"],            # integral
    "E": ["111", "100", "111", "100", "111"], "F": ["111", "100", "110", "100", "100"],
    "H": ["101", "101", "111", "101", "101"], "O": ["111", "101", "101", "101", "111"],
    "C": ["111", "100", "100", "100", "111"], "N": ["1001", "1101", "1011", "1001", "1001"],
    "m": ["00000", "11110", "10101", "10101", "10101"], "c": ["000", "111", "100", "100", "111"],
    "a": ["000", "111", "011", "101", "111"], "!": ["1", "1", "1", "0", "1"],
    " ": ["0", "0", "0", "0", "0"], "e": ["000", "111", "111", "100", "111"],
}


class Pen:
    def __init__(self, im):
        self.im = im
        self.d = ImageDraw.Draw(im)
        self.w, self.h = im.size

    def px(self, x, y, c):
        if 0 <= x < self.w and 0 <= y < self.h:
            self.im.putpixel((x, y), rgba(c))

    def get(self, x, y):
        return self.im.getpixel((x, y))

    def rect(self, x, y, w, h, c):
        if w > 0 and h > 0:
            self.d.rectangle([x, y, x + w - 1, y + h - 1], fill=rgba(c))

    def frame(self, x, y, w, h, c):
        self.d.rectangle([x, y, x + w - 1, y + h - 1], outline=rgba(c))

    def line(self, pts, c):
        self.d.line(pts, fill=rgba(c))

    def ellipse(self, x, y, w, h, fill=None, outline=None):
        self.d.ellipse([x, y, x + w - 1, y + h - 1], fill=rgba(fill) if fill else None,
                       outline=rgba(outline) if outline else None)

    def poly(self, pts, fill=None, outline=None):
        self.d.polygon(pts, fill=rgba(fill) if fill else None, outline=rgba(outline) if outline else None)

    def noise(self, x, y, w, h, colors, density, seed):
        r = random.Random(seed)
        for yy in range(y, y + h):
            for xx in range(x, x + w):
                if r.random() < density:
                    self.px(xx, yy, r.choice(colors))

    def text(self, s, x, y, c, glow=None):
        cx = x
        for ch in s:
            g = FONT[ch]
            if glow:
                for gy, row in enumerate(g):
                    for gx, v in enumerate(row):
                        if v == "1":
                            for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                                if self.get_alpha_safe(cx + gx + dx, y + gy + dy) is not None:
                                    self.px(cx + gx + dx, y + gy + dy, glow)
            for gy, row in enumerate(g):
                for gx, v in enumerate(row):
                    if v == "1":
                        self.px(cx + gx, y + gy, c)
            cx += len(g[0]) + 1
        return cx

    def get_alpha_safe(self, x, y):
        return 1 if 0 <= x < self.w and 0 <= y < self.h else None

    def darken(self, x, y, w, h, f):
        for yy in range(max(0, y), min(self.h, y + h)):
            for xx in range(max(0, x), min(self.w, x + w)):
                p = self.get(xx, yy)
                if p[3]:
                    self.px(xx, yy, dark(p, f) + (p[3],))

    def outline(self, c):
        """Selective outer outline around opaque pixels (for props on transparent tiles)."""
        src = self.im.copy()
        for y in range(self.h):
            for x in range(self.w):
                if src.getpixel((x, y))[3]:
                    continue
                for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                    xx, yy = x + dx, y + dy
                    if 0 <= xx < self.w and 0 <= yy < self.h and src.getpixel((xx, yy))[3] > 200:
                        self.px(x, y, c)
                        break


def tile(fn, w=TS, h=TS, bg=(0, 0, 0, 0)):
    im = Image.new("RGBA", (w, h), bg)
    fn(Pen(im))
    return im


# ------------------------------------------------------------------ shared tile recipes
def planks(p, base, dk, lt, line, seed):
    r = random.Random(seed)
    for row in range(p.h // 8):
        y0 = row * 8
        offs = (row * 11 + seed * 7) % 16
        seams = [offs, offs + 16]
        xs = [0] + sorted(s % p.w for s in seams) + [p.w]
        for a, b in zip(xs, xs[1:]):
            tone = mix(base, r.choice([dk, lt, base, base]), 0.35)
            p.rect(a, y0, b - a, 7, tone)
            p.px(a, y0, lt)
        p.rect(0, y0 + 7, p.w, 1, line)
        for s in seams:
            p.rect(s % p.w, y0, 1, 7, line)
        p.noise(0, y0, p.w, 7, [dk], 0.06, seed * 31 + row)


def squares(p, base, grout, lt, size, seed, alt=None):
    r = random.Random(seed)
    for ty in range(0, p.h, size):
        for tx in range(0, p.w, size):
            c = alt if alt and ((tx + ty) // size) % 2 else base
            c = mix(c, lt, r.random() * 0.15)
            p.rect(tx, ty, size, size, c)
            p.rect(tx, ty, size, 1, mix(c, lt, 0.6))
            p.rect(tx, ty, 1, size, mix(c, lt, 0.4))
            p.rect(tx, ty + size - 1, size, 1, grout)
            p.rect(tx + size - 1, ty, 1, size, grout)


def wall_shadow(p, n=5, f=0.62):
    for i in range(n):
        p.darken(0, i, p.w, 1, f + (1 - f) * i / n)


# ================================================================== UNIVERSITY
U = dict(
    wood=(150, 98, 58), wood_d=(120, 76, 44), wood_l=(178, 124, 78), wood_line=(86, 52, 30),
    plas=(232, 220, 190), plas_d=(206, 192, 160), plas_l=(246, 238, 216),
    pan=(124, 78, 44), pan_d=(96, 58, 32), pan_l=(154, 102, 62),
    carp=(150, 36, 44), carp_d=(116, 26, 34), gold=(214, 172, 72), gold_d=(160, 120, 40),
    marb=(228, 228, 232), marb_d=(196, 196, 206), marb_k=(92, 98, 114),
    ceil=(46, 34, 30), ceil_l=(70, 54, 46),
    board=(44, 84, 62), board_l=(60, 104, 78), chalk=(232, 234, 228),
    glass=(150, 198, 230), glass_l=(214, 236, 250), white=(244, 244, 240),
    leaf=(70, 140, 70), leaf_d=(44, 100, 50), leaf_l=(110, 180, 90), pot=(176, 90, 56),
    book=[(170, 50, 50), (50, 90, 160), (60, 130, 70), (200, 160, 60), (120, 70, 140), (210, 210, 200)],
    metal=(150, 150, 160), metal_d=(100, 100, 112), line=(40, 28, 22),
)


def u_floor_main(p): planks(p, U["wood"], U["wood_d"], U["wood_l"], U["wood_line"], 1)
def u_floor_var(p): planks(p, U["wood"], U["wood_d"], U["wood_l"], U["wood_line"], 2)
def u_floor_marble(p): squares(p, U["marb"], U["marb_d"], (255, 255, 255), 16, 3, alt=U["marb_k"])


def u_carpet(p):
    p.rect(0, 0, 32, 32, U["carp"])
    p.noise(0, 0, 32, 32, [U["carp_d"]], 0.18, 4)
    for x in (3, 28):
        p.rect(x, 0, 1, 32, U["gold"])
    for y in range(0, 32, 8):
        p.px(15, y + 3, U["gold"]); p.px(16, y + 3, U["gold"]); p.px(15, y + 4, U["gold_d"]); p.px(16, y + 4, U["gold_d"])


def u_floor_shadow(p): u_floor_main(p); wall_shadow(p)


def u_mat(p):
    u_floor_main(p)
    p.rect(3, 6, 26, 20, (110, 80, 50)); p.frame(3, 6, 26, 20, (80, 56, 34))
    for y in range(8, 25, 2):
        p.rect(5, y, 22, 1, (130, 96, 60))
    p.text("e", 14, 13, U["gold"])


def u_ceil(p):
    p.rect(0, 0, 32, 32, U["ceil"]); p.noise(0, 0, 32, 32, [U["ceil_l"]], 0.05, 5)


def u_ceil_edge(p):
    u_ceil(p); p.rect(0, 28, 32, 3, U["pan_l"]); p.rect(0, 31, 32, 1, U["line"]); p.rect(0, 27, 32, 1, U["line"])


def u_wall(p, seed=0):
    p.rect(0, 0, 32, 64, U["plas"])
    p.noise(0, 0, 32, 36, [U["plas_d"], U["plas_l"]], 0.08, 10 + seed)
    p.rect(0, 0, 32, 2, U["plas_d"])
    p.rect(0, 36, 32, 2, U["pan_l"]); p.rect(0, 38, 32, 1, U["line"])
    p.rect(0, 39, 32, 21, U["pan"])
    for x0 in (2, 18):  # raised panels
        p.rect(x0, 42, 12, 15, U["pan_d"]); p.rect(x0 + 1, 43, 10, 13, U["pan"]); p.rect(x0 + 1, 43, 10, 1, U["pan_l"])
    p.rect(0, 60, 32, 3, U["pan_d"]); p.rect(0, 63, 32, 1, U["line"])


def u_wall_var(p):
    u_wall(p, 1)
    p.rect(4, 8, 24, 18, U["gold_d"]); p.rect(5, 9, 22, 16, U["white"])  # framed diploma
    p.text("a", 8, 12, (60, 60, 60)); p.rect(13, 13, 10, 1, (90, 90, 90)); p.rect(8, 19, 15, 1, (120, 120, 120))
    p.ellipse(19, 18, 5, 5, fill=(190, 40, 40))


def u_window(p):
    u_wall(p, 2)
    p.rect(4, 2, 24, 32, U["white"]); p.rect(6, 4, 20, 28, U["glass"])
    p.rect(15, 4, 2, 28, U["white"]); p.rect(6, 17, 20, 2, U["white"])
    for i in range(6):
        p.px(8 + i, 10 - i, U["glass_l"]); p.px(9 + i, 10 - i, U["glass_l"])
    p.px(20, 26, U["glass_l"]); p.px(21, 25, U["glass_l"])
    p.rect(3, 33, 26, 2, U["plas_l"]); p.rect(3, 35, 26, 1, U["plas_d"])
    p.rect(5, 44, 22, 12, U["metal"])  # radiator
    for x in range(6, 27, 3):
        p.rect(x, 44, 1, 12, U["metal_d"])


def u_board(p):  # 64x64
    for x0 in (0, 32):
        sub = Image.new("RGBA", (32, 64)); u_wall(Pen(sub), 3 + x0); p.im.paste(sub, (x0, 0))
    p.rect(2, 3, 60, 31, U["pan_d"]); p.rect(4, 5, 56, 27, U["board"])
    p.noise(4, 5, 56, 27, [U["board_l"]], 0.05, 21)
    p.text("x^2+2x=3", 7, 8, U["chalk"])
    p.text("p r 2", 7, 16, U["chalk"]); p.text("S", 30, 16, U["chalk"])
    p.line([(40, 26), (44, 18), (48, 26), (40, 26)], U["chalk"])
    p.line([(8, 27), (30, 27)], U["chalk"]); p.ellipse(50, 9, 8, 8, outline=U["chalk"])
    p.rect(2, 34, 60, 2, U["pan_l"]); p.rect(10, 33, 4, 1, U["chalk"]); p.rect(44, 33, 3, 1, (240, 200, 200))


def u_door(p):
    u_wall(p, 4)
    p.rect(3, 4, 26, 60, U["line"]); p.rect(5, 6, 22, 58, (112, 68, 38))
    p.rect(7, 9, 18, 18, (96, 56, 30)); p.rect(8, 10, 16, 16, U["glass"]); p.rect(15, 10, 2, 16, (96, 56, 30))
    p.rect(7, 32, 18, 26, (96, 56, 30)); p.rect(8, 33, 16, 24, (124, 78, 44))
    p.rect(23, 36, 2, 3, U["gold"]); p.px(23, 36, (255, 230, 140))
    p.rect(5, 6, 1, 58, (140, 92, 54))


def u_notice(p):
    u_wall(p, 5)
    p.rect(3, 5, 26, 26, U["pan_d"]); p.rect(4, 6, 24, 24, (190, 150, 100))
    p.noise(4, 6, 24, 24, [(170, 130, 84)], 0.2, 6)
    for (x, y, w, h, c) in [(6, 8, 8, 10, U["white"]), (16, 9, 10, 7, (250, 240, 140)), (8, 20, 9, 8, (190, 220, 250)),
                            (19, 18, 7, 9, U["white"])]:
        p.rect(x, y, w, h, c); p.px(x + w // 2, y, (200, 40, 40))
        p.rect(x + 1, y + 2, w - 2, 1, (150, 150, 150)); p.rect(x + 1, y + 4, w - 3, 1, (150, 150, 150))


def u_clock_wall(p):
    u_wall(p, 6)
    p.ellipse(8, 6, 16, 16, fill=U["white"], outline=U["line"])
    p.line([(16, 14), (16, 9)], U["line"]); p.line([(16, 14), (20, 14)], U["line"])
    for (x, y) in [(16, 7), (22, 14), (16, 20), (10, 14)]:
        p.px(x, y, U["line"])


def u_bookshelf(p):  # 32x64 tall prop
    p.rect(1, 6, 30, 57, U["pan_d"]); p.rect(3, 8, 26, 53, (70, 42, 24))
    r = random.Random(7)
    for sy in (8, 22, 36, 50):
        x = 3
        while x < 28:
            w = r.choice([2, 3, 3, 4])
            hgt = r.randint(9, 12)
            c = r.choice(U["book"])
            p.rect(x, sy + 12 - hgt, w, hgt, c); p.rect(x, sy + 12 - hgt, 1, hgt, mix(c, (255, 255, 255), 0.3))
            x += w
        p.rect(1, sy + 12, 30, 2, U["pan"])
    p.rect(1, 6, 30, 1, U["pan_l"])


def u_plant(p):
    p.poly([(10, 50), (22, 50), (20, 62), (12, 62)], fill=U["pot"]); p.rect(9, 48, 14, 3, (196, 108, 70))
    p.rect(12, 50, 1, 12, (200, 120, 80))
    r = random.Random(3)
    for _ in range(26):
        x, y = r.randint(7, 24), r.randint(20, 46)
        p.ellipse(x - 3, y - 2, 7, 5, fill=r.choice([U["leaf"], U["leaf_d"], U["leaf_l"]]))
    p.line([(16, 48), (14, 34), (17, 26)], U["leaf_d"])


def u_globe(p):
    p.rect(13, 58, 6, 3, U["metal_d"]); p.rect(9, 61, 14, 2, U["pan_d"]); p.rect(15, 46, 2, 12, U["gold_d"])
    p.ellipse(7, 26, 18, 18, fill=(70, 120, 190))
    for (x, y, w, h) in [(10, 30, 6, 5), (17, 33, 5, 7), (11, 37, 4, 3)]:
        p.ellipse(x, y, w, h, fill=(90, 160, 80))
    p.px(11, 29, (200, 230, 255)); p.px(12, 28, (200, 230, 255))
    p.d.arc([5, 24, 26, 45], 200, 340, fill=rgba(U["gold"]))
    p.d.arc([5, 24, 26, 45], 20, 160, fill=rgba(U["gold"]))


def u_lectern(p):
    p.poly([(5, 36), (27, 36), (29, 44), (3, 44)], fill=U["pan"], outline=U["pan_d"])
    p.rect(6, 37, 20, 2, U["pan_l"]); p.rect(10, 38, 12, 4, U["white"]); p.rect(16, 38, 1, 4, (190, 190, 190))
    p.rect(11, 44, 10, 16, U["pan_d"]); p.rect(12, 45, 8, 14, U["pan"]); p.rect(7, 60, 18, 3, U["pan_d"])


def u_column(p):
    p.rect(6, 0, 20, 5, U["marb_d"]); p.rect(4, 4, 24, 3, U["marb"])
    p.rect(8, 7, 16, 50, U["marb"])
    for x in (10, 14, 18, 22):
        p.rect(x, 7, 1, 50, U["marb_d"])
    p.rect(8, 7, 1, 50, (255, 255, 255))
    p.rect(5, 57, 22, 3, U["marb"]); p.rect(4, 60, 24, 3, U["marb_d"])


def u_bin_and_poster(p):
    # top: small framed map poster; bottom: wastebasket
    p.rect(6, 6, 20, 16, U["pan_d"]); p.rect(7, 7, 18, 14, (226, 214, 170))
    p.ellipse(9, 9, 6, 5, fill=(120, 170, 110)); p.ellipse(16, 12, 7, 6, fill=(120, 170, 110))
    p.poly([(10, 44), (22, 44), (21, 60), (11, 60)], fill=U["metal"], outline=U["metal_d"])
    for x in (13, 16, 19):
        p.rect(x, 46, 1, 13, U["metal_d"])
    p.rect(12, 42, 3, 3, U["white"]); p.px(17, 43, U["white"])


def u_desk(p):
    p.rect(2, 38, 28, 6, U["wood_l"]); p.rect(2, 44, 28, 3, U["wood_d"])
    p.rect(3, 47, 3, 14, U["wood_d"]); p.rect(26, 47, 3, 14, U["wood_d"])
    p.rect(6, 33, 9, 5, (50, 90, 160)); p.rect(7, 31, 8, 3, (170, 50, 50)); p.rect(18, 35, 8, 3, U["white"])
    p.rect(20, 34, 1, 1, U["line"])


def u_chair(p):
    p.rect(9, 30, 14, 12, U["wood_d"]); p.rect(10, 31, 12, 10, U["wood"])
    p.rect(8, 42, 16, 5, U["wood_l"]); p.rect(8, 47, 16, 2, U["wood_d"])
    p.rect(9, 49, 2, 12, U["wood_d"]); p.rect(21, 49, 2, 12, U["wood_d"])


UNI = dict(
    floors=[u_floor_main, u_floor_var, u_floor_marble, u_carpet, u_floor_shadow, u_mat, u_ceil, u_ceil_edge],
    walls=[u_wall, u_wall_var, u_window, u_board, None, u_door, u_notice, u_clock_wall],
    props=[u_bookshelf, u_plant, u_globe, u_lectern, u_column, u_bin_and_poster, u_desk, u_chair],
    outline=U["line"],
)

# ================================================================== MATH DIMENSION
M = dict(
    bg=(22, 20, 50), bg_l=(30, 28, 66), grid=(40, 40, 92), major=(70, 64, 140),
    cy=(96, 226, 255), cy_m=(46, 116, 184), mg=(226, 96, 255), mg_m=(124, 50, 170),
    gold=(255, 216, 96), gold_m=(170, 120, 40), white=(240, 240, 255),
    wall=(38, 30, 76), wall_d=(26, 22, 56), wall_l=(56, 46, 106), void=(10, 8, 24),
    stone=(84, 78, 140), stone_d=(56, 50, 104), stone_l=(120, 112, 182), line=(10, 8, 26),
)


def graph(p, seed=0):
    p.rect(0, 0, p.w, p.h, M["bg"])
    for i in range(0, max(p.w, p.h), 4):
        p.rect(i, 0, 1, p.h, M["grid"]); p.rect(0, i, p.w, 1, M["grid"])
    for i in range(0, max(p.w, p.h), 16):
        p.rect(i, 0, 1, p.h, M["major"]); p.rect(0, i, p.w, 1, M["major"])


def m_floor_main(p): graph(p)


def m_floor_var(p):
    graph(p)
    for (x, y) in [(8, 8), (24, 16), (16, 28)]:
        p.px(x, y, M["cy"]); p.px(x + 1, y, M["cy_m"]); p.px(x - 1, y, M["cy_m"]); p.px(x, y + 1, M["cy_m"]); p.px(x, y - 1, M["cy_m"])
    p.line([(8, 8), (24, 16)], M["cy_m"]); p.px(8, 8, M["cy"]); p.px(24, 16, M["cy"])


def m_floor_pi(p):
    p.rect(0, 0, 32, 32, M["stone_d"]); p.rect(1, 1, 30, 30, M["stone"]); p.rect(1, 1, 30, 1, M["stone_l"])
    p.rect(1, 1, 1, 30, M["stone_l"])
    p.text("p", 13, 13, M["gold"], glow=M["gold_m"])
    for (x, y) in [(4, 4), (27, 4), (4, 27), (27, 27)]:
        p.px(x, y, M["cy"])


def m_path(p):
    p.rect(0, 0, 32, 32, M["bg_l"])
    for x in (0, 31):
        p.rect(x, 0, 1, 32, M["cy_m"])
    for x in (1, 30):
        p.rect(x, 0, 1, 32, M["cy"])
    r = random.Random(9)
    for y in range(3, 30, 7):
        p.text(str(r.randint(0, 9)), 8, y, M["cy_m"]); p.text(str(r.randint(0, 9)), 21, y + 3, M["mg_m"])


def m_floor_shadow(p): graph(p); wall_shadow(p, 6, 0.45)


def m_portal(p):
    p.rect(0, 0, 32, 32, M["void"])
    for i, c in enumerate([M["mg_m"], M["mg"], M["cy_m"], M["cy"], M["white"]]):
        p.frame(2 + i * 3, 2 + i * 3, 28 - i * 6, 28 - i * 6, c)
    p.rect(15, 15, 2, 2, M["white"])


def m_ceil(p):
    p.rect(0, 0, 32, 32, M["void"])
    p.noise(0, 0, 32, 32, [M["white"], M["cy_m"], M["mg_m"]], 0.025, 12)


def m_ceil_edge(p):
    m_ceil(p); p.rect(0, 28, 32, 3, M["wall_l"]); p.rect(0, 29, 32, 1, M["cy_m"]); p.rect(0, 31, 32, 1, M["line"])


def m_wall(p, seed=0):
    p.rect(0, 0, 32, 64, M["wall"])
    for x in range(0, 32, 8):
        p.rect(x, 0, 1, 58, M["wall_d"])
    for y in range(0, 58, 8):
        p.rect(0, y, 32, 1, M["wall_d"])
    p.noise(0, 0, 32, 58, [M["wall_l"]], 0.04, 30 + seed)
    p.rect(0, 58, 32, 2, M["cy_m"]); p.rect(0, 60, 32, 1, M["cy"]); p.rect(0, 61, 32, 3, M["wall_d"])


def m_wall_var(p):
    m_wall(p, 1)
    p.text("1+1=2", 3, 20, M["cy"], glow=M["cy_m"])


def m_window(p):  # floating geometry window into the void
    m_wall(p, 2)
    p.ellipse(3, 4, 26, 26, fill=M["void"], outline=M["cy"])
    p.noise(5, 6, 22, 22, [M["white"]], 0.03, 41)
    p.poly([(16, 9), (24, 22), (8, 22)], outline=M["gold"])
    p.line([(16, 9), (14, 24)], M["gold_m"])
    p.rect(8, 40, 16, 10, M["wall_d"]); p.text("S", 10, 42, M["mg"]); p.text("2", 17, 42, M["mg_m"])


def m_board(p):  # big equation panel
    for x0 in (0, 32):
        sub = Image.new("RGBA", (32, 64)); m_wall(Pen(sub), 3 + x0); p.im.paste(sub, (x0, 0))
    p.rect(2, 3, 60, 32, M["cy_m"]); p.rect(3, 4, 58, 30, M["void"])
    p.text("i x^2=x^3/3", 6, 7, M["cy"], glow=(20, 50, 90))
    p.text("e^ipi+1=0".replace("pi", "p"), 6, 15, M["mg"], glow=(60, 20, 80))
    p.text("r 9=3", 6, 23, M["gold"])
    for i in range(20):
        y = 29 - int(6 * ((i / 20) ** 2))
        p.px(40 + i, y, M["cy"])
    p.line([(40, 30), (60, 30)], M["cy_m"]); p.line([(40, 30), (40, 22)], M["cy_m"])


def m_door(p):  # infinity-shaped portal gate
    m_wall(p, 4)
    p.rect(3, 6, 26, 58, M["stone_d"]); p.rect(6, 9, 20, 55, M["void"])
    p.rect(3, 6, 26, 2, M["stone_l"])
    for i, c in enumerate([M["mg_m"], M["mg"], M["cy"]]):
        p.frame(7 + i * 2, 12 + i * 3, 18 - i * 4, 50 - i * 6, c)
    p.ellipse(9, 30, 7, 6, outline=M["white"]); p.ellipse(16, 30, 7, 6, outline=M["white"])


def m_rune_wall(p):
    m_wall(p, 5)
    p.rect(9, 4, 14, 32, M["mg_m"]); p.rect(10, 5, 12, 30, M["wall_d"])
    p.text("S", 14, 9, M["mg"], glow=M["mg_m"]); p.text("n", 14, 18, M["mg"]) if "n" in FONT else None
    p.text("=", 14, 18, M["mg"]); p.text("8", 14, 25, M["mg"])
    p.poly([(9, 36), (16, 40), (23, 36)], fill=M["mg_m"])


def m_compass_wall(p):  # protractor emblem
    m_wall(p, 6)
    p.d.pieslice([4, 6, 28, 30], 180, 360, fill=rgba(M["stone"]), outline=rgba(M["gold"]))
    for a in range(0, 181, 30):
        import math
        x = 16 - int(11 * math.cos(math.radians(a))); y = 18 - int(11 * math.sin(math.radians(a)))
        p.px(x, y, M["gold"])
    p.line([(16, 18), (24, 10)], M["cy"]); p.rect(4, 18, 25, 1, M["gold"])


def m_cube(p):
    p.ellipse(6, 56, 20, 6, fill=M["stone_d"])
    p.rect(9, 44, 14, 14, M["stone"]); p.rect(9, 44, 14, 2, M["stone_l"]); p.rect(21, 44, 2, 14, M["stone_d"])
    f, b = [(9, 18), (21, 18), (21, 30), (9, 30)], [(13, 14), (25, 14), (25, 26), (13, 26)]
    for a, c in zip(f, b):
        p.line([a, c], M["cy_m"])
    p.poly(b, outline=M["cy_m"]); p.poly(f, outline=M["cy"])
    p.px(16, 38, M["cy_m"]); p.px(16, 40, M["cy_m"])


def m_obelisk(p):
    p.poly([(16, 2), (22, 10), (22, 56), (10, 56), (10, 10)], fill=M["stone"])
    p.poly([(16, 2), (22, 10), (22, 56), (16, 56)], fill=M["stone_d"])
    p.line([(10, 10), (16, 2)], M["stone_l"]); p.rect(10, 10, 1, 46, M["stone_l"])
    p.text("p", 11, 18, M["gold"], glow=M["gold_m"])
    p.text("3", 14, 28, M["cy"]); p.text("1", 14, 35, M["cy"]); p.text("4", 14, 42, M["cy"])
    p.rect(7, 56, 18, 5, M["stone_d"]); p.rect(7, 56, 18, 1, M["stone_l"])


def m_crystals(p):
    # top: floating sigma glyph; bottom: number crystal cluster
    p.text("S", 13, 10, M["mg"], glow=M["mg_m"]); p.px(15, 20, M["mg_m"]); p.px(15, 23, M["mg_m"])
    for (x, h, c, cm) in [(8, 14, M["cy"], M["cy_m"]), (15, 20, M["mg"], M["mg_m"]), (21, 12, M["cy"], M["cy_m"])]:
        p.poly([(x, 60), (x + 2, 60 - h), (x + 5, 60 - h + 3), (x + 5, 60)], fill=cm)
        p.line([(x + 2, 60 - h), (x + 2, 59)], c)
    p.rect(6, 60, 21, 2, M["stone_d"])


def m_abacus(p):
    p.rect(5, 14, 22, 3, M["stone_l"]); p.rect(5, 52, 22, 3, M["stone_l"])
    p.rect(5, 14, 3, 48, M["stone"]); p.rect(24, 14, 3, 48, M["stone"])
    r = random.Random(5)
    for i, y in enumerate(range(20, 52, 6)):
        p.rect(8, y, 16, 1, M["gold_m"])
        n = r.randint(2, 5)
        for k in range(n):
            c = M["cy"] if i % 2 else M["mg"]
            p.rect(9 + k * 3, y - 1, 2, 3, c)


def m_infinity(p):
    import math
    for t in range(0, 360, 4):
        a = math.radians(t)
        x = 16 + int(11 * math.cos(a) / (1 + math.sin(a) ** 2))
        y = 24 + int(11 * math.sin(a) * math.cos(a) / (1 + math.sin(a) ** 2))
        p.px(x, y, M["cy"]); p.px(x, y + 1, M["cy_m"])
    p.ellipse(9, 56, 14, 4, fill=M["mg_m"]); p.px(16, 40, M["cy_m"]); p.px(15, 46, M["cy_m"]); p.px(17, 51, M["mg_m"])


def m_dice(p):
    # top: floating equation scroll; bottom: big die
    p.rect(5, 8, 22, 14, (230, 220, 190)); p.rect(4, 7, 2, 16, (200, 180, 140)); p.rect(26, 7, 2, 16, (200, 180, 140))
    p.text("a+a=", 7, 10, (60, 50, 90)); p.text("2a", 9, 16, (60, 50, 90))
    p.poly([(16, 38), (26, 43), (26, 55), (16, 60), (6, 55), (6, 43)], fill=M["white"])
    p.poly([(16, 49), (26, 43), (26, 55), (16, 60)], fill=(200, 200, 225))
    p.poly([(16, 49), (6, 43), (6, 55), (16, 60)], fill=(225, 225, 245))
    p.line([(6, 43), (16, 49), (26, 43)], (170, 170, 200)); p.line([(16, 49), (16, 60)], (170, 170, 200))
    for (x, y) in [(15, 42), (18, 44), (10, 50), (12, 54), (21, 51)]:
        p.px(x, y, M["mg_m"])


def m_numcol(p):
    p.rect(9, 2, 14, 58, M["mg_m"]); p.rect(11, 2, 10, 58, M["void"])
    r = random.Random(17)
    for y in range(4, 56, 7):
        p.text(str(r.randint(0, 9)), 14, y, M["cy"] if (y // 7) % 2 else M["mg"])
    p.rect(7, 0, 18, 3, M["stone"]); p.rect(7, 58, 18, 4, M["stone_d"]); p.rect(7, 58, 18, 1, M["stone_l"])


def m_pyramid(p):
    p.poly([(16, 34), (28, 58), (4, 58)], fill=M["stone"])
    p.poly([(16, 34), (28, 58), (16, 58)], fill=M["stone_d"])
    p.line([(16, 34), (4, 58)], M["stone_l"]); p.line([(16, 34), (16, 58)], M["cy_m"])
    p.text("^", 15, 44, M["gold"]) ; p.rect(3, 58, 26, 3, M["stone_d"])
    p.ellipse(13, 16, 7, 7, outline=M["gold"]); p.px(16, 19, M["gold"])


MATH = dict(
    floors=[m_floor_main, m_floor_var, m_floor_pi, m_path, m_floor_shadow, m_portal, m_ceil, m_ceil_edge],
    walls=[m_wall, m_wall_var, m_window, m_board, None, m_door, m_rune_wall, m_compass_wall],
    props=[m_cube, m_obelisk, m_crystals, m_abacus, m_infinity, m_dice, m_numcol, m_pyramid],
    outline=M["line"],
)

# ================================================================== PHYSICS DIMENSION
P = dict(
    st=(122, 132, 146), st_d=(86, 94, 108), st_l=(162, 172, 186), st_k=(54, 60, 72),
    bl=(84, 206, 255), bl_m=(40, 110, 176), yl=(240, 200, 40), yl_d=(170, 130, 20), blk=(32, 32, 38),
    org=(255, 140, 40), red=(220, 60, 50), grn=(90, 220, 110), cu=(196, 116, 60), cu_l=(232, 160, 100),
    ceil=(30, 34, 42), ceil_l=(50, 56, 68), white=(236, 242, 250), line=(18, 20, 26), scr=(16, 40, 30),
)


def plate(p, x, y, w, h, base, dk, lt, rivets=True):
    p.rect(x, y, w, h, base); p.rect(x, y, w, 1, lt); p.rect(x, y, 1, h, lt)
    p.rect(x, y + h - 1, w, 1, dk); p.rect(x + w - 1, y, 1, h, dk)
    if rivets:
        for rx, ry in [(x + 2, y + 2), (x + w - 3, y + 2), (x + 2, y + h - 3), (x + w - 3, y + h - 3)]:
            p.px(rx, ry, dk); p.px(rx - 1, ry - 1, lt)


def p_floor_main(p):
    plate(p, 0, 0, 16, 16, P["st"], P["st_d"], P["st_l"]); plate(p, 16, 0, 16, 16, P["st"], P["st_d"], P["st_l"])
    plate(p, 0, 16, 16, 16, P["st"], P["st_d"], P["st_l"]); plate(p, 16, 16, 16, 16, P["st"], P["st_d"], P["st_l"])
    p.noise(0, 0, 32, 32, [P["st_d"]], 0.02, 50)


def p_grate(p):
    p.rect(0, 0, 32, 32, P["st_k"])
    for y in range(1, 32, 4):
        p.rect(1, y, 30, 2, P["st_d"]); p.rect(1, y, 30, 1, P["st"])
    p.frame(0, 0, 32, 32, P["st_l"])


def p_pad(p):
    p_floor_main(p)
    p.ellipse(3, 3, 26, 26, fill=P["st_k"], outline=P["bl_m"])
    p.ellipse(7, 7, 18, 18, outline=P["bl"]); p.ellipse(12, 12, 8, 8, fill=P["bl"]); p.rect(15, 15, 2, 2, P["white"])


def p_circuit(p):
    p.rect(0, 0, 32, 32, P["st_k"])
    for x in (7, 24):
        p.rect(x, 0, 1, 32, P["bl_m"]); p.rect(x + 1, 0, 1, 32, P["bl"])
    p.line([(8, 10), (16, 10), (16, 20), (24, 20)], P["bl"])
    for (x, y) in [(16, 10), (16, 20)]:
        p.rect(x - 1, y - 1, 3, 3, P["yl"])
    p.noise(0, 0, 32, 32, [P["st_d"]], 0.05, 51)


def p_floor_shadow(p): p_floor_main(p); wall_shadow(p)


def p_hazard(p):
    for y in range(32):
        for x in range(32):
            p.px(x, y, P["yl"] if ((x + y) // 6) % 2 == 0 else P["blk"])
    p.frame(0, 0, 32, 32, P["st_d"])


def p_ceil(p):
    p.rect(0, 0, 32, 32, P["ceil"])
    for x in range(0, 32, 8):
        p.rect(x, 0, 1, 32, P["ceil_l"])


def p_ceil_edge(p):
    p_ceil(p); p.rect(0, 27, 32, 4, P["st_d"]); p.rect(0, 27, 32, 1, P["st_l"])
    for x in range(2, 32, 6):
        p.px(x, 29, P["yl"])
    p.rect(0, 31, 32, 1, P["line"])


def p_wall(p, seed=0):
    plate(p, 0, 0, 16, 30, P["st"], P["st_d"], P["st_l"]); plate(p, 16, 0, 16, 30, P["st"], P["st_d"], P["st_l"])
    plate(p, 0, 30, 32, 26, P["st_d"], P["st_k"], P["st"])
    p.rect(0, 40, 32, 3, P["cu"]); p.rect(0, 40, 32, 1, P["cu_l"])  # copper pipe
    p.rect(9, 39, 3, 5, P["st_k"]); p.rect(25, 39, 3, 5, P["st_k"])
    for x in range(32):
        p.rect(x, 56, 1, 6, P["yl"] if ((x + 56) // 4) % 2 == 0 else P["blk"])
    p.rect(0, 62, 32, 2, P["st_k"])
    p.noise(0, 0, 32, 30, [P["st_d"]], 0.02, 60 + seed)


def p_wall_var(p):
    p_wall(p, 1)
    p.rect(6, 6, 20, 14, P["st_k"]); p.rect(7, 7, 18, 12, P["scr"])
    for i in range(16):
        import math
        p.px(8 + i, 13 - int(4 * math.sin(i / 2.5)), P["grn"])


def p_window(p):  # porthole to space
    p_wall(p, 2)
    p.ellipse(4, 2, 24, 24, fill=P["st_d"]); p.ellipse(6, 4, 20, 20, fill=(8, 10, 28))
    p.noise(7, 5, 18, 18, [P["white"], P["bl"]], 0.05, 61)
    p.ellipse(15, 12, 7, 7, fill=(200, 120, 80)); p.px(16, 13, (240, 180, 140))
    p.px(9, 8, P["white"]); p.px(10, 7, P["white"])
    for (x, y) in [(5, 13), (26, 13), (16, 3), (16, 24)]:
        p.px(x, y, P["st_l"])


def p_board(p):  # oscilloscope / data wall
    for x0 in (0, 32):
        sub = Image.new("RGBA", (32, 64)); p_wall(Pen(sub), 3 + x0); p.im.paste(sub, (x0, 0))
    p.rect(2, 2, 60, 30, P["st_k"]); p.rect(4, 4, 56, 26, P["scr"])
    for x in range(4, 60, 8):
        p.rect(x, 4, 1, 26, (24, 60, 44))
    for y in range(4, 30, 6):
        p.rect(4, y, 56, 1, (24, 60, 44))
    import math
    for i in range(56):
        p.px(4 + i, 17 - int(8 * math.sin(i / 4.5)), P["grn"])
        p.px(4 + i, 17 - int(5 * math.cos(i / 3)), P["bl"])
    p.text("F=ma", 6, 5, P["yl"])
    for x, c in [(10, P["red"]), (16, P["grn"]), (22, P["yl"])]:
        p.rect(x, 33, 3, 3, c)


def p_door(p):  # sliding blast door
    p_wall(p, 4)
    p.rect(2, 4, 28, 60, P["st_k"]); plate(p, 4, 6, 12, 56, P["st"], P["st_d"], P["st_l"])
    plate(p, 16, 6, 12, 56, P["st"], P["st_d"], P["st_l"])
    for y in range(20, 52, 6):
        p.rect(5, y, 10, 2, P["yl"]); p.rect(17, y, 10, 2, P["yl"])
    p.rect(15, 6, 2, 56, P["line"]); p.rect(12, 30, 8, 6, P["blk"]); p.rect(14, 32, 4, 2, P["grn"])


def p_warning_wall(p):
    p_wall(p, 5)
    p.poly([(16, 4), (28, 26), (4, 26)], fill=P["yl"], outline=P["blk"])
    p.rect(15, 11, 2, 8, P["blk"]); p.rect(15, 21, 2, 2, P["blk"])


def p_gauge_wall(p):
    p_wall(p, 6)
    p.ellipse(6, 4, 20, 20, fill=P["white"], outline=P["st_k"])
    p.d.arc([8, 6, 24, 22], 150, 390, fill=rgba(P["st_d"]))
    p.d.arc([8, 6, 24, 22], 330, 390, fill=rgba(P["red"]))
    p.line([(16, 14), (21, 9)], P["red"]); p.px(16, 14, P["blk"])
    p.rect(14, 24, 4, 16, P["cu"])


def p_tesla(p):
    p.ellipse(8, 4, 16, 10, fill=P["st_l"]); p.ellipse(10, 5, 8, 4, fill=P["white"])
    p.rect(14, 14, 4, 30, P["st_d"])
    for y in range(16, 44, 2):
        p.rect(12, y, 8, 1, P["cu"])
    for (pts) in [[(8, 8), (4, 4), (6, 1)], [(24, 8), (28, 5), (27, 1)], [(16, 4), (17, 0)]]:
        p.line(pts, P["bl"])
    p.rect(8, 44, 16, 8, P["st"]); p.rect(8, 44, 16, 1, P["st_l"]); p.rect(6, 52, 20, 8, P["st_d"])
    p.rect(10, 55, 3, 2, P["grn"])


def p_atom(p):
    import math
    c = (16, 22)
    for k in range(3):
        for t in range(0, 360, 6):
            a = math.radians(t); rot = math.radians(k * 60)
            x, y = 12 * math.cos(a), 4.5 * math.sin(a)
            p.px(int(c[0] + x * math.cos(rot) - y * math.sin(rot)), int(c[1] + x * math.sin(rot) + y * math.cos(rot)), P["bl"])
    p.ellipse(13, 19, 7, 7, fill=P["org"]); p.px(15, 21, (255, 210, 150))
    for (x, y) in [(27, 22), (10, 12), (11, 32)]:
        p.rect(x - 1, y - 1, 2, 2, P["white"])
    p.d.polygon([(16, 36), (8, 54), (24, 54)], fill=(84, 206, 255, 60))
    p.rect(7, 54, 18, 6, P["st_d"]); p.rect(7, 54, 18, 1, P["st_l"]); p.rect(12, 56, 8, 2, P["bl"])


def p_magnet(p):
    # top: fuse box on wall; bottom: horseshoe magnet
    p.rect(8, 6, 16, 20, P["st_d"]); p.rect(9, 7, 14, 18, P["st"]); p.rect(14, 10, 4, 8, P["blk"]); p.rect(15, 11, 2, 3, P["red"])
    p.d.arc([6, 34, 26, 54], 180, 360, fill=rgba(P["red"]), width=5)
    p.rect(6, 44, 5, 12, P["red"]); p.rect(21, 44, 5, 12, P["red"])
    p.rect(6, 54, 5, 4, P["st_l"]); p.rect(21, 54, 5, 4, P["st_l"])
    p.px(8, 40, (255, 140, 130)); p.px(9, 38, (255, 140, 130))


def p_pendulum(p):
    p.rect(4, 2, 24, 3, P["st_d"]); p.rect(4, 2, 24, 1, P["st_l"])
    p.rect(4, 5, 2, 55, P["st_d"]); p.rect(26, 5, 2, 55, P["st_d"])
    p.line([(16, 5), (20, 40)], P["st_l"])
    p.ellipse(16, 38, 9, 9, fill=P["cu"]); p.px(18, 40, P["cu_l"])
    p.d.arc([6, 20, 26, 46], 60, 120, fill=rgba(P["bl_m"]))
    p.rect(2, 58, 28, 4, P["st"]); p.rect(2, 58, 28, 1, P["st_l"])


def p_crate(p):
    # top: valve wheel on pipe; bottom: crate
    p.rect(0, 14, 32, 4, P["cu"]); p.rect(0, 14, 32, 1, P["cu_l"])
    p.ellipse(10, 6, 12, 12, outline=P["red"]); p.line([(16, 6), (16, 17)], P["red"]); p.line([(10, 12), (21, 12)], P["red"])
    plate(p, 4, 38, 24, 22, (150, 120, 70), (110, 84, 46), (180, 150, 96), rivets=False)
    p.line([(5, 39), (26, 58)], (110, 84, 46)); p.line([(26, 39), (5, 58)], (110, 84, 46))
    p.rect(11, 45, 10, 6, P["yl"]); p.text("!", 15, 45, P["blk"])


def p_console(p):
    p.rect(5, 10, 22, 18, P["st_k"]); p.rect(7, 12, 18, 14, P["scr"])
    p.text("E=mc", 8, 14, P["grn"]); p.text("2", 23, 12, P["grn"]) if False else p.px(24, 13, P["grn"])
    p.rect(8, 21, 10, 1, P["bl"])
    p.rect(14, 28, 4, 6, P["st_d"])
    p.poly([(3, 40), (29, 40), (31, 46), (1, 46)], fill=P["st"], outline=P["st_d"])
    for x, c in [(5, P["red"]), (9, P["grn"]), (13, P["yl"]), (20, P["bl"]), (24, P["bl"])]:
        p.rect(x, 42, 2, 2, c)
    p.rect(3, 46, 26, 14, P["st_d"]); p.rect(3, 46, 26, 1, P["st_l"])


def p_spring(p):
    # top: gauge pressure dial; bottom: big spring on a base
    p.ellipse(9, 8, 14, 14, fill=P["white"], outline=P["st_k"]); p.line([(16, 15), (19, 11)], P["red"])
    for i, y in enumerate(range(38, 56, 3)):
        p.ellipse(8, y, 16, 4, outline=P["st_l"] if i % 2 else P["st"])
    p.rect(6, 35, 20, 3, P["st_d"]); p.rect(5, 56, 22, 4, P["st_d"]); p.rect(5, 56, 22, 1, P["st_l"])


def p_generator(p):
    p.rect(5, 8, 22, 50, P["st_d"]); p.rect(7, 10, 18, 46, P["st"])
    p.rect(10, 14, 12, 26, P["blk"]); p.rect(11, 15, 10, 24, P["bl_m"])
    for y in range(16, 38, 3):
        p.rect(12, y, 8, 1, P["bl"])
    p.rect(13, 25, 6, 4, P["white"])
    p.rect(9, 44, 14, 4, P["yl"]); p.text("!", 15, 43, P["blk"]) if False else None
    p.rect(3, 56, 26, 5, P["st_k"]); p.rect(3, 56, 26, 1, P["st"])


PHYS = dict(
    floors=[p_floor_main, p_grate, p_pad, p_circuit, p_floor_shadow, p_hazard, p_ceil, p_ceil_edge],
    walls=[p_wall, p_wall_var, p_window, p_board, None, p_door, p_warning_wall, p_gauge_wall],
    props=[p_tesla, p_atom, p_magnet, p_pendulum, p_crate, p_console, p_spring, p_generator],
    outline=P["line"],
)

# ================================================================== CHEMISTRY DIMENSION
C = dict(
    tile=(222, 232, 230), tile_l=(244, 250, 248), grout=(168, 184, 182),
    tl=(72, 172, 160), tl_d=(42, 122, 114), tl_l=(120, 210, 196),
    tox=(124, 232, 64), tox_d=(70, 170, 40), tox_l=(200, 255, 140),
    glass=(200, 236, 246), glass_d=(140, 190, 206), purp=(176, 84, 210), purp_l=(220, 150, 245),
    orng=(244, 136, 40), blue=(70, 140, 230), yl=(232, 196, 40), yl_d=(170, 136, 20), red=(210, 60, 50),
    st=(150, 160, 166), st_d=(104, 112, 120), st_l=(196, 204, 210), ceil=(36, 44, 48), ceil_l=(56, 68, 72),
    wood=(150, 110, 70), white=(250, 250, 250), line=(20, 30, 32), blk=(30, 30, 34),
)


def c_floor_main(p): squares(p, C["tile"], C["grout"], C["tile_l"], 16, 70)


def c_floor_var(p):
    squares(p, C["tile"], C["grout"], C["tile_l"], 16, 71)
    p.line([(3, 20), (8, 24), (12, 23), (15, 28)], C["grout"])


def c_hex(p):
    p.rect(0, 0, 32, 32, C["tl_d"])
    import math
    for cy in range(-8, 40, 14):
        for i, cx in enumerate(range(-8, 40, 16)):
            yy = cy + (7 if i % 2 else 0)
            pts = [(cx + int(7 * math.cos(math.radians(a))), yy + int(7 * math.sin(math.radians(a)))) for a in range(0, 360, 60)]
            p.poly(pts, fill=C["tl"], outline=C["tl_l"])
            p.px(cx, yy, C["tl_l"])


def c_puddle(p):
    c_floor_main(p)
    p.ellipse(3, 6, 26, 20, fill=C["tox_d"]); p.ellipse(5, 7, 22, 16, fill=C["tox"])
    p.ellipse(9, 9, 5, 3, fill=C["tox_l"]); p.ellipse(19, 15, 3, 3, outline=C["tox_l"]); p.px(14, 20, C["tox_l"])


def c_lane(p):  # safety walkway
    p.rect(0, 0, 32, 32, (190, 204, 204))
    p.noise(0, 0, 32, 32, [(176, 190, 190)], 0.12, 73)
    for x in (2, 28):
        p.rect(x, 0, 2, 32, C["yl"])
    for y in range(4, 32, 10):
        p.poly([(12, y + 5), (16, y), (20, y + 5), (18, y + 5), (16, y + 3), (14, y + 5)], fill=C["white"])


def c_floor_shadow(p): c_floor_main(p); wall_shadow(p)


def c_drain(p):
    c_floor_main(p)
    p.ellipse(6, 6, 20, 20, fill=C["st_d"]); p.ellipse(8, 8, 16, 16, fill=C["blk"])
    for y in range(10, 23, 3):
        p.rect(9, y, 14, 1, C["st"])


def c_ceil(p):
    p.rect(0, 0, 32, 32, C["ceil"]); p.noise(0, 0, 32, 32, [C["ceil_l"]], 0.05, 72)


def c_ceil_edge(p):
    c_ceil(p); p.rect(0, 27, 32, 4, C["tl_d"]); p.rect(0, 27, 32, 1, C["tl_l"]); p.rect(0, 31, 32, 1, C["line"])


def c_wall(p, seed=0):
    p.rect(0, 0, 32, 64, C["tile"])
    for y in range(0, 40, 8):
        for x in range(0, 32, 8):
            p.rect(x, y, 8, 8, mix(C["tile"], C["tile_l"], random.Random(seed * 100 + x * 7 + y).random() * 0.6))
            p.rect(x, y + 7, 8, 1, C["grout"]); p.rect(x + 7, y, 1, 8, C["grout"])
    p.rect(0, 40, 32, 2, C["tl_l"])
    for y in range(42, 60, 6):
        for x in range(0, 32, 6):
            p.rect(x, y, 6, 6, C["tl"]); p.rect(x, y + 5, 6, 1, C["tl_d"]); p.rect(x + 5, y, 1, 6, C["tl_d"])
    p.rect(0, 60, 32, 4, C["tl_d"]); p.rect(0, 63, 32, 1, C["line"])


def c_wall_var(p):
    c_wall(p, 1)
    p.rect(0, 16, 32, 4, C["st"]); p.rect(0, 16, 32, 1, C["st_l"])  # pipe
    p.rect(20, 20, 4, 18, C["st"]); p.rect(20, 20, 1, 18, C["st_l"])
    p.ellipse(17, 10, 10, 8, fill=C["red"]); p.rect(21, 13, 2, 3, C["white"])


def c_window(p):  # observation window into a bubbling tank
    c_wall(p, 2)
    p.rect(3, 2, 26, 34, C["st_d"]); p.rect(5, 4, 22, 30, C["tox_d"])
    p.rect(5, 4, 22, 8, (40, 70, 60))
    for (x, y, s) in [(9, 26, 4), (18, 20, 3), (13, 14, 2), (22, 28, 2)]:
        p.ellipse(x, y, s, s, outline=C["tox_l"])
    p.rect(5, 12, 22, 1, C["tox_l"]); p.px(7, 6, C["white"]); p.px(8, 5, C["white"])


def c_board(p):  # periodic table
    for x0 in (0, 32):
        sub = Image.new("RGBA", (32, 64)); c_wall(Pen(sub), 3 + x0); p.im.paste(sub, (x0, 0))
    p.rect(2, 2, 60, 34, C["st_d"]); p.rect(3, 3, 58, 32, C["white"])
    layout = ["1000000000000000001", "1100000000001111111", "1100000000001111111",
              "1111111111111111111", "1111111111111111111"]
    cols = [C["red"], C["orng"], C["yl"], C["tox"], C["tl"], C["blue"], C["purp"]]
    for r_, row in enumerate(layout):
        for c_, v in enumerate(row):
            if v == "1":
                col = cols[min(6, c_ // 3)] if c_ < 18 else C["purp_l"]
                p.rect(4 + c_ * 3, 5 + r_ * 4, 2, 3, col)
    for c_ in range(3, 17):
        p.rect(4 + c_ * 3, 27, 2, 2, C["tl_l"]); p.rect(4 + c_ * 3, 30, 2, 2, C["purp_l"])
    p.text("H", 5, 26, C["blk"]) if False else None


def c_door(p):
    c_wall(p, 4)
    p.rect(3, 4, 26, 60, C["st_d"]); p.rect(5, 6, 22, 58, C["st_l"])
    p.rect(9, 10, 14, 12, C["glass"]); p.rect(9, 10, 14, 1, C["white"])
    p.poly([(16, 28), (22, 38), (10, 38)], fill=C["yl"], outline=C["blk"])  # hazard sign
    p.rect(15, 31, 2, 4, C["blk"]); p.px(15, 36, C["blk"]); p.px(16, 36, C["blk"])
    p.rect(22, 44, 3, 6, C["st_d"]); p.rect(5, 6, 1, 58, C["white"])


def c_hazard_wall(p):
    c_wall(p, 5)
    p.poly([(16, 6), (27, 17), (16, 28), (5, 17)], fill=C["white"], outline=C["red"])
    p.poly([(16, 8), (25, 17), (16, 26), (7, 17)], outline=C["red"])
    p.ellipse(13, 12, 7, 7, fill=C["blk"]); p.rect(12, 21, 9, 1, C["blk"])


def c_shelf_wall(p):
    c_wall(p, 6)
    p.rect(2, 22, 28, 3, C["wood"]); p.rect(2, 25, 28, 1, dark(C["wood"]))
    for x, col, h in [(4, C["purp"], 10), (11, C["orng"], 8), (18, C["tox"], 11), (25, C["blue"], 7)]:
        p.rect(x, 22 - h, 4, h, C["glass_d"]); p.rect(x, 22 - h + 3, 4, h - 3, col); p.rect(x + 1, 22 - h - 2, 2, 2, C["wood"])


def flask_round(p, cx, by, r, col, neck=6):
    p.rect(cx - 2, by - 2 * r - neck, 4, neck + 2, C["glass_d"]); p.rect(cx - 1, by - 2 * r - neck, 2, neck + 2, C["glass"])
    p.ellipse(cx - r, by - 2 * r, 2 * r, 2 * r, fill=C["glass"], outline=C["glass_d"])
    p.d.chord([cx - r + 1, by - 2 * r + 1, cx + r - 2, by - 2], 0, 180, fill=rgba(col))
    p.px(cx - r + 3, by - 2 * r + 3, C["white"])


def c_hood(p):  # fume hood (tall)
    p.rect(2, 2, 28, 10, C["st"]); p.rect(2, 2, 28, 1, C["st_l"]); p.rect(12, 0, 8, 3, C["st_d"])
    p.rect(2, 12, 28, 26, C["st_d"]); p.rect(4, 14, 24, 22, (180, 220, 226))
    flask_round(p, 11, 34, 4, C["purp"]); p.rect(19, 24, 3, 10, C["glass"]); p.rect(19, 29, 3, 5, C["orng"])
    p.rect(4, 14, 24, 1, C["white"])
    p.rect(1, 38, 30, 4, C["blk"]); p.rect(2, 42, 28, 20, C["st"]); p.rect(2, 42, 28, 1, C["st_l"])
    p.rect(4, 45, 11, 15, C["st_d"]); p.rect(17, 45, 11, 15, C["st_d"]); p.rect(13, 50, 1, 4, C["st_l"]); p.rect(18, 50, 1, 4, C["st_l"])


def c_cylinder(p):
    p.rect(10, 8, 12, 52, C["blue"]); p.rect(11, 8, 2, 52, (130, 180, 245)); p.rect(19, 8, 3, 52, (40, 90, 170))
    p.ellipse(10, 4, 12, 8, fill=C["blue"]); p.rect(14, 0, 4, 5, C["st"]); p.rect(12, 1, 8, 2, C["st_d"])
    p.rect(10, 30, 12, 6, C["white"]); p.text("O", 12, 30, C["blk"]); p.text("2", 16, 31, C["blk"]) if False else None
    p.rect(8, 58, 16, 4, C["st_d"])


def c_flask(p):
    # top: hazard-yellow wall sign; bottom: bubbling round flask on a burner
    p.rect(9, 8, 14, 14, C["yl"]); p.frame(9, 8, 14, 14, C["blk"]); p.text("!", 15, 11, C["blk"])
    flask_round(p, 16, 54, 7, C["tox"])
    p.rect(12, 54, 8, 3, C["st_d"]); p.rect(14, 57, 4, 4, C["st"]); p.rect(10, 60, 12, 2, C["st_d"])
    for (x, y) in [(15, 34), (17, 30), (14, 27)]:
        p.px(x, y, C["tox_l"])


def c_still(p):  # distillation apparatus
    p.rect(4, 6, 2, 54, C["st_d"]); p.rect(2, 58, 22, 3, C["st_d"])
    flask_round(p, 10, 54, 5, C["purp"], neck=4)
    p.line([(10, 40), (12, 36), (26, 46)], C["glass_d"]); p.line([(10, 39), (12, 35), (26, 45)], C["glass"])
    p.rect(22, 48, 7, 10, C["glass"]); p.rect(22, 53, 7, 5, C["purp_l"]); p.frame(22, 48, 7, 10, C["glass_d"])
    p.rect(4, 22, 9, 2, C["st"]); p.ellipse(9, 8, 6, 14, fill=C["glass"], outline=C["glass_d"])
    p.rect(10, 14, 4, 7, C["tl_l"])


def c_barrel(p):
    # top: jar shelf strip; bottom: toxic barrel
    p.rect(2, 20, 28, 2, C["wood"])
    for x, col in [(4, C["tox"]), (10, C["purp"]), (16, C["orng"]), (22, C["blue"])]:
        p.rect(x, 12, 5, 8, C["glass"]); p.rect(x, 15, 5, 5, col); p.rect(x, 11, 5, 1, C["wood"])
    p.rect(7, 36, 18, 25, C["yl"]); p.rect(7, 36, 3, 25, (250, 220, 90)); p.rect(21, 36, 4, 25, C["yl_d"])
    for y in (40, 56):
        p.rect(7, y, 18, 2, C["yl_d"])
    p.ellipse(7, 33, 18, 6, fill=(250, 220, 90)); p.ellipse(13, 34, 6, 3, fill=C["tox"])
    p.rect(12, 45, 8, 7, C["blk"]); p.rect(14, 47, 4, 3, C["tox"])


def c_microscope(p):
    p.rect(8, 56, 18, 5, C["st_d"]); p.rect(8, 56, 18, 1, C["st_l"])
    p.d.arc([10, 30, 30, 56], 270, 90, fill=rgba(C["st"]), width=3)
    p.rect(9, 44, 14, 3, C["blk"]); p.rect(13, 43, 6, 1, C["glass"])
    p.line([(18, 14), (14, 40)], C["blk"]); p.line([(19, 14), (15, 40)], C["st_d"]); p.line([(20, 14), (16, 40)], C["blk"])
    p.rect(16, 10, 6, 5, C["st_d"]); p.rect(13, 40, 4, 4, C["st"])


def c_beakers(p):
    # top: first-aid box on the wall; bottom: beaker cluster
    p.rect(8, 6, 16, 16, C["white"]); p.frame(8, 6, 16, 16, C["st_d"]); p.rect(14, 9, 4, 10, C["red"]); p.rect(11, 12, 10, 4, C["red"])
    for (x, w, h, col) in [(4, 8, 14, C["blue"]), (13, 7, 18, C["orng"]), (21, 7, 11, C["purp"])]:
        p.rect(x, 60 - h, w, h, C["glass"]); p.rect(x, 60 - h + h // 3, w, h - h // 3, col)
        p.frame(x, 60 - h, w, h, C["glass_d"]); p.px(x + 1, 60 - h + 1, C["white"])
    p.rect(3, 60, 26, 2, C["st_d"])


def c_tank(p):
    p.rect(5, 2, 22, 4, C["st"]); p.rect(5, 2, 22, 1, C["st_l"])
    p.rect(6, 6, 20, 48, C["glass"]); p.rect(7, 16, 18, 37, C["tox"]); p.rect(7, 16, 18, 1, C["tox_l"])
    r = random.Random(77)
    for _ in range(9):
        s = r.choice([2, 3, 4]); p.ellipse(r.randint(8, 21), r.randint(18, 48), s, s, outline=C["tox_l"])
    p.rect(7, 6, 2, 47, C["white"])
    p.frame(6, 6, 20, 48, C["glass_d"]); p.rect(4, 54, 24, 7, C["st_d"]); p.rect(4, 54, 24, 1, C["st_l"])
    p.rect(9, 56, 3, 2, C["tox"]); p.rect(14, 56, 3, 2, C["red"])


CHEM = dict(
    floors=[c_floor_main, c_floor_var, c_hex, c_lane, c_floor_shadow, c_puddle, c_ceil, c_ceil_edge],
    walls=[c_wall, c_wall_var, c_window, c_board, None, c_door, c_hazard_wall, c_shelf_wall],
    props=[c_hood, c_cylinder, c_flask, c_still, c_barrel, c_microscope, c_beakers, c_tank],
    outline=C["line"],
)

THEMES = {"university": UNI, "math": MATH, "physics": PHYS, "chemistry": CHEM}


# ------------------------------------------------------------------ assembly
def build(theme):
    sheet = Image.new("RGBA", (COLS * TS, ROWS * TS), (0, 0, 0, 0))
    for i, fn in enumerate(theme["floors"]):
        if i == 0:
            sheet.paste(tile(fn), (0, 5 * TS))  # main floor lives at (0, 5); tile 0 stays empty
        else:
            sheet.paste(tile(fn), (i * TS, 0))
    i = 0
    while i < COLS:
        fn = theme["walls"][i]
        if fn is None:
            i += 1
            continue
        nxt = theme["walls"][i + 1] if i + 1 < COLS else 0
        w = 2 * TS if nxt is None else TS
        sheet.paste(tile(fn, w, 2 * TS), (i * TS, TS))
        i += 2 if nxt is None else 1
    for i, fn in enumerate(theme["props"]):
        im = tile(fn, TS, 2 * TS)
        Pen(im).outline(rgba(theme["outline"]))
        sheet.paste(im, (i * TS, 3 * TS), im)
    return sheet


def t(sheet, c, r):
    return sheet.crop((c * TS, r * TS, (c + 1) * TS, (r + 1) * TS))


def room(sheet, hero=None):
    """20x15 sample room built only from this tileset's tiles."""
    R = Image.new("RGBA", (20 * TS, 15 * TS))
    put = lambda c, r, x, y: R.paste(t(sheet, c, r), (x * TS, y * TS), t(sheet, c, r))
    for x in range(20):
        put(6, 0, x, 0); put(7, 0, x, 1)
    wall_cols = [0, 2, 0, 1, 0, 3, 4, 0, 6, 0, 5, 0, 7, 0, 2, 0, 1, 0, 2, 0]
    for x, wc in enumerate(wall_cols):
        put(wc, 1, x, 2); put(wc, 2, x, 3)
    for y in range(4, 15):
        for x in range(20):
            if y == 4:
                put(4, 0, x, y)
            elif (x * 7 + y * 3) % 5 == 0:
                put(1, 0, x, y)
            else:
                put(0, 5, x, y)
    for y in range(5, 15):
        put(3, 0, 10, y)
    put(5, 0, 10, 4); put(2, 0, 4, 9); put(2, 0, 15, 11)
    for (pc, x, y) in [(0, 1, 4), (1, 18, 4), (2, 3, 6), (3, 6, 6), (4, 14, 6), (5, 16, 9), (6, 2, 11), (7, 17, 12)]:
        put(pc, 3, x, y); put(pc, 4, x, y + 1)
    if hero is not None:
        R.paste(hero, (10 * TS, 10 * TS + TS - hero.height + 8), hero)
    return R


if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    hero_path = os.path.join(HERE, "frames", "young_man_0.png")
    hero = Image.open(hero_path).convert("RGBA") if os.path.exists(hero_path) else None
    for name, th in THEMES.items():
        sheet = build(th)
        sheet.save(os.path.join(OUT, f"{name}.png"))
        pv = Image.new("RGBA", sheet.size, (255, 0, 255, 255)); pv.alpha_composite(sheet)
        pv = pv.resize((sheet.width * 3, sheet.height * 3), Image.NEAREST)
        d = ImageDraw.Draw(pv)
        for x in range(0, pv.width, TS * 3):
            d.line([(x, 0), (x, pv.height)], fill=(255, 255, 255, 120))
        for y in range(0, pv.height, TS * 3):
            d.line([(0, y), (pv.width, y)], fill=(255, 255, 255, 120))
        pv.save(os.path.join(OUT, f"{name}_preview.png"))
        room(sheet, hero).save(os.path.join(OUT, f"{name}_room.png"))
        print(name, sheet.size)
