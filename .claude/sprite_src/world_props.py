"""Hand-drawn world objects: portal (32x48, 6 frames), literature books (16x16, 3 colours), item pickup (16x16, 4 frames).

Run: python world_props.py -> frames/portal_*.png, book_*.png, pickup_*.png + world_props_preview.png
"""
import math
import os
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
FDIR = os.path.join(HERE, "frames")
LINE = (18, 14, 28, 255)


def outline(im):
    src = im.copy()
    w, h = im.size
    for y in range(h):
        for x in range(w):
            if src.getpixel((x, y))[3]:
                continue
            for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                xx, yy = x + dx, y + dy
                if 0 <= xx < w and 0 <= yy < h and src.getpixel((xx, yy))[3] > 200:
                    im.putpixel((x, y), LINE)
                    break
    return im


def portal(frame):
    """A swirling rift standing on the floor: bands spin a little each frame."""
    im = Image.new("RGBA", (32, 48), (0, 0, 0, 0))
    cx, cy, rx, ry = 15.5, 26.0, 12.0, 19.0
    deep, mid, hot, rim = (40, 16, 90), (120, 50, 200), (90, 220, 255), (240, 250, 255)
    for y in range(48):
        for x in range(32):
            nx, ny = (x - cx) / rx, (y - cy) / ry
            d = math.hypot(nx, ny)
            if d > 1:
                continue
            ang = math.atan2(ny, nx)
            band = (ang + d * 5.0 + frame * math.pi / 3) / (math.pi / 3)
            if d > 0.86:
                c = rim if (int(band * 2) % 2 == 0) else hot
            else:
                c = [deep, mid, hot][int(band) % 3] if d > 0.25 else (220, 245, 255)
            im.putpixel((x, y), c + (255,))
    im = outline(im)
    for i, (sx, sy) in enumerate([(4, 10), (27, 16), (3, 36), (28, 34), (15, 3)]):
        if (frame + i) % 3 == 0:
            im.putpixel((sx, sy), rim + (255,))
    for x in range(8, 24):  # glow on the floor
        im.putpixel((x, 47), (90, 220, 255, 140))
    return im


BOOK_COLS = {  # cover, dark cover, symbol
    "math": ((150, 70, 210), (100, 40, 150), (255, 220, 110)),
    "physics": ((60, 120, 220), (35, 75, 160), (255, 255, 255)),
    "chemistry": ((60, 170, 90), (35, 115, 60), (220, 255, 140)),
}
SYMBOLS = {
    "math": ["###", "#..", ".#.", "#..", "###"],       # sigma
    "physics": [".#.", "###", "#.#", "###", ".#."],    # atom
    "chemistry": [".#.", ".#.", "#.#", "###", "###"],  # flask
}


def book(kind):
    cov, dark, sym = BOOK_COLS[kind]
    im = Image.new("RGBA", (16, 16), (0, 0, 0, 0))
    for y in range(4, 15):  # cover
        for x in range(3, 13):
            im.putpixel((x, y), cov + (255,))
    for y in range(4, 15):  # spine
        im.putpixel((3, y), dark + (255,))
        im.putpixel((4, y), dark + (255,))
    for x in range(5, 13):  # page edges at the bottom
        im.putpixel((x, 14), (240, 236, 220, 255))
        im.putpixel((x, 13), (210, 204, 186, 255))
    for x in range(5, 13):  # cover top highlight
        im.putpixel((x, 4), tuple(min(255, v + 50) for v in cov) + (255,))
    for y, row in enumerate(SYMBOLS[kind]):
        for x, v in enumerate(row):
            if v == "#":
                im.putpixel((7 + x, 6 + y), sym + (255,))
    im = outline(im)
    im.putpixel((13, 2), (255, 255, 255, 255))  # sparkle
    im.putpixel((14, 1), (255, 255, 200, 255))
    return im


def pickup(frame):
    """A small study bag with a twinkle that moves around it."""
    im = Image.new("RGBA", (16, 16), (0, 0, 0, 0))
    bag, bag_d, bag_l = (200, 140, 70), (150, 96, 46), (236, 188, 120)
    for y in range(7, 15):
        half = 5 if y > 8 else 4
        for x in range(8 - half, 8 + half):
            c = bag_l if x == 8 - half else (bag_d if x == 7 + half else bag)
            im.putpixel((x, y), c + (255,))
    for x in range(5, 11):
        im.putpixel((x, 6), bag_d + (255,))
    for x in (6, 9):
        for y in (4, 5):
            im.putpixel((x, y), bag_d + (255,))
    im.putpixel((7, 4), bag_d + (255,)); im.putpixel((8, 4), bag_d + (255,))
    im.putpixel((8, 10), (255, 230, 120, 255)); im.putpixel((8, 11), (255, 230, 120, 255))
    im = outline(im)
    tw = [(13, 3), (2, 6), (13, 9), (3, 2)][frame]
    for dx, dy in ((0, 0), (1, 0), (-1, 0), (0, 1), (0, -1)):
        x, y = tw[0] + dx, tw[1] + dy
        if 0 <= x < 16 and 0 <= y < 16:
            im.putpixel((x, y), (255, 255, 255, 255) if (dx, dy) == (0, 0) else (255, 240, 160, 255))
    return im


