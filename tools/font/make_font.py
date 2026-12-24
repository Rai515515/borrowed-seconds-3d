#!/usr/bin/env python3
"""Draws the game's own typeface, "Borrowed Time", and saves it as two .ttf files. Nothing is copied from another font:
every letter is a pen path (points in font units, optional corner radius) given a stroke width here.
  Borrowed Time Text   : for reading, plain strokes.
  Borrowed Time Display: heavy, for titles and numbers. A thin slice, tilted like a clock hand at one o'clock, is missing
                         from each letter: the second somebody borrowed.
Run: python3 tools/font/make_font.py assets/fonts      needs: pip install fonttools shapely"""
import math, sys
from fontTools.fontBuilder import FontBuilder
from fontTools.pens.ttGlyphPen import TTGlyphPen
from fontTools.feaLib.builder import addOpenTypeFeaturesFromString
from shapely.geometry import LineString, Polygon, Point, box
from shapely.ops import unary_union
from shapely import affinity

H, XH, DESC, ASC = 700, 520, -190, 740

def rounded(pts, closed=False):
    """pts: (x, y) or (x, y, r). Returns the path with real arcs at the corners that have a radius."""
    n = len(pts); out = []
    for i, p in enumerate(pts):
        x, y = p[0], p[1]; r = p[2] if len(p) > 2 else 0
        if r <= 0 or (not closed and i in (0, n - 1)):
            out.append((x, y)); continue
        a, b = pts[i - 1], pts[(i + 1) % n]
        ua = (a[0] - x, a[1] - y); ub = (b[0] - x, b[1] - y)
        la, lb = math.hypot(*ua), math.hypot(*ub)
        ua = (ua[0] / la, ua[1] / la); ub = (ub[0] / lb, ub[1] / lb)
        ang = math.acos(max(-1, min(1, ua[0] * ub[0] + ua[1] * ub[1])))
        d = min(r / math.tan(ang / 2), la * 0.5 if (len(a) > 2 and a[2]) else la, lb * 0.5 if (len(b) > 2 and b[2]) else lb)
        rr = d * math.tan(ang / 2)
        bis = (ua[0] + ub[0], ua[1] + ub[1]); bl = math.hypot(*bis)
        c = (x + bis[0] / bl * rr / math.sin(ang / 2), y + bis[1] / bl * rr / math.sin(ang / 2))
        s = (x + ua[0] * d, y + ua[1] * d); e = (x + ub[0] * d, y + ub[1] * d)
        a0 = math.atan2(s[1] - c[1], s[0] - c[0]); a1 = math.atan2(e[1] - c[1], e[0] - c[0])
        da = (a1 - a0 + math.pi) % (2 * math.pi) - math.pi
        k = max(3, int(abs(da) / math.radians(9)))
        out += [(c[0] + rr * math.cos(a0 + da * j / k), c[1] + rr * math.sin(a0 + da * j / k)) for j in range(k + 1)]
    return out

class Face:
    def __init__(f, w, cut):
        f.w, f.s, f.cut = w, w / 2, cut
        f.g = {}
    def pen(f, *pts, closed=False, w=None):
        p = rounded(pts, closed)
        if closed: p = p + [p[0], p[1]]
        return LineString(p).buffer((w or f.w) / 2, cap_style=2, join_style=2, mitre_limit=3)
    def ring(f, l, b, r, t, rad):
        o = Polygon(rounded([(l, b, rad), (r, b, rad), (r, t, rad), (l, t, rad)], True))
        ri = max(rad - f.w, 12)
        return o.difference(Polygon(rounded([(l + f.w, b + f.w, ri), (r - f.w, b + f.w, ri), (r - f.w, t - f.w, ri), (l + f.w, t - f.w, ri)], True)))
    def dot(f, x, y, k=1.22):
        d = f.w * k / 2
        return box(x - d, y, x + d, y + 2 * d)
    def add(f, ch, adv, *shapes, cut=None, lsb=None):
        """adv: width of the drawing box. cut: (x, y) where the slice is taken out (Display only)."""
        s = unary_union([x for x in shapes if x is not None])
        if f.cut and cut is not None:
            half = f.cut / 2; a = math.radians(60)       # one o'clock
            dx, dy = math.cos(a) * 150, math.sin(a) * 150
            s = s.difference(LineString([(cut[0] - dx, cut[1] - dy), (cut[0] + dx, cut[1] + dy)]).buffer(half, cap_style=2))
        f.g[ch] = (s, adv, lsb)

