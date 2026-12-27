#!/usr/bin/env python3
"""Ember Guard sprite generator.
pip install resvg-py pillow fonttools      then      python make_sprites.py
All art is drawn here as vectors, so colours, sizes and the shield arc are easy to tweak.
"""
import io, json, math, random, urllib.request
from pathlib import Path
from PIL import Image
import resvg_py
from fontTools.ttLib import TTFont
from fontTools.pens.svgPathPen import SVGPathPen
from fontTools.pens.transformPen import TransformPen

HERE = Path(__file__).resolve().parent
OUT = HERE / "ember_guard"
SHEETS, BG = OUT / "sheets", OUT / "background"
for p in (SHEETS, BG):
    p.mkdir(parents=True, exist_ok=True)

FONT = HERE / "LilitaOne.ttf"
if not FONT.exists():
    urllib.request.urlretrieve(
        "https://raw.githubusercontent.com/google/fonts/main/ofl/lilitaone/LilitaOne-Regular.ttf", FONT)

INK, CREAM, TAU = "#1b1035", "#fff3d0", math.tau
SHIELD_R = 190          # orbit radius the shield art is curved for (px at sheet scale)
SHIELD_HALF = 18        # half-angle of the shield path; rounded ends make it about 50 deg overall

# ───────────────────────── SVG helpers ─────────────────────────
DEFS = []

def render(w, h, body):
    svg = (f'<svg xmlns="http://www.w3.org/2000/svg" width="{w}" height="{h}" viewBox="0 0 {w} {h}">'
           f'<defs>{"".join(DEFS)}</defs>{body}</svg>')
    DEFS.clear()
    return Image.open(io.BytesIO(resvg_py.svg_to_bytes(svg_string=svg))).convert("RGBA")

def _stops(st):
    return "".join(f'<stop offset="{s[0]}" stop-color="{s[1]}" stop-opacity="{(s[2] if len(s) > 2 else 1):.3f}"/>' for s in st)

def rg(st, cx=.5, cy=.5, r=.5):
    i = f"g{len(DEFS)}"
    DEFS.append(f'<radialGradient id="{i}" cx="{cx}" cy="{cy}" r="{r}">{_stops(st)}</radialGradient>')
    return f"url(#{i})"

def lg(st, x1=0, y1=0, x2=0, y2=1, user=False):
    i = f"g{len(DEFS)}"
    u = ' gradientUnits="userSpaceOnUse"' if user else ""
    DEFS.append(f'<linearGradient id="{i}" x1="{x1}" y1="{y1}" x2="{x2}" y2="{y2}"{u}>{_stops(st)}</linearGradient>')
    return f"url(#{i})"

def _st(stroke, sw):
    return f' stroke="{stroke}" stroke-width="{sw:.1f}" stroke-linejoin="round" stroke-linecap="round"' if stroke else ""

def _op(op):
    return "" if op >= 1 else f' opacity="{max(op, 0):.3f}"'

def path(d, fill="none", stroke=None, sw=0, op=1):
    return f'<path d="{d}" fill="{fill}"{_st(stroke, sw)}{_op(op)}/>'

def circ(x, y, r, fill, stroke=None, sw=0, op=1):
    return f'<circle cx="{x:.1f}" cy="{y:.1f}" r="{max(r, 0):.1f}" fill="{fill}"{_st(stroke, sw)}{_op(op)}/>'

def oval(x, y, rx, ry, fill, stroke=None, sw=0, op=1, rot=0):
    t = f' transform="rotate({rot:.1f} {x:.1f} {y:.1f})"' if rot else ""
    return f'<ellipse cx="{x:.1f}" cy="{y:.1f}" rx="{max(rx, 0):.1f}" ry="{max(ry, 0):.1f}" fill="{fill}"{_st(stroke, sw)}{_op(op)}{t}/>'

def rrect(x, y, w, h, r, fill, stroke=None, sw=0, op=1):
    return f'<rect x="{x}" y="{y}" width="{w}" height="{h}" rx="{r}" fill="{fill}"{_st(stroke, sw)}{_op(op)}/>'

def group(body, tf="", op=1):
    return f'<g transform="{tf}"{_op(op)}>{body}</g>'

def glow(x, y, r, color, a):
    return circ(x, y, r, rg([(0, color, a), (.5, color, a * .45), (1, color, 0)]))

def sparkle(x, y, r, fill="#fff7cf", op=1):
    k = r * .16
    return path(f"M{x} {y-r}Q{x+k} {y-k} {x+r} {y}Q{x+k} {y+k} {x} {y+r}"
                f"Q{x-k} {y+k} {x-r} {y}Q{x-k} {y-k} {x} {y-r}Z", fill, op=op)

def smooth(pts):
    n = len(pts)
    d = f"M{pts[0][0]:.1f} {pts[0][1]:.1f}"
    for i in range(n):
        p0, p1, p2, p3 = pts[i - 1], pts[i], pts[(i + 1) % n], pts[(i + 2) % n]
        d += (f"C{p1[0]+(p2[0]-p0[0])/6:.1f} {p1[1]+(p2[1]-p0[1])/6:.1f} "
              f"{p2[0]-(p3[0]-p1[0])/6:.1f} {p2[1]-(p3[1]-p1[1])/6:.1f} {p2[0]:.1f} {p2[1]:.1f}")
    return d + "Z"

def blob(x, y, rx, ry, rnd, n=8, j=.12):
    pts = []
    for k in range(n):
        a, m = TAU * k / n, 1 + rnd.uniform(-j, j)
        pts.append((x + rx * m * math.cos(a), y + ry * m * math.sin(a)))
    return smooth(pts)

# ───────────────────────── font → vector text ─────────────────────────
_font = TTFont(FONT)
_gs, _cmap, _upm = _font.getGlyphSet(), _font.getBestCmap(), _font["head"].unitsPerEm

def text_d(text, size, x, y, spacing=0):
    sc = size / _upm
    names = [_cmap[ord(c)] for c in text]
    px = x - (sum(_gs[n].width * sc for n in names) + spacing * (len(names) - 1)) / 2
    pen = SVGPathPen(_gs)
    for n in names:
        _gs[n].draw(TransformPen(pen, (sc, 0, 0, -sc, px, y)))
        px += _gs[n].width * sc + spacing
    return pen.getCommands()

def label(text, size, x, y, fill, sw=12, spacing=0):
    d = text_d(text, size, x, y, spacing)
    return path(d, INK, INK, sw) + path(d, fill)

# ───────────────────────── CAMPFIRE ─────────────────────────
BY = 270   # where the flame sits inside the 384px cell

def flame_d(cx, by, w, h, ph):
    s = lambda k, a: a * math.sin(ph + k)
    t1 = (cx - w*.42 + s(0, w*.05), by - h*.64 + s(1.3, h*.07))
    t2 = (cx + s(2.1, w*.09),       by - h*1.0 + s(.7, h*.06))
    t3 = (cx + w*.40 + s(4, w*.05), by - h*.72 + s(3.1, h*.08))
    v1 = (cx - w*.21 + s(.5, w*.03), by - h*.45 + s(2, h*.03))
    v2 = (cx + w*.19 + s(3.6, w*.03), by - h*.52 + s(5, h*.03))
    return (f"M{cx} {by}C{cx-w*.40} {by+h*.01} {cx-w*.60} {by-h*.16} {cx-w*.52} {by-h*.36}"
            f"C{cx-w*.48} {by-h*.48} {t1[0]-w*.03} {t1[1]+h*.10} {t1[0]} {t1[1]}"
            f"C{t1[0]+w*.04} {t1[1]+h*.11} {v1[0]-w*.06} {v1[1]+h*.02} {v1[0]} {v1[1]}"
            f"C{v1[0]-w*.05} {v1[1]-h*.24} {t2[0]-w*.04} {t2[1]+h*.17} {t2[0]} {t2[1]}"
            f"C{t2[0]+w*.03} {t2[1]+h*.19} {v2[0]+w*.04} {v2[1]-h*.17} {v2[0]} {v2[1]}"
            f"C{v2[0]+w*.07} {v2[1]-h*.03} {t3[0]-w*.03} {t3[1]+h*.11} {t3[0]} {t3[1]}"
            f"C{t3[0]+w*.02} {t3[1]+h*.15} {cx+w*.60} {by-h*.44} {cx+w*.53} {by-h*.28}"
            f"C{cx+w*.50} {by-h*.07} {cx+w*.32} {by+h*.01} {cx} {by}Z")

