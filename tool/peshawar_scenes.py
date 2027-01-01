"""Draws the app's Peshawar artwork as SVG.

    python tool/peshawar_scenes.py OUT_DIR

welcome.svg  Islamia College at sunset, through an arch with Swati embroidery
islamia.svg  the same building as a wide page header
khyber.svg   Bab-e-Khyber below the Khyber hills as a wide page header

Original drawings. Render each at its own size and save it as
assets/images/<name>.webp.
"""
import math
import random
import sys
from pathlib import Path

MAGENTA, RED, GOLD, CREAM, NIGHT = "#D4246C", "#E23D2E", "#EDBE5A", "#FFF0CF", "#07211A"


def rect(x, y, w, h, fill, extra=""):
    return f'<rect x="{x:.1f}" y="{y:.1f}" width="{w:.1f}" height="{h:.1f}" fill="{fill}" {extra}/>'


def arch(x, base, w, h, fill, extra=""):
    return (
        f'<path d="M{x-w/2:.1f},{base} V{base-h*.6:.1f} C{x-w/2:.1f},{base-h*.86:.1f} {x-w*.2:.1f},{base-h*.94:.1f} '
        f'{x},{base-h} C{x+w*.2:.1f},{base-h*.94:.1f} {x+w/2:.1f},{base-h*.86:.1f} {x+w/2:.1f},{base-h*.6:.1f} V{base} Z" fill="{fill}" {extra}/>'
    )


def dome(x, base, r):
    """A ribbed sandstone dome with its finial."""
    d = f"M{x-r},{base} C{x-r*1.08},{base-r*.75} {x-r*.5},{base-r*1.06} {x},{base-r*1.2} C{x+r*.5},{base-r*1.06} {x+r*1.08},{base-r*.75} {x+r},{base} Z"
    s = f'<path d="{d}" fill="#E5A06A"/>'
    for k in (-.66, -.33, 0, .33, .66):
        s += f'<path d="M{x+r*k},{base} Q{x+r*k*1.1},{base-r*.8} {x},{base-r*1.18}" fill="none" stroke="#A9573A" stroke-width="{max(.8,r*.035):.1f}" opacity=".7"/>'
    s += f'<path d="{d}" fill="url(#round)"/>'
    top = base - r * 1.2
    s += f'<path d="M{x},{top+2} v{-r*.5}" stroke="{GOLD}" stroke-width="{max(1.4,r*.07):.1f}"/>'
    return s + f'<circle cx="{x}" cy="{top-r*.1}" r="{r*.1}" fill="{GOLD}"/><circle cx="{x}" cy="{top-r*.3}" r="{r*.065}" fill="{GOLD}"/>'


def finial(x, base, r):
    return rect(x - r, base - r * 1.5, r * 2, r * 1.5, "#C4754A") + rect(x - r * 1.25, base - r * 1.7, r * 2.5, r * .35, "#F0B981") + dome(x, base - r * 1.7, r)


def cornice(x, y, w, d=7):
    s = rect(x - w / 2, y, w, d, "#F0B981") + rect(x - w / 2 + 3, y + d, w - 6, d * .6, "#7C3524", 'opacity=".55"')
    n = int(w / 7)
    return s + "".join(rect(x - w / 2 + 4 + i * (w - 8) / n, y + d, 2.6, d * .9, "#E0A069") for i in range(n))


def railing(x, y, w, h=12):
    n = int(w / 8)
    s = rect(x - w / 2, y - h, w, 3, "#F4C48E") + rect(x - w / 2, y - 3, w, 3, "#F4C48E")
    return s + "".join(rect(x - w / 2 + i * (w - 3) / n, y - h, 3, h, "#D28E5C") for i in range(n + 1))


