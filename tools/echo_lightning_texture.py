"""Generates textures/echo_lightning.tga (default) or textures/farseer_rage.tga (argument "bloodlust"): a spell alert
image in the shape of textures/echo_of_the_elements (the
left side of the Clearcasting spell alert, CombatCDs.lua: a crescent bulging to the left, 128 x 256), drawn as
lightning in the style of the game's lightning (Fulmination, Lightning Shield): a white-hot jagged main bolt along
the crescent with light blue and deep blue glow, a thinner second bolt winding around it, forked side branches, a
soft blue haze filling the crescent and a few sparks. Transparent background (alpha), the overlay is drawn with the
normal blend mode.

The crescent's center line and width were measured from echo_of_the_elements.blp (alpha-weighted center per row).
"bloodlust" (Rage of the Farseer): in the style of the Bloodlust effect (the swirling red ring above the head): no
bolts, soft strands of crimson energy winding along the crescent over a dark red smoky haze, orange-red where they
overlap, a few faint motes; optionally (style setting mask) a glowing war mask in the middle (after the emblem of the
Bloodlust effect), off as the addon shows the game's Bloodlust head model there.

Plain Python, no dependencies: python tools/echo_lightning_texture.py [bloodlust]
"""
import math
import os
import random
import struct
import sys

WIDTH, HEIGHT = 128, 256  # pixels of the texture
SS = 3  # supersampling per axis
STYLE = sys.argv[1] if len(sys.argv) > 1 else "lightning"
STYLES = {
    # seed, output file, colors: haze, glow from low over middle to high energy, core
    "lightning": dict(seed=7, file="echo_lightning.tga",
                      deep=(0.10, 0.22, 1.00), low=(0.25, 0.50, 1.00), mid=(0.62, 0.85, 1.00), high=(1.0, 1.0, 1.0)),
    "bloodlust": dict(seed=11, file="farseer_rage.tga",
                      mask=False,  # the drawn war mask (draw_mask); off: the addon shows the game's Bloodlust model there
                      deep=(0.42, 0.00, 0.02), low=(0.80, 0.03, 0.02), mid=(1.00, 0.18, 0.05), high=(1.0, 0.48, 0.20)),
}
if STYLE not in STYLES:
    sys.exit("unknown style " + STYLE + ", known: " + ", ".join(STYLES))
CONF = STYLES[STYLE]
SEED = CONF["seed"]

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "textures", CONF["file"])

# center line of the crescent (pixels of the 128 x 256 image), top to bottom, and its half width there
CURVE = [
    (92, 10, 2), (84, 24, 5), (74, 40, 9), (64, 58, 13), (55, 78, 16), (47, 100, 18), (43, 122, 18),
    (45, 144, 17), (51, 166, 15), (58, 188, 12), (66, 206, 8), (76, 222, 5), (86, 236, 2),
]

W, H = WIDTH * SS, HEIGHT * SS
rng = random.Random(SEED)


def catmull_rom(points, steps):
    """smooth curve through the points: list of (x, y, w)"""
    pts = [points[0]] + points + [points[-1]]
    out = []
    for i in range(1, len(pts) - 2):
        p0, p1, p2, p3 = pts[i - 1], pts[i], pts[i + 1], pts[i + 2]
        for s in range(steps):
            t = s / steps
            t2, t3 = t * t, t * t * t
            out.append(tuple(
                0.5 * (2 * b + (-a + c) * t + (2 * a - 5 * b + 4 * c - d) * t2 + (-a + 3 * b - 3 * c + d) * t3)
                for a, b, c, d in zip(p0, p1, p2, p3)))
    out.append(points[-1])
    return out


CENTER = [(x * SS, y * SS, w * SS) for x, y, w in catmull_rom(CURVE, 24)]


def normal_at(i):
    a = CENTER[max(0, i - 1)]
    b = CENTER[min(len(CENTER) - 1, i + 1)]
    dx, dy = b[0] - a[0], b[1] - a[1]
    length = math.hypot(dx, dy) or 1
    return -dy / length, dx / length


# buffers: haze (max), glow energy (additive), core (max)
haze = [0.0] * (W * H)
glow = [0.0] * (W * H)
core = [0.0] * (W * H)