def fire_face(cx, cy, k, mood, blink=False):
    o, dark = "", "#4a1608"
    for s in (-1, 1):
        x = cx + s * 19 * k
        if mood == "ouch":
            o += path(f"M{x+s*8*k} {cy-8*k}L{x-s*6*k} {cy}L{x+s*8*k} {cy+8*k}", stroke=dark, sw=5*k)
        elif blink or mood == "sleep":
            o += path(f"M{x-8*k} {cy}Q{x} {cy+7*k} {x+8*k} {cy}", stroke=dark, sw=4.5*k)
        else:
            o += oval(x, cy, 8.5*k, 11.5*k, dark) + circ(x-2.5*k, cy-4*k, 3.6*k, "#fff") + circ(x+3*k, cy+4*k, 1.6*k, "#fff")
        o += oval(x + s*11*k, cy + 14*k, 7*k, 4*k, "#ff5a36", op=.7)
        if mood == "worried":
            o += path(f"M{x-s*9*k} {cy-21*k}L{x+s*9*k} {cy-15*k}", stroke=dark, sw=4*k)
    my = cy + 17*k
    if mood == "happy":
        o += path(f"M{cx-11*k} {my-3*k}Q{cx} {my+18*k} {cx+11*k} {my-3*k}Z", "#7a1f12", dark, 3.5*k)
        o += oval(cx, my + 5*k, 5*k, 2.8*k, "#ff7a6a")
    elif mood == "calm":
        o += path(f"M{cx-9*k} {my}Q{cx} {my+9*k} {cx+9*k} {my}", stroke=dark, sw=4*k)
    elif mood == "worried":
        o += path(f"M{cx-10*k} {my+5*k}Q{cx-5*k} {my-3*k} {cx} {my+3*k}Q{cx+5*k} {my+9*k} {cx+10*k} {my+1*k}", stroke=dark, sw=4*k)
    elif mood == "ouch":
        o += oval(cx, my + 4*k, 7*k, 9*k, "#7a1f12", dark, 3*k)
    else:
        o += oval(cx, my + 3*k, 3.5*k, 4.5*k, dark)
    return o

def flames(i, n, w, h, mood, face, licks=True, heat=1.0):
    ph, t, cx = TAU * i / n, i / n, 192
    o = glow(cx, BY - h*.4, min(max(h, w) * .9, 384 - (BY - h*.4) - 4), "#ff8a2a", .6 * heat)
    o += path(flame_d(cx, BY, w, h, ph), lg([(0, "#ff8a1f"), (1, "#e3261c")], 0, 1, 0, 0), "#6e1414", 7)
    o += path(flame_d(cx, BY-3, w*.77, h*.74, ph+1.9), "#ff9c1a")
    o += path(flame_d(cx, BY-5, w*.58, h*.54, ph+3.6), "#ffcf30")
    o += path(flame_d(cx, BY-8, w*.36, h*.32, ph+5.0), "#fff0a6")
    if licks:
        for k in range(3):
            p = (t + k/3) % 1
            x = cx + (-w*.36, w*.07, w*.34)[k] + 8*math.sin(p*TAU + k)
            y = BY - h*(.80, 1.0, .84)[k] - 4 - p*h*.22
            r = h * .055 * (1 - p)
            if r > 1.2:
                o += path(f"M{x} {y-r*2.3}Q{x+r*1.6} {y} {x} {y+r}Q{x-r*1.6} {y} {x} {y-r*2.3}Z", "#ff9c1a", "#6e1414", 3, 1 - p*.5)
        for k in range(6):
            p = (t + k*.618) % 1
            x = cx + math.sin(k*2.4)*w*.56 + 10*math.sin(p*TAU + k)
            o += circ(x, BY - h*.35 - p*h*.93, 3.6*(1-p) + 1, "#ffe27a", op=1-p)
    if face:
        o += fire_face(cx, BY - h*.26, max(.62, min(1.08, h/185)), mood)
    return o

def puff(x, y, r, op, fill="#cfd6f2", edge="#4f5a8c"):
    parts = [(x - r*.55, y + r*.25, r*.66), (x + r*.55, y + r*.2, r*.58), (x, y - r*.15, r)]
    o = "".join(circ(a, b, c, edge, edge, 6) for a, b, c in parts)
    o += "".join(circ(a, b, c, fill) for a, b, c in parts)
    return group(o + oval(x - r*.25, y - r*.5, r*.36, r*.22, "#ffffff", op=.8, rot=-25), "", op)

def smoke_loop(t):
    o = ""
    for k in range(4):
        p = (t + k/4) % 1
        x, y, r = 192 + 24*math.sin(p*TAU + k*1.7)*p, 262 - 180*p, 10 + 24*p
        a = .7 * (1-p) * min(1, p*6)
        if a > .02:
            o += puff(x, y, r*.8, a, "#9ea8cf", "#46507e")
    return o

def extinguish(i, face):
    t, o = i/6, ""
    for k in range(5):                       # smoke sits behind the flame
        p = t*1.15 - k*.17
        if p > 0:
            o += puff(192 + 24*math.sin(k*2.1 + p*4), 232 - 135*p, 8 + 19*p, .85*(1 - .55*p), "#9ea8cf", "#46507e")
    if i < 6:
        o += flames(i, 7, 108*(1-.72*t), 100*(1-t)**1.1 + 14, "worried" if i < 2 else "sleep", face, False, 1-t)
    return o

def fire_sheet_rows(face):
    R = lambda body: render(384, 384, body)
    return [
        [R(flames(i, 8, 172, 200, "happy", face)) for i in range(8)],
        [R(flames(i, 8, 142, 154, "calm", face)) for i in range(8)],
        [R(flames(i, 8, 108, 100, "worried", face, True, .65)) for i in range(8)],
        [R(flames(i, 4, w, h, "ouch", face, False)) for i, (w, h) in enumerate([(184, 118), (196, 106), (172, 138), (156, 158)])],
        [R(extinguish(i, face)) for i in range(7)],
        [R(smoke_loop(i/8)) for i in range(8)],
    ]

def log(x1, y1, x2, y2, r, charred=False, colors=None):
    bark, light, end, ring = colors or (("#2f2230", "#4a3844", "#6b4a42", "#2c1d22") if charred
                                        else ("#85482a", "#c07b3e", "#eab06c", "#a5642f"))
    ang, L = math.degrees(math.atan2(y2-y1, x2-x1)), math.hypot(x2-x1, y2-y1)
    g = rrect(-r*.4, -r, L + r*.4, 2*r, r*.6, bark, INK, 6)
    g += path(f"M{r*.3} {-r*.45}H{L-r*.9}", stroke=light, sw=r*.36)
    g += path(f"M{L*.18} {r*.35}H{L*.42}M{L*.58} {r*.15}H{L*.76}", stroke=INK, sw=3, op=.5)
    g += oval(L, 0, r*.56, r, end, INK, 5) + oval(L, 0, r*.3, r*.58, "none", ring, 3) + circ(L, 0, r*.11, ring)
    if charred:
        g += path(f"M{L*.22} {-r*.2}l{r*.5} {r*.5}l{r*.6} {-r*.4}M{L*.6} {r*.4}l{r*.5} {-r*.3}", stroke="#ff7a2b", sw=3, op=.85)
    return group(g, f"translate({x1} {y1}) rotate({ang:.1f})")

def stone(x, y, rx, ry, seed, charred=False, front=False):
    rnd = random.Random(seed)
    base, hi, lo = ("#454a68", "#5d6385", "#2e3150") if charred else ("#5f6689", "#848cb0", "#414768")
    o = path(blob(x, y, rx, ry, rnd), base, INK, 6)
    o += path(blob(x - rx*.12, y - ry*.25, rx*.55, ry*.4, rnd, 7, .15), hi)
    o += path(f"M{x-rx*.6} {y+ry*.45}Q{x} {y+ry*.85} {x+rx*.65} {y+ry*.35}", stroke=lo, sw=ry*.26)
    if not charred:
        o += path(f"M{x-rx*.55} {y-ry*.6}Q{x} {y-ry*.98} {x+rx*.55} {y-ry*.6}", stroke="#ffab5e", sw=4, op=.75 if front else .4)
    return o

