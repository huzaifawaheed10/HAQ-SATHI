"""Draws the icons of the app into a font.

The icons are lines with round ends on 24 by 24, as in
design/haqsathi-3d-design.html. The ones below the line in ICONS are not in the
design; they are drawn in the same way.

    python design/icons/make_haq_icons.py

writes assets/fonts/HaqIcons.ttf and lib/core/theme/haq_icons.dart, always with
the same content. It needs numpy and fontTools.
"""

import math
import re
from pathlib import Path

import numpy as np
from fontTools.fontBuilder import FontBuilder
from fontTools.pens.ttGlyphPen import TTGlyphPen

ROOT = Path(__file__).resolve().parents[2]
FIRST = 0xE900
UNIT = 100  # of the font, for one pixel of the 24
STEP = 0.08  # of the grid that the outlines are measured on

# name: (what it is for, parts, width of the lines, mirrored in Urdu).
# A part is the path of an SVG. "fill " in front of it fills it too, and
# "only " fills it without a line around it.
SLASH = "M4 4l16 16"
PERSON = [
    "M8 8a4 4 0 1 0 8 0a4 4 0 1 0-8 0",
    "M4.5 20.5a7.5 7.5 0 0 1 15 0",
]
PHONE = (
    "M6.5 3.5h3l1.5 4-2 1.5a12 12 0 0 0 6 6l1.5-2 4 1.5v3a2 2 0 0 1-2.2 2"
    "A17.5 17.5 0 0 1 4.5 5.7a2 2 0 0 1 2-2.2z"
)
MIC = [
    "M9 6a3 3 0 0 1 6 0v5a3 3 0 0 1-6 0z",
    "M5.5 11.5a6.5 6.5 0 0 0 13 0",
    "M12 18v3",
]
FILE = ["M6 3.5h8l4 4v13H6z", "M14 3.5v4h4"]
STAR = (
    "M12 2.6l2.9 6.1 6.6.9-4.8 4.6 1.2 6.6L12 17.6l-5.9 3.2 1.2-6.6L2.5 9.6"
    "l6.6-.9z"
)
ALARM = [
    "M5 13a7 7 0 1 0 14 0a7 7 0 1 0-14 0",
    "M12 9.5V13l2.5 1.5",
    "M4 6.7l3-2.7",
    "M20 6.7l-3-2.7",
]


def dot(x, y, r):
    return f"only M{x - r} {y}a{r} {r} 0 1 0 {2 * r} 0a{r} {r} 0 1 0 {-2 * r} 0z"


def square(x, y):
    return (
        f"M{x + 1.5} {y}h3.5a1.5 1.5 0 0 1 1.5 1.5v3.5a1.5 1.5 0 0 1-1.5 1.5"
        f"h-3.5a1.5 1.5 0 0 1-1.5-1.5v-3.5a1.5 1.5 0 0 1 1.5-1.5z"
    )