def islamia(g):
    """Islamia College, centred on x = 0 with its base at g."""
    s = ""
    for side in (-1, 1):
        # long low wing with its arcade
        cx = side * 312
        s += rect(cx - 92, g - 96, 184, 96, "url(#brick)")
        for i in range(5):
            ax = cx - 70 + i * 35
            s += arch(ax, g, 27, 68, "#5A2018") + arch(ax, g, 20, 58, "url(#lamp)")
        s += cornice(cx, g - 100, 190) + railing(cx, g - 100, 184)
        s += finial(side * 400, g - 98, 9) + finial(side * 312, g - 110, 7)
    # main block
    s += rect(-130, g - 168, 260, 168, "url(#brick)")
    for i in range(7):
        ax = -108 + i * 36
        s += arch(ax, g, 28, 74, "#5A2018") + arch(ax, g, 21, 63, "url(#lamp)")
        s += rect(ax - 13, g - 154, 26, 58, "#9C4A30", 'opacity=".6"') + arch(ax, g - 98, 17, 47, "#4A1A15") + arch(ax, g - 98, 12, 38, "url(#lamp)", 'opacity=".85"')
    s += cornice(0, g - 92, 262, 5) + cornice(0, g - 173, 268) + railing(0, g - 173, 262)
    for side in (-1, 1):
        x = side * 172
        s += rect(x - 54, g - 226, 108, 226, "url(#brick)") + rect(x + 20, g - 226, 34, 226, "#5A2018", 'opacity=".16"')
        s += arch(x, g, 44, 80, "#8F412B") + arch(x, g, 32, 66, "#4A1A15") + arch(x, g, 24, 56, "url(#lamp)")
        s += rect(x - 20, g - 134, 40, 34, "#8F412B", 'opacity=".7"') + arch(x, g - 102, 20, 28, "url(#lamp)")
        for dx in (-31, 0, 31):
            s += arch(x + dx, g - 158, 25, 52, "#F0B981") + arch(x + dx, g - 158, 18, 45, "#41160F") + arch(x + dx, g - 158, 12, 34, "url(#lamp)", 'opacity=".8"')
        s += cornice(x, g - 96, 112, 5) + cornice(x, g - 156, 116) + cornice(x, g - 231, 120)
        s += railing(x, g - 231, 112, 10) + dome(x, g - 240, 35)
        for dx in (-50, 50):
            s += finial(x + dx, g - 229, 8.5)
    # clock tower
    s += rect(-46, g - 292, 92, 292, "url(#tower)") + rect(16, g - 292, 30, 292, "#5A2018", 'opacity=".15"')
    for dx in (-43, 43):
        s += rect(dx - 5, g - 292, 10, 292, "#CF8453")
    s += arch(0, g, 56, 92, "#F0B981") + arch(0, g, 46, 82, "#4A1A15") + arch(0, g, 34, 68, "url(#lamp)")
    for dx in (-20, 0, 20):
        s += arch(dx, g - 122, 15, 40, "#41160F") + arch(dx, g - 122, 10, 32, "url(#lamp)")
    s += cornice(0, g - 116, 98, 5) + cornice(0, g - 204, 102)
    s += f'<circle cx="0" cy="{g-247}" r="31" fill="#8F412B"/><circle cx="0" cy="{g-247}" r="27" fill="{GOLD}"/><circle cx="0" cy="{g-247}" r="23.5" fill="#FFF8E4"/>'
    for i in range(12):
        a = i * math.pi / 6
        s += f'<path d="M{19*math.sin(a):.1f},{g-247-19*math.cos(a):.1f} L{22*math.sin(a):.1f},{g-247-22*math.cos(a):.1f}" stroke="#3A1710" stroke-width="2"/>'
    s += f'<path d="M0,{g-247} L-9,{g-256} M0,{g-247} L10,{g-261}" stroke="#3A1710" stroke-width="2.6" stroke-linecap="round"/>'
    s += cornice(0, g - 298, 124, 8) + railing(0, g - 298, 124, 15)
    # open cupola
    b = g - 300
    s += rect(-36, b - 62, 72, 62, "#C4754A")
    for dx, w in ((-25, 13), (0, 22), (25, 13)):
        s += arch(dx, b, w, 50, "#FFE9B0")
    s += cornice(0, b - 68, 92, 7) + dome(0, b - 68, 38)
    return s


