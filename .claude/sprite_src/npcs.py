"""Hand-drawn NPC sprites for the dialogue system (same technique as young_man.py).

spr_npc_professor  32x56, front view, idle (breathing + blink), origin bottom-centre.
                   PROF. LEMMA: an old professor - grey side hair and beard, square glasses,
                   white lab coat over a maroon vest and tie.
spr_sign           24x26 wooden signpost (one frame), origin bottom-centre.

Run:  python -I npcs.py             -> frames/*.png and npcs_preview.png
      python -I npcs.py --register  -> also adds / replaces both sprites in the project
"""
import os
import subprocess
import sys

from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import young_man as ym  # noqa: E402  (Fig, MAT, mirror, off)

W, H = ym.W, ym.H
MAT = ym.MAT
MAT.update({
    "coat":     ((232, 236, 240), (188, 196, 208), (252, 253, 255), (96, 104, 122)),
    "vest":     ((124, 46, 52),   (92, 32, 38),    (156, 68, 72),   (46, 16, 20)),
    "shirt":    ((206, 222, 238), (170, 190, 214), (230, 240, 250), (90, 104, 128)),
    "trousers": ((72, 68, 76),    (54, 50, 58),    (96, 92, 102),   (28, 26, 32)),
    "grey":     ((192, 192, 200), (150, 150, 162), (226, 226, 234), (92, 92, 106)),
})
MAT["sleeve"] = MAT["coat"]   # same cloth, own name: the sleeves get a contour line against the coat
S = MAT["skin"]; C = MAT["coat"]; V = MAT["vest"]; G = MAT["grey"]; TR = MAT["trousers"]; SH = MAT["shoe"]
TIE = (44, 58, 104)
TIE_D = (28, 38, 74)
FRAME = (136, 104, 46)   # thin gold frames
IRIS = (70, 96, 140)
EYEW = (244, 244, 244)
LID = (176, 120, 92)
mirror, off = ym.mirror, ym.off


