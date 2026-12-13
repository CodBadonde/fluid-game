# Icon option B (draft for Conor): one bold idea, readable at small sizes.
# A coral line carries a stream of water into a full tank, through a gold ring.
# Run: python3 tools/make_icon_b.py <out.png>
import sys, math
from PIL import Image, ImageDraw

S = 2048  # drawn at 2x, then scaled down for smooth edges
BG, INK, WATER, RIM, LINE, GOLD = "#f3efe6", "#1f2d3d", "#1f8bff", "#9fdcff", "#ff6a3d", "#f5b400"
im = Image.new("RGBA", (S, S), (0, 0, 0, 0))
d = ImageDraw.Draw(im)
d.rounded_rectangle([0, 0, S - 1, S - 1], radius=440, fill=BG)

def thick(pts, w, col):
    d.line(pts, fill=col, width=w, joint="curve")
    for p in (pts[0], pts[-1]):
        d.ellipse([p[0] - w / 2, p[1] - w / 2, p[0] + w / 2, p[1] + w / 2], fill=col)

# Tank (bottom right), mostly full.
tx0, ty0, tx1, ty1 = 980, 1100, 1780, 1800
d.rounded_rectangle([tx0, ty0 + 230, tx1, ty1], radius=110, fill=WATER)
d.rectangle([tx0, ty0 + 230, tx1, ty0 + 262], fill=RIM)
d.rounded_rectangle([tx0 - 40, ty0, tx1 + 40, ty1 + 40], radius=150, outline=INK, width=80)
d.rectangle([tx0 + 40, ty0 - 50, tx1 - 40, ty0 + 30], fill=BG)
# Water stream: rides the line, then curves down into the tank.
stream = [(330, 520), (620, 690), (900, 860), (1080, 980), (1180, 1080), (1240, 1200), (1260, 1340)]
thick(stream, 150, WATER)
# The drawn line under the stream.
thick([(260, 640), (1050, 1080)], 110, LINE)
# Gold ring the stream passes through.
d.ellipse([500, 380, 840, 720], outline=GOLD, width=70)
out = im.resize((1024, 1024), Image.LANCZOS)
out.save(sys.argv[1])