def flag(x, base, h):
    top = base - h
    s = rect(x - 1.3, top, 2.6, h, "#F2E3C4")
    s += f'<path d="M{x+1},{top+2} q16,-7 30,0 t22,-1 v30 q-9,5 -22,1 t-30,0 Z" fill="#0C6B3C"/>'
    s += f'<path d="M{x+1},{top+2} q6,-3 12,-2.6 v30 q-6,-.6 -12,2.6 Z" fill="#fff"/>'
    return s + f'<circle cx="{x+32}" cy="{top+15}" r="8" fill="#fff"/><circle cx="{x+34.6}" cy="{top+13}" r="7" fill="#0C6B3C"/><circle cx="{x+37}" cy="{top+11.5}" r="1.9" fill="#fff"/>'


def khyber_gate(g):
    """Bab-e-Khyber, centred on x = 0 with its base at g."""
    r = random.Random(4)
    top, low = g - 176, g - 128
    span = f"M-150,{top} H150 V{g-112} C70,{low-10} -70,{low-10} -150,{g-112} Z"
    s = flag(0, top, 74) + f'<clipPath id="span"><path d="{span}"/></clipPath><path d="{span}" fill="url(#stone)"/><g clip-path="url(#span)">{bricks(-150, top, 300, 70, r)}</g>'
    s += f'<path d="M-112,{g-118} C-60,{low-9} 60,{low-9} 112,{g-118}" fill="none" stroke="#FFE2AE" stroke-width="4"/>'
    s += "".join(rect(-112 + i * 21.4, top - 13, 12, 15, "#DDAF78") for i in range(11))
    s += rect(-21, top + 12, 42, 17, "#FFF6DF", 'stroke="#4A2A18" stroke-width="2"') + f'<path d="M-13,{top+20} h26" stroke="#4A2A18" stroke-width="2.4"/>'
    for dx in (-66, 66):
        s += f'<circle cx="{dx}" cy="{top+21}" r="8.5" fill="#FFF6DF" stroke="#4A2A18" stroke-width="2"/>'
    for side in (-1, 1):
        x = side * 152
        body = f"M{x-52},{g} L{x-40},{g-222} H{x+40} L{x+52},{g} Z"
        s += f'<clipPath id="t{side}"><path d="{body}"/></clipPath><path d="{body}" fill="url(#stone)"/><g clip-path="url(#t{side})">{bricks(x-54, g-222, 108, 222, r)}{rect(x-54, g-222, 108, 222, "url(#round)")}</g>'
        s += "".join(rect(x - 42 + i * 14.6, g - 236, 10, 16, "#E3B67F") for i in range(6)) + rect(x - 43, g - 223, 86, 5, "#FFDFA9")
        for dx in (-17, 17):
            s += rect(x + dx - 2, g - 190, 4, 18, "#3B1E12")
        s += arch(x, g, 26, 50, "#3B1E12") + arch(x, g, 18, 42, "url(#lamp)") + rect(x - 59, g - 9, 118, 9, "#C7945F")
    return s


def bricks(x, y, w, h, r):
    s = ""
    for j in range(int(h / 9) + 1):
        for i in range(int(w / 17) + 2):
            s += rect(x + i * 17 - (j % 2) * 8, y + j * 9, 15.5, 7.5, r.choice(["#F0C78E", "#C98F5A", "#A96B42", "#DDA86C"]), f'opacity="{r.uniform(.25,.6):.2f}"')
    return s


