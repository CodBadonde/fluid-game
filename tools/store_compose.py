"""Store screenshots, step 2: frames from game/tools/store_shots.gd become
captioned store images in the Clean pour palette.

    python3 tools/store_compose.py /tmp/store_raw <out_dir>

Writes play-N.png (1080 x 1920, Google Play) and ios-N.png (1290 x 2796, iPhone 6.9").
Captions are drafts for Conor to approve (SHOTS below).
"""
import os, sys
from PIL import Image, ImageDraw, ImageFont

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
BG, BG2, INK, LINE = (243, 239, 230), (233, 226, 211), (31, 45, 61), (255, 106, 61)

# (frame, caption line 1, caption line 2)
SHOTS = [
    ("grand_b", "Draw a line.", "Guide real water."),
    ("pegs", "Every drop", "is simulated"),
    ("rings_b", "Thread the", "golden rings"),
    ("result", "Chase the", "perfect pour"),
    ("title_word", "Calm, clever", "water puzzles"),
]


def font(size):
    f = ImageFont.truetype(os.path.join(ROOT, "game/fonts/Fredoka.ttf"), size)
    try:
        f.set_variation_by_axes([600])
    except Exception:
        pass
    return f


def compose(raw, l1, l2, W, H):
    img = Image.new("RGB", (W, H), BG)
    d = ImageDraw.Draw(img)
    # Second-tone hills at the bottom, like the game's backgrounds.
    d.ellipse((-W * 0.4, H * 0.80, W * 0.9, H * 1.3), fill=BG2)
    d.ellipse((W * 0.3, H * 0.84, W * 1.5, H * 1.35), fill=BG2)
    k = W / 1080
    f = font(int(92 * k))
    top = int(110 * k)
    for i, t in enumerate([l1, l2]):
        d.text((W / 2, top + i * int(112 * k)), t, font=f, fill=INK, anchor="mt")
    # Coral hand-drawn swoosh under the caption.
    y = top + int(236 * k)
    pts = [(W / 2 - 170 * k + j * 17 * k, y + (6 * k if j % 2 else -6 * k) * (1 - abs(j - 10) / 12)) for j in range(21)]
    d.line(pts, fill=LINE, width=int(12 * k), joint="curve")
    # The game frame, in a rounded ink-bordered card.
    shot = Image.open(raw).convert("RGB")
    avail_h = H - y - int(90 * k)
    sh = int(avail_h)
    sw = int(sh * shot.width / shot.height)
    shot = shot.resize((sw, sh), Image.LANCZOS)
    x0 = (W - sw) // 2
    y0 = y + int(50 * k)
    r = int(48 * k)
    mask = Image.new("L", (sw, sh), 0)
    ImageDraw.Draw(mask).rounded_rectangle((0, 0, sw - 1, sh - 1), r, fill=255)
    b = int(10 * k)
    d.rounded_rectangle((x0 - b, y0 - b, x0 + sw + b, y0 + sh + b), r + b, fill=INK)
    img.paste(shot, (x0, y0), mask)
    return img


def main(src, out):
    os.makedirs(out, exist_ok=True)
    for i, (name, l1, l2) in enumerate(SHOTS, 1):
        raw = os.path.join(src, name + ".png")
        compose(raw, l1, l2, 1080, 1920).save(os.path.join(out, "play-%d.png" % i))
        compose(raw, l1, l2, 1290, 2796).save(os.path.join(out, "ios-%d.png" % i))
        print("wrote", i, name)


main(sys.argv[1], sys.argv[2])