ICONS = {
    "check": ("A key that confirms.", ["M5 12.5l4.5 4.5L19 7"], 2, False),
    "tick": ("A small check.", ["M5 12.5l4.5 4.5L19 7"], 3.1, False),
    "person": ("", PERSON, 2, False),
    "briefcase": (
        "",
        [
            "M6 7.5h12a2.5 2.5 0 0 1 2.5 2.5v7a2.5 2.5 0 0 1-2.5 2.5H6"
            "a2.5 2.5 0 0 1-2.5-2.5v-7A2.5 2.5 0 0 1 6 7.5z",
            "M9 7.5V6a2 2 0 0 1 2-2h2a2 2 0 0 1 2 2v1.5",
            "M3.5 12.5h17",
        ],
        2,
        False,
    ),
    "shield": (
        "",
        [
            "M12 3l7.5 2.8v5.4c0 4.6-3.1 8.2-7.5 9.8-4.4-1.6-7.5-5.2-7.5-9.8"
            "V5.8z",
            "M8.7 11.8l2.4 2.4 4.2-4.4",
        ],
        2,
        False,
    ),
    "book": (
        "",
        [
            "M12 6.5C10 5 7 4.5 4 5v13c3-.5 6 0 8 1.5 2-1.5 5-2 8-1.5V5"
            "c-3-.5-6 0-8 1.5z",
            "M12 6.5v13",
        ],
        2,
        False,
    ),
    "pin": (
        "",
        [
            "M12 21c4.5-4.7 6.8-8.2 6.8-11.2a6.8 6.8 0 1 0-13.6 0"
            "C5.2 12.8 7.5 16.3 12 21z",
            "M9.6 9.8a2.4 2.4 0 1 0 4.8 0a2.4 2.4 0 1 0-4.8 0",
        ],
        2,
        False,
    ),
    "inbox": (
        "",
        ["M4 13l2.5-7.5h11L20 13v5.5H4z", "M4 13h4.5l1.5 2.5h4l1.5-2.5H20"],
        2,
        False,
    ),
    "bars": ("", ["M5 20V11", "M12 20V4.5", "M19 20v-6"], 2, False),
    "chat": ("", ["M21 12a8 8 0 0 1-8 8H4l1.7-3A8 8 0 1 1 21 12z"], 2, False),
    "warning": (
        "",
        ["M12 3.5 21.5 20h-19z", "M12 10v4.5", "M12 17.4v.1"],
        2,
        False,
    ),
    "scales": (
        "",
        [
            "M12 4v16",
            "M8 20h8",
            "M5 7h14",
            "M5 7l-3 7a3.2 3.2 0 0 0 6 0z",
            "M19 7l-3 7a3.2 3.2 0 0 0 6 0z",
        ],
        2,
        False,
    ),
    "clock": (
        "",
        ["M3.5 12a8.5 8.5 0 1 0 17 0a8.5 8.5 0 1 0-17 0", "M12 7.5V12l3 2"],
        2,
        False,
    ),
    "grid": (
        "",
        [square(4, 4), square(13.5, 4), square(4, 13.5), square(13.5, 13.5)],
        2,
        False,
    ),
    "flag": ("", ["M6 21V4", "M6 4.5h11.5l-2.5 4 2.5 4H6"], 2, False),
    "forward": ("To the next page.", ["M9 5l7 7-7 7"], 2.4, True),
    "back": ("To the page before.", ["M15 5l-7 7 7 7"], 2.5, True),
    "close": ("", ["M6 6l12 12", "M18 6L6 18"], 2.4, False),
    "plus": ("", ["M12 5v14", "M5 12h14"], 2, False),
    "phone": ("", [PHONE], 2, False),
    "message": (
        "An SMS.",
        ["M4 5h16v11.5H9.5L5.5 20v-3.5H4z", "M8 9.5h8", "M8 12.5h5"],
        2,
        False,
    ),
    "share": (
        "",
        ["M12 15V4", "M8 7.5L12 3.5l4 4", "M5 12v7.5h14V12"],
        2,
        False,
    ),
    "file": ("", FILE, 2, False),
    "search": (
        "",
        ["M4.5 11a6.5 6.5 0 1 0 13 0a6.5 6.5 0 1 0-13 0", "M20 20l-4.2-4.2"],
        2,
        False,
    ),
    "sliders": (
        "",
        [
            "M4 7h9",
            "M17 7h3",
            "M13 7a2 2 0 1 0 4 0a2 2 0 1 0-4 0",
            "M4 17h3",
            "M11 17h9",
            "M7 17a2 2 0 1 0 4 0a2 2 0 1 0-4 0",
        ],
        2,
        False,
    ),
    "mic": ("", MIC, 2, False),
    "play": ("", ["fill M8 5.5v13l10.5-6.5z"], 2, False),
    "speaker": (
        "",
        [
            "M4 9.5v5h3.5L12 18.5v-13L7.5 9.5z",
            "M15.5 9a4 4 0 0 1 0 6",
            "M18 6.5a7.5 7.5 0 0 1 0 11",
        ],
        2,
        False,
    ),
    "star": ("", ["only " + STAR], 2, False),
    # ---- not in the design ----
    "starLine": ("A star that is not given.", [STAR], 1.8, False),
    "stop": ("", ["fill M8 8h8v8H8z"], 2.6, False),
    "dots": (
        "A menu.",
        [dot(12, 5.4, 1.9), dot(12, 12, 1.9), dot(12, 18.6, 1.9)],
        2,
        False,
    ),
    "down": ("A list to choose from.", ["M6 9.5l6 6 6-6"], 2.2, False),
    "document": (
        "A file with text.",
        [*FILE, "M9.2 12.5h5.6", "M9.2 16h5.6"],
        2,
        False,
    ),
    "card": (
        "The card of a lawyer.",
        [
            "M6 5.5h12a2.5 2.5 0 0 1 2.5 2.5v8a2.5 2.5 0 0 1-2.5 2.5H6"
            "a2.5 2.5 0 0 1-2.5-2.5V8A2.5 2.5 0 0 1 6 5.5z",
            "M7.2 10.2a1.7 1.7 0 1 0 3.4 0a1.7 1.7 0 1 0-3.4 0",
            "M6.6 15.4a2.4 2.4 0 0 1 4.6 0",
            "M14 10h3",
            "M14 14h3",
        ],
        1.8,
        False,
    ),
    "bell": (
        "",
        ["M6 16.5V11a6 6 0 0 1 12 0v5.5l1.5 2h-15z", "M10 21h4"],
        2,
        False,
    ),
    "block": (
        "",
        ["M3.5 12a8.5 8.5 0 1 0 17 0a8.5 8.5 0 1 0-17 0", "M6.2 6.2l11.6 11.6"],
        2,
        False,
    ),
    "refused": (
        "",
        [
            "M3.5 12a8.5 8.5 0 1 0 17 0a8.5 8.5 0 1 0-17 0",
            "M9.2 9.2l5.6 5.6",
            "M14.8 9.2l-5.6 5.6",
        ],
        2,
        False,
    ),
    "lock": (
        "",
        [
            "M7.5 10.5h9a2.5 2.5 0 0 1 2.5 2.5v4.5a2.5 2.5 0 0 1"
            "-2.5 2.5h-9a2.5 2.5 0 0 1-2.5-2.5v-4.5"
            "a2.5 2.5 0 0 1 2.5-2.5z",
            "M8 10.5V8a4 4 0 0 1 8 0v2.5",
        ],
        2,
        False,
    ),
    "leave": (
        "Signing out.",
        [
            "M10 4.5H7a2 2 0 0 0-2 2v11a2 2 0 0 0 2 2h3",
            "M15.5 8l4 4-4 4",
            "M19 12H10",
        ],
        2,
        True,
    ),
    "bin": (
        "",
        [
            "M5 7h14",
            "M9.5 7V5.5A1.5 1.5 0 0 1 11 4h2a1.5 1.5 0 0 1 1.5 1.5V7",
            "M6.8 7l.8 11.6A1.5 1.5 0 0 0 9.1 20h5.8"
            "a1.5 1.5 0 0 0 1.5-1.4L17.2 7",
        ],
        2,
        False,
    ),
    "pencil": (
        "",
        [
            "M4.5 19.5l.9-4.2L16 4.7a2 2 0 0 1 2.8 0l.5.5"
            "a2 2 0 0 1 0 2.8L8.7 18.6z",
            "M14 6.7l3.3 3.3",
        ],
        2,
        False,
    ),
    "calendar": (
        "",
        [
            "M6.5 5.5h11A2.5 2.5 0 0 1 20 8v9.5a2.5 2.5 0 0 1-2.5 2.5"
            "h-11A2.5 2.5 0 0 1 4 17.5V8a2.5 2.5 0 0 1 2.5-2.5z",
            "M4 10.5h16",
            "M8.5 3.5v3.5",
            "M15.5 3.5v3.5",
        ],
        2,
        False,
    ),
    "camera": (
        "",
        [
            "M5.5 7.5h2.7L9.7 5h4.6l1.5 2.5h2.7a2 2 0 0 1 2 2v7.5"
            "a2 2 0 0 1-2 2h-13a2 2 0 0 1-2-2V9.5a2 2 0 0 1 2-2z",
            "M8.9 13a3.1 3.1 0 1 0 6.2 0a3.1 3.1 0 1 0-6.2 0",
        ],
        2,
        False,
    ),
    "alarm": ("A reminder.", ALARM, 2, False),
    "alarmOff": ("", [*ALARM, SLASH], 2, False),
    "micOff": ("", [*MIC, SLASH], 2, False),
    "personOff": ("", [*PERSON, SLASH], 2, False),
    "phoneOff": ("", [PHONE, "M20 4L4 20"], 2, False),
    "phoneShared": (
        "",
        [PHONE, "M14.5 6.5h6", "M18 4l2.5 2.5L18 9"],
        2,
        False,
    ),
    "unlinked": (
        "Sharing that ended.",
        [
            "M9.5 8H8a4 4 0 0 0 0 8h1.5",
            "M14.5 8H16a4 4 0 0 1 0 8h-1.5",
            SLASH,
        ],
        2,
        False,
    ),
}