def build(w, cut):
    f = Face(w, cut); s = f.s; P = f.pen; m = H / 2; k = w
    R = 250      # the dial radius of the round capitals
    ex = (w - 84) * 0.55                # heavier strokes need wider letters
    def W(x): return x + ex
    heavy = w > 120
    ta, tb = (.735, .265) if not heavy else (.700, .300)       # where open ends stop
    def lean(pts, lo, hi, l=-60, rr=2000):
        """A slanted pen path whose ends are cut level: runs past the line, then trimmed."""
        q = [tuple(z) for z in pts]
        def out(a, b_, k=90):
            d_ = math.hypot(a[0] - b_[0], a[1] - b_[1]); return (a[0] + (a[0] - b_[0]) / d_ * k, a[1] + (a[1] - b_[1]) / d_ * k)
        q[0] = out(q[0], q[1]); q[-1] = out(q[-1], q[-2])
        return P(*q).intersection(box(l, lo, rr, hi))
    A = f.add
    # ---- capitals ----
    b = W(600); c = b / 2; fl = 34 + s * .25
    A('A', b, lean([(s * 1.0, 0), (c - fl, H - s), (c + fl, H - s), (b - s * 1.0, 0)], 0, H), box(b * .2, 170 - s * .3, b * .8, 170 + s * 1.7).intersection(Polygon([(0, 0), (c - fl, H), (c + fl, H), (b, 0)])), cut=(b * .80, 330))
    b = W(560)
    A('B', b, P((s, m), (s, H - s), (b - s - 26, H - s, 150), (b - s - 26, m + s * .1, 150), (s, m + s * .1)), P((s, m), (s, s), (b - s, s, 160), (b - s, m + s * .1, 160), (s, m + s * .1)), box(0, 0, w, H), cut=(b - s, 190))
    b = W(590)
    C = P((b - s, H * ta), (b - s, H - s, R * .82), (s, H - s, R), (s, s, R), (b - s, s, R * .82), (b - s, H * tb))
    A('C', b, C, cut=(b * .70, H - s))
    b = W(610)
    A('D', b, P((s, s), (b - s, s, R), (b - s, H - s, R), (s, H - s), closed=True), box(0, 0, w, H), cut=(b * .74, H - s * 1.3))
    b = W(510)
    A('E', b, P((b, H - s), (s, H - s), (s, s), (b, s)), P((s, m), (b - 50, m)), cut=(b * .62, H - s))
    b = W(495)
    A('F', b, P((b, H - s), (s, H - s), (s, 0)), P((s, m - 10), (b - 45, m - 10)), cut=(b * .62, H - s))
    b = W(620)
    A('G', b, P((b - s, H * .70), (b - s, H - s, R * .82), (s, H - s, R), (s, s, R), (b - s, s, R * .82), (b - s, m + s * .4), (b * .54, m + s * .4)), cut=(b * .70, H - s))
    b = W(610)
    A('H', b, box(0, 0, w, H), box(b - w, 0, b, H), box(s, m - s, b - s, m + s), cut=(b - s, 540))
    A('I', w, box(0, 0, w, H), cut=(s, 300))      # lower than the others, or it reads as a small i
    b = W(470)
    A('J', b, P((b - s, H), (b - s, s, 200), (s, s, 200), (s, H * .30)), cut=(b - s, 540), lsb=24)
    b = W(590)
    A('K', b, box(0, 0, w, H), P((s * 1.4, m - 6), (b * .36, m - 6), (b - s * 1.15, H + 40)).intersection(box(0, 0, b + 99, H)), P((b * .36 - s * .2, m + 6), (b - s * 1.15, -40)).intersection(box(0, 0, b + 99, H)), cut=(b * .80, 170))
    b = W(485)
    A('L', b, P((s, H), (s, s), (b, s)), cut=(s, 540))
    b = W(740); c = b / 2
    A('M', b, box(0, 0, w, H), box(b - w, 0, b, H), P((s * .7, H + 30), (c, 190), (b - s * .7, H + 30)).intersection(box(0, 0, b, H)), cut=(b - s, 330))
    b = W(630)
    A('N', b, box(0, 0, w, H), box(b - w, 0, b, H), P((s * .8, H + 40), (b - s * .8, -40)).intersection(box(0, 0, b, H)), cut=(b - s, 420))
    b = W(660)
    A('O', b, f.ring(0, 0, b, H, 300), cut=(b * .72, H - s * 1.5))
    b = W(550)
    A('P', b, P((s, 0), (s, H - s), (b - s, H - s, 170), (b - s, m - 50, 170), (s, m - 50)), box(0, 0, w, H), cut=(b * .70, H - s))
    b = W(660)
    A('Q', b, f.ring(0, 0, b, H, 300), P((b * .54, 262), (b * .97, -62)), cut=(b * .72, H - s * 1.5))
    b = W(575)
    A('R', b, P((s, 0), (s, H - s), (b - s - 12, H - s, 170), (b - s - 12, m - 34, 170), (s, m - 34)), box(0, 0, w, H), P((b * .48, m - 20), (b - s * 1.1, -40)).intersection(box(0, 0, b + 50, m)), cut=(b * .68, H - s))
    b = W(560); q = 158
    A('S', b, P((b - s, H * ta), (b - s, H - s, q), (s, H - s, q), (s, m, q), (b - s, m, q), (b - s, s, q), (s, s, q), (s, H * tb)), cut=(b * .66, H - s))
    b = W(560)
    A('T', b, box(0, H - w, b, H), box(b / 2 - s, 0, b / 2 + s, H), cut=(b / 2, 330), lsb=22)
    b = W(600)
    A('U', b, P((s, H), (s, s, R), (b - s, s, R), (b - s, H)), cut=(b - s, 540))
    b = W(600); c = b / 2
    A('V', b, lean([(s * 1.0, H), (c - fl, s), (c + fl, s), (b - s * 1.0, H)], 0, H), cut=(b * .83, 470), lsb=8)
    b = W(850); c = b / 2; f2 = 14 + s * .2
    A('W', b, lean([(s * .95, H), (b * .27 - f2, s), (b * .27 + f2, s), (c - f2 * .6, H - s), (c + f2 * .6, H - s), (b * .73 - f2, s), (b * .73 + f2, s), (b - s * .95, H)], 0, H), cut=(b * .885, 470), lsb=8)
    b = W(590)
    A('X', b, unary_union([P((s * .7, -40), (b - s * .7, H + 40)), P((s * .7, H + 40), (b - s * .7, -40))]).intersection(box(0, 0, b, H)), cut=(b * .24, 555), lsb=10)
    b = W(580); c = b / 2
    A('Y', b, P((s * .8, H + 30), (c, m - 40), (b - s * .8, H + 30)).intersection(box(0, 0, b, H)), box(c - s, 0, c + s, m - 10), cut=(c, 170), lsb=8)
    b = W(550)
    A('Z', b, box(0, H - w, b, H), box(0, 0, b, w), P((s * 1.0, s), (b - s * 1.0, H - s)), cut=(b * .30, H - s))
    # ---- lower case ----
    X = XH; r = 178
    b = W(465); aw = w if not heavy else 112
    A('a', b, P((s + 22 - (60 if heavy else 0), X - aw / 2), (b - aw / 2, X - aw / 2, 135), (b - aw / 2, 0), w=aw), P((b - s, X * .57), (aw / 2, X * .57, 112), (aw / 2, aw / 2, 112), (b - s, aw / 2), w=aw), cut=None)
    b = W(500)
    bowl = lambda l, rr: f.ring(l, 0, rr, X, r)
    A('b', b, bowl(0, b), box(0, 0, w, ASC))
    A('d', b, bowl(0, b), box(b - w, 0, b, ASC))
    A('p', b, bowl(0, b), box(0, DESC, w, X))
    A('q', b, bowl(0, b), box(b - w, DESC, b, X))
    b = W(445)
    A('c', b, P((b - s, X * .66), (b - s, X - s, r * .75), (s, X - s, r), (s, s, r), (b - s, s, r * .75), (b - s, X * .34)))
    b = W(490)
    A('e', b, P((s + 10, X * .5 - 4), (b - s, X * .5 - 4), (b - s, X - s, r), (s, X - s, r), (s, s, r), (b - s, s, r * .7), (b - s, X * .27))) if not heavy else A('e', b, f.ring(0, 0, b, X, r).difference(box(b * .5, X * .22, b + 9, X * .5 - 48)), box(60, X * .5 - 48, b - 20, X * .5 + 40))
    b = W(320)
    A('f', b, P((b, ASC - s), (s + 78, ASC - s, 120), (s + 78, 0)), box(0, X - w, b - 10, X), lsb=18)
    b = W(500)
    A('g', b, bowl(0, b), P((b - s, X), (b - s, DESC + s, 140), (s + 20, DESC + s)))
    b = W(490)
    A('h', b, box(0, 0, w, ASC), P((s, X - s), (b - s, X - s, 160), (b - s, 0)))
    A('n', b, box(0, 0, w, X), P((s, X - s), (b - s, X - s, 160), (b - s, 0)))
    A('u', b, box(b - w, 0, b, X), P((b - s, s), (s, s, 160), (s, X)))
    A('i', w * 1.22, box(w * .11, 0, w * 1.11, X), f.dot(w * .61, X + 82))
    A('j', W(190), P((W(190) - s, X), (W(190) - s, DESC + s, 110), (0, DESC + s)), f.dot(W(190) - s, X + 82), lsb=-30)
    b = W(470)
    A('k', b, box(0, 0, w, ASC), unary_union([P((s, X * .47), (b * .36, X * .47), (b - s, X + 40)), P((b * .36 - s * .3, X * .47 + 8), (b - s, -40))]).intersection(box(0, 0, b + 40, X)))
    A('l', W(200), P((s, ASC), (s, s, 100), (W(200), s)))
    b = W(770)
    A('m', b, box(0, 0, w, X), P((s, X - s), (b / 2, X - s, 140), (b / 2, 0)), P((b / 2 - 60, X - s), (b - s, X - s, 140), (b - s, 0)))
    b = W(515)
    A('o', b, bowl(0, b) if False else f.ring(0, 0, b, X, 232))
    b = W(345)
    A('r', b, box(0, 0, w, X), P((s, X - s), (b - s * .2, X - s, 60), (b - s * .2, X * .66)) if False else P((s, X * .45), (s, X - s, 150), (b, X - s)))
    b = W(435); q = 116; sw = w if not heavy else 118; z = sw / 2; e1 = [(b - z, X * .73)] if not heavy else [(b - 14, X - z)]; e2 = [(z, X * .27)] if not heavy else [(14, z)]
    top = [(b - z, X - z, q)] if not heavy else []; bot = [(z, z, q)] if not heavy else []
    A('s', b, P(*e1, *top, (z, X - z, q), (z, X / 2, q), (b - z, X / 2, q), (b - z, z, q), *bot, *e2, w=sw))
    b = W(330)
    A('t', b, P((s + 74, ASC - 80), (s + 74, s, 120), (b, s)), box(0, X - w, b, X), lsb=18)
    b = W(490); c = b / 2; e = 20 + s * .2
    A('v', b, lean([(s * .95, X), (c - e, s), (c + e, s), (b - s * .95, X)], 0, X), lsb=10)
    A('y', b, lean([(s * .95, X), (c + e * .2, s * 1.2)], s * .6, X), lean([(b - s * .95, X), (c - 78, DESC)], DESC, X), lsb=10)
    b = W(700); c = b / 2; e = 10 + s * .16
    A('w', b, lean([(s * .95, X), (b * .27 - e, s), (b * .27 + e, s), (c - e * .5, X - s), (c + e * .5, X - s), (b * .73 - e, s), (b * .73 + e, s), (b - s * .95, X)], 0, X), lsb=10)
    b = W(480)
    A('x', b, unary_union([P((s * .7, -40), (b - s * .7, X + 40)), P((s * .7, X + 40), (b - s * .7, -40))]).intersection(box(0, 0, b, X)), lsb=12)
    b = W(445)
    A('z', b, box(0, X - w, b, X), box(0, 0, b, w), P((s, s), (b - s, X - s)))
    # ---- numbers: all the same width, so a running counter never jumps ----
    b = W(520); F = b
    nw = w if not heavy else 132; ns = nw / 2
    def N(ch, *sh, cut=None, x=0): f.add(ch, F, *[affinity.translate(q_, x, 0) for q_ in sh], cut=cut, lsb='num')
    N('0', f.ring(0, 0, b, H, 235), cut=(b * .72, H - s * 1.5))
    N('1', box(b * .56 - s, 0, b * .56 + s, H), P((b * .56, H - s * 1.2), (b * .13, H * .70)), cut=(b * .56, 330))
    N('2', P((s, H * .68), (s, H - s, 190), (b - s, H - s, 190), (b - s, H * .47, 80), (s, s + 20)), box(0, 0, b, w), cut=(b * .68, H - s))
    q = 160
    N('3', P(*([(26, H - ns)] if heavy else [(ns, H * .77), (ns, H - ns, q)]), (b - ns - 16, H - ns, q), (b - ns - 16, m, q), (b * .34, m), w=nw), P((b * .34, m), (b - ns, m, q), (b - ns, ns, q), *([(10, ns)] if heavy else [(ns, ns, q), (ns, H * .23)]), w=nw), cut=(b * .66, H - s))
    N('4', lean([(b * .60, H), (s * .95, 150 + s), (b, 150 + s)], 0, H, rr=b), box(b * .70 - s, 0, b * .70 + s, H * .56), cut=(b * .70, 330))
    N('5', P((b - 26, H - ns), (ns, H - ns), (ns, H * .57), (b - ns, H * .57, 185), (b - ns, ns, 185), *([(10, ns)] if heavy else [(ns, ns, 185), (ns, H * .22)]), w=nw), cut=(b * .62, H - s))
    N('6', f.ring(0, 0, b, H * .57 + ns, 235) if heavy else f.ring(0, 0, b, H * .57 + ns, 220), P((b - 36, H - ns), (ns, H - ns, 240), (ns, H * .28), w=nw), cut=(b * .60, H - s))
    N('7', lean([(0, H - s), (b - s * 1.02, H - s), (b * .34, 0)], 0, H, l=0), cut=(b * .40, H - s))
    N('8', P((s + 14, m, q), (s + 14, H - s, q), (b - s - 14, H - s, q), (b - s - 14, m, q), closed=True), P((s, s, q + 10), (s, m, q), (b - s, m, q), (b - s, s, q + 10), closed=True), cut=(b * .68, H - s))
    N('9', f.ring(0, H * .43 - ns, b, H, 235 if heavy else 220), P((36, ns), (b - ns, ns, 240), (b - ns, H * .72), w=nw), cut=(b * .68, H - s))
    # ---- signs ----
    d = lambda x, y=0: f.dot(x, y)
    D = w * 1.22
    comma = lambda x, y=0: unary_union([f.dot(x, y), Polygon([(x - D * .05, y + 4), (x + D / 2, y + 4), (x + D * .18, y - 105), (x - D * .42, y - 105)])])
    A('.', D, d(D / 2)); A(',', D, comma(D / 2)); A(':', D, d(D / 2), d(D / 2, 330)); A(';', D, comma(D / 2), d(D / 2, 330))
    A('·', D, d(D / 2, 250)); A('!', D, d(D / 2), Polygon([(D * .5 - s, H), (D * .5 + s, H), (D * .5 + s * .8, 215), (D * .5 - s * .8, 215)]))
    b = W(455)
    A('?', b, P((s, H * .69), (s, H - s, 170), (b - s, H - s, 170), (b - s, H * .46, 110), (b * .47, H * .44, 60), (b * .47, 205)), d(b * .47), cut=(b * .66, H - s))
    tick = lambda x: Polygon([(x - s * .85, H + 10), (x + s * .85, H + 10), (x + s * .5, H - 210), (x - s * .5, H - 210)])
    A("'", w, tick(s)); A('"', w * 2.5, tick(s), tick(w * 2 - 0))
    A('-', 270, box(0, 262 - s, 270, 262 + s)); A('–', 440, box(0, 262 - s, 440, 262 + s)); A('—', 700, box(0, 262 - s, 700, 262 + s)); A('_', 500, box(0, -120, 500, -120 + w))
    slash = P((s * .8, -90), (W(330) - s * .8, H + 60))
    A('/', W(330), slash, lsb=12); A('\\', W(330), affinity.scale(slash, -1, 1, origin=(W(330) / 2, 0)), lsb=12)
    b = W(220)
    par = P((b, H + 50), (s, H + 50 - 170, 190), (s, -110 + 170, 190), (b, -110))
    A('(', b, par); A(')', b, affinity.scale(par, -1, 1, origin=(b / 2, 0)))
    br = P((b, H + 40), (s, H + 40), (s, -100), (b, -100)); A('[', b, br); A(']', b, affinity.scale(br, -1, 1, origin=(b / 2, 0)))
    b = W(270)
    cu = P((b, H + 40), (b * .45, H + 40, 60), (b * .45, H * .47, 40), (0, H * .43)); cu = unary_union([cu, affinity.scale(cu, 1, -1, origin=(0, 301))])
    A('{', b, cu); A('}', b, affinity.scale(cu, -1, 1, origin=(b / 2, 0)))
    A('|', w, box(0, -110, w, H + 60))
    b = 460; pw = min(w, 104)
    A('+', b, box(0, 300 - pw / 2, b, 300 + pw / 2), box(b / 2 - pw / 2, 300 - b / 2, b / 2 + pw / 2, 300 + b / 2))
    A('=', b, box(0, 205 - pw / 2, b, 205 + pw / 2), box(0, 395 - pw / 2, b, 395 + pw / 2))
    lt = P((b, 500), (pw * .8, 300), (b, 100), w=pw); A('<', b, lt); A('>', b, affinity.scale(lt, -1, 1, origin=(b / 2, 0)))
    A('*', 330, *[affinity.rotate(box(165 - pw * .36, 555 - 165, 165 + pw * .36, 555 + 165), a, origin=(165, 555)) for a in (0, 60, 120)])
    b = W(560); t = min(w, 96)
    A('#', b, *[P((x, -10), (x + 90, H + 10), w=t).intersection(box(0, 0, b + 40, H)) for x in (b * .20, b * .58)], box(0, 215 - t / 2, b, 215 + t / 2), box(20, 485 - t / 2, b + 20, 485 + t / 2))
    b = W(720); o = lambda x, y: Polygon(rounded([(x, y, 110), (x + 270, y, 110), (x + 270, y + 330, 110), (x, y + 330, 110)], True)); ins = lambda p_: p_.difference(p_.buffer(-t * .92))
    A('%', b, ins(o(0, H - 330)), ins(o(b - 270, 0)), P((b * .24, -10), (b * .76, H + 10), w=t).intersection(box(0, 0, b, H)))
    b = W(640)
    A('&', b, P((b - s * .6, -20), (s + 60, H * .62, 60), (s + 60, H - s, 130), (b * .62, H - s, 130), (b * .62, H * .60, 90), (s, H * .33, 90), (s, s, 150), (b * .62, s, 170), (b - s, H * .42)).intersection(box(-9, 0, b + 60, H)))
    b = W(560)
    f.add('$', b, f.g['S'][0], box(b / 2 - s * .8, -90, b / 2 + s * .8, 10), box(b / 2 - s * .8, H - 10, b / 2 + s * .8, H + 90))
    ring = Point(150, H - 150).buffer(150); A('°', 300, ring.difference(Point(150, H - 150).buffer(150 - min(w, 84))))
    b = 560; A('×', 420, *[affinity.rotate(box(210 - pw / 2, 300 - 260, 210 + pw / 2, 300 + 260), a, origin=(210, 300)) for a in (45, -45)])
    A('→', b, box(0, 300 - pw / 2, b - 40, 300 + pw / 2), P((b - 250, 520), (b - pw * .6, 300), (b - 250, 80), w=pw))
    A('^', 440, P((0, 430), (220, H - 40), (440, 430), w=pw)); A('~', 480, P((pw / 2, 230), (pw / 2, 370, 70), (240, 370, 70), (240, 230, 70), (480 - pw / 2, 230, 70), (480 - pw / 2, 370), w=pw)); A('`', 200, P((0, H + 20), (180, H - 140), w=pw))
    b = 760; A('@', b, P((b * .66, 210), (b * .66, 480), (b * .30, 480, 90), (b * .30, 210, 90), (b * .84, 210), (b * .93, 210, 60), (b * .93, 640, 260), (b * .06, 640, 300), (b * .06, 30, 300), (b * .74, 30), w=min(w, 78)))
    return f

