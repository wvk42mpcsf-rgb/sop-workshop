"""Compose the three demo images: game icon (512), store thumbnail (1920x1080), UI icon sheet.

Run: python3 compose.py
"""
import math, os
from raster import Renderer, PAL, write_png

OUT = os.path.dirname(os.path.abspath(__file__))
CORAL, YELLOW, MINT = PAL["coral"], PAL["yellow"], PAL["mint"]
BLUE, PURPLE, PINK = PAL["blue"], PAL["purple"], PAL["pink"]
WHITE, INK = PAL["white"], PAL["ink"]


def pillar(r, x, top, w, h, col):
    """Chunky cartoon pillar: rounded cap, left-edge highlight, shaded foot."""
    cap = w * 0.30
    r.round_rect(x - w / 2, top, w, h, w * 0.18, col)
    r.ellipse(x, top + w * 0.20, w * 0.52, w * 0.20, col)
    r.rect(x - w / 2 + w * 0.10, top + cap, w * 0.16, h - cap * 1.4, WHITE, 0.28)
    r.rect(x - w / 2, top + h - w * 0.16, w, w * 0.16, tuple(int(c * 0.80) for c in col))


def waves(r, y, w, amp, col, a, n=3):
    for i in range(n):
        pts = [(0, y + i * amp * 0.9)]
        for k in range(0, w + 1, 8):
            pts.append((k, y + i * amp * 0.9 + math.sin(k / w * math.tau * 2.2 + i) * amp))
        pts.append((w, y + amp * 6))
        pts.append((0, y + amp * 6))
        r.poly(pts, col, a)


def icon(path, size=512):
    """512x512 store icon: dusk sky, sun, three pillars standing in a rising sea."""
    r = Renderer(size, size, ss=3)
    r.vgrad((38, 52, 96), (122, 176, 240), 0, size * 0.66)
    r.vgrad((64, 196, 210), (26, 108, 128), size * 0.60, size)
    r.circle(size * 0.70, size * 0.27, size * 0.152, (176, 210, 246))  # rim first, sun on top
    r.circle(size * 0.70, size * 0.27, size * 0.115, YELLOW)
    sea = size * 0.615
    pillar(r, size * 0.24, sea - size * 0.30, size * 0.15, size * 0.34, CORAL)
    pillar(r, size * 0.50, sea - size * 0.46, size * 0.17, size * 0.50, WHITE)
    pillar(r, size * 0.77, sea - size * 0.24, size * 0.15, size * 0.28, PURPLE)
    waves(r, sea, size, size * 0.022, (150, 232, 240), 0.42)
    for cx, cy, rr in ((size * 0.30, sea + size * 0.05, size * 0.016),
                       (size * 0.62, sea + size * 0.09, size * 0.012),
                       (size * 0.86, sea + size * 0.04, size * 0.010)):
        r.circle(cx, cy, rr, WHITE, 0.75)
    write_png(r.finish(), path)


def thumb(path, w=1920, h=1080):
    """1920x1080 store thumbnail: 12-pillar ring + white middle pillar + rising sea."""
    r = Renderer(w, h, ss=2)
    r.vgrad((27, 35, 64), (86, 138, 210), 0, h * 0.70)
    r.circle(w * 0.76, h * 0.26, h * 0.185, (150, 186, 232))
    r.circle(w * 0.76, h * 0.26, h * 0.145, YELLOW)
    r.circle(w * 0.76, h * 0.26, h * 0.145, WHITE, 0.10)
    r.vgrad((70, 200, 214), (16, 86, 104), h * 0.62, h)
    cx, cy, rx, ry = w * 0.52, h * 0.80, w * 0.40, h * 0.10
    cols = [CORAL, YELLOW, MINT, BLUE, PURPLE, PINK]
    order = [0, 1, 2, 3, 4, 5, 5, 4, 3, 2, 1, 0]
    for i in range(12):
        ang = math.pi * (0.06 + i * (0.88 / 11))
        x = cx - rx * math.cos(ang)
        y = cy + ry * math.sin(ang) * 0.55
        depth = 0.5 + 0.5 * math.sin(ang)
        pw = w * (0.016 + 0.016 * depth)
        ph = h * (0.15 + 0.16 * depth)
        pillar(r, x, y - ph, pw, ph, cols[order[i] % len(cols)])
    pillar(r, cx, h * 0.40, w * 0.036, h * 0.50, WHITE)
    waves(r, h * 0.74, w, h * 0.010, (150, 232, 242), 0.28)
    rar = [(154, 163, 173), (74, 155, 255), (163, 91, 255), (255, 193, 59), (255, 105, 180), (47, 211, 192)]
    for i, c in enumerate(rar):
        r.round_rect(w * 0.045 + i * w * 0.030, h * 0.885, w * 0.021, h * 0.030, h * 0.008, c)
    write_png(r.finish(), path)