def lines_of(path):
    """The path as lists of points, and whether each is closed."""
    words = re.findall(
        r"[A-Za-z]|[-+]?(?:\d+\.?\d*|\.\d+)", path
    )
    at = 0
    x = y = sx = sy = 0.0
    out, points, command = [], [], ""

    def number():
        nonlocal at
        at += 1
        return float(words[at - 1])

    while at < len(words):
        if words[at].isalpha():
            command = words[at]
            at += 1
        low, relative = command.lower(), command.islower()
        ox, oy = (x, y) if relative else (0.0, 0.0)
        if low == "z":
            out.append((points, True))
            points = []
            x, y = sx, sy
            continue
        if low == "m":
            if points:
                out.append((points, False))
            x, y = ox + number(), oy + number()
            sx, sy = x, y
            points = [(x, y)]
            command = "l" if relative else "L"
            continue
        if not points:
            points = [(x, y)]
        if low == "l":
            x, y = ox + number(), oy + number()
            points.append((x, y))
        elif low == "h":
            x = ox + number()
            points.append((x, y))
        elif low == "v":
            y = oy + number()
            points.append((x, y))
        elif low == "c":
            a = [(ox + number(), oy + number()) for _ in range(3)]
            for i in range(1, 25):
                t = i / 24
                points.append(tuple(
                    (1 - t) ** 3 * p0 + 3 * t * (1 - t) ** 2 * p1
                    + 3 * t * t * (1 - t) * p2 + t ** 3 * p3
                    for p0, p1, p2, p3 in zip((x, y), *a)
                ))
            x, y = a[2]
        elif low == "a":
            rx, ry = number(), number()
            number()  # the ellipses are circles
            large, sweep = number(), number()
            ex, ey = ox + number(), oy + number()
            points += arc(x, y, (rx + ry) / 2, large, sweep, ex, ey)
            x, y = ex, ey
        else:
            raise ValueError(command)
    if points:
        out.append((points, False))
    return out