SB = {'round': .062, 'flat': .080, 'open': .035}
KERN = [("A", "VWYT", -52), ("VWYT", "A", -52), ("LR", "TVWY", -40), ("F", "A.,", -58), ("PTVWY", ".,", -84), ("TY", "aceo", -62), ("VW", "aeo", -34), ("r", ".,", -52), ("T", "O", -14), ("K", "OCG", -24), ("L", "O", -14)]
NAMES = {}

def save(f, style, path, bold):
    fam = "Borrowed Time " + style
    cmap, glyphs, adv = {}, {}, {}
    order = ['.notdef', 'space']
    def draw(shape, dx):
        pen = TTGlyphPen(None)
        polys = [shape] if shape.geom_type == 'Polygon' else [g for g in shape.geoms if g.geom_type == 'Polygon']
        for p in polys:
            p = p.simplify(0.8)
            for ringi, co in enumerate([p.exterior] + list(p.interiors)):
                q = [(round(x + dx), round(y)) for x, y in co.coords[:-1]]
                q = [q[i] for i in range(len(q)) if q[i] != q[i - 1]]
                area = sum(q[i - 1][0] * q[i][1] - q[i][0] * q[i - 1][1] for i in range(len(q)))
                if len(q) < 3 or abs(area) < 60: continue
                if (area > 0) == (ringi == 0): q.reverse()        # outside clockwise, holes the other way
                pen.moveTo(q[0]); [pen.lineTo(z) for z in q[1:]]; pen.closePath()
        return pen.glyph()
    nb = TTGlyphPen(None); [nb.moveTo((60, 0)), nb.lineTo((60, 700)), nb.lineTo((460, 700)), nb.lineTo((460, 0)), nb.closePath()]
    glyphs['.notdef'] = nb.glyph(); adv['.notdef'] = 520
    glyphs['space'] = TTGlyphPen(None).glyph(); adv['space'] = 262; cmap[32] = 'space'; cmap[160] = 'space'
    base = 1000 * (.062 if not bold else .044)
    for ch, (shape, width, lsb) in f.g.items():
        n = 'uni%04X' % ord(ch); order.append(n); cmap[ord(ch)] = n
        x0, _, x1, _ = shape.bounds
        if lsb == 'num': dx = base * .85; a = width + 2 * dx
        elif lsb is None: dx = base * (0.72 if ch in 'OCGQDcoedbpqg' else 1.0) - min(x0, 0); a = width + base * (0.72 if ch in 'OCGQDoeb' else 1.0) * 1 + dx
        else: dx = lsb; a = width + 2 * lsb if lsb > 0 else width + lsb + base
        if ch in 'rkKLczETFPJ' and lsb != 'num': a -= base * .35
        glyphs[n] = draw(shape, dx); adv[n] = round(a)
    fb = FontBuilder(1000, isTTF=True)
    fb.setupGlyphOrder(order); fb.setupCharacterMap(cmap); fb.setupGlyf(glyphs)
    g = fb.font['glyf']
    fb.setupHorizontalMetrics({n: (adv[n], getattr(g[n], 'xMin', 0) if g[n].numberOfContours else 0) for n in order})
    fb.setupHorizontalHeader(ascent=940, descent=-260)
    fb.setupNameTable(dict(familyName=fam, styleName="Regular", uniqueFontIdentifier=fam + " 1.0", fullName=fam, psName=fam.replace(" ", "") + "-Regular", version="Version 1.000",
        copyright="Copyright 2026 Rahul. Drawn for the game Borrowed Seconds.", description="The game's own typeface: clock faces with a second missing."))
    fb.setupOS2(sTypoAscender=940, sTypoDescender=-260, sTypoLineGap=0, usWinAscent=940, usWinDescent=260, sxHeight=XH, sCapHeight=H, usWeightClass=800 if bold else 450)
    fb.setupPost()
    u = lambda chs: ' '.join('uni%04X' % ord(c) for c in chs)
    fea = "feature kern {\n" + ''.join("  pos [%s] [%s] %d;\n" % (u(a), u(b), v) for a, b, v in KERN) + "} kern;\n"
    addOpenTypeFeaturesFromString(fb.font, fea)
    fb.save(path); print(path, len(order), 'glyphs')

if __name__ == '__main__':
    out = sys.argv[1] if len(sys.argv) > 1 else '.'
    save(build(86, 0), 'Text', out + '/BorrowedTime-Text.ttf', False)
    save(build(150, 26), 'Display', out + '/BorrowedTime-Display.ttf', True)
