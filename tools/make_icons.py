"""Draws the 16x16 upgrade icons for squad-wide upgrades (creature upgrades show the creature).

Shapes are drawn flat, then shaded (a darker bottom-right edge, a light top-left pixel) and
outlined with the shared outline colour from STYLE.md. Run from the project root:

    python3 tools/make_icons.py            # writes assets/ui/icons/*.png
    python3 tools/make_icons.py --preview  # also writes a 8x preview sheet to the path given
"""
import os
import sys

from PIL import Image, ImageDraw

SIZE = 16
OUT = "assets/ui/icons"
OUTLINE = (0x25, 0x14, 0x17, 255)


def shade(c, k):
    return tuple(max(0, min(255, int(v * k))) for v in c[:3]) + (255,)


def finish(img, shaded=True):
    """Shade the fill (thin strokes stay flat), then add a 1 px outline around everything."""
    px = img.load()
    filled = {(x, y) for y in range(SIZE) for x in range(SIZE) if px[x, y][3] > 0}
    out = img.copy()
    o = out.load()
    for (x, y) in (filled if shaded else ()):
        c = px[x, y]
        # Shadow where the shape ends below or to the right; light where it ends above-left.
        if (x + 1, y + 1) not in filled or (x, y + 1) not in filled:
            o[x, y] = shade(c, 0.72)
        elif (x - 1, y - 1) not in filled and (x, y - 1) not in filled:
            o[x, y] = shade(c, 1.25)
    for y in range(SIZE):
        for x in range(SIZE):
            if (x, y) in filled:
                continue
            if any((x + dx, y + dy) in filled for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1))):
                o[x, y] = OUTLINE
    return out


def canvas():
    img = Image.new("RGBA", (SIZE, SIZE), (0, 0, 0, 0))
    return img, ImageDraw.Draw(img)


def back():
    img, d = canvas()
    c = (0xf2, 0xf5, 0xfb, 255)
    d.polygon([(1, 8), (8, 1), (8, 5), (14, 5), (14, 11), (8, 11), (8, 15)], fill=c)
    return img


def star():
    img, d = canvas()
    pts = [(8, 0), (10, 5), (15, 6), (11, 10), (12, 15), (8, 12), (4, 15), (5, 10), (1, 6), (6, 5)]
    d.polygon(pts, fill=(0xff, 0xd8, 0x4a, 255))
    return img


ICONS = {
    "back": (back, False),
    "star": (star, True),
}


def main():
    os.makedirs(OUT, exist_ok=True)
    made = []
    for name, (fn, shaded) in ICONS.items():
        img = finish(fn(), shaded)
        img.save(os.path.join(OUT, name + ".png"))
        made.append(img)
    if "--preview" in sys.argv:
        path = sys.argv[sys.argv.index("--preview") + 1]
        sheet = Image.new("RGBA", (SIZE * len(made) + len(made) * 2, SIZE), (0x1b, 0x22, 0x36, 255))
        for i, img in enumerate(made):
            sheet.alpha_composite(img, (i * (SIZE + 2), 0))
        sheet.resize((sheet.width * 8, sheet.height * 8), Image.NEAREST).save(path)
    print("wrote %d icons to %s" % (len(made), OUT))


if __name__ == "__main__":
    main()