def arc(x, y, r, large, sweep, ex, ey):
    half = math.dist((x, y), (ex, ey)) / 2
    r = max(r, half)
    mx, my = (x + ex) / 2, (y + ey) / 2
    away = math.sqrt(max(0.0, r * r - half * half))
    side = 1 if large != sweep else -1
    cx = mx - side * away * (y - ey) / (2 * half) * -1
    cy = my - side * away * (ex - x) / (2 * half) * -1
    start = math.atan2(y - cy, x - cx)
    end = math.atan2(ey - cy, ex - cx)
    turn = end - start
    if sweep and turn <= 0:
        turn += 2 * math.pi
    if not sweep and turn >= 0:
        turn -= 2 * math.pi
    steps = max(2, round(abs(turn) / math.radians(4)))
    return [
        (cx + r * math.cos(start + turn * i / steps),
         cy + r * math.sin(start + turn * i / steps))
        for i in range(1, steps)
    ] + [(ex, ey)]


AXIS = np.arange(-1.5, 25.5 + STEP / 2, STEP)
GX, GY = np.meshgrid(AXIS, AXIS)


def distance(points, closed):
    """From each point of the grid to the line."""
    best = np.full(GX.shape, 1e9)
    ends = points[1:] + (points[:1] if closed else [])
    for (ax, ay), (bx, by) in zip(points, ends):
        dx, dy = bx - ax, by - ay
        long = dx * dx + dy * dy
        t = 0 if long == 0 else np.clip(
            ((GX - ax) * dx + (GY - ay) * dy) / long, 0, 1)
        np.minimum(best, (GX - ax - t * dx) ** 2 + (GY - ay - t * dy) ** 2,
                   out=best)
    return np.sqrt(best)


def inside(points):
    found = np.zeros(GX.shape, bool)
    for (ax, ay), (bx, by) in zip(points, points[1:] + points[:1]):
        if ay == by:
            continue
        found ^= ((ay > GY) != (by > GY)) & (
            GX < (bx - ax) * (GY - ay) / (by - ay) + ax)
    return found


def field(parts, width):
    """Below zero where there is ink."""
    ink = np.full(GX.shape, 1e9)
    for part in parts:
        kind, _, path = part.rpartition(" M")
        path = "M" + path if kind else part
        for points, closed in lines_of(path):
            far = distance(points, closed or bool(kind))
            if kind:
                ink = np.minimum(ink, np.where(inside(points), -far, far))
            if kind != "only":
                ink = np.minimum(ink, far - width / 2)
    return ink


def outlines(ink):
    """The zero line of the field, as loops with the ink on one side."""
    ink = np.where(ink == 0, 1e-9, ink)
    into = ink < 0
    mixed = into[:-1, :-1].astype(int) + into[:-1, 1:] + into[1:, 1:] + into[1:, :-1]
    following = {}
    for j, i in zip(*np.nonzero((mixed > 0) & (mixed < 4))):
        corners = [(j, i), (j, i + 1), (j + 1, i + 1), (j + 1, i)]
        values = [ink[c] for c in corners]
        starts, stops = [], []
        for k in range(4):
            a, b = values[k], values[(k + 1) % 4]
            if (a < 0) == (b < 0):
                continue
            edge = tuple(sorted((corners[k], corners[(k + 1) % 4])))
            (starts if a < 0 else stops).append((k, edge))
        for k, edge in starts:
            # The next way out, going round the ink.
            _, to = min(stops, key=lambda s: (k - s[0]) % 4)
            following[edge] = to

    def point(edge):
        (aj, ai), (bj, bi) = edge
        a, b = ink[aj, ai], ink[bj, bi]
        t = a / (a - b)
        return (AXIS[ai] + (AXIS[bi] - AXIS[ai]) * t,
                AXIS[aj] + (AXIS[bj] - AXIS[aj]) * t)

    loops = []
    while following:
        first = edge = min(following)
        loop = []
        while True:
            loop.append(point(edge))
            edge = following.pop(edge)
            if edge == first:
                break
        loops.append(loop)
    return loops


