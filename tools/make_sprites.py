import math
import os
import random

from PIL import Image, ImageDraw

ROOT = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
OUT = os.path.join(ROOT, "assets", "sprites")


def hx(s, a=255):
    s = s.lstrip("#")
    return (int(s[0:2], 16), int(s[2:4], 16), int(s[4:6], 16), a)


OUTER = hx("121726")
INNER = hx("1C253B")
LOG = hx("4A2E25")
FLAME = hx("F06E26")
CORE = hx("FFE478")
TEAL = hx("7CE0D3")
WHITE = hx("FFFFFF")
RAIN = hx("3B9EFF")
ICE = hx("A8D8FF")
ROYAL = hx("2553B8")
MOTH = hx("FF3B6B")
MOTH_DARK = hx("69142B")
GOLD = hx("FFD94A")
AMBER = hx("FFA726")


def clamp01(v):
    return max(0.0, min(1.0, v))


def blank(w, h):
    return Image.new("RGBA", (w, h), (0, 0, 0, 0))


def put(img, x, y, c):
    if 0 <= x < img.width and 0 <= y < img.height:
        img.putpixel((int(x), int(y)), c)


def blend(img, x, y, c):
    if not (0 <= x < img.width and 0 <= y < img.height):
        return
    a = c[3] / 255.0
    if a >= 1.0:
        img.putpixel((x, y), c)
        return
    p = img.getpixel((x, y))
    pa = p[3] / 255.0
    out_a = a + pa * (1 - a)
    if out_a <= 0:
        return
    rgb = tuple(int((c[i] * a + p[i] * pa * (1 - a)) / out_a) for i in range(3))
    img.putpixel((x, y), rgb + (int(round(out_a * 255)),))


def ellipse_px(img, cx, cy, rx, ry, c, soft=False):
    fn = blend if soft or c[3] < 255 else put
    for y in range(img.height):
        for x in range(img.width):
            if ((x + 0.5 - cx) / rx) ** 2 + ((y + 0.5 - cy) / ry) ** 2 <= 1.0:
                fn(img, x, y, c)


def disc(img, cx, cy, r, c, soft=False):
    ellipse_px(img, cx, cy, r, r, c, soft)


def poly(img, pts, c):
    ImageDraw.Draw(img).polygon([(float(x), float(y)) for x, y in pts], fill=c)


def line(img, p0, p1, w, c):
    ImageDraw.Draw(img).line([p0, p1], fill=c, width=w)
    for p in (p0, p1):
        disc(img, p[0], p[1], w / 2.0, c)


def strip(frames, name):
    w = frames[0].width
    h = frames[0].height
    sheet = blank(w * len(frames), h)
    for i, f in enumerate(frames):
        sheet.paste(f, (i * w, 0))
    save(sheet, name)


def save(img, name):
    os.makedirs(OUT, exist_ok=True)
    img.save(os.path.join(OUT, name))


def flame_shape(base_y, tip_y, half_w, lean, cx=24.0, steps=24):
    left = []
    right = []
    for i in range(steps + 1):
        t = i / steps
        y = base_y - (base_y - tip_y) * t
        w = half_w * (1 - t) ** 0.62 * (1 - 0.18 * t)
        x = cx + lean * t ** 1.8
        left.append((x - w, y))
        right.append((x + w, y))
    return left + right[::-1]


def campfire_frame(tip_y, half_w, lean, core_tip, left_lick, right_lick, spark=None):
    img = blank(48, 48)
    line(img, (7, 40), (41, 35), 5, LOG)
    line(img, (7, 35), (41, 40), 5, LOG)
    poly(img, flame_shape(36, left_lick[1], 4.5, left_lick[0] - 18.0, cx=18.0), FLAME)
    poly(img, flame_shape(36, right_lick[1], 4.5, right_lick[0] - 30.0, cx=30.0), FLAME)
    poly(img, flame_shape(36, tip_y, half_w, lean), FLAME)
    poly(img, flame_shape(35, core_tip, 5.0, lean * 0.35), CORE)
    if spark:
        for dx, dy in spark[1]:
            put(img, spark[0][0] + dx, spark[0][1] + dy, CORE)
    return img