def hills(w, base, height, seed, fill, shade, opacity=1):
    """Bare, folded ridges like those above the Khyber Pass."""
    r, x, pts = random.Random(seed), -40, []
    while x < w + 80:
        pts.append((x, base - height * r.uniform(.45, 1)))
        x += r.uniform(45, 105)
    line = " ".join(f"{a:.0f},{b:.0f}" for a, b in pts)
    s = f'<g opacity="{opacity}"><polygon points="-40,{base} {line} {w+80},{base}" fill="{fill}"/>'
    for (x0, y0), (x1, y1) in zip(pts, pts[1:]):
        s += f'<polygon points="{x0:.0f},{y0:.0f} {x1:.0f},{y1:.0f} {x1-8:.0f},{base} {x0+(x1-x0)*.55:.0f},{base}" fill="{shade}" opacity=".5"/>'
    return s + "</g>"


def tree(x, g, h, r):
    s = rect(x - 2.5, g - h * .5, 5, h * .5, "#3A2317")
    for _ in range(16):
        a, d = r.uniform(0, 6.28), r.uniform(0, h * .24)
        s += f'<circle cx="{x+d*1.15*math.cos(a):.0f}" cy="{g-h*.66+d*math.sin(a):.0f}" r="{h*r.uniform(.11,.19):.0f}" fill="{r.choice(["#153E2B","#1D5036","#2A6543","#174532"])}"/>'
    return s


def cypress(x, g, h):
    w = h * .15
    return f'<path d="M{x},{g-h} C{x+w},{g-h*.62} {x+w*1.2},{g-h*.2} {x+w*.3},{g} H{x-w*.3} C{x-w*1.2},{g-h*.2} {x-w},{g-h*.62} {x},{g-h} Z" fill="#14402C"/>'


def garden(w, g, r, gaps):
    s = ""
    for i in range(int(w / 15)):
        x = i * 15 + r.uniform(-4, 4)
        if not gaps[0] < x < gaps[1]:
            s += f'<circle cx="{x:.0f}" cy="{g-r.uniform(0,9):.0f}" r="{r.uniform(9,14):.0f}" fill="{r.choice(["#1C5035","#174430","#27613F"])}"/>'
            if r.random() < .5:
                s += f'<circle cx="{x:.0f}" cy="{g-r.uniform(3,14):.0f}" r="3.4" fill="{r.choice([MAGENTA,RED,"#FF9DB8",GOLD])}"/>'
    return s


STEP = {"m": MAGENTA, "r": RED, "g": GOLD, "w": CREAM, "t": "#1E8A72"}
# One repeat of a Swati shawl: stepped diamonds with small leaves between.
CLOTH = """
r......m......r
g.....mmm.....g
.....mmwmm.....
....mmw.wmm....
...mmw.r.wmm...
..mmw.rgr.wmm..
.mmw.rg.gr.wmm.
mmw.rg.w.gr.wmm
.mmw.rg.gr.wmm.
..mmw.rgr.wmm..
...mmw.r.wmm...
....mmw.wmm....
.....mmwmm.....
g.....mmm.....g
r......m......r
""".split()


def stitches(rows, cell):
    return "".join(
        rect(i * cell + .5, j * cell + .5, cell - 1, cell - 1, STEP[ch], 'rx="1"')
        for j, row in enumerate(rows) for i, ch in enumerate(row) if ch in STEP
    )


