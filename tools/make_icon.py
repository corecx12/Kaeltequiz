"""Erzeugt das App-Icon (1024x1024, ohne Transparenz): Schneeflocke mit Thermometer."""
import math
import sys
from pathlib import Path

from PIL import Image, ImageDraw, ImageFilter

S = 2048  # doppelt zeichnen, dann verkleinern (Kantenglättung)
OUT = Path(sys.argv[1]) if len(sys.argv) > 1 else Path("icon.png")


def lerp(a, b, t):
    return tuple(int(a[i] + (b[i] - a[i]) * t) for i in range(3))


img = Image.new("RGB", (S, S))
top, bottom = (18, 74, 150), (46, 178, 238)
px = img.load()
for y in range(S):
    for x in range(S):
        t = (x * 0.35 + y * 0.65) / S
        px[x, y] = lerp(top, bottom, min(1, t))

# weicher Lichtschein oben links
glow = Image.new("L", (S, S), 0)
ImageDraw.Draw(glow).ellipse((-400, -500, 1300, 1100), fill=55)
glow = glow.filter(ImageFilter.GaussianBlur(220))
img = Image.composite(Image.new("RGB", (S, S), (255, 255, 255)), img, glow)

d = ImageDraw.Draw(img)
white = (255, 255, 255)

# Schneeflocke
cx, cy, r = 800, 1024, 560
w = 92
for k in range(6):
    a = math.radians(90 + k * 60)
    ex, ey = cx + r * math.cos(a), cy - r * math.sin(a)
    d.line((cx, cy, ex, ey), fill=white, width=w)
    d.ellipse((ex - w / 2, ey - w / 2, ex + w / 2, ey + w / 2), fill=white)
    for frac, blen in ((0.55, 230), (0.8, 150)):
        bx, by = cx + r * frac * math.cos(a), cy - r * frac * math.sin(a)
        for side in (-1, 1):
            b = a + side * math.radians(45)
            tx, ty = bx + blen * math.cos(b), by - blen * math.sin(b)
            d.line((bx, by, tx, ty), fill=white, width=int(w * 0.8))
            rr = w * 0.4
            d.ellipse((tx - rr, ty - rr, tx + rr, ty + rr), fill=white)
hub = 150
d.ellipse((cx - hub, cy - hub, cx + hub, cy + hub), fill=white)
d.ellipse((cx - 70, cy - 70, cx + 70, cy + 70), fill=(36, 130, 205))

# Thermometer
tx, t_top, t_bot = 1650, 420, 1380
tw = 190
bulb = 230
outline = 34
d.rounded_rectangle((tx - tw / 2 - outline, t_top - outline, tx + tw / 2 + outline, t_bot),
                    radius=tw / 2 + outline, fill=white)
d.ellipse((tx - bulb - outline, t_bot + 60 - bulb - outline, tx + bulb + outline, t_bot + 60 + bulb + outline),
          fill=white)
cold = (30, 120, 210)
d.rounded_rectangle((tx - tw / 2 + 30, 900, tx + tw / 2 - 30, t_bot + 40), radius=60, fill=cold)
d.ellipse((tx - bulb + 40, t_bot + 60 - bulb + 40, tx + bulb - 40, t_bot + 60 + bulb - 40), fill=cold)
for i, yy in enumerate(range(520, 1300, 130)):
    length = 120 if i % 2 == 0 else 70
    d.line((tx + tw / 2 + outline + 30, yy, tx + tw / 2 + outline + 30 + length, yy), fill=white, width=30)

img = img.resize((1024, 1024), Image.LANCZOS)
OUT.parent.mkdir(parents=True, exist_ok=True)
img.save(OUT, "PNG")
print(f"Icon gespeichert: {OUT}")