def make_campfire():
    f1 = campfire_frame(3, 10, -4.5, 22, (13, 13), (34, 10))
    f2 = campfire_frame(4, 10, 0, 20, (13, 12), (35, 9), spark=((27, 1), [(0, 0), (1, 0), (0, 1), (1, 1)]))
    f3 = campfire_frame(9, 12, 4.5, 25, (12, 16), (36, 14))
    f4 = campfire_frame(12, 11, -1.5, 26, (14, 18), (34, 17), spark=((28, 0), [(0, 0)]))
    strip([f1, f2, f3, f4], "campfire_sheet.png")
    return [f1, f2, f3, f4]


def make_shield():
    frames = []
    for flash in (False, True):
        img = blank(64, 24)
        cx, cy = 32.0, 56.0
        for x in range(64):
            for y in range(24):
                dx = x + 0.5 - cx
                dy = y + 0.5 - cy
                r = math.hypot(dx, dy)
                ang = math.degrees(math.atan2(dx, -dy))
                if abs(ang) > 32.5:
                    continue
                if 41.5 <= r < 46.5:
                    if flash:
                        c = TEAL if r < 42.5 else WHITE
                    else:
                        c = WHITE if r >= 45.5 else TEAL
                    put(img, x, y, c)
        if not flash:
            for a in (-18.0, 0.0, 18.0):
                rad = math.radians(a)
                put(img, int(cx + 43.5 * math.sin(rad)), int(cy - 43.5 * math.cos(rad)), OUTER)
        frames.append(img)
    strip(frames, "shield.png")
    return frames


def make_raindrop():
    f1 = blank(16, 16)
    disc(f1, 9.5, 8, 4.3, RAIN)
    poly(f1, [(9, 4.5), (1, 8), (9, 11.5)], RAIN)
    for p in ((6, 11), (7, 11), (8, 12)):
        put(f1, p[0], p[1], ROYAL)
    put(f1, 10, 6, WHITE)
    put(f1, 11, 6, WHITE)
    f2 = blank(16, 16)
    ellipse_px(f2, 10, 8, 5.0, 3.4, RAIN)
    poly(f2, [(9, 5), (0, 8), (9, 11)], RAIN)
    for p in ((7, 10), (8, 10), (9, 11)):
        put(f2, p[0], p[1], ROYAL)
    put(f2, 12, 6, WHITE)
    put(f2, 13, 6, WHITE)
    strip([f1, f2], "raindrop_sheet.png")


def make_stormdrop():
    frames = []
    for shift in (0, 1):
        img = blank(20, 20)
        poly(img, [(10, 1), (19, 10), (10, 19), (1, 10)], ICE)
        for i in range(2, 9, 2):
            put(img, 10 + i, 1 + i, (0, 0, 0, 0))
            put(img, 10 + i, 19 - i, (0, 0, 0, 0))
            put(img, 10 - i, 1 + i, (0, 0, 0, 0))
            put(img, 10 - i, 19 - i, (0, 0, 0, 0))
        poly(img, [(10, 5), (15, 10), (10, 15), (5, 10)], ROYAL)
        if shift == 0:
            for p in ((8, 7), (9, 6), (7, 8), (6, 9)):
                put(img, p[0], p[1], WHITE)
        else:
            for p in ((11, 6), (12, 7), (12, 8), (13, 9)):
                put(img, p[0], p[1], WHITE)
        frames.append(img)
    strip(frames, "stormdrop_sheet.png")


