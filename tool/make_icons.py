"""Draws the app icon (scales in the app's green and gold), the Android icon
files and the pictures for Google Play, all from the shapes below.
Needs Pillow. usage: python tool/make_icons.py"""
import math
import os

from PIL import Image, ImageDraw, ImageFont

GREEN = '#134E3A'  # HaqPalette.forestGreen
GOLD = '#D4A948'   # antiqueGold, lighter so that it reads on the green
RES = 'android/app/src/main/res'


def rect(x0, y0, x1, y1):
    return [(x0, y0), (x1, y0), (x1, y1), (x0, y1)]


def line(a, b, width):
    dx, dy = b[0] - a[0], b[1] - a[1]
    n = math.hypot(dx, dy)
    ox, oy = -dy / n * width / 2, dx / n * width / 2
    return [(a[0] + ox, a[1] + oy), (b[0] + ox, b[1] + oy),
            (b[0] - ox, b[1] - oy), (a[0] - ox, a[1] - oy)]


def arc(cx, cy, rx, ry, start, end, steps=36):
    return [(cx + rx * math.cos(math.radians(start + (end - start) * i / steps)),
             cy + ry * math.sin(math.radians(start + (end - start) * i / steps)))
            for i in range(steps + 1)]


def shapes():
    """On a 108 x 108 canvas, inside the 66 wide circle every launcher shows."""
    parts = [
        rect(52, 32, 56, 73),                       # post
        arc(54, 31, 4.5, 4.5, 0, 360),              # knob
        rect(32, 35.5, 76, 39.5),                   # beam
        [(44, 72), (64, 72), (69, 78), (39, 78)],   # base
    ]
    for x in (34, 74):
        parts.append(line((x, 38), (x - 8, 56), 1.8))
        parts.append(line((x, 38), (x + 8, 56), 1.8))
        parts.append(arc(x, 55.5, 10.5, 8, 0, 180))  # pan
    return parts


def icon(pixels, scale=1.0, background=GREEN, corner=0.0):
    """The canvas cut to its middle [scale] of 108, drawn large and reduced."""
    big = pixels * 4
    image = Image.new('RGBA', (big, big), (0, 0, 0, 0))
    draw = ImageDraw.Draw(image)
    if background:
        draw.rounded_rectangle((0, 0, big - 1, big - 1), corner * big, background)
    span = 108 * scale
    edge = (108 - span) / 2
    for shape in shapes():
        draw.polygon([((x - edge) / span * big, (y - edge) / span * big)
                      for x, y in shape], fill=GOLD)
    return image.resize((pixels, pixels), Image.LANCZOS)


def write(path, text):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(path, 'w', encoding='utf-8', newline='\n') as out:
        out.write(text)


for density, pixels in (('mdpi', 48), ('hdpi', 72), ('xhdpi', 96),
                        ('xxhdpi', 144), ('xxxhdpi', 192)):
    icon(pixels, scale=0.72, corner=0.18).save(f'{RES}/mipmap-{density}/ic_launcher.png')

path = ' '.join('M' + ' L'.join(f'{x:.2f},{y:.2f}' for x, y in shape) + ' Z'
                for shape in shapes())
write(f'{RES}/drawable/ic_launcher_foreground.xml', f'''<?xml version="1.0" encoding="utf-8"?>
<!-- Made by tool/make_icons.py. -->
<vector xmlns:android="http://schemas.android.com/apk/res/android"
    android:width="108dp"
    android:height="108dp"
    android:viewportWidth="108"
    android:viewportHeight="108">
    <path android:fillColor="{GOLD}" android:pathData="{path}" />
</vector>
''')
write(f'{RES}/values/colors.xml', f'''<?xml version="1.0" encoding="utf-8"?>
<resources>
    <color name="ic_launcher_background">{GREEN}</color>
</resources>
''')
write(f'{RES}/mipmap-anydpi-v26/ic_launcher.xml', '''<?xml version="1.0" encoding="utf-8"?>
<adaptive-icon xmlns:android="http://schemas.android.com/apk/res/android">
    <background android:drawable="@color/ic_launcher_background" />
    <foreground android:drawable="@drawable/ic_launcher_foreground" />
    <monochrome android:drawable="@drawable/ic_launcher_foreground" />
</adaptive-icon>
''')

os.makedirs('docs/play_store', exist_ok=True)
# Play rounds the corners itself, so this one is square.
icon(512, scale=0.72).convert('RGB').save('docs/play_store/icon-512.png')

banner = Image.new('RGB', (1024, 500), GREEN)
mark = icon(380, scale=0.62, background=None)
banner.paste(mark, (50, 60), mark)
draw = ImageDraw.Draw(banner)


def font(size, weight):
    f = ImageFont.truetype('assets/fonts/PlusJakartaSans.ttf', size)
    f.set_variation_by_axes([weight])
    return f


draw.text((450, 140), 'HaqSathi', font=font(100, 800), fill='#FFFFFF')
draw.text((455, 275), 'Know your rights.', font=font(42, 500), fill=GOLD)
draw.text((455, 335), 'Find a lawyer.', font=font(42, 500), fill=GOLD)
banner.save('docs/play_store/banner-1024x500.png')