def glyphs(path, cell=256, pad=22):
    """The five UI icons the overnight log says are made but not uploaded yet."""
    tiles = ["trophy", "drop", "pillar", "stopwatch", "book"]
    w = cell * len(tiles)
    r = Renderer(w, cell, ss=3)
    r.rect(0, 0, w, cell, (32, 38, 62))
    plate = (46, 54, 84)
    for i, t in enumerate(tiles):
        ox = i * cell
        r.round_rect(ox + pad, pad, cell - pad * 2, cell - pad * 2, cell * 0.16, plate)
        cx, cy, s = ox + cell / 2, cell / 2, cell * 0.52
        if t == "trophy":
            r.round_rect(cx - s * 0.26, cy - s * 0.40, s * 0.52, s * 0.42, s * 0.10, YELLOW)
            r.circle(cx - s * 0.30, cy - s * 0.26, s * 0.11, YELLOW)
            r.circle(cx + s * 0.30, cy - s * 0.26, s * 0.11, YELLOW)
            r.rect(cx - s * 0.05, cy + s * 0.00, s * 0.10, s * 0.16, YELLOW)
            r.round_rect(cx - s * 0.24, cy + s * 0.15, s * 0.48, s * 0.10, s * 0.04, YELLOW)
        elif t == "drop":
            r.poly([(cx, cy - s * 0.44), (cx + s * 0.26, cy + s * 0.10), (cx - s * 0.26, cy + s * 0.10)], BLUE)
            r.circle(cx, cy + s * 0.10, s * 0.26, BLUE)
            r.circle(cx - s * 0.09, cy + s * 0.02, s * 0.07, WHITE, 0.65)
        elif t == "pillar":
            r.round_rect(cx - s * 0.20, cy - s * 0.34, s * 0.40, s * 0.66, s * 0.07, WHITE)
            r.ellipse(cx, cy - s * 0.32, s * 0.21, s * 0.07, WHITE)
            r.rect(cx - s * 0.20, cy + s * 0.20, s * 0.40, s * 0.06, PAL["sea1"])
        elif t == "stopwatch":
            r.circle(cx, cy + s * 0.04, s * 0.30, MINT)
            r.circle(cx, cy + s * 0.04, s * 0.22, plate)
            r.rect(cx - s * 0.06, cy - s * 0.42, s * 0.12, s * 0.10, MINT)
            r.rect(cx - s * 0.02, cy - s * 0.16, s * 0.04, s * 0.18, MINT)
            r.poly([(cx, cy + s * 0.04), (cx + s * 0.14, cy - s * 0.06), (cx + s * 0.14, cy + s * 0.00)], MINT)
        else:
            r.round_rect(cx - s * 0.30, cy - s * 0.34, s * 0.60, s * 0.68, s * 0.06, PURPLE)
            r.rect(cx - s * 0.30, cy - s * 0.34, s * 0.10, s * 0.68, PINK)
            star = []
            for k in range(10):
                ang = -math.pi / 2 + k * math.pi / 5
                rad = s * (0.17 if k % 2 == 0 else 0.075)
                star.append((cx + s * 0.05 + math.cos(ang) * rad, cy + math.sin(ang) * rad))
            r.poly(star, YELLOW)
    write_png(r.finish(), path)


if __name__ == "__main__":
    a = os.path.join(OUT, "sop-icon-512.png"); icon(a)
    b = os.path.join(OUT, "sop-thumbnail-1920x1080.png"); thumb(b)
    c = os.path.join(OUT, "sop-ui-icons-5.png"); glyphs(c)
    for p in (a, b, c):
        print(p, os.path.getsize(p), "bytes")
