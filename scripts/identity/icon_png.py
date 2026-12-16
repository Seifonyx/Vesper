"""Draws Vesper's app icon (icons/Vesper.icon) as flat PNG files, for an IPA put together without Xcode's Icon
Composer (scripts/assemble-ipa.py): the navy fill top to bottom, the mark in starlight at the icon's own scale, and the
icon's neutral shadow under it. Every stamp of the mark is a circle, as Mark.svg and the app draw it.

    python scripts/identity/icon_png.py <out dir>        (needs Pillow)

Writes VesperIcon-1024.png and the sizes an iPhone and an iPad ask for (VesperIcon60x60@2x.png, ...). The Liquid
Glass layers of the .icon are iOS's own to draw; a flat icon is what an icon without an asset catalog can be.
"""
import json
import os
import re
import sys

from PIL import Image, ImageDraw, ImageFilter

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
ICON = os.path.join(ROOT, 'icons', 'Vesper.icon')
SUPER = 4  # drawn this many times larger, then brought down, for smooth edges


def p3(text):
    """'display-p3:r,g,b,a' as 8-bit sRGB (these colours are inside sRGB, so the numbers carry over)."""
    parts = [float(v) for v in text.split(':', 1)[1].split(',')]
    return tuple(round(v * 255) for v in parts[:3])


def draw(size=1024):
    spec = json.load(open(os.path.join(ICON, 'icon.json'), encoding='utf-8'))
    top, bottom = (p3(c) for c in spec['fill']['linear-gradient'])
    layer = spec['groups'][0]['layers'][0]
    ink = p3(layer['fill']['solid'])
    scale = layer['position']['scale']
    shadow = spec['groups'][0].get('shadow', {}).get('opacity', 0.5)
    svg = open(os.path.join(ICON, 'Assets', layer['image-name']), encoding='utf-8').read()
    stamps = [tuple(map(float, m)) for m in re.findall(r'cx="([\d.]+)" cy="([\d.]+)" r="([\d.]+)"', svg)]

    big = size * SUPER
    art = Image.new('RGB', (big, big))
    pixels = ImageDraw.Draw(art)
    for y in range(big):
        t = y / (big - 1)
        pixels.line([(0, y), (big, y)], fill=tuple(round(a + (b - a) * t) for a, b in zip(top, bottom)))

    # The mark's 100-unit box, scaled about the icon's middle.
    unit = big * scale / 100
    origin = big * (1 - scale) / 2
    mask = Image.new('L', (big, big), 0)
    pen = ImageDraw.Draw(mask)
    for x, y, r in stamps:
        cx, cy, rr = origin + x * unit, origin + y * unit, r * unit
        pen.ellipse([cx - rr, cy - rr, cx + rr, cy + rr], fill=255)

    # Neutral shadow: the mark's shape, black, a little lower and soft.
    soft = mask.filter(ImageFilter.GaussianBlur(big * 0.012))
    shade = Image.new('L', (big, big), 0)
    shade.paste(soft, (0, round(big * 0.008)))
    art = Image.composite(Image.new('RGB', (big, big), (0, 0, 0)), art, shade.point(lambda v: round(v * shadow * 0.6)))
    art = Image.composite(Image.new('RGB', (big, big), ink), art, mask)
    return art.resize((size, size), Image.LANCZOS)


SIZES = {
    'VesperIcon60x60@2x.png': 120,
    'VesperIcon60x60@3x.png': 180,
    'VesperIcon76x76@2x~ipad.png': 152,
    'VesperIcon83.5x83.5@2x~ipad.png': 167,
    'VesperIcon-1024.png': 1024,
}


def write_all(out):
    os.makedirs(out, exist_ok=True)
    full = draw(1024)
    for name, px in SIZES.items():
        (full if px == 1024 else full.resize((px, px), Image.LANCZOS)).save(os.path.join(out, name), optimize=True)
    return [os.path.join(out, n) for n in SIZES]


if __name__ == '__main__':
    for path in write_all(sys.argv[1] if len(sys.argv) > 1 else os.path.join(ROOT, 'out', 'icon')):
        print('wrote', path)