def splat_haze(cx, cy, radius, strength):
    r = int(radius * 2.2) + 1
    for y in range(max(0, int(cy) - r), min(H, int(cy) + r + 1)):
        dy = y - cy
        row = y * W
        for x in range(max(0, int(cx) - r), min(W, int(cx) + r + 1)):
            dx = x - cx
            v = strength * math.exp(-(dx * dx + dy * dy) / (radius * radius))
            if v > haze[row + x]:
                haze[row + x] = v


def draw_segment(x0, y0, x1, y1, core_width, glow_width, intensity):
    """a bolt segment: a hard bright core (max) and a soft glow (additive, per length so it doesn't depend on the
    number of segments)"""
    dx, dy = x1 - x0, y1 - y0
    length2 = dx * dx + dy * dy or 1e-6
    reach = glow_width * 2.5
    seg_len = math.sqrt(length2)
    for y in range(max(0, int(min(y0, y1) - reach)), min(H, int(max(y0, y1) + reach) + 1)):
        row = y * W
        for x in range(max(0, int(min(x0, x1) - reach)), min(W, int(max(x0, x1) + reach) + 1)):
            t = ((x - x0) * dx + (y - y0) * dy) / length2
            t = 0.0 if t < 0 else 1.0 if t > 1 else t
            px, py = x0 + dx * t - x, y0 + dy * t - y
            d2 = px * px + py * py
            g = intensity * math.exp(-d2 / (glow_width * glow_width)) * seg_len / glow_width * 0.35
            glow[row + x] += g
            if core_width > 0:
                d = math.sqrt(d2)
                c = intensity * max(0.0, min(1.0, core_width - d + 0.5))
                if c > core[row + x]:
                    core[row + x] = c


def displace(points, roughness, depth):
    """midpoint displacement of a polyline, perpendicular to each segment"""
    for _ in range(depth):
        out = [points[0]]
        for (x0, y0), (x1, y1) in zip(points, points[1:]):
            dx, dy = x1 - x0, y1 - y0
            length = math.hypot(dx, dy)
            off = rng.uniform(-1, 1) * length * roughness
            out.append(((x0 + x1) / 2 - dy / (length or 1) * off, (y0 + y1) / 2 + dx / (length or 1) * off))
            out.append((x1, y1))
        points = out
    return points


def taper(i, n):
    """thinner and dimmer towards the ends of the crescent"""
    t = max(0.0, min(1.0, i / max(1, n - 1)))
    return max(0.0, math.sin(math.pi * t)) ** 0.6


def draw_bolt(points, core_width, glow_width, intensity):
    n = len(points)
    for i, ((x0, y0), (x1, y1)) in enumerate(zip(points, points[1:])):
        k = taper(i + 0.5, n - 1) if n > 2 else 1
        draw_segment(x0, y0, x1, y1, core_width * (0.35 + 0.65 * k), glow_width * (0.5 + 0.5 * k),
                     intensity * (0.4 + 0.6 * k))


def bolt_along_curve(spread, phase):
    """a jagged bolt following the crescent: control points every few curve samples, pushed sideways within the
    crescent's width, then broken up by midpoint displacement"""
    pts = []
    step = 6
    for i in range(0, len(CENTER), step):
        x, y, w = CENTER[i]
        nx, ny = normal_at(i)
        off = (math.sin(i * 0.09 + phase) * 0.6 + rng.uniform(-0.3, 0.3)) * w * spread
        pts.append((x + nx * off, y + ny * off))
    x, y, _ = CENTER[-1]
    pts.append((x, y))
    return displace(pts, 0.22, 3)


