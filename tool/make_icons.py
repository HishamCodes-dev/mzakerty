"""Draws the م launcher icon as one hand-drawn filled outline and writes every
Android asset: legacy PNGs, adaptive icon vectors, notification silhouette."""
import math
import os

from PIL import Image

ROOT = '/tmp/build/mzakerty'
RES = f'{ROOT}/android/app/src/main/res'
TEAL = (14, 124, 134, 255)
WHITE = (255, 255, 255, 255)
CANVAS = 1000.0


def wobble(theta, amount=0.014, phase=1.1):
    """A touch of hand-drawn irregularity, deterministic."""
    return 1.0 + amount * math.sin(3 * theta + phase) + 0.006 * math.sin(7 * theta)


def circle(cx, cy, r, cw=True, n=120):
    pts = []
    for i in range(n):
        t = 2 * math.pi * i / n * (1 if cw else -1)
        rr = r * wobble(t)
        pts.append((cx + rr * math.cos(t), cy + rr * math.sin(t)))
    return pts


def catmull(points, samples=14):
    """Smooth a hand-placed centreline."""
    out = []
    p = [points[0]] + list(points) + [points[-1]]
    for i in range(len(p) - 3):
        p0, p1, p2, p3 = p[i], p[i + 1], p[i + 2], p[i + 3]
        for s in range(samples):
            t = s / samples
            t2, t3 = t * t, t * t * t
            x = 0.5 * ((2 * p1[0]) + (-p0[0] + p2[0]) * t +
                       (2 * p0[0] - 5 * p1[0] + 4 * p2[0] - p3[0]) * t2 +
                       (-p0[0] + 3 * p1[0] - 3 * p2[0] + p3[0]) * t3)
            y = 0.5 * ((2 * p1[1]) + (-p0[1] + p2[1]) * t +
                       (2 * p0[1] - 5 * p1[1] + 4 * p2[1] - p3[1]) * t2 +
                       (-p0[1] + 3 * p1[1] - 3 * p2[1] + p3[1]) * t3)
            out.append((x, y))
    out.append(points[-1])
    return out


def stroke(centre, widths, samples=14):
    """Closes a variable-width brush stroke into one contour."""
    pts = catmull(centre, samples)
    # widths along the original control points, resampled by arc length
    n = len(pts)
    left, right = [], []
    for i, (x, y) in enumerate(pts):
        if i == 0:
            dx, dy = pts[1][0] - x, pts[1][1] - y
        elif i == n - 1:
            dx, dy = x - pts[-2][0], y - pts[-2][1]
        else:
            dx, dy = pts[i + 1][0] - pts[i - 1][0], pts[i + 1][1] - pts[i - 1][1]
        length = math.hypot(dx, dy) or 1.0
        nx, ny = -dy / length, dx / length
        f = i / (n - 1)
        idx = f * (len(widths) - 1)
        lo = int(idx)
        hi = min(lo + 1, len(widths) - 1)
        w = widths[lo] + (widths[hi] - widths[lo]) * (idx - lo)
        left.append((x + nx * w, y + ny * w))
        right.append((x - nx * w, y - ny * w))
    # round the tip: half a circle from the left edge round to the right edge
    tip = pts[-1]
    tip_w = widths[-1]
    dx, dy = pts[-1][0] - pts[-2][0], pts[-1][1] - pts[-2][1]
    length = math.hypot(dx, dy) or 1.0
    nx, ny = -dy / length, dx / length
    ang0 = math.atan2(ny, nx)
    arc = []
    for k in range(1, 12):
        a = ang0 - math.pi * k / 12
        arc.append((tip[0] + tip_w * math.cos(a), tip[1] + tip_w * math.sin(a)))
    # round the start the same way, sweeping backwards through the tail
    start = pts[0]
    start_w = widths[0]
    dx0, dy0 = pts[0][0] - pts[1][0], pts[0][1] - pts[1][1]
    length0 = math.hypot(dx0, dy0) or 1.0
    nx0, ny0 = -dy0 / length0, dx0 / length0
    ang_start = math.atan2(ny0, nx0)
    cap = []
    for k in range(1, 12):
        a = ang_start + math.pi - math.pi * k / 12
        cap.append((start[0] + start_w * math.cos(a), start[1] + start_w * math.sin(a)))
    return cap + left + arc + list(reversed(right))


# The letter: a round head with its counter, and a tail that hangs from the
# head's left side, drops, then sweeps right and ends with a soft hook.
HEAD_CX, HEAD_CY = 600.0, 706.0
CONTOURS = [
    circle(HEAD_CX, HEAD_CY, 200, cw=True),          # head, outer edge
    circle(HEAD_CX, HEAD_CY, 100, cw=False),         # counter
    stroke(
        [(506, 600), (466, 430), (436, 310), (472, 206), (582, 152), (668, 170)],
        [94, 92, 88, 80, 62, 44],
    ),
]


def bounds(contours):
    xs = [p[0] for c in contours for p in c]
    ys = [p[1] for c in contours for p in c]
    return min(xs), min(ys), max(xs), max(ys)


X0, Y0, X1, Y1 = bounds(CONTOURS)
GW, GH = X1 - X0, Y1 - Y0


def fill(masks, S):
    """Nonzero winding scanline fill of the letter in pixel space."""
    img = Image.new('1', (S, S), 0)
    px = img.load()
    edges = []
    for c in masks:
        for i in range(len(c)):
            x1, y1 = c[i]
            x2, y2 = c[(i + 1) % len(c)]
            if y1 != y2:
                edges.append((x1, y1, x2, y2))
    for y in range(S):
        sy = y + 0.5
        hits = []
        for x1, y1, x2, y2 in edges:
            if (y1 <= sy < y2) or (y2 <= sy < y1):
                t = (sy - y1) / (y2 - y1)
                hits.append((x1 + t * (x2 - x1), 1 if y2 > y1 else -1))
        hits.sort()
        wind = 0
        for i in range(len(hits) - 1):
            wind += hits[i][1]
            if wind != 0:
                for x in range(max(0, int(round(hits[i][0]))), min(S, int(round(hits[i + 1][0])))):
                    px[x, y] = 1
    return img


