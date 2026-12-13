"""Writes icons/Vesper.icon/Assets/Mark.svg, Vesper's mark for its own app icon, from the brush stamps in
tweak/Sources/Settings/SGVesperArtData.h (every stamp a circle, as the app draws it).

    python scripts/identity/icon_mark.py
"""
import os
import re

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
src = open(os.path.join(ROOT, 'tweak/Sources/Settings/SGVesperArtData.h'), encoding='utf-8').read()
block = src[src.index('kSGVesperMarkStamps[478][3] = {'):]
block = block[:block.index('};')]
stamps = [tuple(map(float, m)) for m in re.findall(r'\{([\d.]+)f, ([\d.]+)f, ([\d.]+)f\}', block)]
assert len(stamps) == 478, len(stamps)
circles = '\n'.join(f'  <circle cx="{x:.2f}" cy="{y:.2f}" r="{r:.2f}"/>' for x, y, r in stamps)
svg = f'''<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 100 100" width="1024" height="1024">
<g fill="#FFFFFF">
{circles}
</g>
</svg>
'''
out = os.path.join(ROOT, 'icons/Vesper.icon/Assets')
os.makedirs(out, exist_ok=True)
open(os.path.join(out, 'Mark.svg'), 'w', encoding='utf-8', newline='\n').write(svg)
print('wrote', len(stamps), 'stamps')