def render_professor(dy=0, blink=False):
    f = ym.Fig()
    sh = f.shape
    # ---------------- shapes (back to front) ----------------
    sh("neck", "skin", 2, off([(13, 12), (18, 12), (18, 16), (13, 16)], dy=dy), rim=1, hl=False)
    legL = [(10, 34), (15, 34), (15, 38), (14, 40), (14, 48), (11, 48), (10, 40)]
    sh("legL", "trousers", 3, legL, rim=1)
    sh("legR", "trousers", 3.1, mirror(legL), rim=1)
    shoeL = [(10, 48), (14, 48), (14, 52), (8, 52), (8, 50)]
    sh("shoeL", "shoe", 4, shoeL)
    sh("shoeR", "shoe", 4.1, mirror(shoeL), rim=1)
    # vest + shirt under the open coat
    sh("torso", "vest", 5, off([(10, 15), (21, 15), (21, 32), (10, 32)], dy=dy), rim=1)
    sh("collar", "shirt", 5.5, off([(13, 14), (18, 14), (17, 18), (15.5, 20), (14, 18)], dy=dy), rim=0)
    # lab coat: two halves, open at the chest, closing a little lower, reaching the knees
    coatL = [(7, 17), (10, 14), (13, 14), (13, 17), (12, 20), (12, 27), (13, 31), (15, 33), (15, 41), (8, 41),
             (8, 30), (7, 24)]
    sh("coatL", "coat", 6, off(coatL, dy=dy), rim=1)
    sh("coatR", "coat", 6.1, off(mirror(coatL), dy=dy), rim=2)
    # sleeves (coat) with the hands below
    arm = [(5, 17), (8, 17), (9, 22), (8, 26), (8, 31), (5, 31), (5, 26), (4, 22)]
    sh("handL", "skin", 6.5, off([(5, 31), (8, 31), (8, 34), (7, 35), (5, 35), (5, 33)], dy=dy), rim=1)
    sh("handR", "skin", 6.6, off(mirror([(5, 31), (8, 31), (8, 34), (7, 35), (5, 35), (5, 33)]), dy=dy), rim=1)
    sh("armL", "sleeve", 7, off(arm, dy=dy), rim=1)
    sh("armR", "sleeve", 7.1, off(mirror(arm), dy=dy), rim=1, hl=False)
    # head
    sh("earL", "skin", 8, off([(10, 7), (10, 10)], dy=dy), rim=0)
    sh("earR", "skin", 8.1, off([(21, 7), (21, 10)], dy=dy), rim=0)
    sh("face", "skin", 9, off([(11, 4), (12, 2), (19, 2), (20, 4), (20, 10), (19, 12), (18, 13), (13, 13), (12, 12), (11, 10)],
                              dy=dy), rim=1)
    # bald crown with grey hair over the ears, and a short grey beard
    sh("hairL", "grey", 10, off([(9, 4), (11, 3), (11, 9), (10, 9), (9, 7)], dy=dy), rim=1)
    sh("hairR", "grey", 10.1, off(mirror([(9, 4), (11, 3), (11, 9), (10, 9), (9, 7)]), dy=dy), rim=1)
    sh("beard", "grey", 11, off([(11, 10), (12, 11), (14, 12), (17, 12), (19, 11), (20, 10), (20, 12), (18, 14),
                                 (16, 15), (15, 15), (13, 14), (11, 12)], dy=dy), rim=1)

    f.shade()
    px = f.px

    def U(x, y, c):
        px(x, y + dy, c)

    # crown: a bald sheen, wispy side hair
    for x, y in [(13, 3), (14, 3), (13, 4)]:
        U(x, y, S[2])
    for x, y in [(9, 5), (10, 4), (21, 5), (20, 4)]:
        U(x, y, G[2])
    for x, y in [(10, 7), (21, 7)]:
        U(x, y, G[1])
    # bushy grey brows, a little raised (kind but serious)
    for x, y in [(12, 5), (13, 5), (14, 5), (17, 5), (18, 5), (19, 5), (12, 6), (19, 6)]:
        U(x, y, G[0] if y == 5 else G[1])
    # square glasses
    for ox in (11, 16):
        for x in range(ox + 1, ox + 4):
            U(x, 7, FRAME)
            U(x, 10, FRAME)
        for y in (8, 9):
            U(ox + 1, y, FRAME)
            U(ox + 4, y, FRAME)
    # lenses: eyes (or closed lids)
    for ox in (13, 17):
        if blink:
            U(ox, 9, LID); U(ox + 1, 9, LID)
            U(ox, 8, S[1]); U(ox + 1, 8, S[1])
        else:
            U(ox, 8, LID); U(ox + 1, 8, LID)
    if not blink:
        U(13, 9, EYEW); U(14, 9, IRIS)
        U(17, 9, IRIS); U(18, 9, EYEW)
    U(16, 8, FRAME); U(10, 8, FRAME); U(21, 8, FRAME)       # bridge, temple arms
    # nose; moustache over the beard, a small mouth line
    U(15, 10, S[1]); U(15, 11, S[1]); U(16, 11, S[1])
    for x in (13, 14, 17, 18):
        U(x, 12, G[1])
    for x in (15, 16):
        U(x, 12, G[2])
    U(15, 13, (150, 96, 84)); U(16, 13, (150, 96, 84))
    for x, y in [(12, 12), (19, 12), (16, 14)]:
        U(x, y, G[1])
    # tie down the shirt
    for y in range(16, 27):
        w = 1 if y < 18 else 2
        for x in range(15, 15 + w):
            U(x, y, TIE if y < 25 else TIE_D)
    U(16, 16, TIE_D)
    # vest buttons; coat lapels, pocket with pens
    for y in (22, 25, 28):
        U(13, y, V[2]); U(18, y, V[2])     # vest buttons either side of the tie
    for x, y in [(12, 15), (12, 16), (11, 17), (19, 15), (19, 16), (20, 17)]:
        U(x, y, C[1])                      # lapels
    for x in (20, 21, 22):
        U(x, 22, C[1])                     # breast pocket
    U(20, 20, (200, 60, 60)); U(20, 21, (200, 60, 60)); U(21, 21, (60, 90, 200))   # pens
    for x in (9, 10, 11):
        U(x, 33, C[1])                     # side pocket
    U(9, 34, C[1]); U(11, 34, C[1])
    # coat hem, sleeve cuffs
    for x in range(W):
        if f.part[41 + dy][x] in ("coatL", "coatR"):
            U(x, 41, C[1])                 # coat hem
    for x in (5, 6, 7, 24, 25, 26):
        U(x, 30, C[1])
    # knuckles
    U(6, 34, S[1]); U(25, 34, S[1])
    # trousers crease, shoe laces and soles
    for y in range(43, 48):
        px(12, y, TR[2]); px(19, y, TR[2])
    px(11, 49, SH[2]); px(12, 49, SH[2]); px(19, 49, SH[2]); px(20, 49, SH[2])
    for x in range(W):
        for side in ("shoeL", "shoeR"):
            if f.part[52][x] == side:
                px(x, 52, SH[3])
    return f.finish()