def campfire(part, charred=False):
    ring = sorted((TAU*k/11 + .15 for k in range(11)), key=math.sin)
    st = lambda a, front: stone(192 + 116*math.cos(a), 280 + 38*math.sin(a), 30 if front else 26, 21 if front else 18,
                                int(a*100), charred, front)
    o = ""
    if part == "back":
        o += oval(192, 298, 160, 50, rg([(0, "#05030d", .75), (.7, "#05030d", .5), (1, "#05030d", 0)]))
        o += "".join(st(a, False) for a in ring if math.sin(a) < 0)
        o += log(262, 268, 118, 262, 12, charred) + log(250, 246, 106, 292, 16, charred) + log(134, 246, 278, 292, 16, charred)
        for x, y, r in ((168, 282, 14), (208, 288, 11), (192, 270, 17), (230, 276, 9)):
            o += glow(x, y, r*1.7, "#ff6a1a", .55 if charred else .9) + circ(x, y, r*.22, "#ffd27a", op=.6 if charred else 1)
    else:
        o += log(146, 289, 238, 297, 11, charred)
        o += "".join(st(a, True) for a in ring if math.sin(a) >= 0)
    return o

# ───────────────────────── SHIELD (faces right = outward) ─────────────────────────
def shield(i, block):
    cx, cy, R, H = 96 - SHIELD_R, 112, SHIELD_R, SHIELD_HALF
    pt = lambda r, a: (cx + r*math.cos(math.radians(a)), cy + r*math.sin(math.radians(a)))
    def arc(r, a0, a1):
        (x0, y0), (x1, y1) = pt(r, a0), pt(r, a1)
        return f"M{x0:.1f} {y0:.1f}A{r} {r} 0 0 1 {x1:.1f} {y1:.1f}"
    recoil = [-8, -6, -3, -1, 0, 0][i] if block else 0
    flash = [1, .75, .5, .3, .12, 0][i] if block else 0
    pulse = .5 + .5*math.sin(TAU*i/6)
    b = path(arc(R, -H, H), stroke="#ffb347", sw=68, op=.16 + .08*pulse + .3*flash)
    b += path(arc(R, -H, H), stroke=INK, sw=52) + path(arc(R, -H, H), stroke="#f0ac34", sw=40)
    b += path(arc(R+11, -H, H), stroke="#ffe59a", sw=7) + path(arc(R-13, -H, H), stroke="#b5701c", sw=8)
    b += path(arc(R, -H+2, H-2), stroke="#a45d2a", sw=23) + path(arc(R+5, -H+3, H-3), stroke="#d59048", sw=7)
    for a in (-10, -5, 5, 10):
        (x0, y0), (x1, y1) = pt(R-10, a), pt(R+10, a)
        b += path(f"M{x0:.1f} {y0:.1f}L{x1:.1f} {y1:.1f}", stroke=INK, sw=3, op=.65)
    for a in (-H-1.5, H+1.5):
        x, y = pt(R, a)
        b += circ(x, y, 5.5, "#fff0bd", INK, 3)
    if not block:
        a = -H + 2*H*i/5
        b += path(arc(R+11, a-3, a+3), stroke="#ffffff", sw=5, op=.9)
    b += circ(96, 112, 19, INK) + circ(96, 112, 16, "#ffd25a") + glow(96, 112, 18 + 5*pulse, "#ff7a2b", .9)
    b += circ(96, 112, 10, rg([(0, "#fff3b0"), (.5, "#ff9a2b"), (1, "#d92d1c")], .4, .35, .65), INK, 2.5)
    b += circ(92.5, 108.5, 2.8, "#fff")
    if flash:
        b += path(arc(R, -H, H), stroke="#fffbe8", sw=40, op=flash*.62)
    o = group(b, f"translate({recoil} 0)")
    if block and i < 5:
        k = 1 - i/6
        for deg in range(-70, 71, 23):
            c, s = math.cos(math.radians(deg)), math.sin(math.radians(deg))
            r0, r1 = 18 + i*8, 36 + i*11
            o += path(f"M{112+r0*c:.1f} {112+r0*s:.1f}L{112+r1*c:.1f} {112+r1*s:.1f}", stroke="#fff3b0", sw=7*k, op=k)
        o += sparkle(137 + i*3, 112, 30*k, "#ffffff", k)
    return o

# ───────────────────────── CREATURES (192px cells) ─────────────────────────
def raindrop_body(i):
    ph, x, y = TAU*i/6, 96, 96
    rx, ry = 40*(1 + .045*math.sin(ph)), 40*(1 - .045*math.sin(ph))
    ty = y + 7*math.sin(ph)
    d = (f"M14 {ty}C46 {ty-2} {x-34} {y-ry} {x} {y-ry}A{rx} {ry} 0 0 1 {x} {y+ry}"
         f"C{x-34} {y+ry} 46 {ty+2} 14 {ty}Z")
    o = glow(x, y, 74, "#62cfff", .45)
    o += path(d, rg([(0, "#e4fbff"), (.34, "#5accff"), (1, "#1765d8")], .68, .32, .82), "#0c215c", 6.5)
    o += path(f"M{x-6} {y+ry-8}Q{x+25} {y+ry-8} {x+rx-8} {y+7}", stroke="#b5ecff", sw=4.5, op=.8)
    o += oval(x+9, y-25, 13, 7, "#ffffff", rot=22, op=.92) + circ(x+27, y-10, 4, "#ffffff")
    o += circ(30, 66 + 4*math.sin(ph), 6.5, "#5accff", "#0c215c", 3.5) + circ(38, 127 - 4*math.sin(ph+1), 4.5, "#5accff", "#0c215c", 3)
    return o

def raindrop_face(i):
    o = ""
    for s in (-1, 1):
        x, y = 96 + s*14, 94
        if i == 4:
            o += path(f"M{x-8} {y}Q{x} {y+6} {x+8} {y}", stroke=INK, sw=4.5)
        else:
            o += oval(x, y, 9.5, 11.5, "#fff", INK, 3.5) + circ(x+1, y+2, 5.4, INK) + circ(x-1, y, 2, "#fff")
        o += path(f"M{x+s*11} {y-19}L{x-s*9} {y-12}", stroke=INK, sw=5.5)
    o += path("M101 117L105 126L109 114Z", "#fff", INK, 2.5) + path("M83 112Q97 126 112 109", stroke=INK, sw=4.5)
    return o

def storm_body(i):
    ph = TAU*i/6
    w1, w2, w3 = (6*math.sin(ph + k) for k in (0, 2, 4))
    d = (f"M96 49A47 47 0 0 1 96 143C72 144 54 134 24 {134+w1}C36 {122+w1} 46 118 54 112"
         f"C38 112 22 107 4 {98+w2}C22 {94+w2} 40 92 54 86C46 78 32 66 18 {58+w3}C48 {60+w3} 68 49 96 49Z")
    o = glow(96, 96, 92, "#9a86ff", .62)
    o += path(d, rg([(0, "#d2ceff"), (.34, "#6f66ea"), (1, "#271a78")], .68, .3, .82), "#100838", 7)
    o += path("M62 74Q42 96 66 118", stroke="#a9a2ff", sw=5, op=.55) + path("M76 66Q62 72 58 84", stroke="#c9c4ff", sw=4, op=.6)
    o += path("M70 136Q108 146 133 116", stroke="#aab8ff", sw=4.5, op=.85)
    o += oval(108, 68, 14, 7.5, "#ffffff", rot=24, op=.9) + circ(128, 83, 4, "#ffffff")
    rnd = random.Random(100 + i)
    for deg in (-105 + rnd.uniform(-20, 20), -32 + rnd.uniform(-12, 12), 48 + rnd.uniform(-15, 15), 112 + rnd.uniform(-18, 18)):
        if rnd.random() < .2:
            continue
        a = math.radians(deg)
        pts = []
        for n, r in enumerate((49, 59, 66, 80)):
            off = (0, 9, -9, 0)[n] * rnd.choice((-1, 1))
            pts.append((96 + r*math.cos(a) - off*math.sin(a), 96 + r*math.sin(a) + off*math.cos(a)))
        z = "M" + "L".join(f"{px:.1f} {py:.1f}" for px, py in pts)
        o += path(z, stroke="#ffc21f", sw=8, op=.65) + path(z, stroke="#fffbd0", sw=3.5)
    return o

def storm_face(i):
    o, eye = "", "#fff27a" if i % 3 else "#fffab8"
    for s in (-1, 1):
        x, y = 96 + s*16, 91
        o += path(f"M{x-s*11} {y+1}L{x+s*11} {y-8}Q{x+s*13} {y+11} {x+s*1} {y+11}Q{x-s*11} {y+11} {x-s*11} {y+1}Z", eye, INK, 3.5)
        o += oval(x - s, y+3, 3, 5.2, INK)
        o += path(f"M{x+s*15} {y-18}L{x-s*11} {y-6}", stroke=INK, sw=7)
    o += path("M79 114Q96 106 113 114Q110 129 96 129Q82 129 79 114Z", "#fff", INK, 4)
    o += path("M82 120L88 116L93 122L99 116L104 122L110 117", stroke=INK, sw=2.6)
    return o

