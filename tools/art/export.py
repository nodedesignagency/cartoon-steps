"""Puts Josh in the app: his pictures, his net and his bones.
   First: cd design/still-01 && python3 prep.py; cd ../clip-01 && python3 cut.py && python3 rig.py
   Then, from the top of the repository: python3 tools/art/export.py"""
import json
import struct
import numpy as np
from PIL import Image, ImageFilter

SRC, OUT, ART = 'design/clip-01/build/', 'CoughUp/Resources/', 'CoughUp/Assets.xcassets/'
rig = json.loads(open(SRC + 'rig.js').read().split('const RIG=')[1].split(',PARTS=')[0])
parts = json.load(open(SRC + 'parts.json'))
K, LEAN, ROOT = .2745, np.radians(5), (168, 12)           # the same as in design/clip-01/stage.js


def place(x, y):
    x, y = (x - 600.5) * K, y * K
    return ROOT[0] + x * np.cos(LEAN) - y * np.sin(LEAN), ROOT[1] + x * np.sin(LEAN) + y * np.cos(LEAN)


def box(*names):
    a = np.max([np.array(Image.open(SRC + n + '.png'))[..., 3] for n in names], 0) > 0
    y, x = np.where(a.any(1))[0], np.where(a.any(0))[0]
    return max(0, x[0] - 14), max(0, y[0] - 14), min(a.shape[1], x[-1] + 15), min(a.shape[0], y[-1] + 15)


nets, blob = {'legs': ['legs-full', 'legs-empty'], 'top': ['top-calm', 'top-shock', 'top-blink']}, b''
for net, names in nets.items():
    x0, y0, x1, y1 = box(*names)
    for n in names:
        Image.open(SRC + n + '.png').crop((x0, y0, x1, y1)).save(f'{OUT}{n}.png', optimize=True)
    n = rig['nets'][net]
    pts = np.array([[*place(x, y), (x - x0) / (x1 - x0), (y + rig['top'] - y0) / (y1 - y0), *b, *w]
                    for (x, y), b, w in zip(n['xy'], n['b'], n['w'])], np.float32)
    pts[:, 8:] /= pts[:, 8:].sum(1, keepdims=True)
    tri = np.array(n['tri'], np.uint16)
    blob += struct.pack('<II', len(pts), len(tri)) + pts.tobytes() + tri.tobytes() + b'\0' * (-tri.nbytes % 4)
    print(net, (x1 - x0, y1 - y0), len(pts), 'points', len(tri) // 3, 'triangles')
open(OUT + 'josh.net', 'wb').write(blob)

for n in ['ticket', 'pizza', 'coin-a', 'coin-b', 'taxi']:
    im = Image.open(SRC + n + '.png')
    if n == 'taxi':
        im = im.resize((im.width // 2, im.height // 2), Image.LANCZOS)
    pad = Image.new('RGBA', (im.width + 8, im.height + 8))
    pad.paste(im, (4, 4))
    pad.save(f'{OUT}{n}.png', optimize=True)

v = lambda p: 'Vec(%.3f, %.3f)' % tuple(p)
lines = ['    Bone(.%s, on: %s, from: %s, to: %s),' % (b['name'], '.' + rig['bones'][b['parent']]['name'] if b['parent'] >= 0 else 'nil', v(place(*b['a'])), v(place(*b['b']))) for b in rig['bones']]
open('CoughUp/Engine/Bones.swift', 'w').write('''// Written by tools/art/export.py. Don't edit it here.

/// Josh's bones as he was drawn, in the phone's points: 393 by 852, y down.
enum Limb: Int, CaseIterable, Codable {
    case %s
}

struct Bone {
    let limb: Limb, parent: Limb?
    /// Where it turns, and where it ends.
    let from: Vec, to: Vec
    let length: Double, along: Vec

    init(_ limb: Limb, on parent: Limb?, from: Vec, to: Vec) {
        self.limb = limb
        self.parent = parent
        self.from = from
        self.to = to
        length = (to - from).length
        along = (to - from) / length
    }
}

let bones: [Bone] = [
%s
]

/// Where things sit on him before he's touched.
enum Spot {
    static let ticket = %s
    static let pizza = %s
    static let taxi = %s
    static let mouth = %s
    /// How far he leans as he was drawn, against the pictures.
    static let lean = %.5f
}
''' % (', '.join(b['name'] for b in rig['bones']), '\n'.join(lines), v(place(424, 1300)), v(place(482.5, 1237.5)), v(place(parts['taxi']['x'], parts['taxi']['y'])), v(place(708, 1948)), LEAN))

# the ground, his face for the list, and the icon
g = Image.open('design/still-01/build/ground-pink.png')
g.save(ART + 'ground.imageset/ground.png', optimize=True)
one = lambda n: {'images': [{'filename': n, 'idiom': 'universal', 'scale': '3x'}], 'info': {'author': 'xcode', 'version': 1}}
json.dump(one('ground.png'), open(ART + 'ground.imageset/Contents.json', 'w'), indent=2)
top = Image.open(SRC + 'top-calm.png')
face = top.crop((515, 1870 + 240, 805, 2160 + 240)).resize((168, 168), Image.LANCZOS)
face.save(ART + 'josh-face.imageset/josh-face.png', optimize=True)
json.dump(one('josh-face.png'), open(ART + 'josh-face.imageset/Contents.json', 'w'), indent=2)
json.dump({'info': {'author': 'xcode', 'version': 1}}, open(ART + 'Contents.json', 'w'), indent=2)
shock = Image.open(SRC + 'top-shock.png').crop((330, 1610 + 240, 1010, 2290 + 240)).resize((1130, 1130), Image.LANCZOS)
paper = np.array(g.convert('RGB').crop((0, 60, 480, 540)).resize((1024, 1024), Image.LANCZOS))
icon = Image.fromarray(paper).convert('RGBA')
icon.alpha_composite(shock.crop((60, 0, 1084, 1024)))
icon.convert('RGB').save(ART + 'AppIcon.appiconset/AppIcon.png', optimize=True)
json.dump({'images': [{'filename': 'AppIcon.png', 'idiom': 'universal', 'platform': 'ios', 'size': '1024x1024'}], 'info': {'author': 'xcode', 'version': 1}}, open(ART + 'AppIcon.appiconset/Contents.json', 'w'), indent=2)
