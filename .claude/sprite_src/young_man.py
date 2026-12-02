"""Hand-drawn 32x56 sprite in 8 directions: young hero, slim athletic build, short messy hair,
round glasses, serious determined face.

Views drawn here: s (front), se (3/4 front), e (side), ne (3/4 back), n (back).
w, sw, nw are mirror images of e, se, ne.

Parts are filled as flat shapes in z-order, then shaded (light from upper-left),
separated by contour lines, detailed by hand and finally given a selective outline.
Front/back views animate by lifting feet; the side view uses jointed legs and arms
(hip/knee, shoulder/elbow), and its body height follows the feet on the ground.

Run: python young_man.py  ->  frames/*.png plus previews next to this file.
"""
import math
import os
from PIL import Image, ImageDraw, ImageOps

W, H = 32, 56

# palette per material: base, shadow, highlight, line
MAT = {
    "skin":   ((238, 192, 154), (208, 148, 112), (250, 214, 184), (140, 84, 60)),
    "hair":   ((70, 46, 30),    (48, 31, 20),    (104, 70, 45),   (26, 16, 10)),
    "tee":    ((64, 70, 88),    (46, 51, 66),    (94, 102, 124),  (24, 26, 36)),
    "jeans":  ((58, 76, 112),   (42, 56, 86),    (82, 104, 144),  (22, 28, 44)),
    "shoe":   ((92, 58, 36),    (66, 41, 25),    (124, 84, 54),   (34, 20, 12)),
}
# far-side limbs in the side view: one step darker
for _k in list(MAT):
    b, s, h, l = MAT[_k]
    MAT[_k + "_f"] = (s, tuple(int(v * 0.8) for v in s), b, l)

FRAME = (40, 36, 40)
IRIS = (58, 124, 74)
EYEW = (244, 244, 244)
LID = (110, 66, 46)
BROW = (40, 26, 16)
MOUTH = (160, 100, 84)

S = MAT["skin"]; Hc = MAT["hair"]; T = MAT["tee"]; J = MAT["jeans"]; SH = MAT["shoe"]


def mirror(pts):
    return [(W - 1 - x, y) for x, y in pts]


def off(pts, dx=0, dy=0):
    return [(x + dx, y + dy) for x, y in pts]