def moth(i):
    f = [1, .86, .66, .52, .66, .86][i]
    def T(x, y, s):
        return f"{x - (1-f)*18*abs(y-96)/76:.1f} {96 + (y-96)*f*s:.1f}"
    def Q(x, y, s):
        return (x - (1-f)*18*abs(y-96)/76, 96 + (y-96)*f*s)
    wing = rg([(0, "#ff9a6e"), (.3, "#f0384f"), (.72, "#b80f38"), (1, "#5c0826")], .5, .5, .5)
    o = glow(96, 96, 92, "#ff2d55", .5)
    for s in (1, -1):
        hind = f"M{T(96,90,s)}C{T(70,66,s)} {T(44,34,s)} {T(28,50,s)}C{T(12,66,s)} {T(30,96,s)} {T(90,98,s)}Z"
        fore = (f"M{T(110,88,s)}C{T(134,62,s)} {T(146,24,s)} {T(114,16,s)}C{T(84,9,s)} {T(58,30,s)} {T(66,54,s)}"
                f"C{T(72,74,s)} {T(88,86,s)} {T(100,95,s)}Z")
        o += path(hind, "#a50d37", INK, 6) + path(hind, wing, op=.55)
        x, y = Q(46, 68, s); o += oval(x, y, 9, 9*f, "#ffb59c") + oval(x+1, y, 4, 4*f, "#2b0a1a")
        o += path(fore, "#d41c40", INK, 6) + path(fore, wing, op=.7)
        o += path(f"M{T(130,30,s)}C{T(128,14,s)} {T(102,10,s)} {T(84,20,s)}C{T(100,24,s)} {T(118,30,s)} {T(130,30,s)}Z", "#4a0620", op=.9)
        o += path(f"M{T(106,86,s)}L{T(116,40,s)}M{T(104,87,s)}L{T(86,32,s)}M{T(100,90,s)}L{T(74,56,s)}", stroke="#5c0826", sw=2.5, op=.6)
        x, y = Q(104, 48, s); o += oval(x, y, 12, 12*f, "#ffd9b0", INK, 3) + oval(x+2, y, 6, 6*f, "#2b0a1a") + circ(x+4, y-2*f, 1.8, "#fff")
        for wx, wy in ((122, 20), (110, 17), (98, 17)):
            x, y = Q(wx, wy + 7, s); o += circ(x, y, 2.6, "#ffcabc")
        sy = lambda v: 96 + (v-96)*s
        o += path(f"M129 {sy(87)}Q146 {sy(68)} 168 {sy(65)}", stroke=INK, sw=4.5)
        o += path(f"M148 {sy(73)}l1 {-8*s}M157 {sy(68)}l3 {-8*s}", stroke=INK, sw=3)
        o += circ(169, sy(65), 4.5, "#ff6b7a", INK, 2.5)
    o += oval(68, 96, 31, 13, "#4f0f2b", INK, 5)
    o += path("M56 86Q50 96 56 106M70 84Q64 96 70 108M84 85Q79 96 84 107", stroke="#a52a50", sw=4)
    o += oval(100, 96, 19, 16.5, "#701838", INK, 5)
    for k in range(9):
        a = math.radians(-100 + 25*k)
        o += circ(105 + 12*math.cos(a), 96 + 15*math.sin(a), 5.2, "#f7a7a4")
    o += circ(123, 96, 14, "#4f0f2b", INK, 5)
    for s in (-1, 1):
        o += oval(129, 96 + s*7, 6.5, 4.6, "#ffe45c", INK, 2.5, rot=-s*28) + circ(131, 96 + s*6.4, 1.8, INK)
    return o

def firefly(i):
    ph = TAU*i/6
    y0 = 4*math.sin(ph)
    flap = 13*math.sin(2*ph)
    o = glow(96, 112 + y0, 72 + 4*math.sin(ph), "#ffd23a", .9)
    for s in (-1, 1):
        ax, ay = 96 + s*13, 94 + y0
        w = oval(ax, ay-33, 17, 34, "#e6f8ff", "#5e86c9", 4, .85) + path(f"M{ax} {ay-10}L{ax} {ay-52}", stroke="#8fb4e8", sw=2.5)
        o += group(w, f"rotate({s*(52+flap):.1f} {ax} {ay})")
    o += oval(96, 122 + y0, 28, 30, rg([(0, "#ffffff"), (.35, "#fff27a"), (1, "#ffa81a")], .5, .55, .6), "#6b3a0a", 5.5)
    o += path(f"M73 {125+y0}Q96 {136+y0} 119 {125+y0}M78 {139+y0}Q96 {148+y0} 114 {139+y0}", stroke="#d97c0c", sw=3.5, op=.8)
    for s in (-1, 1):
        o += path(f"M{96+s*27} {112+y0}q{s*10} 4 {s*8} 13", stroke=INK, sw=5)
        o += path(f"M{96+s*12} {52+y0}Q{96+s*18} {33+y0} {96+s*32} {33+y0}", stroke=INK, sw=4.5)
        o += glow(96+s*34, 33+y0, 14, "#ffe04a", .9) + circ(96+s*34, 33+y0, 6, "#ffe86a", INK, 3)
    o += circ(96, 80 + y0, 33, "#5d3a37", INK, 5.5)
    o += path(f"M96 {68+y0}C112 {56+y0} 126 {74+y0} 121 {93+y0}C114 {114+y0} 78 {114+y0} 71 {93+y0}C66 {74+y0} 80 {56+y0} 96 {68+y0}Z", "#ffdfae")
    for s in (-1, 1):
        x = 96 + s*11
        o += oval(x, 83+y0, 7.5, 9.5, "#2a1420") + circ(x-2.5, 79+y0, 3.2, "#fff") + circ(x+2.5, 87+y0, 1.5, "#fff")
        o += oval(x + s*8, 95+y0, 5.5, 3.3, "#ff8b7b", op=.85)
    o += path(f"M90 {96+y0}Q96 {104+y0} 102 {96+y0}", stroke="#2a1420", sw=3.5)
    o += sparkle(40, 138 - y0, 7 + 3*math.sin(ph), "#fff6b0") + sparkle(152, 110 + y0, 6 - 3*math.sin(ph), "#fff6b0")
    return o

# ───────────────────────── EFFECTS (256px cells) ─────────────────────────
ease = lambda t: 1 - (1-t)**2

def droplet(x, y, r, ang, fill, edge, op):
    if r < 1.5:
        return ""
    d = f"M{-2.6*r} 0C{-1.4*r} {-.3*r} {-.9*r} {-r} 0 {-r}A{r} {r} 0 0 1 0 {r}C{-.9*r} {r} {-1.4*r} {.3*r} {-2.6*r} 0Z"
    return group(path(d, fill, edge, 3) + circ(r*.25, -r*.35, r*.26, "#fff"),
                 f"translate({x:.1f} {y:.1f}) rotate({math.degrees(ang):.1f})", op)

def splash(i, fill="#5accff", edge="#0c215c", ring="#c6f0ff", storm=False):
    t = i/7
    fade = 1 - max(0, (t-.55)/.45) * .95
    o = glow(128, 128, 40 + 70*t, fill, .8*(1-t))
    o += circ(128, 128, 20 + 92*ease(t), "none", ring, 13*(1-t) + 1, 1-t)
    if t < .35:
        o += sparkle(128, 128, 74*(1 - t*1.6), "#ffffff")
    rnd = random.Random(9 if storm else 3)
    n = 14 if storm else 11
    for k in range(n):
        a = TAU*k/n + rnd.uniform(-.2, .2)
        dist = 18 + (68 + rnd.uniform(-12, 24))*ease(t)
        r = (13 if k % 2 == 0 else 8) * (1 - .72*t) * (1.15 if storm else 1)
        o += droplet(128 + dist*math.cos(a), 128 + dist*math.sin(a) + 14*t*t, r, a, fill, edge, fade)
    if storm and t < .75:
        for k in range(5):
            a = TAU*k/5 + .5 + .15*(i % 2)
            pts = [(128 + r*math.cos(a + j), 128 + r*math.sin(a + j)) for r, j in
                   ((18 + 40*t, 0), (45 + 45*t, .2), (58 + 50*t, -.08), (90 + 36*t, .06))]
            z = "M" + "L".join(f"{x:.1f} {y:.1f}" for x, y in pts)
            o += path(z, stroke="#ffc21f", sw=9*(1-t), op=.8) + path(z, stroke="#fffbd0", sw=4*(1-t))
    return o