PROF_BOB = [0, 0, -1, -1, 0, 0, 1, 1]   # slow breathing; blink on frame 5


def professor_frames():
    return [render_professor(dy=d, blink=(i == 5)) for i, d in enumerate(PROF_BOB)]


# ---------------------------------------------------------------- signpost
def render_sign():
    w, h = 24, 26
    im = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    P = im.putpixel
    wood = (176, 124, 76); wood_l = (206, 156, 104); wood_d = (132, 88, 50); line = (70, 44, 26)
    post = (120, 80, 48); post_d = (92, 60, 34)
    # post
    for y in range(13, 26):
        for x in (11, 12):
            P((x, y), post if x == 11 else post_d)
    # board 22 x 12 with rounded corners
    for y in range(1, 13):
        for x in range(1, 23):
            if (x in (1, 22)) and (y in (1, 12)):
                continue
            c = wood
            if y == 2 or x == 2:
                c = wood_l
            if y == 11 or x == 21:
                c = wood_d
            P((x, y), c)
    # plank seam and writing
    for x in range(3, 21):
        if x % 5 != 0:
            P((x, 6), wood_d)
    for x0, x1, y in ((4, 15, 4), (4, 19, 8), (4, 12, 10)):
        for x in range(x0, x1):
            if (x * 7 + y) % 6 != 0:
                P((x, y), line)
    # outline
    src = im.copy()
    for y in range(h):
        for x in range(w):
            if src.getpixel((x, y))[3]:
                continue
            for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                xx, yy = x + dx, y + dy
                if 0 <= xx < w and 0 <= yy < h and src.getpixel((xx, yy))[3]:
                    P((x, y), (40, 26, 16, 255))
                    break
    # grass tuft at the foot
    for x, y in ((9, 25), (10, 24), (13, 24), (14, 25), (10, 25), (13, 25)):
        P((x, y), (70, 140, 60, 255))
    return im


# ---------------------------------------------------------------- output
def main():
    out = os.path.join(HERE, "frames")
    os.makedirs(out, exist_ok=True)
    prof = professor_frames()
    prof_paths = []
    for i, im in enumerate(prof):
        p = os.path.join(out, "npc_professor_%d.png" % i)
        im.save(p)
        prof_paths.append(p)
    sign = render_sign()
    sign_path = os.path.join(out, "sign_0.png")
    sign.save(sign_path)

    # preview: all professor frames + the sign, 8x, on a checker background
    k = 8
    pw = (len(prof) * (W + 4) + 30) * k
    prev = Image.new("RGBA", (pw, (H + 4) * k), (60, 64, 80, 255))
    for i, im in enumerate(prof):
        prev.alpha_composite(im.resize((W * k, H * k), Image.NEAREST), ((i * (W + 4) + 2) * k, 2 * k))
    prev.alpha_composite(sign.resize((24 * k, 26 * k), Image.NEAREST),
                         ((len(prof) * (W + 4) + 3) * k, (H - 24) * k))
    prev.save(os.path.join(HERE, "npcs_preview.png"))
    print("wrote", len(prof_paths), "professor frames and the sign")

    if "--register" in sys.argv:
        root = os.path.abspath(os.path.join(HERE, "..", ".."))
        tool = os.path.join(root, ".claude", "tools", "add_gm_sprite.py")
        subprocess.run([sys.executable, "-I", tool, "spr_npc_professor", *prof_paths, "--fps", "6", "--origin", "7"],
                       cwd=root, check=True)
        subprocess.run([sys.executable, "-I", tool, "spr_sign", sign_path, "--origin", "7"], cwd=root, check=True)


if __name__ == "__main__":
    main()