def simpler(loop, allowed=0.008):
    """Leaves out the points that the line does not need."""
    def between(a, b):
        if b <= a + 1:
            return []
        p, q = np.array(loop[a]), np.array(loop[b % len(loop)])
        middle = np.array([loop[k % len(loop)] for k in range(a + 1, b)])
        way = q - p
        long = np.hypot(*way)
        off = middle - p
        far = (np.hypot(*off.T) if long == 0
               else np.abs(off[:, 0] * way[1] - off[:, 1] * way[0]) / long)
        worst = int(far.argmax())
        if far[worst] <= allowed:
            return []
        c = a + 1 + worst
        return between(a, c) + [c] + between(c, b)

    n = len(loop)
    other = max(range(n), key=lambda k: math.dist(loop[0], loop[k]))
    kept = [0] + between(0, other) + [other] + between(other, n)
    return [loop[k] for k in kept]


def area(loop):
    return sum(ax * by - bx * ay
               for (ax, ay), (bx, by) in zip(loop, loop[1:] + loop[:1])) / 2


def glyph(parts, width):
    loops = [simpler(loop) for loop in outlines(field(parts, width))]
    loops = [[(round(x * UNIT), round((24 - y) * UNIT)) for x, y in loop]
             for loop in loops]
    # Outside loops go with the clock, holes against it.
    if area(max(loops, key=lambda loop: abs(area(loop)))) > 0:
        loops = [loop[::-1] for loop in loops]
    pen = TTGlyphPen(None)
    for loop in loops:
        pen.moveTo(loop[0])
        for point in loop[1:]:
            pen.lineTo(point)
        pen.closePath()
    return pen.glyph()


def main():
    glyphs = {".notdef": TTGlyphPen(None).glyph()}
    for name, (_, parts, width, _) in ICONS.items():
        glyphs[name] = glyph(parts, width)
    em = 24 * UNIT
    builder = FontBuilder(em, isTTF=True)
    builder.setupGlyphOrder(list(glyphs))
    builder.setupCharacterMap(
        {FIRST + i: name for i, name in enumerate(ICONS)})
    builder.setupGlyf(glyphs)
    sides = {name: getattr(g, "xMin", 0) for name, g in glyphs.items()}
    builder.setupHorizontalMetrics(
        {name: (em, side) for name, side in sides.items()})
    builder.setupHorizontalHeader(ascent=em, descent=0)
    builder.setupNameTable({"familyName": "HaqIcons", "styleName": "Regular"})
    builder.setupOS2(sTypoAscender=em, sTypoDescender=0, sTypoLineGap=0,
                     usWinAscent=em, usWinDescent=0)
    builder.setupPost()
    # The same icons always make the same file.
    builder.font.recalcTimestamp = False
    builder.font["head"].created = builder.font["head"].modified = 3881952000
    builder.save(ROOT / "assets/fonts/HaqIcons.ttf")

    lines = [
        "import 'package:flutter/widgets.dart';",
        "",
        "/// The icons of the design: lines with round ends. Written by",
        "/// design/icons/make_haq_icons.py, which draws them into the font.",
        "abstract final class HaqIcons {",
    ]
    for i, (name, (use, _, _, mirrored)) in enumerate(ICONS.items()):
        if i:
            lines.append("")
        if use:
            lines.append(f"  /// {use}")
        lines += [
            f"  static const {name} = IconData(",
            f"    0x{FIRST + i:x},",
            "    fontFamily: _font,",
            *(["    matchTextDirection: true,"] if mirrored else []),
            "  );",
        ]
    lines += ["", "  static const _font = 'HaqIcons';", "}", ""]
    (ROOT / "lib/core/theme/haq_icons.dart").write_text(
        "\n".join(lines), encoding="utf-8", newline="\n")
    print(len(ICONS), "icons,",
          (ROOT / "assets/fonts/HaqIcons.ttf").stat().st_size, "bytes")


if __name__ == "__main__":
    main()