def moth_burst(i):
    t, rnd = i/7, random.Random(7)
    o = glow(128, 128, 50 + 70*t, "#ff2d55", .8*(1-t))
    for k in range(11):
        a, far = TAU*k/11 + rnd.uniform(-.3, .3), rnd.uniform(.6, 1.25)
        r = (23 + rnd.uniform(-7, 9))*(1 - .7*t)
        col = rnd.choice(["#d7263d", "#ff6b7a", "#8f1230"])
        o += circ(128 + (8 + 62*ease(t)*far)*math.cos(a), 128 + (8 + 62*ease(t)*far)*math.sin(a), r, col, op=.92*(1-t) + .05)
    for k in range(10):
        a = TAU*k/10 + rnd.uniform(-.2, .2)
        d = 20 + 92*ease(t)*rnd.uniform(.8, 1.1)
        x, y = 128 + d*math.cos(a), 128 + d*math.sin(a) + 20*t*t
        leaf_d = "M-13 0C-6 -9 8 -8 14 0C8 8 -6 9 -13 0Z"
        o += group(path(leaf_d, "#e83450" if k % 2 else "#ff8a7a", INK, 3),
                   f"translate({x:.1f} {y:.1f}) rotate({math.degrees(a) + 260*t:.1f}) scale({1.1 - .55*t:.2f})", 1 - max(0, t-.6)*2.2)
    for k in range(5):
        a = TAU*k/5 + .3
        o += sparkle(128 + (30 + 66*t)*math.cos(a), 128 + (30 + 66*t)*math.sin(a), 15*(1-t), "#ffe0c0")
    return o

def steam(i):
    t, rnd = i/7, random.Random(21)
    o = glow(128, 150, 80, "#ffffff", .8*max(0, 1 - t*2.4))
    for k in range(12):
        x0, y0 = 128 + rnd.uniform(-44, 44), 164 + rnd.uniform(-20, 20)
        x = x0 + (x0-128)*t*.7 + 6*math.sin(t*6 + k)
        y = y0 - 74*ease(t)*rnd.uniform(.5, 1.15)
        r = rnd.uniform(11, 21)*(.6 + .65*t)
        o += puff(x, y, r, .95*(1-t) + .04, "#e4eaff", "#5b679c")
    if t < .6:
        for k in range(8):
            a = -math.pi*(k + .5)/8
            r0 = 40 + 90*t
            o += path(f"M{128+r0*math.cos(a):.1f} {160+r0*math.sin(a):.1f}l{14*math.cos(a):.1f} {14*math.sin(a):.1f}", stroke="#ffffff", sw=6*(1-t), op=1-t)
    return o

def catch(i):
    t = i/7
    o = glow(128, 128, 60 + 66*t, "#ffd23a", 1 - t*.92)
    o += circ(128, 128, 18 + 94*ease(t), "none", "#fff0a0", 11*(1-t) + 1, 1-t)
    for k in range(10):
        a = TAU*k/10 + .15
        r0, r1 = 22 + 62*ease(t), 50 + 72*ease(t)
        o += path(f"M{128+r0*math.cos(a):.1f} {128+r0*math.sin(a):.1f}L{128+r1*math.cos(a):.1f} {128+r1*math.sin(a):.1f}", stroke="#ffe86a", sw=10*(1-t), op=1-t*.8)
    if t < .5:
        o += sparkle(128, 128, 90*(1-t*1.5), "#ffffff")
    rnd = random.Random(5)
    for k in range(9):
        a = rnd.uniform(0, TAU)
        d = 20 + rnd.uniform(45, 90)*ease(t)
        o += sparkle(128 + d*math.cos(a), 128 + d*math.sin(a) - 40*t, rnd.uniform(9, 20)*(1 - t*.8), "#fff6b0", 1 - t*.6)
    return o

def spark(i):
    t = i/5
    o = glow(128, 128, 50 + 40*t, "#ffcf5a", 1 - t)
    for k in range(12):
        a = TAU*k/12 + .2
        r0, r1 = 14 + 58*t, 40 + (78 if k % 2 == 0 else 52)*ease(t)
        o += path(f"M{128+r0*math.cos(a):.1f} {128+r0*math.sin(a):.1f}L{128+r1*math.cos(a):.1f} {128+r1*math.sin(a):.1f}", stroke="#fff3b0", sw=10*(1-t), op=1-t*.7)
    return o + sparkle(128, 128, 72*(1-t) + 4, "#ffffff", 1 - t*.5)

# ───────────────────────── UI ─────────────────────────
def button(kind):
    o = circ(80, 87, 68, "#000", op=.35) + circ(80, 80, 70, INK) + circ(80, 80, 64, lg([(0, "#ffe08a"), (1, "#b96f1c")]))
    o += circ(80, 80, 52, INK) + circ(80, 80, 48, lg([(0, "#4f3f96"), (1, "#221a52")]))
    o += path("M48 61Q80 30 112 61", stroke="#fff", sw=7, op=.2)
    line = lambda d: path(d, stroke=INK, sw=19) + path(d, stroke=CREAM, sw=10)
    speaker = path("M48 68H62L80 52V108L62 92H48Z", CREAM, INK, 6)
    if kind == "play":
        o += path("M67 54L111 80L67 106Z", CREAM, INK, 7)
    elif kind == "pause":
        o += rrect(58, 54, 17, 52, 6, CREAM, INK, 6) + rrect(86, 54, 17, 52, 6, CREAM, INK, 6)
    elif kind == "restart":
        o += line("M104.9 82A25 25 0 1 1 98 63") + path("M112 78L86 74L108 51Z", CREAM, INK, 5)
    elif kind == "soundOn":
        o += speaker + line("M92 68Q101 80 92 92") + line("M104 58Q121 80 104 102")
    elif kind == "soundOff":
        o += speaker + line("M93 68L115 92M115 68L93 92")
    elif kind == "home":
        o += path("M46 80L80 50L114 80H103V108H89V90H71V108H57V80Z", CREAM, INK, 6)
    elif kind == "left":
        o += line("M93 53L64 80L93 107")
    elif kind == "right":
        o += line("M67 53L96 80L67 107")
    return o

def star_d(x, y, r1, r2, n):
    pts = [((r1 if k % 2 == 0 else r2), -math.pi/2 + math.pi*k/n) for k in range(2*n)]
    return "M" + "L".join(f"{x + r*math.cos(a):.1f} {y + r*math.sin(a):.1f}" for r, a in pts) + "Z"

def badge(n):
    hi, lo, spikes = {1: ("#c3d2fa", "#53679f", 0), 2: ("#9cf7bc", "#127f62", 9),
                      3: ("#ffe767", "#ee6410", 11), 5: ("#ffb24a", "#c20d2e", 14)}[n]
    o = glow(80, 80, 80, "#ff7a1f", .95) if n == 5 else ""
    fill = lg([(0, hi), (1, lo)])
    o += path(star_d(80, 80, 74, 59, spikes), fill, INK, 6) if spikes else circ(80, 80, 62, fill, INK, 7)
    o += circ(80, 80, 49, "#1b1035", op=.22)
    return o + label(f"×{n}", 70, 80, 104, CREAM, 13)

def fuel_frame():
    o = rrect(52, 30, 576, 52, 26, lg([(0, "#a96c3c"), (1, "#56321f")]), INK, 7)
    o += path("M118 33H600", stroke="#e0a066", sw=3, op=.7)
    o += rrect(112, 36, 500, 40, 18, "#140d2e", INK, 4)
    o += circ(60, 56, 51, INK) + circ(60, 56, 46, lg([(0, "#ffe08a"), (1, "#b96f1c")])) + circ(60, 56, 35, "#2a1c5a", INK, 3)
    o += path(flame_d(60, 83, 46, 56, 1.2), "#ff6a1f", "#6e1414", 4) + path(flame_d(60, 80, 25, 30, 3.4), "#ffd033")
    return o

def fuel_fill(colors):
    return (rrect(0, 0, 500, 40, 18, lg([(0, colors[0]), (.5, colors[1]), (1, colors[2])], 0, 0, 1, 0))
            + rrect(10, 6, 480, 9, 4.5, "#fff", op=.35) + rrect(10, 30, 480, 6, 3, "#000", op=.14))

def leaf(x, y, L, W, ang, fill, edge=None, vein=None):
    d = f"M0 0C{L*.25} {-W} {L*.7} {-W*.9} {L} 0C{L*.7} {W*.9} {L*.25} {W} 0 0Z"
    b = path(d, fill, edge, 3.5) + (path(f"M{L*.08} 0Q{L*.5} {-W*.14} {L*.86} 0", stroke=vein, sw=2.5) if vein else "")
    return group(b, f"translate({x:.1f} {y:.1f}) rotate({ang:.1f})")