class Fig:
    """One frame: parts in z-order -> shading -> contours -> details -> outline."""

    def __init__(self):
        self.parts = {}
        self.part = [[None] * W for _ in range(H)]
        self.img = None

    def _mask(self, name, mat, z, rim, hl):
        self.parts[name] = (mat, z, rim, hl)
        m = Image.new("1", (W, H), 0)
        return m, ImageDraw.Draw(m)

    def _apply(self, m, name):
        for y in range(H):
            for x in range(W):
                if m.getpixel((x, y)):
                    self.part[y][x] = name

    def shape(self, name, mat, z, pts, rim=1, hl=True):
        m, d = self._mask(name, mat, z, rim, hl)
        d.polygon(pts, fill=1, outline=1)
        self._apply(m, name)

    def limb(self, name, mat, z, pts, widths, rim=1, hl=True):
        """Thick jointed line through pts (one width per segment), rounded joints."""
        m, d = self._mask(name, mat, z, rim, hl)
        for (p0, p1), w in zip(zip(pts, pts[1:]), widths):
            dx, dy = p1[0] - p0[0], p1[1] - p0[1]
            ln = math.hypot(dx, dy) or 1
            nx, ny = -dy / ln * w / 2, dx / ln * w / 2
            d.polygon([(p0[0] + nx, p0[1] + ny), (p1[0] + nx, p1[1] + ny),
                       (p1[0] - nx, p1[1] - ny), (p0[0] - nx, p0[1] - ny)], fill=1, outline=1)
            for (cx, cy) in (p0, p1):
                r = w / 2 - 0.3
                d.ellipse([cx - r, cy - r, cx + r, cy + r], fill=1)
        self._apply(m, name)

    def blob(self, name, mat, z, cx, cy, r, rim=1, hl=True):
        m, d = self._mask(name, mat, z, rim, hl)
        d.ellipse([cx - r, cy - r, cx + r, cy + r], fill=1)
        self._apply(m, name)

    def cell(self, x, y, name):
        if 0 <= x < W and 0 <= y < H:
            self.part[y][x] = name

    def z(self, p):
        return self.parts[p][1] if p else -1

    def at(self, x, y):
        return self.part[y][x] if 0 <= x < W and 0 <= y < H else None

    def shade(self):
        at, z, parts = self.at, self.z, self.parts
        img = [[None] * W for _ in range(H)]
        for y in range(H):
            for x in range(W):
                p = self.part[y][x]
                if not p:
                    continue
                mat, zz, rim, hl = parts[p]
                base, sh, hi, _ = MAT[mat]
                c = base
                if hl and at(x - 1, y) != p:
                    c = hi
                if rim and any(at(x + k, y) != p for k in range(1, rim + 1)):
                    c = sh
                above = at(x, y - 1)
                if above and above != p and z(above) > zz:  # cast shadow under front parts
                    c = sh
                img[y][x] = c
        # contour lines: back part gets a line where a front part touches it
        for y in range(H):
            for x in range(W):
                p = self.part[y][x]
                if not p:
                    continue
                for ddx, ddy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                    q = at(x + ddx, y + ddy)
                    if q and q != p and z(q) > z(p) and (
                            parts[q][0] != parts[p][0] or p.startswith(("leg", "shoe", "arm"))):
                        img[y][x] = MAT[parts[p][0]][3]
                        break
        self.img = img

    def px(self, x, y, c):
        if 0 <= x < W and 0 <= y < H:
            self.img[y][x] = c

    def finish(self):
        out = [row[:] for row in self.img]
        for y in range(H):
            for x in range(W):
                if self.part[y][x]:
                    continue
                for ddx, ddy in ((0, 1), (1, 0), (-1, 0), (0, -1)):
                    q = self.at(x + ddx, y + ddy)
                    if q:
                        out[y][x] = tuple(int(v * 0.85) for v in MAT[self.parts[q][0]][3])
                        break
        im = Image.new("RGBA", (W, H), (0, 0, 0, 0))
        for y in range(H):
            for x in range(W):
                if out[y][x]:
                    im.putpixel((x, y), out[y][x] + (255,))
        return im