def letter_pixels(S, height_frac, max_width_frac=0.74):
    k = (S * height_frac) / GH
    if GW * k > S * max_width_frac:
        k = (S * max_width_frac) / GW
    ox = (S - GW * k) / 2 - X0 * k
    oy = (S - GH * k) / 2 - Y0 * k
    return [[(p[0] * k + ox, S - (p[1] * k + oy)) for p in c] for c in CONTOURS]


def draw(size, height_frac, bg=None, rounded=None, circle_bg=False, ss=4):
    S = size * ss
    base = Image.new('RGBA', (S, S), (0, 0, 0, 0))
    if bg is not None:
        d = ImageDraw.Draw(base)
        if circle_bg:
            d.ellipse([0, 0, S - 1, S - 1], fill=bg)
        elif rounded is not None:
            d.rounded_rectangle([0, 0, S - 1, S - 1], radius=int(S * rounded), fill=bg)
        else:
            d.rectangle([0, 0, S - 1, S - 1], fill=bg)
    mask = fill(letter_pixels(S, height_frac), S).convert('L').point(lambda v: 255 if v else 0)
    base = Image.composite(Image.new('RGBA', (S, S), WHITE), base, mask)
    return base.resize((size, size), Image.LANCZOS)


def path_data(viewport, height_frac, max_width_frac=0.74):
    k = (viewport * height_frac) / GH
    if GW * k > viewport * max_width_frac:
        k = (viewport * max_width_frac) / GW
    ox = (viewport - GW * k) / 2 - X0 * k
    oy = (viewport - GH * k) / 2 - Y0 * k
    parts = []
    for c in CONTOURS:
        pts = [(p[0] * k + ox, viewport - (p[1] * k + oy)) for p in c]
        parts.append('M' + ' L'.join(f'{x:.2f},{y:.2f}' for x, y in pts) + ' Z')
    return ' '.join(parts)


def vector(viewport, height_frac, color='#FFFFFFFF'):
    return f'''<?xml version="1.0" encoding="utf-8"?>
<vector xmlns:android="http://schemas.android.com/apk/res/android"
    android:width="{viewport}dp"
    android:height="{viewport}dp"
    android:viewportWidth="{viewport}"
    android:viewportHeight="{viewport}">
    <path
        android:fillColor="{color}"
        android:fillType="nonZero"
        android:pathData="{path_data(viewport, height_frac)}" />
</vector>
'''


from PIL import ImageDraw  # noqa: E402  (used by draw)

DENSITIES = {'mdpi': 48, 'hdpi': 72, 'xhdpi': 96, 'xxhdpi': 144, 'xxxhdpi': 192}
for name, px in DENSITIES.items():
    folder = f'{RES}/mipmap-{name}'
    os.makedirs(folder, exist_ok=True)
    draw(px, 0.52, bg=TEAL, rounded=0.20).save(f'{folder}/ic_launcher.png')
    draw(px, 0.48, bg=TEAL, circle_bg=True).save(f'{folder}/ic_launcher_round.png')

os.makedirs(f'{RES}/drawable', exist_ok=True)
os.makedirs(f'{RES}/mipmap-anydpi-v26', exist_ok=True)
open(f'{RES}/drawable/ic_launcher_foreground.xml', 'w').write(vector(108, 0.46))
open(f'{RES}/drawable/ic_launcher_monochrome.xml', 'w').write(vector(108, 0.46))
open(f'{RES}/drawable/ic_stat_notify.xml', 'w').write(vector(24, 0.70))
open(f'{RES}/values/colors.xml', 'w').write('''<?xml version="1.0" encoding="utf-8"?>
<resources>
    <color name="ic_launcher_background">#0E7C86</color>
</resources>
''')
for f in ('ic_launcher.xml', 'ic_launcher_round.xml'):
    open(f'{RES}/mipmap-anydpi-v26/{f}', 'w').write('''<?xml version="1.0" encoding="utf-8"?>
<adaptive-icon xmlns:android="http://schemas.android.com/apk/res/android">
    <background android:drawable="@color/ic_launcher_background" />
    <foreground android:drawable="@drawable/ic_launcher_foreground" />
    <monochrome android:drawable="@drawable/ic_launcher_monochrome" />
</adaptive-icon>
''')

os.makedirs('/downloads', exist_ok=True)
sheet = Image.new('RGBA', (900, 320), (245, 246, 247, 255))
sheet.alpha_composite(draw(192, 0.52, bg=TEAL, rounded=0.20), (20, 64))
sheet.alpha_composite(draw(96, 0.52, bg=TEAL, rounded=0.20), (240, 112))
sheet.alpha_composite(draw(48, 0.52, bg=TEAL, rounded=0.20), (356, 136))
sheet.alpha_composite(draw(48, 0.48, bg=TEAL, circle_bg=True), (424, 136))
sheet.alpha_composite(draw(192, 0.46, bg=TEAL, circle_bg=True), (492, 64))
# one silhouette only, at its real 24 dp size, inside a dark status-bar strip
strip = Image.new('RGBA', (150, 64), (32, 36, 40, 255))
sheet.alpha_composite(strip, (700, 128))
sheet.alpha_composite(draw(24, 0.70), (763, 148))
sheet.save('/downloads/icon-preview.png')
print('icons written; glyph box', (X0, Y0, X1, Y1))