def panel():
    o = rrect(30, 66, 660, 472, 48, "#000", op=.35)
    o += rrect(30, 52, 660, 472, 48, lg([(0, "#94603a"), (1, "#4a2c1e")]), INK, 10)
    o += path("M70 68H180M540 68H650M48 190V300M672 250V390M120 508H300M430 508H590", stroke="#2e1a16", sw=5, op=.55)
    o += rrect(62, 86, 596, 404, 30, lg([(0, "#32246a"), (1, "#1b1442")]), INK, 7)
    o += rrect(76, 100, 568, 376, 22, "none", "#8a78d8", 3, .35)
    o += path("M150 34H570L544 72L570 112H150L176 72Z", lg([(0, "#ffb13a"), (1, "#d8431d")]), INK, 8)
    o += path("M184 46H536", stroke="#ffe0a0", sw=5, op=.8)
    for x, s in ((52, 1), (668, -1)):
        for ang, L in ((-75, 92), (-25, 82), (20, 74)):
            a = ang if s == 1 else 180 - ang
            o += leaf(x, 98, L, L*.27, a, "#2f8a6a", INK, "#8fe0b8")
    for x, y in ((48, 506), (672, 506), (48, 96), (672, 96)):
        o += circ(x, y, 9, "#f0ac34", INK, 4)
    return o

def logo():
    o = oval(600, 320, 560, 318, rg([(0, "#ff8a2a", .6), (.5, "#ff8a2a", .27), (1, "#ff8a2a", 0)]))
    o += path(flame_d(600, 430, 460, 420, 1.0), lg([(0, "#ff8a1f"), (1, "#d81f1c")], 0, 1, 0, 0), "#6e1414", 12)
    o += path(flame_d(600, 418, 320, 300, 3.0), "#ff9c1a") + path(flame_d(600, 408, 190, 170, 5.0), "#ffd033")
    for word, size, y, sp, grad in (("EMBER", 270, 368, 6, [(0, "#fffad0"), (.45, "#ffc930"), (1, "#ff471c")]),
                                    ("GUARD", 218, 552, 16, [(0, "#ffffff"), (.5, "#bcd7ff"), (1, "#5a6cc6")])):
        d = text_d(word, size, 600, y, sp)
        o += group(path(d, "#05020f", "#05020f", 34), "translate(0 16)", .45)
        o += path(d, INK, INK, 32) + path(d, lg(grad)) + path(d, stroke="#fff8e0", sw=3.5, op=.75)
    for x, y, r in ((150, 170, 34), (1062, 210, 26), (1010, 90, 18), (190, 470, 20), (1046, 488, 30)):
        o += sparkle(x, y, r, "#fff3b0")
    return o

def digit(c):
    grad = [(0, "#ffb0a0"), (1, "#e0243c")] if c == "-" else [(0, "#fffbd8"), (.5, "#ffd23a"), (1, "#ff8a1c")]
    return label(c, 108, 48, 100, lg(grad), 15)

# ───────────────────────── FOREST BACKGROUND ─────────────────────────
def pine(x, base, h, w, fill, shade, hi=None, edge=None):
    o = path(f"M{x-w*.07} {base}L{x-w*.045} {base-h*.3}H{x+w*.045}L{x+w*.07} {base}Z", shade, edge, 4)
    for k in range(4):
        bot = base - h*(.11 + .19*k)
        top = base - h if k == 3 else bot - h*(.34 - .01*k)
        hw, th = w*.5*(1 - .19*k), bot - top
        d = f"M{x} {top}C{x+hw*.18} {top+th*.45} {x+hw*.55} {bot-th*.22} {x+hw} {bot}"
        for j in range(1, 5):
            xa, xb = x + hw - hw*(j-1)/2, x + hw - hw*j/2
            d += f"Q{(xa+xb)/2} {bot-th*.14} {xb} {bot + (th*.035 if j in (1, 3) else 0)}"
        d += f"C{x-hw*.55} {bot-th*.22} {x-hw*.18} {top+th*.45} {x} {top}Z"
        o += path(d, fill, edge, 5)
        o += path(f"M{x} {top}C{x-hw*.18} {top+th*.45} {x-hw*.55} {bot-th*.22} {x-hw+4} {bot-3}"
                  f"Q{x-hw*.55} {bot-th*.16} {x-hw*.1} {bot-th*.08}C{x-hw*.3} {bot-th*.4} {x-hw*.05} {top+th*.3} {x} {top}Z", shade)
        if hi:
            o += path(f"M{x+hw*.1} {top+th*.22}C{x+hw*.25} {top+th*.52} {x+hw*.55} {bot-th*.24} {x+hw*.82} {bot-th*.08}", stroke=hi, sw=5, op=.8)
    return o

def bush(x, y, r, fill, hi, edge="#07121f"):
    parts = [(x - r*.75, y, r*.62), (x, y - r*.35, r*.85), (x + r*.78, y + r*.04, r*.58)]
    o = "".join(circ(a, b, c, edge, edge, 9) for a, b, c in parts)
    o += "".join(circ(a, b, c, fill) for a, b, c in parts)
    for a, b, c in parts:
        o += path(f"M{a-c*.2} {b-c*.72}Q{a+c*.45} {b-c*.78} {a+c*.7} {b-c*.22}", stroke=hi, sw=r*.09, op=.8)
    return o

def tuft(x, y, s, color):
    return path(f"M{x-14*s} {y}Q{x-12*s} {y-12*s} {x-17*s} {y-20*s}Q{x-6*s} {y-14*s} {x-4*s} {y-6*s}"
                f"Q{x-3*s} {y-20*s} {x+1*s} {y-29*s}Q{x+5*s} {y-16*s} {x+4*s} {y-7*s}"
                f"Q{x+9*s} {y-16*s} {x+18*s} {y-19*s}Q{x+12*s} {y-10*s} {x+14*s} {y}Z", color)

def shroom(x, y, s, cap, light):
    o = glow(x, y - 24*s, 80*s, light, .42)
    o += path(f"M{x-8*s} {y}Q{x-4*s} {y-16*s} {x-6*s} {y-26*s}H{x+6*s}Q{x+4*s} {y-16*s} {x+9*s} {y}Z", "#d5dcf2", INK, 3.5*s)
    o += path(f"M{x-28*s} {y-23*s}C{x-27*s} {y-47*s} {x-12*s} {y-56*s} {x} {y-56*s}C{x+12*s} {y-56*s} {x+27*s} {y-47*s} {x+28*s} {y-23*s}"
              f"Q{x} {y-15*s} {x-28*s} {y-23*s}Z", cap, INK, 4*s)
    return o + "".join(oval(x+dx*s, y+dy*s, rx*s, rx*s*.75, "#f4ffff", op=.85) for dx, dy, rx in ((-13, -35, 5), (4, -46, 6), (15, -31, 4)))

def rock(x, y, rx, ry, seed):
    rnd = random.Random(seed)
    return (oval(x, y + ry*.7, rx*1.2, ry*.45, "#05101c", op=.5) + path(blob(x, y, rx, ry, rnd, 8, .14), "#34456a", "#0a1324", 5)
            + path(blob(x + rx*.15, y - ry*.28, rx*.55, ry*.4, rnd, 7, .15), "#4f658c"))

def stump(x, y, s):
    o = oval(x, y + 4*s, 92*s, 24*s, "#05101c", op=.55)
    o += path(f"M{x-52*s} {y-60*s}L{x-55*s} {y-18*s}Q{x-62*s} {y} {x-84*s} {y+8*s}Q{x-50*s} {y+4*s} {x-34*s} {y+12*s}Q{x-20*s} {y+2*s} {x} {y+10*s}"
              f"Q{x+24*s} {y+1*s} {x+40*s} {y+13*s}Q{x+54*s} {y+3*s} {x+86*s} {y+9*s}Q{x+60*s} {y-2*s} {x+54*s} {y-20*s}L{x+52*s} {y-60*s}Z", "#41303f", "#0a0c1c", 5)
    o += path(f"M{x-32*s} {y-40*s}v{34*s}M{x+2*s} {y-32*s}v{28*s}M{x+30*s} {y-42*s}v{36*s}", stroke="#241a2b", sw=6*s)
    o += oval(x, y - 60*s, 53*s, 19*s, "#8a6a62", "#0a0c1c", 5)
    return o + oval(x, y - 60*s, 34*s, 12*s, "none", "#5d454a", 3.5) + oval(x, y - 60*s, 16*s, 6*s, "none", "#5d454a", 3)