def shrink(pts, amount):
    cx = sum(p[0] for p in pts) / len(pts)
    cy = sum(p[1] for p in pts) / len(pts)
    out = []
    for x, y in pts:
        dx = x - cx
        dy = y - cy
        d = math.hypot(dx, dy)
        k = max(0.0, 1.0 - amount / d) if d > 0 else 0.0
        out.append((cx + dx * k, cy + dy * k))
    return out


def make_moth():
    wings = {
        0: [(4, 10), (6, 6), (5, 2), (9, 4), (12, 1), (14, 5), (17, 7), (17, 10)],
        1: [(5, 10), (7, 8), (8, 5), (11, 6), (13, 4), (15, 7), (17, 9), (17, 10)],
        2: [(6, 10), (9, 8), (12, 7), (15, 8), (17, 10)],
    }
    spots = {0: [(8, 6), (12, 5)], 1: [(9, 7), (13, 7)], 2: []}
    frames = []
    for i in range(3):
        img = blank(24, 24)
        upper = wings[i]
        lower = [(x, 23 - y) for x, y in upper]
        for shape in (upper, lower):
            poly(img, shape, MOTH)
            poly(img, shrink(shape, 1.6), MOTH_DARK)
        for x, y in spots[i]:
            put(img, x, y, MOTH)
            put(img, x, 23 - y, MOTH)
        ellipse_px(img, 11.0, 11.5, 6.5, 2.0, MOTH_DARK)
        for x in (7, 10, 13):
            put(img, x, 11, MOTH)
            put(img, x, 12, MOTH)
        ellipse_px(img, 18.5, 11.5, 2.4, 2.4, MOTH_DARK)
        put(img, 20, 10, CORE)
        put(img, 20, 13, CORE)
        line(img, (20, 9), (22, 6), 1, MOTH)
        line(img, (20, 14), (22, 17), 1, MOTH)
        frames.append(img)
    strip(frames, "moth_sheet.png")


def make_firefly():
    frames = []
    halos = (5.0, 6.0, 6.0, 5.0)
    wing_off = (-2, -1, 1, -1)
    for i in range(4):
        img = blank(16, 16)
        disc(img, 8, 8, halos[i], hx("FFA726", 60), soft=True)
        disc(img, 8, 8, halos[i] - 2.0, hx("FFA726", 80), soft=True)
        oy = wing_off[i]
        ellipse_px(img, 4.3, 8 + oy, 2.6, 1.6, hx("FFE478", 190), soft=True)
        ellipse_px(img, 11.7, 8 + oy, 2.6, 1.6, hx("FFE478", 190), soft=True)
        disc(img, 8, 8, 3.4, GOLD)
        put(img, 7, 7, WHITE)
        frames.append(img)
    strip(frames, "firefly_sheet.png")


def pine(img, x, y, h, color):
    unit = 3
    w = 16
    hh = 30
    tmp = blank(w, hh)
    poly(tmp, [(8, 0), (3, 9), (13, 9)], color)
    poly(tmp, [(8, 5), (1, 17), (15, 17)], color)
    poly(tmp, [(8, 12), (0, 26), (16, 26)], color)
    ImageDraw.Draw(tmp).rectangle([7, 26, 9, 29], fill=color)
    big = tmp.resize((w * unit, hh * unit), Image.NEAREST)
    img.alpha_composite(big, (int(x - w * unit / 2), int(y - hh * unit)))


def rock(img, x, y, rx, ry, rnd):
    ellipse_px(img, x, y, rx, ry, INNER)
    ellipse_px(img, x - rx * 0.25, y - ry * 0.35, rx * 0.55, ry * 0.4, hx("7CE0D3", 45), soft=True)
    for _ in range(3):
        put(img, x + rnd.uniform(-rx * 0.5, rx * 0.5), y + rnd.uniform(-ry * 0.3, ry * 0.3), hx("7CE0D3", 90))