DEFS = f"""<defs>
<linearGradient id="sky" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#071F2B"/><stop offset=".3" stop-color="#14505A"/>
<stop offset=".52" stop-color="#8A6A72"/><stop offset=".7" stop-color="#E8895A"/><stop offset=".86" stop-color="#F9B85E"/><stop offset="1" stop-color="#FFE0A0"/></linearGradient>
<radialGradient id="sun"><stop offset="0" stop-color="#FFF6D8"/><stop offset=".3" stop-color="#FFE3A0" stop-opacity=".9"/><stop offset=".6" stop-color="#FFB45E" stop-opacity=".4"/><stop offset="1" stop-color="#FF9A4D" stop-opacity="0"/></radialGradient>
<linearGradient id="brick" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#DD9460"/><stop offset=".6" stop-color="#BE6C45"/><stop offset="1" stop-color="#974730"/></linearGradient>
<linearGradient id="tower" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#EBA873"/><stop offset="1" stop-color="#AC583A"/></linearGradient>
<linearGradient id="stone" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#E2B27A"/><stop offset="1" stop-color="#A66F46"/></linearGradient>
<linearGradient id="lamp" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#FFB64E"/><stop offset="1" stop-color="#FFF0BE"/></linearGradient>
<linearGradient id="round" x1="0" y1="0" x2="1" y2="0"><stop offset="0" stop-color="#5A2418" stop-opacity=".45"/><stop offset=".36" stop-color="#FFF3D6" stop-opacity=".3"/><stop offset=".62" stop-color="#FFF3D6" stop-opacity="0"/><stop offset="1" stop-color="#4A1A12" stop-opacity=".5"/></linearGradient>
<linearGradient id="lawn" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#5E8A3C"/><stop offset="1" stop-color="#1D4F33"/></linearGradient>
<linearGradient id="gold" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="#FFE7AE"/><stop offset=".5" stop-color="#D9A648"/><stop offset="1" stop-color="#F7D68D"/></linearGradient>
<pattern id="cloth" width="98" height="98" patternUnits="userSpaceOnUse" x="1" y="-210">{stitches([r[:14] for r in CLOTH[:14]], 7)}</pattern>
<filter id="b4"><feGaussianBlur stdDeviation="4"/></filter><filter id="b14" x="-20%" width="140%" y="-200%" height="500%"><feGaussianBlur stdDeviation="14"/></filter>
<filter id="drop" x="-20%" y="-20%" width="140%" height="140%"><feDropShadow dx="0" dy="6" stdDeviation="12" flood-color="#02100C" flood-opacity=".75"/></filter>
</defs>"""


def sky(x, y, w, h, sun, clouds, r):
    s = rect(x, y, w, h, "url(#sky)")
    for _ in range(int(w / 13)):
        t = r.random()
        s += f'<circle cx="{r.uniform(x,x+w):.0f}" cy="{y+t*h*.45:.0f}" r="{r.uniform(.8,2.3):.1f}" fill="#FFF3CF" opacity="{(1-t)*r.uniform(.4,1):.2f}"/>'
    sx, sy, sr = sun
    s += f'<circle cx="{sx}" cy="{sy}" r="{sr*2.9}" fill="url(#sun)"/><circle cx="{sx}" cy="{sy}" r="{sr}" fill="#FFF0C0" opacity=".92"/>'
    for cx, cy, rx in clouds:
        s += f'<ellipse cx="{cx}" cy="{cy}" rx="{rx}" ry="11" fill="#FFD9A0" opacity=".5" filter="url(#b14)"/><ellipse cx="{cx+30}" cy="{cy+5}" rx="{rx*.7}" ry="5" fill="#E8607A" opacity=".55" filter="url(#b4)"/>'
    return s


def svg(box, body):
    x, y, w, h = box
    return f'<svg xmlns="http://www.w3.org/2000/svg" width="{w}" height="{h}" viewBox="{x} {y} {w} {h}">{DEFS}{body}</svg>'