def cloud(x, y, s, color, op):
    b = "".join(circ(x + dx*s, y + dy*s, r*s, color) for dx, dy, r in ((-70, 8, 34), (-25, -12, 52), (34, -2, 44), (78, 12, 28)))
    return group(b + rrect(x - 100*s, y + 6*s, 200*s, 34*s, 17*s, color), "", op)

def background(W, H):
    land = W > H
    s = min(W, H)/1080
    hz = H*(.36 if land else .32)
    cx, cy = W/2, H/2
    if not land:
        cy = H*.42 + 3*s
    rnd = random.Random(11)

    # sky
    o = f'<rect width="{W}" height="{H}" fill="{lg([(0, "#080a24"), (.6, "#17255c"), (1, "#3b5e94")], 0, 0, 0, hz + 60*s, True)}"/>'
    for _ in range(int(W*hz/4200)):
        o += circ(rnd.random()*W, rnd.random()**1.4*hz, rnd.choice([1, 1.2, 1.6, 2.3])*s, "#e8eeff", op=rnd.uniform(.3, 1))
    for _ in range(10):
        o += sparkle(rnd.random()*W, rnd.random()*hz*.7, rnd.uniform(7, 14)*s, "#f4f7ff", rnd.uniform(.55, .95))
    mx, my, mr = W*(.76 if land else .74), H*(.135 if land else .085), 72*s
    o += glow(mx, my, mr*4.4, "#b9cdff", .5) + circ(mx, my, mr, rg([(0, "#ffffff"), (.7, "#edf2ff"), (1, "#c3d2fa")], .42, .4, .65))
    for dx, dy, r in ((-24, -14, 15), (20, 22, 19), (26, -28, 8), (-18, 32, 9)):
        o += circ(mx + dx*s, my + dy*s, r*s, "#c9d5f7", op=.8)
    o += cloud(mx - 120*s, my + 52*s, s*1.05, "#2b4079", .85) + cloud(W*.2, H*(.1 if land else .12), s*1.3, "#22346b", .75)
    o += cloud(W*.47, H*.045, s*.75, "#1d2d60", .7)
    img_sky = render(W, H, o)

    # far trees
    o = path(f"M0 {hz-50*s}Q{W*.18} {hz-120*s} {W*.38} {hz-45*s}T{W*.72} {hz-62*s}T{W} {hz-80*s}V{hz+80*s}H0Z", "#2d477c")
    x = -30*s
    while x < W + 40*s:
        h = rnd.uniform(90, 175)*s
        o += pine(x, hz + 5*s, h, h*.56, "#2a4377", "#243a69")
        x += rnd.uniform(38, 62)*s
    o += oval(cx, hz - 5*s, W*.72, 62*s, rg([(0, "#9cbcf0", .34), (1, "#9cbcf0", 0)]))
    x = -10*s
    while x < W + 40*s:
        h = rnd.uniform(110, 225)*s * (.72 if abs(x - cx) < 260*s else 1)
        o += pine(x, hz + 52*s, h, h*.54, "#1c3460", "#162a50")
        x += rnd.uniform(58, 96)*s
    o += oval(cx, hz + 42*s, W*.68, 50*s, rg([(0, "#8fb2e8", .26), (1, "#8fb2e8", 0)]))
    img_far = render(W, H, o)

    # clearing
    o = path(f"M0 {hz+46*s}Q{W*.25} {hz+14*s} {W*.5} {hz+44*s}T{W} {hz+34*s}V{H}H0Z",
             lg([(0, "#285260"), (.35, "#1c3d49"), (1, "#0b1827")], 0, hz, 0, H, True))
    o += path(f"M0 {hz+46*s}Q{W*.25} {hz+14*s} {W*.5} {hz+44*s}T{W} {hz+34*s}", stroke="#4f8a8c", sw=5*s, op=.55)
    o += oval(cx, max(cy + 60*s, hz + 241*s), 620*s, 390*s, rg([(0, "#54806a", .62), (.55, "#47705f", .3), (1, "#47705f", 0)]))
    o += path(blob(cx, cy + 92*s, 205*s, 76*s, random.Random(4), 12, .09), "#46394d", op=.85)
    o += path(blob(cx, cy + 90*s, 162*s, 57*s, random.Random(8), 11, .1), "#584656", op=.8)
    o += oval(cx, cy + 90*s, 150*s, 52*s, rg([(0, "#1d1424", .6), (1, "#1d1424", 0)]))
    pit = random.Random(31)
    for k in range(26):
        a, m = TAU*k/26 + pit.uniform(-.1, .1), pit.uniform(.84, 1.08)
        x, y = cx + 196*s*m*math.cos(a), cy + 92*s + 72*s*m*math.sin(a)
        o += oval(x, y, pit.uniform(6, 13)*s, pit.uniform(4, 8)*s, pit.choice(["#5f6a8a", "#4c5573", "#737092"]), "#20182e", 2.5*s)
    for k in range(7):
        x, y = cx + pit.uniform(-175, 175)*s, cy + 92*s + pit.uniform(-50, 55)*s
        o += path(f"M{x} {y}l{pit.uniform(12, 30)*s} {pit.uniform(-8, 8)*s}l{8*s} {-7*s}", stroke="#2b1c2a", sw=4*s, op=.8)
    for _ in range(int(230 if land else 300)):
        x, y = rnd.random()*W, hz + 60*s + rnd.random()*(H - hz - 60*s)
        near = ((x-cx)/(340*s))**2 + ((y-cy-40*s)/(250*s))**2
        if near < 1:
            continue
        depth = (y - hz)/(H - hz)
        o += tuft(x, y, (.45 + .75*depth)*s, rnd.choice(["#326a62", "#285650", "#3b7568"]) if depth < .6 else rnd.choice(["#1f4a4c", "#193c42"]))
    for _ in range(46):
        x, y = cx + rnd.uniform(-420, 420)*s, cy + rnd.uniform(-190, 310)*s
        o += oval(x, y, rnd.uniform(4, 11)*s, rnd.uniform(2.5, 6)*s, rnd.choice(["#5b6b88", "#46546f", "#6d6684"]), op=.75)
    for _ in range(34):
        x, y = rnd.random()*W, hz + 90*s + rnd.random()*(H - hz - 140*s)
        if ((x-cx)/(380*s))**2 + ((y-cy)/(300*s))**2 > 1:
            col = rnd.choice(["#b9c8ff", "#d7b8ff", "#e8f6ff"])
            o += "".join(circ(x + 5*s*math.cos(TAU*k/5), y + 5*s*math.sin(TAU*k/5), 3.6*s, col, op=.85) for k in range(5)) + circ(x, y, 2.6*s, "#3a4a80")

    # framing trees, back to front
    if land:
        spots = [(.150, .455, 300), (.085, .50, 430), (.012, .52, 500), (.055, .70, 560), (-.012, .88, 640),
                 (.845, .45, 320), (.912, .49, 440), (.988, .53, 500), (.947, .72, 560), (1.015, .90, 640)]
    else:
        spots = [(.155, .37, 290), (.04, .41, 430), (.01, .55, 480), (-.02, .71, 520), (.0, .88, 540),
                 (.85, .36, 310), (.955, .40, 420), (.995, .56, 500), (1.025, .72, 520), (1.0, .89, 560)]
    for fx, fy, h in sorted(spots, key=lambda p: p[1]):
        near = fy > .62
        x, y, h = W*fx, H*fy, h*s
        o += oval(x, y, h*.24, h*.045, "#05101c", op=.55)
        o += pine(x, y, h, h*.53, "#0e2438" if near else "#163650", "#0a1a2b" if near else "#10293f",
                  "#2a5a72" if near else "#37708a", "#07111f")

    def at(fx, fy):
        return W*fx, H*fy
    if land:
        bushes = [(.175, .52, 44), (.82, .515, 50), (.13, .80, 66), (.89, .83, 72)]
        stump_at, log_at, rocks = at(.215, .735), at(.775, .775), [(.27, .56, 30, 20), (.72, .55, 24, 15), (.31, .90, 46, 28), (.70, .93, 34, 20)]
        shrooms = [(.165, .645, 1.15, 0), (.19, .665, .75, 1), (.835, .635, 1.0, 1), (.808, .65, .65, 0), (.255, .86, .9, 1), (.745, .885, 1.1, 0)]
    else:
        bushes = [(.12, .425, 44), (.88, .42, 50), (.08, .80, 66), (.93, .815, 72)]
        stump_at, log_at, rocks = at(.19, .715), at(.775, .765), [(.20, .455, 30, 20), (.80, .465, 24, 15), (.34, .83, 46, 28), (.64, .875, 34, 20)]
        shrooms = [(.13, .625, 1.15, 0), (.175, .642, .75, 1), (.875, .61, 1.0, 1), (.83, .627, .65, 0), (.21, .815, .9, 1), (.79, .84, 1.1, 0)]
    for fx, fy, r in bushes:
        o += bush(W*fx, H*fy, r*s, "#143a44", "#2f6b68")
    for n, (fx, fy, rx, ry) in enumerate(rocks):
        o += rock(W*fx, H*fy, rx*s, ry*s, 40 + n)
    o += stump(stump_at[0], stump_at[1], s)
    lx, ly = log_at
    o += oval(lx, ly + 34*s, 160*s, 24*s, "#05101c", op=.5)
    o += log(lx + 125*s, ly - 20*s, lx - 115*s, ly + 22*s, 34*s, False, ("#41303f", "#62495a", "#8a6a62", "#5d454a"))
    for dx, dy, r in ((60, -40, 18), (84, -40, 12), (-20, -28, 15), (0, -30, 11)):
        o += oval(lx + dx*s, ly + dy*s + 4*s, r*1.5*s, r*.55*s, "#2f7a62", "#123a34", 3*s)
    for fx, fy, sc, v in shrooms:
        o += shroom(W*fx, H*fy, sc*s, ["#3fc9c0", "#9a6fe0"][v], ["#5ff2d6", "#b98cff"][v])
    img_ground = render(W, H, o)

    # foreground frame + vignette
    o = ""
    k_w = 1 if land else .72
    for corner, sg in ((0, 1), (W, -1)):
        for k in range(8):
            ang = -90 + sg*(6 + k*12) + rnd.uniform(-6, 6)
            L = rnd.uniform(150, 290)*s*k_w
            o += leaf(corner + sg*rnd.uniform(-20, 45)*s, H + 18*s, L, L*.19, ang, rnd.choice(["#0b2030", "#091a29", "#0e2836"]), "#040b14", "#1f4757")
        for k in range(17):
            u = rnd.random()
            x = corner + sg*u*(330 if land else 230)*s
            y = rnd.uniform(-34, 62)*s*(1 - .6*u)
            o += leaf(x, y, rnd.uniform(80, 145)*s*(1 - .35*u), 31*s*(1 - .3*u), 90 - sg*rnd.uniform(-20, 55), rnd.choice(["#0a1930", "#0c2038", "#081427"]), "#040a16", "#1d3a5a")
    x = 0
    while x < W:
        o += tuft(x, H + 6*s, rnd.uniform(1.0, 2.1)*s, "#06121f")
        x += 30*s
    o += f'<rect width="{W}" height="{H}" fill="{rg([(0, "#02030a", 0), (.58, "#02030a", 0), (1, "#02030a", .66)], .5, .5, .74)}"/>'
    img_fg = render(W, H, o)

    return [("0_sky", img_sky), ("1_far_trees", img_far), ("2_clearing", img_ground), ("3_foreground", img_fg)]