def make_background():
    W, H = 480, 800
    img = Image.new("RGBA", (W, H), OUTER)
    cx, cy = 240, 340
    rnd = random.Random(7)
    disc(img, cx, cy, 176, hx("1C253B", 70), soft=True)
    disc(img, cx, cy, 146, hx("1C253B", 150), soft=True)
    disc(img, cx, cy, 114, INNER)
    for _ in range(170):
        a = rnd.uniform(0, math.tau)
        r = 110 * math.sqrt(rnd.random())
        put(img, cx + r * math.cos(a), cy + r * math.sin(a), hx("121726", rnd.choice((40, 70))))
    for i in range(18):
        a = i / 18 * math.tau + rnd.uniform(-0.12, 0.12)
        r = rnd.uniform(118, 124)
        ellipse_px(img, cx + r * math.cos(a), cy + r * math.sin(a), rnd.uniform(2.5, 4), rnd.uniform(1.6, 2.4), INNER)
    for _ in range(260):
        a = rnd.uniform(0, math.tau)
        r = rnd.uniform(165, 400)
        x = cx + r * math.cos(a)
        y = cy + r * math.sin(a)
        if not (0 <= x < W - 2 and 0 <= y < H - 2):
            continue
        c = hx("1C253B", rnd.choice((110, 150, 200)))
        put(img, x, y, c)
        put(img, x + 1, y - 1, c)
        put(img, x + 2, y, c)
    for _ in range(150):
        x = rnd.uniform(0, W)
        y = rnd.uniform(0, H)
        if math.hypot(x - cx, y - cy) < 150:
            continue
        put(img, x, y, hx("1C253B", 90))
    trees = [(46, 92, 1.0), (428, 70, 1.15), (26, 420, 0.9), (456, 520, 1.05), (70, 740, 1.1), (418, 752, 0.95), (240, 22, 0.8)]
    for x, y, s in trees:
        pine(img, x, y, s, INNER)
    for x, y, rx, ry in ((60, 300, 7, 4.5), (420, 250, 6, 4), (110, 600, 8, 5), (390, 650, 5, 3.5), (300, 760, 6, 4)):
        rock(img, x, y, rx, ry, rnd)
    for _ in range(9):
        a = rnd.uniform(0, math.tau)
        r = rnd.uniform(150, 230)
        x = cx + r * math.cos(a)
        y = cy + r * math.sin(a)
        if not (0 <= x < W - 2 and 0 <= y < H - 2):
            continue
        ang = rnd.uniform(0, math.tau)
        ln = rnd.uniform(6, 12)
        line(img, (x, y), (x + ln * math.cos(ang), y + ln * math.sin(ang)), 1, LOG)
    save(img, "bg_clearing.png")


def make_glow():
    size = 64
    img = blank(size, size)
    for y in range(size):
        for x in range(size):
            d = math.hypot(x + 0.5 - size / 2, y + 0.5 - size / 2) / (size / 2)
            if d >= 1.0:
                continue
            a = int(255 * (1.0 - d) ** 1.6)
            img.putpixel((x, y), (255, 255, 255, a))
    save(img, "glow.png")


def make_smoke():
    size = 16
    img = blank(size, size)
    for y in range(size):
        for x in range(size):
            d = math.hypot(x + 0.5 - size / 2, y + 0.5 - size / 2)
            a = clamp01((1.0 - d / (size / 2)) * 1.8) * 0.85
            if a > 0.0:
                img.putpixel((x, y), (255, 255, 255, int(a * 255)))
    save(img, "smoke.png")


def make_particle():
    save(blank(4, 4), "particle.png")
    img = blank(4, 4)
    for y in range(4):
        for x in range(4):
            img.putpixel((x, y), WHITE)
    save(img, "particle.png")


