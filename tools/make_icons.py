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


def claws():
    img, d = canvas()
    c = (0xec, 0xe6, 0xda, 255)
    for i in range(3):
        x = 2 + i * 4
        d.polygon([(x + 4, 1), (x + 6, 1), (x + 1, 14), (x - 1, 14)], fill=c)
    return img


def momentum():
    img, d = canvas()
    c = (0xff, 0xb0, 0x4a, 255)
    for x in (1, 7):
        d.polygon([(x, 2), (x + 3, 2), (x + 8, 7), (x + 8, 8), (x + 3, 13), (x, 13), (x + 5, 8), (x + 5, 7)], fill=c)
    return img


def launch():
    img, d = canvas()
    c = (0x9f, 0xd8, 0xff, 255)
    d.polygon([(7, 1), (13, 7), (2, 7)], fill=c)
    d.rectangle([5, 7, 9, 14], fill=c)
    return img


def berry():
    img, d = canvas()
    d.ellipse([2, 4, 13, 14], fill=(0xd9, 0x41, 0x3a, 255))
    d.polygon([(8, 4), (13, 1), (13, 3), (10, 5)], fill=(0x6b, 0xad, 0x4a, 255))
    return img


def snail():
    """Sticky Floor: monsters walk slower. A snail reads as "slow" at a glance."""
    img, d = canvas()
    body = (0xe6, 0xc8, 0x8a, 255)
    shell = (0xc0, 0x6a, 0x3a, 255)
    d.rectangle([0, 12, 14, 13], fill=body)          # foot
    d.rectangle([11, 8, 14, 12], fill=body)          # head
    d.line([(13, 3), (13, 8)], fill=body, width=1)   # eye stalk (one reads cleaner at 16 px)
    d.ellipse([1, 3, 10, 12], fill=shell)            # shell
    return img


def snail_details(img):
    """Spiral on the shell and eye dots, drawn after shading so they stay crisp."""
    px = img.load()
    dark = (0x7a, 0x3a, 0x22, 255)
    for p in [(5, 5), (6, 5), (7, 6), (7, 7), (7, 8), (6, 9), (5, 9), (4, 8), (4, 7), (5, 7)]:
        px[p] = dark
    px[13, 3] = (0x25, 0x14, 0x17, 255)  # eye
    return img


def heart():
    img, d = canvas()
    c = (0xe0, 0x4a, 0x5a, 255)
    d.ellipse([1, 2, 8, 9], fill=c)
    d.ellipse([7, 2, 14, 9], fill=c)
    d.polygon([(2, 7), (13, 7), (8, 14), (7, 14)], fill=c)
    return img


# ---- Hub icons (tab bar, top bar, stage nodes) ----

def paw():
    """Squad tab."""
    img, d = canvas()
    c = (0xf0, 0x9a, 0x4a, 255)
    d.ellipse([3, 7, 12, 14], fill=c)
    for box in ([1, 3, 4, 7], [5, 0, 8, 4], [9, 0, 12, 4], [12, 3, 15, 7]):
        d.ellipse(box, fill=c)
    return img


def egg():
    """Pulls tab: a creature egg with spots."""
    img, d = canvas()
    d.ellipse([3, 1, 12, 15], fill=(0xf4, 0xe6, 0xc8, 255))
    return img


def egg_details(img):
    px = img.load()
    for p in [(6, 5), (7, 5), (6, 6), (10, 9), (10, 10), (5, 11), (6, 11)]:
        px[p] = (0x5f, 0xb8, 0xd8, 255)
    return img


def ball():
    """Battle tab: a launched creature ball with speed lines."""
    img, d = canvas()
    d.ellipse([5, 2, 15, 12], fill=(0xff, 0xd8, 0x4a, 255))
    for y, x0 in ((4, 0), (7, 1), (10, 2)):
        d.line([(x0, y), (x0 + 3, y)], fill=(0xff, 0xf3, 0xa6, 255), width=1)
    return img


def book():
    """Beasts tab: the creature book."""
    img, d = canvas()
    d.rectangle([2, 2, 13, 14], fill=(0x6a, 0x9e, 0xe0, 255))
    d.rectangle([4, 4, 11, 7], fill=(0xf4, 0xe6, 0xc8, 255))
    return img


def bag():
    """Shop tab."""
    img, d = canvas()
    c = (0x6b, 0xc0, 0x5a, 255)
    d.rectangle([2, 6, 13, 14], fill=c)
    d.arc([5, 1, 10, 9], 180, 360, fill=c, width=2)
    return img


def gear():
    img, d = canvas()
    c = (0xc8, 0xd2, 0xe0, 255)
    for box in ([6, 0, 9, 15], [0, 6, 15, 9]):
        d.rectangle(box, fill=c)
    d.polygon([(2, 3), (3, 2), (13, 12), (12, 13)], fill=c)
    d.polygon([(12, 2), (13, 3), (3, 13), (2, 12)], fill=c)
    d.ellipse([2, 2, 13, 13], fill=c)
    d.ellipse([5, 5, 10, 10], fill=(0, 0, 0, 0))
    return img


def lock():
    img, d = canvas()
    d.arc([4, 1, 11, 10], 180, 360, fill=(0xa8, 0xb4, 0xc8, 255), width=2)
    d.rectangle([3, 6, 12, 14], fill=(0xe0, 0xb0, 0x40, 255))
    return img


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
    "claws": (claws, False),
    "momentum": (momentum, False),
    "launch": (launch, True),
    "berry": (berry, True),
    "snail": (snail, True),
    "heart": (heart, True),
    "paw": (paw, True),
    "egg": (egg, True),
    "ball": (ball, True),
    "book": (book, True),
    "bag": (bag, True),
    "gear": (gear, True),
    "lock": (lock, True),
    "back": (back, False),
    "star": (star, True),
}


def main():
    os.makedirs(OUT, exist_ok=True)
    made = []
    for name, (fn, shaded) in ICONS.items():
        img = finish(fn(), shaded)
        if name == "snail":
            img = snail_details(img)
        elif name == "egg":
            img = egg_details(img)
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
