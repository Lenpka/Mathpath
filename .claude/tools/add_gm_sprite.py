"""Add (or remove) sprite resources in the Mathpath GameMaker project.

Add / replace (one PNG per frame, in order):
  python add_gm_sprite.py spr_name frame0.png [frame1.png ...] [--origin 7] [--fps 8]
    --origin  GameMaker origin preset 0-8 (0=top-left, 4=middle-centre, 7=bottom-centre). Default 7.
    --fps     animation playback speed in frames per second. Default 8.
  Re-running with an existing name replaces that sprite.

Tileset: add --tileset ts_name [--tile 32] to also create a tileset resource from the sprite.

Remove:
  python add_gm_sprite.py --remove spr_name

All frames must have the same size. Files are written with LF line endings like GameMaker's own.
"""
import argparse
import math
import re
import shutil
import uuid
from pathlib import Path

from PIL import Image

PROJECT = Path(__file__).resolve().parents[2]
YYP = PROJECT / "Mathpath.yyp"
FOLDER_NAME = "Sprites"
TILESET_FOLDER = "Tilesets"
NAME_RE = r"[A-Za-z_][A-Za-z0-9_]*"


def origin_xy(origin, w, h):
    col, row = origin % 3, origin // 3
    return [0, w // 2, w - 1][col], [0, h // 2, h - 1][row]


def sprite_yy(name, frames, layer, w, h, bbox, origin, fps):
    xo, yo = origin_xy(origin, w, h)
    l, t, r, b = bbox
    frame_lines = "\n".join(
        f'    {{"$GMSpriteFrame":"v1","%Name":"{f}","name":"{f}","resourceType":"GMSpriteFrame","resourceVersion":"2.0",}},'
        for f in frames)
    key_lines = "\n".join(
        f'''            {{"$Keyframe<SpriteFrameKeyframe>":"","Channels":{{
                "0":{{"$SpriteFrameKeyframe":"","Id":{{"name":"{f}","path":"sprites/{name}/{name}.yy",}},"resourceType":"SpriteFrameKeyframe","resourceVersion":"2.0",}},
              }},"Disabled":false,"id":"{uuid.uuid4()}","IsCreationKey":false,"Key":{i}.0,"Length":1.0,"resourceType":"Keyframe<SpriteFrameKeyframe>","resourceVersion":"2.0","Stretch":false,}},'''
        for i, f in enumerate(frames))
    return f'''{{
  "$GMSprite":"v2",
  "%Name":"{name}",
  "bboxMode":0,
  "bbox_bottom":{b},
  "bbox_left":{l},
  "bbox_right":{r},
  "bbox_top":{t},
  "collisionKind":1,
  "collisionTolerance":0,
  "DynamicTexturePage":false,
  "edgeFiltering":false,
  "For3D":false,
  "frames":[
{frame_lines}
  ],
  "gridX":0,
  "gridY":0,
  "height":{h},
  "HTile":false,
  "layers":[
    {{"$GMImageLayer":"","%Name":"{layer}","blendMode":0,"displayName":"default","isLocked":false,"name":"{layer}","opacity":100.0,"resourceType":"GMImageLayer","resourceVersion":"2.0","visible":true,}},
  ],
  "name":"{name}",
  "nineSlice":null,
  "origin":{origin},
  "parent":{{
    "name":"{FOLDER_NAME}",
    "path":"folders/{FOLDER_NAME}.yy",
  }},
  "preMultiplyAlpha":false,
  "resourceType":"GMSprite",
  "resourceVersion":"2.0",
  "sequence":{{
    "$GMSequence":"v1",
    "%Name":"{name}",
    "autoRecord":true,
    "backdropHeight":768,
    "backdropImageOpacity":0.5,
    "backdropImagePath":"",
    "backdropWidth":1366,
    "backdropXOffset":0.0,
    "backdropYOffset":0.0,
    "events":{{
      "$KeyframeStore<MessageEventKeyframe>":"",
      "Keyframes":[],
      "resourceType":"KeyframeStore<MessageEventKeyframe>",
      "resourceVersion":"2.0",
    }},
    "eventStubScript":null,
    "eventToFunction":{{}},
    "length":{len(frames)}.0,
    "lockOrigin":false,
    "moments":{{
      "$KeyframeStore<MomentsEventKeyframe>":"",
      "Keyframes":[],
      "resourceType":"KeyframeStore<MomentsEventKeyframe>",
      "resourceVersion":"2.0",
    }},
    "name":"{name}",
    "playback":1,
    "playbackSpeed":{float(fps)},
    "playbackSpeedType":0,
    "resourceType":"GMSequence",
    "resourceVersion":"2.0",
    "showBackdrop":true,
    "showBackdropImage":false,
    "timeUnits":1,
    "tracks":[
      {{"$GMSpriteFramesTrack":"","builtinName":0,"events":[],"inheritsTrackColour":true,"interpolation":1,"isCreationTrack":false,"keyframes":{{"$KeyframeStore<SpriteFrameKeyframe>":"","Keyframes":[
{key_lines}
          ],"resourceType":"KeyframeStore<SpriteFrameKeyframe>","resourceVersion":"2.0",}},"modifiers":[],"name":"frames","resourceType":"GMSpriteFramesTrack","resourceVersion":"2.0","spriteId":null,"trackColour":0,"tracks":[],"traits":0,}},
    ],
    "visibleRange":null,
    "volume":1.0,
    "xorigin":{xo},
    "yorigin":{yo},
  }},
  "swatchColours":null,
  "swfPrecision":0.5,
  "textureGroupId":{{
    "name":"Default",
    "path":"texturegroups/Default",
  }},
  "type":0,
  "VTile":false,
  "width":{w},
}}'''


def list_bounds(text, list_key):
    start = text.index(f'"{list_key}":[') + len(f'"{list_key}":[')
    return start, text.index("\n  ],", start)


def edit_list(text, list_key, name_re, remove_name=None, add_line=None):
    """Remove an entry by name and/or add one, keeping the yyp list sorted by name."""
    start, end = list_bounds(text, list_key)
    lines = [ln for ln in text[start:end].split("\n") if ln.strip()]
    drop = remove_name or (re.search(name_re, add_line).group(1) if add_line else None)
    lines = [ln for ln in lines if re.search(name_re, ln).group(1) != drop]
    if add_line:
        lines.append(add_line)
    lines.sort(key=lambda ln: re.search(name_re, ln).group(1).lower())
    return text[:start] + "\n" + "\n".join(lines) + text[end:]


def remove_sprite(name):
    d = PROJECT / "sprites" / name
    if d.exists():
        shutil.rmtree(d)
    text = YYP.read_text(encoding="utf-8")
    text = edit_list(text, "resources", r'"name":"([^"]+)"', remove_name=name)
    YYP.write_text(text, encoding="utf-8", newline="\n")
    print(f"removed {name}")


def add_sprite(name, pngs, origin, fps):
    imgs = [Image.open(p).convert("RGBA") for p in pngs]
    w, h = imgs[0].size
    if any(im.size != (w, h) for im in imgs):
        raise SystemExit("all frames must have the same size")
    boxes = [im.getchannel("A").getbbox() for im in imgs]
    boxes = [bx for bx in boxes if bx] or [(0, 0, w, h)]
    bbox = (min(bx[0] for bx in boxes), min(bx[1] for bx in boxes),
            max(bx[2] for bx in boxes) - 1, max(bx[3] for bx in boxes) - 1)

    d = PROJECT / "sprites" / name
    if d.exists():
        shutil.rmtree(d)
    layer = str(uuid.uuid4())
    frames = [str(uuid.uuid4()) for _ in imgs]
    for f, im in zip(frames, imgs):
        (d / "layers" / f).mkdir(parents=True)
        im.save(d / f"{f}.png")
        im.save(d / "layers" / f / f"{layer}.png")
    (d / f"{name}.yy").write_text(sprite_yy(name, frames, layer, w, h, bbox, origin, fps),
                                  encoding="utf-8", newline="\n")

    text = YYP.read_text(encoding="utf-8")
    folder_line = (f'    {{"$GMFolder":"","%Name":"{FOLDER_NAME}","folderPath":"folders/{FOLDER_NAME}.yy",'
                   f'"name":"{FOLDER_NAME}","resourceType":"GMFolder","resourceVersion":"2.0",}},')
    text = edit_list(text, "Folders", r'"%Name":"([^"]+)"', add_line=folder_line)
    res_line = f'    {{"id":{{"name":"{name}","path":"sprites/{name}/{name}.yy",}},}},'
    text = edit_list(text, "resources", r'"name":"([^"]+)"', add_line=res_line)
    YYP.write_text(text, encoding="utf-8", newline="\n")
    print(f"added {name}: {len(frames)} frame(s) {w}x{h}, bbox {bbox}, origin {origin}, {fps} fps")


def tileset_yy(name, sprite, tw, th, count):
    return f'''{{
  "$GMTileSet":"v1",
  "%Name":"{name}",
  "autoTileSets":[],
  "macroPageTiles":{{
    "SerialiseHeight":0,
    "SerialiseWidth":0,
    "TileSerialiseData":[],
  }},
  "name":"{name}",
  "out_columns":{math.ceil(math.sqrt(count))},
  "out_tilehborder":2,
  "out_tilevborder":2,
  "parent":{{
    "name":"{TILESET_FOLDER}",
    "path":"folders/{TILESET_FOLDER}.yy",
  }},
  "resourceType":"GMTileSet",
  "resourceVersion":"2.0",
  "spriteId":{{
    "name":"{sprite}",
    "path":"sprites/{sprite}/{sprite}.yy",
  }},
  "spriteNoExport":true,
  "textureGroupId":{{
    "name":"Default",
    "path":"texturegroups/Default",
  }},
  "tileAnimationFrames":[],
  "tileAnimationSpeed":15.0,
  "tileHeight":{th},
  "tilehsep":0,
  "tilevsep":0,
  "tileWidth":{tw},
  "tilexoff":0,
  "tileyoff":0,
  "tile_count":{count},
}}'''


def add_tileset(name, sprite, tw, th):
    """Create/replace tileset resource `name` that cuts sprite `sprite` into tw x th tiles."""
    spr_dir = PROJECT / "sprites" / sprite
    png = next(spr_dir.glob("*.png"))
    w, h = Image.open(png).size
    count = (w // tw) * (h // th)
    d = PROJECT / "tilesets" / name
    if d.exists():
        shutil.rmtree(d)
    d.mkdir(parents=True)
    (d / f"{name}.yy").write_text(tileset_yy(name, sprite, tw, th, count), encoding="utf-8", newline="\n")
    text = YYP.read_text(encoding="utf-8")
    folder_line = (f'    {{"$GMFolder":"","%Name":"{TILESET_FOLDER}","folderPath":"folders/{TILESET_FOLDER}.yy",'
                   f'"name":"{TILESET_FOLDER}","resourceType":"GMFolder","resourceVersion":"2.0",}},')
    text = edit_list(text, "Folders", r'"%Name":"([^"]+)"', add_line=folder_line)
    res_line = f'    {{"id":{{"name":"{name}","path":"tilesets/{name}/{name}.yy",}},}},'
    text = edit_list(text, "resources", r'"name":"([^"]+)"', add_line=res_line)
    YYP.write_text(text, encoding="utf-8", newline="\n")
    print(f"added tileset {name}: {tw}x{th} tiles from {sprite} ({count} tiles)")


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("name")
    ap.add_argument("pngs", nargs="*")
    ap.add_argument("--origin", type=int, default=7)
    ap.add_argument("--fps", type=float, default=8)
    ap.add_argument("--remove", action="store_true")
    ap.add_argument("--tileset", metavar="TS_NAME", help="also create a tileset resource from this sprite")
    ap.add_argument("--tile", type=int, default=32, help="tile size for --tileset (default 32)")
    a = ap.parse_args()
    for n in (a.name, a.tileset or "ok"):
        if not re.fullmatch(NAME_RE, n):
            raise SystemExit(f"invalid GameMaker resource name: {n}")
    if a.remove:
        remove_sprite(a.name)
    elif a.pngs:
        add_sprite(a.name, a.pngs, a.origin, a.fps)
        if a.tileset:
            add_tileset(a.tileset, a.name, a.tile, a.tile)
    else:
        raise SystemExit("give at least one PNG, or --remove")


if __name__ == "__main__":
    main()