def branch(x, y, angle, length, width, intensity, depth):
    ex, ey = x + math.cos(angle) * length, y + math.sin(angle) * length
    pts = displace([(x, y), (ex, ey)], 0.3, 3)
    for (x0, y0), (x1, y1) in zip(pts, pts[1:]):
        draw_segment(x0, y0, x1, y1, width, width * 3.5, intensity)
    if depth > 0:
        for _ in range(rng.randint(1, 2)):
            j = rng.randint(len(pts) // 3, len(pts) - 1)
            bx, by = pts[j]
            branch(bx, by, angle + rng.uniform(-0.9, 0.9), length * rng.uniform(0.35, 0.6), width * 0.7,
                   intensity * 0.8, depth - 1)


# haze filling the crescent
HAZE = (1.1, 0.85) if STYLE == "lightning" else (1.45, 0.75)  # radius (crescent widths), strength
for i, (x, y, w) in enumerate(CENTER):
    if i % 2 == 0:
        splat_haze(x, y, w * HAZE[0], HAZE[1] * taper(i, len(CENTER)) ** 0.7)

if STYLE == "lightning":
    # second, thinner bolt winding around the main one
    draw_bolt(bolt_along_curve(0.9, 2.0), 0.9 * SS, 3.5 * SS, 0.7)
    # main bolt
    main = bolt_along_curve(0.45, 0.0)
    draw_bolt(main, 1.3 * SS, 4.5 * SS, 0.85)

    # branches off the main bolt, mostly outward and along the curve
    n = len(main)
    for _ in range(20):
        j = rng.randint(n // 8, n - n // 8)
        x, y = main[j]
        ci = min(len(CENTER) - 1, int(j / n * len(CENTER)))
        nx, ny = normal_at(ci)
        tx, ty = ny, -nx  # downwards along the curve
        side = rng.choice((-1, 1))
        along = rng.choice((-1, 1))
        angle = math.atan2(ny * side * 0.7 + ty * along, nx * side * 0.7 + tx * along) + rng.uniform(-0.3, 0.3)
        k = taper(j, n)
        branch(x, y, angle, CENTER[ci][2] * rng.uniform(0.6, 1.0) + 3 * SS, 0.6 * SS, 0.7 * k, 2)

    # sparks
    for _ in range(22):
        i = rng.randint(len(CENTER) // 10, len(CENTER) - len(CENTER) // 10)
        x, y, w = CENTER[i]
        nx, ny = normal_at(i)
        off = rng.uniform(-1.3, 1.3) * w
        sx, sy = x + nx * off, y + ny * off
        draw_segment(sx, sy, sx + rng.uniform(-1, 1), sy + rng.uniform(-1, 1), 0.7 * SS, 1.8 * SS,
                     rng.uniform(0.5, 0.9) * taper(i, len(CENTER)))

else:
    # Bloodlust: swirling strands of crimson energy along the crescent (glow only, no hard core), winding around each
    # other across its width; where they overlap the glow turns orange-red, a few faint motes around it
    # the last strands are wide ones near the middle: the glowing core of the band
    for strand in range(54):
        is_core = strand >= 46
        n = len(CENTER)
        span = rng.uniform(0.35, 0.95) if not is_core else rng.uniform(0.7, 0.95)
        t0 = rng.uniform(0, 1 - span)
        i0, i1 = int(t0 * n), min(n - 1, int((t0 + span) * n))
        base = rng.uniform(-0.75, 0.75) if not is_core else rng.uniform(-0.2, 0.2)
        amp = rng.uniform(0.15, 0.45) if not is_core else rng.uniform(0.05, 0.2)
        freq = rng.uniform(1.5, 4.0)
        phase = rng.uniform(0, 2 * math.pi)
        width = (rng.uniform(1.0, 2.6) if not is_core else rng.uniform(3.5, 5.0)) * SS
        strength = rng.uniform(0.10, 0.22) if not is_core else rng.uniform(0.12, 0.18)
        prev = None
        for i in range(i0, i1 + 1, 3):
            x, y, w = CENTER[i]
            nx, ny = normal_at(i)
            t = (i - i0) / max(1, i1 - i0)
            off = (base + amp * math.sin(freq * 2 * math.pi * t + phase)) * w
            px, py = x + nx * off, y + ny * off
            # strands fade in and out at their ends and towards the ends of the crescent
            k = math.sin(math.pi * t) * taper(i, n)
            if prev:
                draw_segment(prev[0], prev[1], px, py, 0, width * (0.6 + 0.4 * k), strength * k)
            prev = (px, py)
    for _ in range(16):
        i = rng.randint(len(CENTER) // 8, len(CENTER) - len(CENTER) // 8)
        x, y, w = CENTER[i]
        nx, ny = normal_at(i)
        off = rng.uniform(-1.5, 1.5) * w
        sx, sy = x + nx * off, y + ny * off
        draw_segment(sx, sy, sx + 0.5, sy + 0.5, 0, 1.6 * SS, rng.uniform(0.25, 0.5) * taper(i, len(CENTER)))


# colors of the style: haze, glow from low over middle to high energy (also the core)
DEEP = CONF["deep"]
BLUE = CONF["low"]
LIGHT = CONF["mid"]
WHITE = CONF["high"]


def mix(c1, c2, t):
    return tuple(a + (b - a) * t for a, b in zip(c1, c2))


def shade(h, g, c):
    """premultiplied (r, g, b, a)"""
    e = g + c * 1.5
    if e < 0.5:
        col = mix(BLUE, LIGHT, e / 0.5)
    elif e < 1.2:
        col = mix(LIGHT, WHITE, (e - 0.5) / 0.7)
    else:
        col = WHITE
    a = 1 - math.exp(-e * 1.6)
    # haze below the lightning
    ha = h * (1 - a)
    r = col[0] * a + DEEP[0] * ha
    gg = col[1] * a + DEEP[1] * ha
    b = col[2] * a + DEEP[2] * ha
    return r, gg, b, a + ha


def write_tga(path, width, height, pixels):
    """pixels: rows top to bottom of straight (r, g, b, a) floats 0..1"""
    header = struct.pack("<BBBHHBHHHHBB", 0, 0, 2, 0, 0, 0, 0, 0, width, height, 32, 0x28)
    data = bytearray()
    for row in pixels:
        for r, g, b, a in row:
            data += bytes((clamp8(b), clamp8(g), clamp8(r), clamp8(a)))
    with open(path, "wb") as f:
        f.write(header)
        f.write(data)


def clamp8(v):
    return max(0, min(255, round(v * 255)))


# Bloodlust: a glowing war mask in the middle of the swirl (own drawing after the emblem of the Bloodlust effect): a
# wooden board with a gold outline, red wood grain, angry slanted glowing eyes and a W-shaped jagged lower edge, an
# orange glow around it. Symmetric, so the mirrored right side looks the same. Layer drawn over the swirl.
mask_layer = {}  # sample index -> straight (r, g, b, a)


def inside(px, py, poly):
    result = False
    j = len(poly) - 1
    for i in range(len(poly)):
        xi, yi = poly[i]
        xj, yj = poly[j]
        if (yi > py) != (yj > py) and px < (xj - xi) * (py - yi) / (yj - yi) + xi:
            result = not result
        j = i
    return result


def edge_distance(px, py, poly):
    best = 1e9
    for i in range(len(poly)):
        x0, y0 = poly[i - 1]
        x1, y1 = poly[i]
        dx, dy = x1 - x0, y1 - y0
        t = max(0.0, min(1.0, ((px - x0) * dx + (py - y0) * dy) / (dx * dx + dy * dy)))
        best = min(best, math.hypot(x0 + dx * t - px, y0 + dy * t - py))
    return best


def nearest_edge(px, py, poly):
    """distance to the polygon's outline and the unit normal of the nearest edge (pointing to the right of the
    edge's direction)"""
    best, normal = 1e9, (0.0, 0.0)
    for i in range(len(poly)):
        x0, y0 = poly[i - 1]
        x1, y1 = poly[i]
        dx, dy = x1 - x0, y1 - y0
        t = max(0.0, min(1.0, ((px - x0) * dx + (py - y0) * dy) / (dx * dx + dy * dy)))
        d = math.hypot(x0 + dx * t - px, y0 + dy * t - py)
        if d < best:
            length = math.hypot(dx, dy)
            best, normal = d, (dy / length, -dx / length)
    return best, normal


def draw_mask(cx, cy, size):
    # outline in units of the mask's width, y down, clockwise on screen: a flat board, below it the W
    board = [(-0.5, -0.37), (0.5, -0.37), (0.5, 0.08), (0.3, 0.08), (0.3, 0.13), (0.16, 0.34), (0.0, 0.16),
             (-0.16, 0.34), (-0.3, 0.13), (-0.3, 0.08), (-0.5, 0.08)]
    # angry eyes: triangles, the left side vertical, sloping down towards the middle, a flat lower edge
    left_eye = [(-0.33, -0.25), (-0.05, 0.0), (-0.31, 0.0)]
    right_eye = [(-x, y) for x, y in reversed(left_eye)]
    frame = 0.065  # gold frame
    depth = 0.045  # the slab's thickness, seen below it (light from above)
    glow_reach = 0.2
    light = (-0.3, -0.95)  # direction the light comes from (up, a little left)
    gold_lit = (1.0, 0.93, 0.5)
    gold = (1.0, 0.72, 0.16)
    gold_dark = (0.88, 0.42, 0.05)
    side = (0.72, 0.28, 0.03)
    wood = (0.95, 0.33, 0.06)
    grain = (0.62, 0.07, 0.02)
    eye_top = (1.0, 0.88, 0.42)
    eye_bottom = (1.0, 0.62, 0.12)
    halo = (1.0, 0.34, 0.04)
    r = int(size * (0.5 + glow_reach)) + 2
    for y in range(max(0, int(cy) - r), min(H, int(cy) + r)):
        for x in range(max(0, int(cx) - r), min(W, int(cx) + r)):
            u, v = (x - cx) / size, (y - cy) / size
            if inside(u, v, board):
                d, n = nearest_edge(u, v, board)
                # outward normal (the board is clockwise on screen, y down: the right side is outside)
                lit = -(n[0] * light[0] + n[1] * light[1])  # > 0: the edge faces the light
                if d < frame:
                    # bevelled frame: the outer half slopes, lit on top, dark below
                    slope = max(0.0, 1 - d / (frame * 0.55))
                    col = mix(gold, gold_lit if lit > 0 else gold_dark, slope * min(1.0, abs(lit) * 1.3))
                    # a thin dark line where the frame meets the recessed wood
                    if d > frame * 0.85:
                        col = mix(col, gold_dark, 0.6)
                elif inside(u, v, left_eye) or inside(u, v, right_eye):
                    t = max(0.0, min(1.0, (v + 0.25) / 0.25))
                    col = mix(eye_top, eye_bottom, t)
                    e = min(nearest_edge(u, v, left_eye)[0], nearest_edge(u, v, right_eye)[0])
                    if e < 0.012:
                        col = mix(col, gold_dark, 0.5)
                else:
                    # fine wavy wood grain, the lines leaning towards the middle at the bottom
                    # (about 14 lines: finer ones can't be resolved at the mask's size in the texture)
                    w = u * (1 - 0.35 * max(0.0, v + 0.1)) * 88 + math.sin(v * 9 + u * 5) * 1.2
                    line = max(0.0, (math.cos(w) - 0.5) / 0.5)
                    col = mix(wood, grain, line * 0.85)
                    # brighter towards the top, darker in the shadow of the frame's upper edge
                    col = mix(col, (1.0, 0.5, 0.12), max(0.0, -v - 0.05) * 0.6)
                    if lit > 0.5 and d < frame + 0.03:
                        col = mix(col, grain, 0.45 * (1 - (d - frame) / 0.03))
                mask_layer[y * W + x] = (col[0], col[1], col[2], 1.0)
            elif inside(u, v - depth, board):
                # the slab's lower side, below the board's lower edges
                t = 1 - nearest_edge(u, v - depth, board)[0] / depth
                col = mix(side, gold_dark, max(0.0, min(1.0, t)) * 0.5)
                mask_layer[y * W + x] = (col[0], col[1], col[2], 1.0)
            else:
                d = min(edge_distance(u, v, board), edge_distance(u, v - depth, board))
                if d < glow_reach:
                    a = 0.85 * math.exp(-(d / (glow_reach * 0.45)) ** 2)
                    mask_layer[y * W + x] = (halo[0], halo[1], halo[2], a)


if STYLE == "bloodlust" and CONF.get("mask"):
    # on the center line in the middle of the crescent
    mi = min(range(len(CENTER)), key=lambda i: abs(CENTER[i][1] - 120 * SS))
    draw_mask(CENTER[mi][0] + 2 * SS, CENTER[mi][1], 52 * SS)

rows = []
for py in range(HEIGHT):
    row = []
    for px in range(WIDTH):
        acc = [0.0, 0.0, 0.0, 0.0]
        for sy in range(SS):
            for sx in range(SS):
                k = (py * SS + sy) * W + px * SS + sx
                sample = shade(haze[k], glow[k], core[k])
                m = mask_layer.get(k)
                if m:
                    # the mask over the swirl (premultiplied)
                    ma = m[3]
                    sample = (m[0] * ma + sample[0] * (1 - ma), m[1] * ma + sample[1] * (1 - ma),
                              m[2] * ma + sample[2] * (1 - ma), ma + sample[3] * (1 - ma))
                for ch, v in enumerate(sample):
                    acc[ch] += v
        n2 = SS * SS
        r, g, b, a = (v / n2 for v in acc)
        # straight alpha (the texture is drawn with the normal blend mode)
        if a > 0:
            r, g, b = min(1, r / a), min(1, g / a), min(1, b / a)
        row.append((r, g, b, a))
    rows.append(row)

write_tga(OUT, WIDTH, HEIGHT, rows)
print("written", os.path.normpath(OUT))
