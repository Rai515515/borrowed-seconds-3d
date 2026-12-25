#!/usr/bin/env python3
"""Prints the UI's pictures (all original): ticket photos, job pictures, banknote pattern, paper.
usage: make_ui_art.py <portraits folder from shot_portraits> <job pictures folder from shot_jobs> <out: assets/ui>
Claude Duet's batch 8 (por_*, card_m1/m2/m5) was copied over our photos of the same people and places first."""
import sys, os, math, glob
import numpy as np, cv2
import cairocffi as cairo
POR, JOBS, OUT = sys.argv[1:4]
INK, PAPER = (13, 10, 22), (238, 226, 198)
VOICE = {"mara": (77, 230, 247), "mara_real": (77, 230, 247), "ito": (237, 179, 77), "wen": (237, 179, 77), "nilo": (237, 179, 77),
 "collector": (255, 122, 82), "orin": (255, 158, 115), "regent": (255, 92, 92), "frank": (255, 184, 133), "dex": (225, 232, 255), "echo": (204, 158, 255),
 "pip": (191, 255, 90), "oru": (255, 168, 77), "harbourmaster": (140, 191, 255), "foreman": (255, 107, 77), "ilse": (150, 225, 170),
 "marrow": (170, 200, 225), "tansy": (255, 140, 190), "the_girl": (200, 210, 255)}
JOB_PICK = {1: "duet_1", 2: "duet_2", 3: "03_1", 4: "04_1", 5: "duet_5", 6: "06_2", 7: "07_1", 8: "08_2", 9: "09_2", 10: "10_1", 11: "11_3", 12: "12_1"}

def ramp(g, stops):
    """grey 0..255 -> colour, through the given stops [(at, (r,g,b))]"""
    x = np.arange(256)
    lut = np.stack([np.interp(x, [s[0] for s in stops], [s[1][c] for s in stops]) for c in (2, 1, 0)], -1).astype(np.uint8)
    return cv2.LUT(cv2.merge([g, g, g]), lut[None])

def surface(w, h):
    s = cairo.ImageSurface(cairo.FORMAT_ARGB32, w, h)
    return s, cairo.Context(s)

def pixels(s):
    return np.frombuffer(s.get_data(), np.uint8).reshape(s.get_height(), s.get_width(), 4).copy()

def halftone(w, h, step):
    yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)
    a = math.radians(30)
    u, v = (xx * math.cos(a) + yy * math.sin(a)) / step, (-xx * math.sin(a) + yy * math.cos(a)) / step
    return (np.cos(u * 2 * math.pi) + np.cos(v * 2 * math.pi)) * 0.25 + 0.5