def welcome():
    r, w, top, bottom, g = random.Random(7), 1080, -210, 860, 722
    s = sky(0, top, w, g - top, (540, 500, 168), [(190, 430, 200), (880, 400, 220), (300, 520, 170), (820, 540, 190)], r)
    s += hills(w, g, 300, 5, "#B9757A", "#8E5568", .75) + hills(w, g, 215, 11, "#8C5A52", "#5F3A40", .9) + hills(w, g, 130, 23, "#5B4A3C", "#3C3230")
    s += f'<g transform="translate(540,{g})">{islamia(0)}</g>'
    for x, h in ((92, 150), (150, 118), (930, 122), (990, 152)):
        s += tree(x, g, h, r)
    s += cypress(206, g, 138) + cypress(874, g, 138)
    s += rect(0, g, w, bottom - g, "url(#lawn)") + f'<path d="M505,{g} H575 L690,{bottom} H390 Z" fill="#D89A66"/>' + garden(w, g + 4, r, (488, 592))
    for x, y, k in ((196, 372, .9), (232, 356, .65), (868, 352, .8), (900, 368, .6)):
        s += f'<path d="M{x-18*k},{y} q{9*k},{-12*k} {18*k},0 q{9*k},{-12*k} {18*k},0" fill="none" stroke="#15252B" stroke-width="{3.2*k}" stroke-linecap="round"/>'
    # the arch in front
    left, spring, apex, cx = 58, 420, -26, w / 2

    def curve(t):
        a, b, c, d = (1 - t) ** 3, 3 * t * (1 - t) ** 2, 3 * t * t * (1 - t), t ** 3
        return a * left + b * left + c * (cx - 250) + d * cx, a * spring + b * 150 + c * 50 + d * apex

    pts = [curve(i / 7) for i in range(8)]
    mirrored = [(w - x, y) for x, y in reversed(pts)]
    path = f"M{left},{bottom+40} V{spring}"
    for line in (pts, mirrored):
        for (x0, y0), (x1, y1) in zip(line, line[1:]):
            k = .9 if apex in (y0, y1) else .56
            q = math.hypot(x1 - x0, y1 - y0) * k
            path += f" A{q:.1f},{q:.1f} 0 0 1 {x1:.1f},{y1:.1f}"
    path += f" V{bottom+40} Z"
    wall = f"M-40,{top-40} H{w+40} V{bottom+40} H-40 Z {path}"
    s += f'<clipPath id="wall"><path clip-rule="evenodd" d="{wall}"/></clipPath>'
    s += f'<g filter="url(#drop)"><path fill-rule="evenodd" d="{wall}" fill="{NIGHT}"/></g>'
    s += f'<g clip-path="url(#wall)">{rect(0, top, w, bottom-top, "url(#cloth)")}</g>'
    for width, colour in ((52, NIGHT), (40, "url(#gold)"), (34, MAGENTA)):
        s += f'<path d="{path}" fill="none" stroke="{colour}" stroke-width="{width}" clip-path="url(#wall)"/>'
    s += f'<path d="{path}" fill="none" stroke="{CREAM}" stroke-width="26" stroke-dasharray="5 9" clip-path="url(#wall)"/>'
    s += f'<path d="{path}" fill="none" stroke="{NIGHT}" stroke-width="16" clip-path="url(#wall)"/><path d="{path}" fill="none" stroke="url(#gold)" stroke-width="7"/>'
    for x in (112, w - 112):
        s += f'<circle cx="{x}" cy="142" r="70" fill="{NIGHT}" stroke="url(#gold)" stroke-width="5"/><g transform="translate({x-56},{142-56})">{stitches([' ' + row[1:-1] for row in CLOTH], 7.47)}</g>'
    return svg((0, top, w, bottom - top), s)


def band(draw, seed, sun_x):
    r, w, h, g = random.Random(seed), 1600, 440, 408
    s = sky(0, 0, w, g, (sun_x, 300, 92), [(300, 190, 230), (1250, 170, 260), (620, 250, 190), (1080, 260, 200)], r)
    s += hills(w, g, 250, seed + 1, "#B9757A", "#8E5568", .7) + hills(w, g, 180, seed + 2, "#8C5A52", "#5F3A40", .9) + hills(w, g, 105, seed + 3, "#5B4A3C", "#3C3230")
    s += f'<g transform="translate(800,{g}) scale({.88 if draw is islamia else 1.2})">{draw(0)}</g>'
    for x in (90, 170, 290, 360, 1240, 1330, 1450, 1530):
        s += tree(x, g, r.uniform(90, 130), r)
    return svg((0, 0, w, h), s + rect(0, g, w, h - g, "url(#lawn)") + garden(w, g + 4, r, (700, 900)))


if __name__ == "__main__":
    out = Path(sys.argv[1])
    for name, art in (("welcome", welcome()), ("islamia", band(islamia, 31, 800)), ("khyber", band(khyber_gate, 44, 800))):
        (out / f"{name}.svg").write_text(art, encoding="utf-8")
