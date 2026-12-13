import re
src=open('tweak/Sources/Settings/SGVesperArtData.h',encoding='utf-8').read()
block=src[src.index('kSGVesperMarkStamps[478][3] = {'):]
block=block[:block.index('};')]
stamps=[tuple(map(float,m)) for m in re.findall(r'\{([\d.]+)f, ([\d.]+)f, ([\d.]+)f\}',block)]
assert len(stamps)==478, len(stamps)
# every second stamp is enough at Live Activity sizes (radii overlap); keep ends
keep=stamps[::2]
if keep[-1]!=stamps[-1]: keep.append(stamps[-1])
x0,y0,x1,y1=3.74,15.56,96.26,84.44
rows=[]
for x,y,r in keep:
    rows.append(f"({(x-x0):.2f}, {(y-y0):.2f}, {r*1.08:.2f})")
lines=[]
for i in range(0,len(rows),8): lines.append('    '+', '.join(rows[i:i+8])+',')
swift='''import SwiftUI

// Vesper's mark for the Live Activity (13 December 2026: the owner asked for the mark there). Generated from the
// brush stamps in tweak/Sources/Settings/SGVesperArtData.h by scripts/identity/live_activity_mark.py: every other
// stamp, each a little rounder so the line stays whole, measured from the ink's corner. Do not edit by hand.
private let vesperMarkInk = CGSize(width: %.2f, height: %.2f)
private let vesperMarkStamps: [(CGFloat, CGFloat, CGFloat)] = [
%s
]

// Vesper's colour, starlight (#A6BBED), as the app has it.
let vesperStarlight = Color(red: 166.0 / 255, green: 187.0 / 255, blue: 237.0 / 255)

struct VesperMark: Shape {
    func path(in rect: CGRect) -> Path {
        let scale = min(rect.width / vesperMarkInk.width, rect.height / vesperMarkInk.height)
        let dx = rect.minX + (rect.width - vesperMarkInk.width * scale) / 2
        let dy = rect.minY + (rect.height - vesperMarkInk.height * scale) / 2
        var path = Path()
        for (x, y, r) in vesperMarkStamps {
            let radius = r * scale
            path.addEllipse(in: CGRect(x: dx + x * scale - radius, y: dy + y * scale - radius, width: radius * 2, height: radius * 2))
        }
        return path
    }
}

extension VesperMark {
    // The mark's width over its height, for a frame.
    static let aspect: CGFloat = vesperMarkInk.width / vesperMarkInk.height
}
''' % (x1-x0, y1-y0, '\n'.join(lines))
open('extension/LiveActivity/VesperMark.swift','w',encoding='utf-8',newline='\n').write(swift)
print(len(keep))