def make_icons():
    pause = blank(24, 24)
    d = ImageDraw.Draw(pause)
    d.rectangle([6, 4, 9, 19], fill=WHITE)
    d.rectangle([14, 4, 17, 19], fill=WHITE)
    save(pause, "icon_pause.png")

    play = blank(24, 24)
    poly(play, [(7, 4), (20, 11.5), (7, 19)], WHITE)
    save(play, "icon_play.png")

    on = blank(24, 24)
    poly(on, [(3, 9), (8, 9), (13, 4), (13, 19), (8, 14), (3, 14)], WHITE)
    for p in ((16, 9), (17, 10), (17, 13), (16, 14), (19, 7), (20, 8), (21, 11), (21, 12), (20, 14), (19, 15)):
        put(on, p[0], p[1], WHITE)
    save(on, "icon_audio_on.png")

    off = blank(24, 24)
    poly(off, [(3, 9), (8, 9), (13, 4), (13, 19), (8, 14), (3, 14)], WHITE)
    for x, y in ((15, 8), (16, 9), (17, 10), (18, 11), (19, 12), (20, 13), (21, 14), (21, 8), (20, 9), (19, 10), (18, 11), (17, 12), (16, 13), (15, 14)):
        put(off, x, y, WHITE)
    save(off, "icon_audio_off.png")

    restart = blank(24, 24)
    ImageDraw.Draw(restart).arc([5, 5, 19, 19], start=40, end=330, fill=WHITE, width=3)
    poly(restart, [(15, 2), (21, 7), (14, 9)], WHITE)
    save(restart, "icon_restart.png")

    trophy = blank(24, 24)
    poly(trophy, [(6, 3), (18, 3), (17, 10), (15, 13), (9, 13), (7, 10)], WHITE)
    d = ImageDraw.Draw(trophy)
    d.rectangle([11, 13, 12, 16], fill=WHITE)
    d.rectangle([8, 17, 15, 19], fill=WHITE)
    d.arc([2, 3, 8, 10], start=90, end=270, fill=WHITE, width=2)
    d.arc([16, 3, 22, 10], start=270, end=450, fill=WHITE, width=2)
    save(trophy, "icon_trophy.png")

    small = blank(12, 12)
    d = ImageDraw.Draw(small)
    d.rectangle([3, 1, 8, 5], fill=WHITE)
    d.rectangle([1, 1, 2, 3], fill=WHITE)
    d.rectangle([9, 1, 10, 3], fill=WHITE)
    d.rectangle([5, 6, 6, 7], fill=WHITE)
    d.rectangle([3, 8, 8, 9], fill=WHITE)
    save(small, "icon_trophy_small.png")

    left = blank(12, 20)
    line(left, (9, 2), (3, 10), 3, WHITE)
    line(left, (3, 10), (9, 18), 3, WHITE)
    save(left, "arrow_left.png")
    right = left.transpose(Image.FLIP_LEFT_RIGHT)
    save(right, "arrow_right.png")


def make_app_icons(fire_frames, shield_frames):
    base = Image.new("RGBA", (64, 64), OUTER)
    disc(base, 32, 36, 26, hx("1C253B"))
    fire = fire_frames[1]
    base.alpha_composite(fire, (8, 20))
    base.alpha_composite(shield_frames[0], (0, 0))
    save(base.resize((1024, 1024), Image.NEAREST), "icon.png")
    save(base.resize((192, 192), Image.NEAREST), "icon_192.png")

    fg = blank(448, 448)
    art = base.resize((256, 256), Image.NEAREST)
    fg.alpha_composite(art, (96, 96))
    save(fg, "icon_adaptive_fg.png")
    bg = Image.new("RGBA", (448, 448), OUTER)
    disc(bg, 224, 224, 180, INNER)
    save(bg, "icon_adaptive_bg.png")


def main():
    fire = make_campfire()
    shield = make_shield()
    make_raindrop()
    make_stormdrop()
    make_moth()
    make_firefly()
    make_background()
    make_glow()
    make_smoke()
    make_particle()
    make_icons()
    make_app_icons(fire, shield)
    print("sprites written to", OUT)


if __name__ == "__main__":
    main()