def portraits():
    n = 256
    dots = halftone(n, n, 5.0)
    for p in sorted(glob.glob(POR + "/*.png")):
        who = os.path.basename(p)[:-4]
        col = VOICE.get(who, (196, 170, 150))
        im = cv2.imread(p, cv2.IMREAD_UNCHANGED)
        a0 = im[..., 3]
        ys, xs = np.where(a0 > 40)
        s = im.shape[0]
        top = max(ys.min() - int(s * 0.07), 0)
        head = a0[ys.min():ys.min() + int(s * 0.22)]
        cx = int(np.median(np.where(head > 40)[1]))
        side = min(int(s * 0.62), s - top)
        x0 = int(np.clip(cx - side // 2, 0, s - side))
        im = cv2.resize(im[top:top + side, x0:x0 + side], (n, n), interpolation=cv2.INTER_AREA)
        a = im[..., 3].astype(np.float32) / 255
        g = cv2.cvtColor(im[..., :3], cv2.COLOR_BGR2GRAY)
        inside = g[a > 0.5]
        lo, hi = np.percentile(inside, (3, 97))
        g = np.clip((g.astype(np.float32) - lo) / max(hi - lo, 1), 0, 1) ** 1.35
        g = np.clip(g + (dots - 0.5) * 0.18, 0, 1)
        face = ramp((g * 255).astype(np.uint8), [(0, INK), (70, tuple(c * 0.38 for c in col)), (150, col), (235, PAPER), (255, PAPER)]).astype(np.float32)
        # behind the head: clock rays in the speaker's colour
        sf, c = surface(n, n)
        c.set_source_rgb(*(k / 255 * 0.20 + INK[i] / 255 * 0.5 for i, k in enumerate(col))); c.paint()
        for i in range(60):
            t = math.tau * i / 60
            r0 = 96 if i % 5 else 84
            c.set_source_rgba(*(k / 255 for k in col), 0.55 if i % 5 == 0 else 0.25)
            c.set_line_width(3 if i % 5 == 0 else 1.5)
            c.move_to(n / 2 + math.cos(t) * r0, n * 0.46 + math.sin(t) * r0); c.line_to(n / 2 + math.cos(t) * 110, n * 0.46 + math.sin(t) * 110); c.stroke()
        for r in (118, 121, 150, 153, 156):
            c.set_source_rgba(*(k / 255 for k in col), 0.22); c.set_line_width(1); c.arc(n / 2, n * 0.46, r, 0, math.tau); c.stroke()
        bg = pixels(sf)[..., :3].astype(np.float32)
        edge = cv2.GaussianBlur(a, (0, 0), 3.0)[..., None]      # dark line around the figure, like a print
        bg = bg * (1 - 0.75 * edge)
        out = face * a[..., None] + bg * (1 - a[..., None])
        cv2.imwrite(f"{OUT}/portraits/{who}.png", out.astype(np.uint8))

def jobs():
    w, h = 640, 360
    dots = halftone(w, h, 4.0)
    for i, name in JOB_PICK.items():
        im = cv2.resize(cv2.imread(f"{JOBS}/{name}.jpg"), (w, h), interpolation=cv2.INTER_AREA).astype(np.float32)
        g = im.max(-1)
        lo, hi = np.percentile(g, (2, 99))
        k = np.clip((g - lo) / (hi - lo), 0, 1) ** 0.8
        k = np.clip(k + (dots - 0.5) * 0.14, 0, 1)
        duo = ramp((k * 255).astype(np.uint8), [(0, INK), (90, (70, 38, 92)), (165, (214, 96, 110)), (225, (237, 179, 77)), (255, PAPER)]).astype(np.float32)
        out = duo * 0.72 + np.clip(im * 1.25, 0, 255) * 0.28
        yy, xx = np.mgrid[0:h, 0:w]
        vig = np.clip(1.15 - 0.55 * (((xx / w - 0.5) * 2) ** 2 + ((yy / h - 0.5) * 2) ** 2) * 0.6, 0, 1)
        cv2.imwrite(f"{OUT}/jobs/job_{i}.jpg", (out * vig[..., None]).astype(np.uint8), [cv2.IMWRITE_JPEG_QUALITY, 88])

def rosette(c, cx, cy, r, petals, rings, alpha, wob=0.16):
    for k in range(rings):
        rr = r * (1 - 0.72 * k / rings)
        c.set_source_rgba(1, 1, 1, alpha); c.set_line_width(1.0)
        for ph in (0, math.pi):
            for j in range(481):
                t = math.tau * j / 480
                q = rr * (1 + wob * math.cos(petals * t + ph + k * 0.45))
                (c.line_to if j else c.move_to)(cx + math.cos(t) * q, cy + math.sin(t) * q)
            c.stroke()

def pattern():
    """white lines on nothing: the panel tints them. guilloche = big sheet for tickets, seal = one rosette."""
    w, h = 1024, 768
    sf, c = surface(w, h)
    for k in range(34):                                    # woven waves, denser to the right
        for ph in (0, math.pi):
            for x in range(0, w + 1, 4):
                y = h * (k + 0.5) / 34 + math.sin(x / w * math.tau * 5 + k * 0.35 + ph) * (8 + 10 * math.sin(math.pi * x / w))
                (c.line_to if x else c.move_to)(x, y)
            c.set_source_rgba(1, 1, 1, 0.34); c.set_line_width(1.0); c.stroke()
    c.set_operator(cairo.OPERATOR_DEST_OUT)                # a clear ring round the rosette
    c.arc(w * 0.80, h * 0.64, 262, 0, math.tau); c.set_source_rgba(0, 0, 0, 1); c.fill()
    c.set_operator(cairo.OPERATOR_OVER)
    rosette(c, w * 0.80, h * 0.64, 218, 12, 22, 0.62)
    im = pixels(sf); im[..., :3] = 255
    cv2.imwrite(OUT + "/guilloche.png", im)
    sf, c = surface(256, 256)
    rosette(c, 128, 128, 104, 12, 9, 0.9, 0.18)
    im = pixels(sf); im[..., :3] = 255
    cv2.imwrite(OUT + "/seal.png", im)

def paper():
    w, h = 512, 768
    rng = np.random.default_rng(12)
    g = np.zeros((h, w), np.float32)
    for s, k in ((1.0, 5), (6, 26), (60, 150)):
        g += cv2.GaussianBlur(rng.normal(0, 1, (h, w)).astype(np.float32), (0, 0), s) * k
    sf, c = surface(w, h)
    for k in range(48):                                    # faint print, as on the back of a till roll
        for x in range(0, w + 1, 4):
            (c.line_to if x else c.move_to)(x, k * 17 + math.sin(x / w * math.tau * 4 + k * 0.5) * 6)
        c.set_source_rgba(0, 0, 0, 0.09); c.set_line_width(1); c.stroke()
    ink = pixels(sf)[..., 3].astype(np.float32) / 255
    for f in (0.34, 0.67):                                 # folds
        y = int(h * f); g[y - 1:y + 1] -= 16; g[y + 1:y + 3] += 7
    base = np.array(PAPER[::-1], np.float32)[None, None]
    out = np.clip((base + np.clip(g, -26, 14)[..., None]) * (1 - ink[..., None]), 0, 255)
    cv2.imwrite(OUT + "/paper.png", out.astype(np.uint8))

if __name__ == "__main__":
    os.makedirs(OUT + "/portraits", exist_ok=True); os.makedirs(OUT + "/jobs", exist_ok=True)
    portraits(); jobs(); pattern(); paper()
