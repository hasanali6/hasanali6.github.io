"""Turns the AI front elevations of the school and the hospital into the
textures drawn on those buildings' street faces.

Sources (school & hospital from Higgsfield "z_image"; services from Nano Banana,
kept in assets/textures/source/, which Godot ignores):
  school_facade.jpg      two-storey red brick school with an "OKUL" sign
  hospital_facade.jpg    white hospital with a red cross and "HASTANE"
  highschool_facade.jpg  3-storey brick/cream high school (stamped "LİSE")
  university_facade.jpg  neoclassical limestone faculty building
  police_facade.jpg      white/navy municipal station (stamped "POLİS")
  gas_facade.jpg         modern light-grey & blue natural gas turbine hall

Outputs (assets/textures/):
  facade_school.png    1024 x 512, the facade cropped edge to edge (RGB)
  facade_hospital.png  1024 x 1024, RGBA: the sky around the raised middle
                       block is cut out (alpha 0) so it shows as a step
  facade_services.png  1024 x 512, 2 x 2 atlas of 512 x 256 service facades

The hospital art came with two flaws that are painted over here: a double
cross (it now gets a proper single red cross) and the word HASTANE written
twice (the smaller copy on the canopy is removed).

Run:  python3 tools/make_facades.py
"""
import os

from PIL import Image, ImageDraw, ImageFont

ROOT = os.path.join(os.path.dirname(__file__), "..")
SRC = os.path.join(ROOT, "assets", "textures", "source")
OUT = os.path.join(ROOT, "assets", "textures")
FONT_PATH = os.path.join(ROOT, "assets", "ui", "fonts", "Nunito-Variable.ttf")

# Pixel boxes in the 2048-px sources.
SCHOOL_CROP = (0, 88, 2010, 1062)
HOSPITAL_CROP = (24, 100, 2044, 1890)
HOSPITAL_BODY = (24, 230, 2044, 1890)     # main block below its roof line
HOSPITAL_TOWER = (724, 100, 1204, 230)    # raised middle block with the cross
CROSS_PATCH = (836, 176, 1114, 514)       # the double cross and its shadow
CROSS_CENTRE = (967, 338)
TEXT_PATCH = (794, 1428, 1132, 1500)      # the second, smaller HASTANE
RED = (222, 66, 52)


def fill_between(img: Image.Image, box: tuple) -> None:
    """Repaints box row by row, blending the pixels just left and right of it."""
    x0, y0, x1, y1 = box
    px = img.load()
    for y in range(y0, y1):
        a = px[x0 - 2, y]
        b = px[x1 + 2, y]
        for x in range(x0, x1):
            t = (x - x0) / max(x1 - x0 - 1, 1)
            px[x, y] = tuple(int(a[i] + (b[i] - a[i]) * t) for i in range(3))


def school() -> None:
    img = Image.open(os.path.join(SRC, "school_facade.jpg")).convert("RGB")
    img = img.crop(SCHOOL_CROP).resize((1024, 512), Image.LANCZOS)
    img.save(os.path.join(OUT, "facade_school.png"), optimize=True)


def hospital() -> None:
    img = Image.open(os.path.join(SRC, "hospital_facade.jpg")).convert("RGB")
    fill_between(img, CROSS_PATCH)
    fill_between(img, TEXT_PATCH)
    d = ImageDraw.Draw(img)
    cx, cy = CROSS_CENTRE
    arm, half = 128, 42
    # A soft offset shadow first, then the cross itself.
    for dx, dy, col in [(10, 12, (196, 198, 198)), (0, 0, RED)]:
        d.rectangle([cx - half + dx, cy - arm + dy, cx + half + dx, cy + arm + dy], fill=col)
        d.rectangle([cx - arm + dx, cy - half + dy, cx + arm + dx, cy + half + dy], fill=col)
    rgba = img.convert("RGBA")
    mask = Image.new("L", img.size, 0)
    md = ImageDraw.Draw(mask)
    md.rectangle(HOSPITAL_BODY, fill=255)
    md.rectangle(HOSPITAL_TOWER, fill=255)
    rgba.putalpha(mask)
    rgba = rgba.crop(HOSPITAL_CROP).resize((1024, 1024), Image.LANCZOS)
    rgba.save(os.path.join(OUT, "facade_hospital.png"), optimize=True)


def _load_font(size: int) -> ImageFont.FreeTypeFont:
    font = ImageFont.truetype(FONT_PATH, size)
    try:
        font.set_variation_by_name("ExtraBold")
    except Exception:
        pass
    return font


def _stamp_centered(img: Image.Image, text: str, cx: int, cy: int, size: int, color: tuple) -> None:
    d = ImageDraw.Draw(img)
    font = _load_font(size)
    d.text((cx, cy), text, font=font, fill=color, anchor="mm")


def services_atlas() -> None:
    """Packs 4 service building front elevations into one 1024x512 (2x2) atlas."""
    cell_w, cell_h = 512, 256
    atlas = Image.new("RGB", (cell_w * 2, cell_h * 2))

    # (0, 0) High school: stamp crisp "LİSE" on the central stone lintel panel.
    hs = Image.open(os.path.join(SRC, "highschool_facade.jpg")).convert("RGB")
    _stamp_centered(hs, "LİSE", hs.width // 2, 518, 44, (58, 42, 34))
    atlas.paste(hs.resize((cell_w, cell_h), Image.LANCZOS), (0, 0))

    # (1, 0) University: clean neoclassical stone elevation.
    uni = Image.open(os.path.join(SRC, "university_facade.jpg")).convert("RGB")
    atlas.paste(uni.resize((cell_w, cell_h), Image.LANCZOS), (cell_w, 0))

    # (0, 1) Police station: stamp crisp white "POLİS" on the navy canopy header.
    pol = Image.open(os.path.join(SRC, "police_facade.jpg")).convert("RGB")
    _stamp_centered(pol, "POLİS", pol.width // 2, 452, 62, (242, 246, 252))
    atlas.paste(pol.resize((cell_w, cell_h), Image.LANCZOS), (0, cell_h))

    # (1, 1) Gas power plant: crop the thin pale sky strip off the top edge.
    gas = Image.open(os.path.join(SRC, "gas_facade.jpg")).convert("RGB")
    gas = gas.crop((0, 26, gas.width, gas.height))
    atlas.paste(gas.resize((cell_w, cell_h), Image.LANCZOS), (cell_w, cell_h))

    atlas.save(os.path.join(OUT, "facade_services.png"), optimize=True)


if __name__ == "__main__":
    school()
    hospital()
    services_atlas()
    print("wrote facade_school.png, facade_hospital.png and facade_services.png")