# ───────────────────────── BUILD ─────────────────────────
def save_sheet(name, rows, cw, ch, cols):
    img = Image.new("RGBA", (cw*cols, ch*len(rows)))
    for r, frames in enumerate(rows):
        for c, fr in enumerate(frames):
            img.paste(fr, (c*cw, r*ch))
    img.save(SHEETS / name, optimize=True)

def A(row, frames, fps=12, loop=True, col=0):
    return {"row": row, "col": col, "frames": frames, "fps": fps, "loop": loop}

def build():
    atlas = {"about": "Uniform grids, frames run left to right. Draw every cell centred on the object's position.",
             "shieldOrbitRadius": SHIELD_R, "sheets": {}}
    def add(key, file, cw, ch, anims):
        atlas["sheets"][key] = {"file": f"sheets/{file}", "frameWidth": cw, "frameHeight": ch, "anims": anims}

    fire_anims = {"blaze": A(0, 8), "steady": A(1, 8), "low": A(2, 8), "hurt": A(3, 4, 14, False),
                  "extinguish": A(4, 7, 10, False), "smoke": A(5, 8, 8)}
    for key, file, face in (("fire", "fire.png", True), ("fireNoFace", "fire_noface.png", False)):
        save_sheet(file, fire_sheet_rows(face), 384, 384, 8)
        add(key, file, 384, 384, fire_anims)

    save_sheet("campfire.png", [[render(384, 384, campfire(p, c)) for p, c in
                                 (("back", False), ("front", False), ("back", True), ("front", True))]], 384, 384, 4)
    add("campfire", "campfire.png", 384, 384,
        {n: A(0, 1, 1, True, i) for i, n in enumerate(["back", "front", "charredBack", "charredFront"])})

    save_sheet("shield.png", [[render(192, 224, shield(i, b)) for i in range(6)] for b in (False, True)], 192, 224, 6)
    add("shield", "shield.png", 192, 224, {"idle": A(0, 6, 8), "block": A(1, 6, 18, False)})

    makers = [("raindrop", raindrop_body), ("raindropFace", raindrop_face), ("storm", storm_body),
              ("stormFace", storm_face), ("moth", moth), ("firefly", firefly)]
    save_sheet("creatures.png", [[render(192, 192, fn(i)) for i in range(6)] for _, fn in makers], 192, 192, 6)
    add("creatures", "creatures.png", 192, 192, {n: A(r, 6, 14 if n == "moth" else 6 if n.endswith("Face") else 10) for r, (n, _) in enumerate(makers)})

    fx = [("splash", splash, 8),
          ("stormSplash", lambda i: splash(i, "#7b70f0", "#100838", "#d0ccff", True), 8),
          ("mothBurst", moth_burst, 8), ("steam", steam, 8), ("fireflyCatch", catch, 8), ("shieldSpark", spark, 6)]
    save_sheet("fx.png", [[render(256, 256, fn(i)) for i in range(n)] for _, fn, n in fx], 256, 256, 8)
    add("fx", "fx.png", 256, 256, {name: A(r, n, 10 if name == "steam" else 18, False) for r, (name, _, n) in enumerate(fx)})

    ui = [["play", "pause", "restart", "soundOn", "soundOff", "home"], ["left", "right"]]
    rows = [[render(160, 160, button(k)) for k in ui[0]],
            [render(160, 160, button(k)) for k in ui[1]] + [render(160, 160, badge(n)) for n in (1, 2, 3, 5)]]
    save_sheet("ui.png", rows, 160, 160, 6)
    names = ui[0] + ui[1] + ["x1", "x2", "x3", "x5"]
    add("ui", "ui.png", 160, 160, {n: A(i // 6, 1, 1, True, i % 6) for i, n in enumerate(names)})

    chars = "0123456789+×-"
    save_sheet("digits.png", [[render(96, 128, digit(c)) for c in chars]], 96, 128, len(chars))
    add("digits", "digits.png", 96, 128, {c: A(0, 1, 1, True, i) for i, c in enumerate(chars)})

    render(640, 112, fuel_frame()).save(SHEETS / "fuel_frame.png")
    render(500, 40, fuel_fill(("#ff4a1f", "#ff961f", "#ffe14a"))).save(SHEETS / "fuel_fill.png")
    render(500, 40, fuel_fill(("#8f0f24", "#e0243c", "#ff6a4a"))).save(SHEETS / "fuel_fill_low.png")
    atlas["fuelBar"] = {"frame": "sheets/fuel_frame.png", "fill": "sheets/fuel_fill.png",
                        "fillLow": "sheets/fuel_fill_low.png", "fillOffset": [112, 36], "fillSize": [500, 40]}
    render(720, 560, panel()).save(SHEETS / "panel.png")
    render(1200, 640, logo()).save(SHEETS / "logo.png")

    for tag, (W, H) in (("landscape", (1920, 1080)), ("portrait", (1080, 1920))):
        comp = Image.new("RGBA", (W, H))
        for name, img in background(W, H):
            img.save(BG / f"{tag}_{name}.png", optimize=True)
            comp.alpha_composite(img)
        comp.convert("RGB").save(BG / f"forest_{tag}.png", optimize=True)
    render(1024, 1024, circ(512, 512, 512, rg([(0, "#ffc46b", .5), (.3, "#ff8a34", .27), (.65, "#ff6a1a", .08), (1, "#ff6a1a", 0)]))
           ).save(BG / "firelight.png")

    (OUT / "atlas.json").write_text(json.dumps(atlas, indent=1, ensure_ascii=False))

if __name__ == "__main__":
    build()
    print("built", OUT)
