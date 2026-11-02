"""Cline art generator — no Pillow, no deps.

Writes PNGs with pure Python (zlib + struct) and a small 3x supersampled rasterizer:
gradients, polygons, circles, rounded rects, strokes. Text is added afterwards with
ImageMagick (DejaVu-Bold stands in for the game's FredokaOne, which is not installed here).

Palette: the SOP shop/arena colours (coral, yellow, mint, blue, purple, pink; white middle
pillar) plus the SopUI rarity colours.
"""
import math, struct, zlib

W3 = 3  # supersample factor

PAL = {
    "coral":  (255, 107, 107),
    "yellow": (255, 209, 102),
    "mint":   (107, 227, 162),
    "blue":   (107, 184, 255),
    "purple": (180, 140, 255),
    "pink":   (255, 140, 198),
    "white":  (255, 247, 238),
    "deep":   (27, 34, 58),
    "sea1":   (47, 182, 200),
    "sea2":   (29, 122, 140),
    "ink":    (24, 26, 44),
}


def hexed(c):
    return "#%02X%02X%02X" % c


class Canvas:
    def __init__(self, w, h, bg=(255, 255, 255)):
        self.w, self.h = w, h
        self.buf = bytearray(bg * (w * h))

    def _set(self, x, y, c, a=1.0):
        if 0 <= x < self.w and 0 <= y < self.h:
            i = (y * self.w + x) * 3
            if a >= 1.0:
                self.buf[i:i + 3] = bytes(c)
            else:
                inv = 1.0 - a
                self.buf[i] = int(self.buf[i] * inv + c[0] * a)
                self.buf[i + 1] = int(self.buf[i + 1] * inv + c[1] * a)
                self.buf[i + 2] = int(self.buf[i + 2] * inv + c[2] * a)

    # --- vertical gradient background
    def vgrad(self, top, bottom, y0=0, y1=None):
        y1 = self.h if y1 is None else y1
        span = max(1, y1 - y0)
        for y in range(y0, y1):
            t = (y - y0) / span
            c = tuple(int(top[k] + (bottom[k] - top[k]) * t) for k in range(3))
            for x in range(self.w):
                self._set(x, y, c)

    # --- filled shapes (supersampled by drawing in a big canvas then averaging)
    def _poly(self, pts, c, a=1.0):
        """Even-odd scanline fill of a polygon in supersampled space."""
        ys = [p[1] for p in pts]
        for y in range(max(0, int(min(ys))), min(self.h, int(max(ys)) + 1)):
            xs = []
            for i in range(len(pts)):
                x1, y1 = pts[i]
                x2, y2 = pts[(i + 1) % len(pts)]
                if y1 == y2:
                    continue
                if (y >= y1) != (y >= y2):
                    xs.append(x1 + (y - y1) * (x2 - x1) / (y2 - y1))
            xs.sort()
            for i in range(0, len(xs) - 1, 2):
                for x in range(int(math.ceil(xs[i])), int(xs[i + 1]) + 1):
                    self._set(x, y, c, a)


class Renderer:
    """Draws at SS times the size, then box-downsamples into the real canvas."""

    def __init__(self, w, h, ss=W3):
        self.w, self.h, self.ss = w, h, ss
        self.big = Canvas(w * ss, h * ss)

    def rect(self, x, y, w, h, c, a=1.0):
        s = self.ss
        self.big._poly([(x * s, y * s), ((x + w) * s, y * s), ((x + w) * s, (y + h) * s), (x * s, (y + h) * s)], c, a)

    def poly(self, pts, c, a=1.0):
        s = self.ss
        self.big._poly([(x * s, y * s) for x, y in pts], c, a)

    def circle(self, cx, cy, r, c, a=1.0):
        s = self.ss
        pts = [(cx * s + math.cos(i / 64 * math.tau) * r * s, cy * s + math.sin(i / 64 * math.tau) * r * s) for i in range(64)]
        self.big._poly(pts, c, a)

    def ellipse(self, cx, cy, rx, ry, c, a=1.0):
        s = self.ss
        pts = [(cx * s + math.cos(i / 96 * math.tau) * rx * s, cy * s + math.sin(i / 96 * math.tau) * ry * s) for i in range(96)]
        self.big._poly(pts, c, a)

    def round_rect(self, x, y, w, h, r, c, a=1.0):
        pts = []
        for cx, cy, a0 in ((x + r, y + r, 180), (x + w - r, y + r, 270), (x + w - r, y + h - r, 0), (x + r, y + h - r, 90)):
            for i in range(13):
                ang = math.radians(a0 + i * 90 / 12)
                pts.append((cx + math.cos(ang) * r, cy + math.sin(ang) * r))
        self.poly(pts, c, a)

    def vgrad(self, top, bottom, y0, y1):
        """Gradient in the big canvas (used for sky / sea)."""
        s = self.ss
        span = max(1, (y1 - y0))
        for y in range(int(y0 * s), min(self.big.h, int(y1 * s))):
            t = (y / s - y0) / span
            c = tuple(int(top[k] + (bottom[k] - top[k]) * t) for k in range(3))
            for x in range(self.big.w):
                self.big._set(x, y, c)

    def finish(self):
        s, out = self.ss, Canvas(self.w, self.h)
        for y in range(self.h):
            for x in range(self.w):
                r = g = b = 0
                for dy in range(s):
                    base = ((y * s + dy) * self.big.w + x * s) * 3
                    for dx in range(s):
                        i = base + dx * 3
                        r += self.big.buf[i]
                        g += self.big.buf[i + 1]
                        b += self.big.buf[i + 2]
                n = s * s
                out._set(x, y, (r // n, g // n, b // n))
        return out


def write_png(canvas, path):
    raw = bytearray()
    for y in range(canvas.h):
        raw.append(0)
        raw += canvas.buf[y * canvas.w * 3:(y + 1) * canvas.w * 3]
    def chunk(tag, data):
        c = struct.pack(">I", len(data)) + tag + data
        return c + struct.pack(">I", zlib.crc32(tag + data) & 0xFFFFFFFF)
    png = (b"\x89PNG\r\n\x1a\n"
           + chunk(b"IHDR", struct.pack(">IIBBBBB", canvas.w, canvas.h, 8, 2, 0, 0, 0))
           + chunk(b"IDAT", zlib.compress(bytes(raw), 9))
           + chunk(b"IEND", b""))
    open(path, "wb").write(png)
    return path