def blackboard(frame):
    """The save point: a blackboard on an easel. A chalk line is being written (it grows each
    frame), and the Q.E.D. tombstone in the corner glows: here you can write your proof down."""
    im = Image.new("RGBA", (32, 40), (0, 0, 0, 0))
    px = im.putpixel
    wood, wood_d, wood_l = (166, 112, 64), (112, 72, 40), (206, 152, 96)
    slate, slate_l, slate_d = (40, 78, 60), (54, 98, 76), (30, 60, 46)
    chalk, chalk_d = (226, 236, 226), (170, 190, 176)
    # back leg, then the two front legs
    for y in range(22, 37):
        px((15, y), wood_d + (255,)); px((16, y), wood_d + (255,))
    for y in range(20, 40):
        t = (y - 20) / 19
        for lx in (int(round(8 - 3 * t)), int(round(23 + 3 * t))):
            px((lx, y), wood + (255,)); px((lx + 1, y), wood_d + (255,))
    # frame + slate
    for y in range(3, 24):
        for x in range(2, 30):
            edge = x < 4 or x > 27 or y < 5 or y > 21
            if edge:
                c = wood_l if (y < 4 or x < 3) else (wood_d if (y > 22 or x > 28) else wood)
            else:
                c = slate_l if (x < 6 or y < 7) and not (x > 25 or y > 19) else slate
                if x > 25 or y > 19:
                    c = slate_d
            px((x, y), c + (255,))
    # chalk tray with a stick of chalk
    for x in range(3, 29):
        px((x, 24), wood_d + (255,)); px((x, 25), wood + (255,))
    for x in range(19, 23):
        px((x, 23), chalk + (255,))
    # written already: a parabola and a line of "text"
    for k in range(9):
        x = 6 + k
        y = 8 + int(round(((k - 4) ** 2) / 4))
        px((x, y), chalk_d + (255,))
    for x in (17, 18, 19, 21, 22, 24, 25):
        px((x, 9), chalk_d + (255,))
    for x in (17, 18, 20, 21, 22):
        px((x, 12), chalk_d + (255,))
    # being written now: grows a little every frame
    wx = [6, 7, 8, 10, 11, 13, 14, 15, 17, 18][: 2 + frame * 2]
    for i, x in enumerate(wx):
        px((x, 16 + (1 if i % 3 == 1 else 0)), chalk + (255,))
    if frame < 5 and wx:               # the chalk tip, with a little dust
        tx = wx[-1] + 1
        px((tx, 15), (255, 255, 255, 255))
        if frame % 2 == 0:
            px((tx + 1, 18), (255, 255, 255, 140))
    # Q.E.D. tombstone, glowing
    glow = [(255, 232, 120), (255, 244, 170), (255, 255, 220), (255, 244, 170), (255, 232, 120), (236, 200, 96)][frame]
    for y in range(16, 20):
        for x in range(23, 26):
            px((x, y), glow + (255,))
    im = outline(im)
    if frame in (1, 2, 3):             # sparkle above the tombstone
        px((26, 13), (255, 255, 220, 255))
        if frame == 2:
            for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                px((26 + dx, 13 + dy), (255, 240, 160, 200))
    return im


if __name__ == "__main__":
    os.makedirs(FDIR, exist_ok=True)
    out = []
    for i in range(6):
        im = portal(i); im.save(os.path.join(FDIR, f"portal_{i}.png")); out.append(im)
    for i, k in enumerate(("math", "physics", "chemistry")):
        im = book(k); im.save(os.path.join(FDIR, f"book_{i}.png")); out.append(im)
    for i in range(4):
        im = pickup(i); im.save(os.path.join(FDIR, f"pickup_{i}.png")); out.append(im)
    for i in range(6):
        im = blackboard(i); im.save(os.path.join(FDIR, f"blackboard_{i}.png")); out.append(im)
    sheet = Image.new("RGBA", (sum(im.width + 4 for im in out), 48), (200, 220, 200, 255))
    x = 0
    for im in out:
        sheet.alpha_composite(im, (x, 48 - im.height))
        x += im.width + 4
    sheet.resize((sheet.width * 6, sheet.height * 6), Image.NEAREST).save(os.path.join(HERE, "world_props_preview.png"))
    print("ok")
