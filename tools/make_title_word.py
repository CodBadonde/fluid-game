"""Builds the water particles that spell "Water" on the title screen.

Draws the word in Fredoka (the game font), then fills the letter shapes with a
hex grid of points at the spacing water settles at. Writes
game/scripts/title_word.gd. Re-run if the title word, size or position changes.

    python3 tools/make_title_word.py
"""
import math, os
from PIL import Image, ImageDraw, ImageFont, ImageFilter

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
WORD = "Water"
SIZE = 170          # font size (matches WORD_SIZE in title.gd)
BASELINE = 360      # baseline y in the 720-wide title frame (WORD_Y)
SPACING = 8.4       # particle spacing (0.42 x the sim's 20 px smoothing radius)
SHRINK = 5          # pixels taken off the letter edges: drawn water blobs spread out


def main():
    font = ImageFont.truetype(os.path.join(ROOT, "game/fonts/Fredoka.ttf"), SIZE)
    try:
        font.set_variation_by_axes([600])
    except Exception:
        pass
    w = int(font.getlength(WORD))
    img = Image.new("L", (720, 520), 0)
    d = ImageDraw.Draw(img)
    x0 = (720 - w) / 2
    d.text((x0, BASELINE), WORD, font=font, fill=255, anchor="ls")
    if SHRINK > 0:
        img = img.filter(ImageFilter.MinFilter(SHRINK * 2 + 1))
    px = img.load()
    pts = []
    row = 0
    y = 0.0
    while y < 520:
        off = SPACING * 0.5 if row % 2 else 0.0
        x = off
        while x < 720:
            if px[int(x), int(y)] > 128:
                pts.append((round(x, 1), round(y, 1)))
            x += SPACING
        y += SPACING * math.sqrt(3) / 2
        row += 1
    out = os.path.join(ROOT, "game/scripts/title_word.gd")
    with open(out, "w") as f:
        f.write("extends RefCounted\n")
        f.write("## Made by tools/make_title_word.py: water particle positions that spell\n")
        f.write('## "%s" on the title screen. Do not edit by hand.\n\n' % WORD)
        f.write("const POINTS := [\n")
        for i in range(0, len(pts), 6):
            f.write("\t" + ", ".join("Vector2(%s, %s)" % p for p in pts[i:i + 6]) + ",\n")
        f.write("]\n")
    print(len(pts), "points; word spans x", round(x0), "to", round(x0 + w))


main()