# =====================================================================
#  Front / back / three-quarter views (s, se, n, ne)
# =====================================================================
def render(view="s", dy=0, blink=False, liftL=0, liftR=0, armL=0, armR=0):
    """dy: upper-body bob (px down, may be -1). liftL/R: foot raise. armL/R: forward swing (forearm rises)."""
    back = view in ("n", "ne")
    quarter = view in ("se", "ne")
    f = Fig()
    sh = f.shape

    # three-quarter views: the stepping foot / swinging hand also move toward the facing side
    sdxL = 1 if (quarter and liftL) else 0
    sdxR = 1 if (quarter and liftR) else 0
    adxL = 1 if (quarter and armL) else 0
    adxR = 1 if (quarter and armR) else 0
    hdx = 1 if quarter else 0  # the head turns toward the facing side

    def arm_pts(pts, a, adx):  # forearm and hand rise when the arm swings forward
        return [(x + (adx if y >= 24 else 0), y - a if y >= 24 else y) for x, y in pts]

    def leg_pts(pts, l, sdx):
        return [(x + sdx, y - l) if y >= 48 else (x, y) for x, y in pts]

    # ---------------- shapes (back to front) ----------------
    sh("neck", "skin", 2, off([(13, 12), (18, 12), (18, 16), (13, 16)], dy=dy), rim=1, hl=False)
    legL = [(10, 30), (16, 30), (16, 34), (14, 37), (14, 48), (11, 48), (10, 38)]
    sh("legL", "jeans", 3, leg_pts(legL, liftL, sdxL), rim=1)
    sh("legR", "jeans", 3.1, leg_pts(mirror(legL), liftR, sdxR), rim=1)
    shoeL = [(10, 48), (14, 48), (14, 52), (9, 52), (9, 50)]
    sh("shoeL", "shoe", 4, off(shoeL, dx=sdxL, dy=-liftL))
    sh("shoeR", "shoe", 4.1, off(mirror(shoeL), dx=sdxR, dy=-liftR), rim=1)
    sh("torso", "tee", 5, off([(8, 17), (10, 15), (21, 15), (23, 17), (22, 20), (21, 23), (20, 27), (21, 30),
                               (10, 30), (11, 27), (10, 23), (9, 20)], dy=dy), rim=2)
    arm = [(6, 17), (8, 17), (8, 22), (7, 24), (7, 29), (8, 31), (7, 32), (5, 32), (4, 31), (5, 29), (5, 24),
           (4, 22), (5, 19)]
    sh("armL", "skin", 6, off(arm_pts(arm, armL, adxL), dy=dy), rim=1)
    sh("armR", "skin", 6.1, off(arm_pts(mirror(arm), armR, adxR), dy=dy), rim=1)
    sleeve = [(6, 15), (9, 15), (10, 17), (9, 20), (5, 20), (4, 18)]
    sh("sleeveL", "tee", 7, off(sleeve, dy=dy), rim=1)
    sh("sleeveR", "tee", 7.1, off(mirror(sleeve), dy=dy), rim=1, hl=False)
    if view != "ne":  # turned right: the left ear hides behind the head
        sh("earL", "skin", 8, off([(10, 7), (10, 10)], dx=hdx, dy=dy), rim=0)
    if view != "se":  # turned right: the right ear hides behind the face
        sh("earR", "skin", 8.1, off([(21, 7), (21, 10)], dx=hdx, dy=dy), rim=0)
    face = [(11, 4), (20, 4), (20, 10), (19, 12), (18, 13), (13, 13), (12, 12), (11, 10)]
    if quarter:
        face = [(11, 4), (21, 4), (21, 10), (20, 12), (19, 13), (14, 13), (12, 12), (11, 10)]
    sh("face", "skin", 9, off(face, dx=hdx, dy=dy), rim=1)
    # short messy hair: crown + sides that stop above the ears
    sh("hair", "hair", 10, off([(9, 7), (9, 4), (10, 2), (13, 1), (18, 1), (21, 2), (22, 4), (22, 7), (21, 7),
                                (21, 3), (10, 3), (10, 7)], dx=hdx, dy=dy), rim=1)
    if back:  # back of the head: hair covers it, ears stay visible
        nape = [(9, 6), (9, 4), (10, 2), (13, 1), (18, 1), (21, 2), (22, 4), (22, 6), (20, 7), (20, 11), (18, 12),
                (13, 12), (11, 11), (11, 7)]
        if view == "ne":  # a sliver of cheek shows on the right
            nape = [(9, 7), (9, 4), (10, 2), (13, 1), (18, 1), (21, 2), (22, 4), (21, 6), (19, 7), (19, 11),
                    (17, 12), (13, 12), (11, 11), (10, 9)]
        sh("hair", "hair", 10, off(nape, dx=hdx, dy=dy), rim=1)
    else:
        bang_bottom = {11: 4, 12: 3, 13: 4, 14: 3, 15: 4, 16: 3, 17: 4, 18: 3, 19: 4, 20: 4}
        bdx = 2 * hdx  # head turn + fringe swept toward the facing side
        for x, yb in bang_bottom.items():
            for y in range(3, yb + 1):
                f.cell(x + bdx, y + dy, "hair")
    for x, y in [(11, 1), (14, 0), (15, 0), (18, 0), (20, 1)]:  # spiky tufts
        if 0 <= y + dy:
            f.cell(x + hdx, y + dy, "hair")

    f.shade()
    px = f.px

    def U(x, y, c):  # upper-body pixel, follows the bob
        px(x, y + dy, c)

    def Hd(x, y, c):  # head pixel, follows the bob and the head turn
        px(x + hdx, y + dy, c)

    # ---------------- hand details ----------------
    for x, y in [(11, 2), (12, 2), (13, 2), (10, 3), (12, 1)]:
        Hd(x, y, Hc[2])
    for x, y in [(15, 2), (16, 3), (18, 2), (19, 3), (14, 3), (10, 6), (21, 6)]:
        Hd(x, y, Hc[1])

    if view == "s":
        # determined brows: thick, inner ends pulled down
        for x, y in [(11, 5), (12, 5), (13, 5), (14, 6), (20, 5), (19, 5), (18, 5), (17, 6)]:
            U(x, y, BROW)
        # glasses: two round 4x4 lenses + bridge, eyes slightly narrowed
        for ox in (11, 17):
            for x in (ox + 1, ox + 2):
                U(x, 7, FRAME)
                U(x, 10, FRAME)
            for y in (8, 9):
                U(ox, y, FRAME)
                U(ox + 3, y, FRAME)
            for x in (ox + 1, ox + 2):
                U(x, 8, LID if not blink else S[1])
                if blink:
                    U(x, 9, LID)
        if not blink:
            U(12, 9, EYEW); U(13, 9, IRIS)
            U(18, 9, IRIS); U(19, 9, EYEW)
        U(15, 8, FRAME); U(16, 8, FRAME)
        U(10, 8, FRAME); U(21, 8, FRAME)  # temple arms over the ears
        # nose, firm straight mouth
        U(16, 10, S[1]); U(16, 11, S[1]); U(15, 11, S[1])
        for x in (14, 15, 16, 17):
            U(x, 12, MOUTH)

    elif view == "se":
        for x, y in [(12, 5), (13, 5), (14, 5), (15, 6), (18, 6), (19, 5), (20, 5)]:
            Hd(x, y, BROW)
        # near lens full size, far lens foreshortened
        for x in (13, 14):
            Hd(x, 7, FRAME); Hd(x, 10, FRAME)
        for y in (8, 9):
            Hd(12, y, FRAME); Hd(15, y, FRAME); Hd(18, y, FRAME); Hd(20, y, FRAME)
        Hd(19, 7, FRAME); Hd(19, 10, FRAME)
        Hd(16, 8, FRAME); Hd(17, 8, FRAME); Hd(11, 8, FRAME)
        if blink:
            for x in (13, 14, 19):
                Hd(x, 8, S[1]); Hd(x, 9, LID)
        else:
            Hd(13, 8, LID); Hd(14, 8, LID); Hd(19, 8, LID)
            Hd(13, 9, EYEW); Hd(14, 9, IRIS); Hd(19, 9, IRIS)
        Hd(18, 10, S[1]); Hd(18, 11, S[1]); Hd(17, 11, S[1])
        for x in (16, 17, 18):
            Hd(x, 12, MOUTH)

    elif view == "n":
        Hd(10, 7, FRAME); Hd(21, 7, FRAME)  # glasses arms resting on the ears
        for x, y in [(13, 4), (14, 6), (16, 4), (17, 6), (19, 4), (15, 9), (18, 9), (12, 8), (13, 10)]:
            Hd(x, y, Hc[1])
        for x, y in [(11, 4), (11, 5), (12, 6)]:
            Hd(x, y, Hc[2])

    elif view == "ne":
        Hd(20, 8, FRAME)  # glasses arm running to the right ear
        for x, y in [(13, 4), (14, 6), (16, 4), (17, 7), (12, 8), (15, 9), (13, 10)]:
            Hd(x, y, Hc[1])
        for x, y in [(11, 4), (11, 5), (12, 6)]:
            Hd(x, y, Hc[2])

    if not back:
        # tee: crew neck, chest and ab definition
        for x in range(13, 19):
            if f.part[15 + dy][x] == "torso":
                U(x, 15, T[2])
        for x, y in [(11, 17), (12, 17), (11, 18), (10, 18)]:
            U(x, y, T[2])
        for x in list(range(11, 15)) + list(range(17, 21)):
            U(x, 21, T[1])
        for y in (17, 18, 19, 20, 23, 25):
            U(15, y, T[1])
        U(13, 24, T[1]); U(17, 24, T[1])
    else:
        # tee from behind: collar, shoulder blades, spine
        for x in range(13, 19):
            if f.part[15 + dy][x] == "torso":
                U(x, 15, T[2])
        for x, y in [(11, 17), (12, 17), (11, 18)]:
            U(x, y, T[2])
        for x, y in [(12, 20), (13, 21), (19, 20), (18, 21)]:
            U(x, y, T[1])
        for y in (18, 20, 22, 24):
            U(15, y, T[1])
    for x in range(11, 21):
        if f.part[29 + dy][x] == "torso":
            U(x, 29, T[1])

    # arms: bicep sheen, knuckles (follow the swing)
    U(5, 21, S[2]); U(5, 22, S[2])
    U(26, 21, S[1])
    if not back:
        U(5 + adxL, 31 - armL, S[1]); U(6 + adxL, 31 - armL, S[1])
        U(25 + adxR, 31 - armR, S[1]); U(26 + adxR, 31 - armR, S[1])

    if not back:
        # jeans: fly, pockets
        for y in (31, 32, 33):
            if f.part[y][15] in ("legL", "legR"):
                px(15, y, J[1])
        for x, y in [(11, 32), (12, 33), (20, 32), (19, 33)]:
            if f.part[y][x] in ("legL", "legR"):
                px(x, y, J[1])
    else:
        # back pockets and centre seam
        for x0 in (11, 18):
            for x in range(x0, x0 + 3):
                if f.part[33][x] in ("legL", "legR"):
                    px(x, 33, J[1])
            px(x0, 34, J[1]); px(x0 + 2, 34, J[1])
        for y in (31, 32, 33, 34):
            if f.part[y][15] in ("legL", "legR"):
                px(15, y, J[1])
    for y in (40, 41, 42):  # knees / backs of the knees
        px(12 + sdxL, y - liftL // 2, J[2])
        px(18 + sdxR, y - liftR // 2, J[2])

    # shoes: laces (front) or heels (back), sole
    if not back:
        px(11 + sdxL, 49 - liftL, SH[2]); px(12 + sdxL, 49 - liftL, SH[2])
        px(19 + sdxR, 49 - liftR, SH[2]); px(20 + sdxR, 49 - liftR, SH[2])
    else:
        px(10 + sdxL, 50 - liftL, SH[2]); px(19 + sdxR, 50 - liftR, SH[2])
    for x in range(W):
        for l, side in ((liftL, "shoeL"), (liftR, "shoeR")):
            if f.part[52 - l][x] == side:
                px(x, 52 - l, SH[3])

    return f.finish()


# =====================================================================
#  Side view (e): jointed limbs
# =====================================================================
THIGH, SHIN = 9, 9
UPPER, FORE = 7, 6


def joint_chain(x, y, a, bend, l1, l2):
    """Two-bone chain from (x, y); angles in degrees, 0 = straight down, + = toward the facing side."""
    r1 = math.radians(a)
    kx, ky = x + l1 * math.sin(r1), y + l1 * math.cos(r1)
    r2 = math.radians(a + bend)
    return [(x, y), (kx, ky), (kx + l2 * math.sin(r2), ky + l2 * math.cos(r2))]


def render_side(p=0.0, walk=False, dy=0, blink=False, run=False):
    """Facing right. p = walk phase 0..1. dy = breathing bob for the upper body (idle).
    run: longer stride, higher knees, pumping arms (bent elbows), body leaning forward."""
    f = Fig()
    tau = 2 * math.pi
    amp, knee, swing = (38, -85, -50) if run else (26, -50, -32)
    elbow = 80 if run else 18                             # running arms are bent
    lx = 1 if run else 0                                  # running: upper body leans forward
    if walk:
        aN = amp * math.sin(tau * p)
        bN = knee * max(0.0, math.cos(tau * p))           # swinging leg bends its knee
        aF = amp * math.sin(tau * (p + 0.5))
        bF = knee * max(0.0, math.cos(tau * (p + 0.5)))
        armN = swing * math.sin(tau * p)                  # arms swing opposite to the legs
        armF = -armN
    else:
        aN, bN, aF, bF = 6, -6, -5, -3
        armN, armF = 5, -5

    legN = joint_chain(16.5, 30.5, aN, bN, THIGH, SHIN)
    legF = joint_chain(15.0, 30.5, aF, bF, THIGH, SHIN)
    oy = round(52 - (max(legN[2][1], legF[2][1]) + 3))    # lowest foot stands on the ground
    legN = off(legN, dy=oy)
    legF = off(legF, dy=oy)
    u = oy + dy                                           # upper body offset

    def shoe(ax, ay):
        return [(ax - 2.5, ay - 0.5), (ax + 1.5, ay - 0.5), (ax + 5, ay + 1.5), (ax + 5, ay + 3), (ax - 2.5, ay + 3)]

    def arm(sx, sy, a):
        return joint_chain(sx + lx, sy + u, a, elbow, UPPER, FORE)

    armFp = arm(15.0, 17, armF)
    armNp = arm(16.5, 17, armN)

    # far side (darker), then body, then near side
    f.limb("armF", "skin_f", 1, armFp, [3.5, 3])
    f.blob("handF", "skin_f", 1.1, armFp[2][0] + 0.5, armFp[2][1] + 1, 1.8)
    f.limb("sleeveF", "tee_f", 1.2, [armFp[0], (armFp[0][0] + (armFp[1][0] - armFp[0][0]) * 0.5,
                                                 armFp[0][1] + (armFp[1][1] - armFp[0][1]) * 0.5)], [5])
    f.limb("legF", "jeans_f", 2, legF, [5, 4])
    f.shape("shoeF", "shoe_f", 2.5, shoe(*legF[2]))
    f.shape("neck", "skin", 3, off([(14, 12), (18, 12), (18, 16), (14, 16)], dx=lx, dy=u), rim=1, hl=False)
    f.limb("legN", "jeans", 4, legN, [5, 4])
    f.shape("shoeN", "shoe", 4.5, shoe(*legN[2]), rim=1)
    f.shape("torso", "tee", 5, off([(11, 17), (13, 15), (19, 15), (21, 17), (21, 22), (20, 26), (20, 30), (12, 30),
                                    (12, 26), (11, 21)], dx=lx, dy=u), rim=2)
    f.limb("armN", "skin", 7, armNp, [3.5, 3])
    f.blob("handN", "skin", 7.1, armNp[2][0] + 0.5, armNp[2][1] + 1, 1.8)
    f.limb("sleeveN", "tee", 7.5, [armNp[0], (armNp[0][0] + (armNp[1][0] - armNp[0][0]) * 0.55,
                                              armNp[0][1] + (armNp[1][1] - armNp[0][1]) * 0.55)], [5.5])
    # head in profile: nose bump at the front, square jaw
    f.shape("face", "skin", 9, off([(13, 3), (19, 3), (20, 5), (20, 8), (21, 9), (21, 10), (20, 11), (20, 12),
                                    (19, 13), (16, 13), (14, 12), (13, 10), (12, 7), (12, 4)], dx=lx, dy=u), rim=0, hl=False)
    f.shape("hair", "hair", 10, off([(21, 4), (20, 2), (17, 1), (13, 1), (11, 3), (10, 5), (10, 9), (11, 11),
                                     (13, 12), (14, 10), (14, 7), (16, 6), (17, 5), (19, 5), (20, 4)], dx=lx, dy=u), rim=1)
    for x, y in [(12, 0), (15, 0), (18, 0)]:  # spiky tufts
        if y + u >= 0:
            f.cell(x + lx, y + u, "hair")
    for x in (14, 15):  # ear
        for y in (7, 8, 9):
            f.cell(x + lx, y + u, "face")

    f.shade()
    px = f.px

    def U(x, y, c):
        px(x + lx, y + u, c)

    # hair sheen and strands
    for x, y in [(13, 2), (14, 2), (12, 3), (11, 4), (15, 1)]:
        U(x, y, Hc[2])
    for x, y in [(16, 2), (17, 3), (13, 5), (12, 7), (18, 3), (11, 9), (12, 10)]:
        U(x, y, Hc[1])
    # ear, face shading
    U(14, 8, S[1]); U(15, 9, S[1])
    for x in (15, 16, 17):
        U(x, 12, S[1])
    U(21, 10, S[1])  # under the nose
    # brow, glasses (lens seen from the side + arm to the ear), eye
    for x in (18, 19, 20):
        U(x, 6, BROW)
    for x, y in [(19, 7), (20, 7), (21, 8), (19, 10), (20, 10), (18, 8), (18, 9)]:
        U(x, y, FRAME)
    for x in (15, 16, 17):
        U(x, 8, FRAME)
    if blink:
        U(19, 8, S[0]); U(20, 8, S[0]); U(19, 9, LID); U(20, 9, LID)
    else:
        U(19, 8, LID); U(20, 8, LID); U(19, 9, EYEW); U(20, 9, IRIS)
    U(19, 12, MOUTH); U(20, 12, MOUTH)
    # tee: collar, chest line, hem
    for x in (17, 18, 19):
        U(x, 15, T[2])
    U(20, 19, T[1]); U(20, 20, T[1])
    for x in range(13, 20):
        if f.at(x + lx, 29 + u) == "torso":
            U(x, 29, T[1])
    # shoes: lace highlight and sole
    for (ax, ay), part in ((legN[2], "shoeN"), (legF[2], "shoeF")):
        if part == "shoeN":
            px(int(ax) + 1, int(ay), SH[2])
        sole = int(ay + 3)
        for x in range(W):
            if f.at(x, sole) == part:
                px(x, sole, SH[3] if part == "shoeN" else MAT["shoe_f"][3])
    return f.finish()


# ---------------- animations ----------------
IDLE_BOB = [0, -1, -1, 0, 1, 1]          # breathing (6 frames), blink on frame 4
WALK_FRONT = [dict(dy=1), dict(liftL=2, armR=2), dict(dy=-1, liftL=4, armR=4),
              dict(dy=1), dict(liftR=2, armL=2), dict(dy=-1, liftR=4, armL=4)]
# running: knees much higher, fists pumped up to the chest, bigger bounce
RUN_FRONT = [dict(dy=1), dict(liftL=4, armR=4), dict(dy=-1, liftL=7, armR=7),
             dict(dy=1), dict(liftR=4, armL=4), dict(dy=-1, liftR=7, armL=7)]


def frames_for(view, anim):
    if view == "e":
        if anim == "idle":
            return [render_side(dy=d, blink=(i == 4)) for i, d in enumerate(IDLE_BOB)]
        return [render_side(p=i / 6, walk=True, run=(anim == "run")) for i in range(6)]
    if anim == "idle":
        return [render(view, dy=d, blink=(i == 4)) for i, d in enumerate(IDLE_BOB)]
    return [render(view, **pose) for pose in (RUN_FRONT if anim == "run" else WALK_FRONT)]


DIRS = ["s", "se", "e", "ne", "n", "nw", "w", "sw"]
MIRROR = {"w": "e", "sw": "se", "nw": "ne"}
FPS = {"idle": 7, "walk": 10, "run": 14}


def build_all():
    """{(anim, dir): [frames]} for all 8 directions."""
    out = {}
    for anim in ("idle", "walk", "run"):
        for d in ("s", "se", "e", "ne", "n"):
            out[(anim, d)] = frames_for(d, anim)
        for d, src in MIRROR.items():
            out[(anim, d)] = [ImageOps.mirror(im) for im in out[(anim, src)]]
    return out


def preview_bg(im, scale):
    bg = Image.new("RGBA", im.size, (200, 220, 200, 255))
    bg.alpha_composite(im)
    return bg.resize((im.width * scale, im.height * scale), Image.NEAREST)


if __name__ == "__main__":
    here = os.path.dirname(os.path.abspath(__file__))
    fdir = os.path.join(here, "frames")
    os.makedirs(fdir, exist_ok=True)
    for fn in os.listdir(fdir):
        if fn.startswith("young_man"):
            os.remove(os.path.join(fdir, fn))
    for fn in os.listdir(here):
        if fn.startswith("young_man_") and fn.endswith((".png", ".gif")):
            os.remove(os.path.join(here, fn))

    render("s").save(os.path.join(fdir, "young_man_0.png"))  # static pose
    allf = build_all()
    for (anim, d), frames in allf.items():
        for i, im in enumerate(frames):
            im.save(os.path.join(fdir, f"young_man_{anim}_{d}_{i}.png"))
    for anim in ("idle", "walk", "run"):
        sheet = Image.new("RGBA", (W * 6, H * 8), (0, 0, 0, 0))
        for r, d in enumerate(DIRS):
            for c, im in enumerate(allf[(anim, d)]):
                sheet.paste(im, (c * W, r * H))
        preview_bg(sheet, 4).save(os.path.join(here, f"young_man_{anim}_8dir_preview.png"))
        # GIF: each direction plays two cycles, turning clockwise
        g = []
        for d in DIRS:
            for _ in range(2):
                g += [preview_bg(im, 6).convert("P", palette=Image.ADAPTIVE) for im in allf[(anim, d)]]
        g[0].save(os.path.join(here, f"young_man_{anim}_8dir.gif"), save_all=True, append_images=g[1:],
                  duration=int(1000 / FPS[anim]), loop=0, disposal=2)
    print("ok:", len(allf), "animations x 6 frames")
