"""Takes art/josh.png apart so he can move, and paints what was hidden behind each piece.
   python3 cut.py     (needs numpy, scipy, pillow). Pictures go in build/.
   Points marked H are in the hips' close-up: twice the drawing's size, from (400, 1100). F is the face: three times, from (520, 1780)."""
import os
import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage as nd

D = os.path.dirname(os.path.abspath(__file__)) + '/'
B = D + 'build/'
os.makedirs(B, exist_ok=True)
INK = np.array([12, 10, 12], np.float32)
TOP = 240                                                # room added above, so the arm can come from further up
rng = np.random.default_rng(5)

src = np.array(Image.open(D + '../still-01/art/josh.png')).astype(np.float32)
src[..., 3][src[..., 3] <= 12] = 0
lab, n = nd.label(src[..., 3] > 0, structure=np.ones((3, 3)))
size = nd.sum(src[..., 3] > 0, lab, range(1, n + 1))
who = np.argsort(-size)[:4] + 1
josh = src.copy()
josh[lab != who[0]] = 0
Hh, Ww = josh.shape[:2]
yy, xx = np.mgrid[0:Hh, 0:Ww]


def H(*p): return [(400 + x / 2, 1100 + y / 2) for x, y in p]
def F(*p): return [(520 + x / 3, 1780 + y / 3) for x, y in p]


def poly(pts, soft=0):
    im = Image.new('L', (Ww * 2, Hh * 2))
    ImageDraw.Draw(im).polygon([(x * 2, y * 2) for x, y in pts], fill=255)
    a = np.array(im.resize((Ww, Hh), Image.BOX)).astype(np.float32) / 255
    return nd.gaussian_filter(a, soft) if soft else a


def curve(pts, step=.8):
    """A smooth line through the points."""
    p = np.array(pts, np.float64)
    p = np.vstack([2 * p[0] - p[1], p, 2 * p[-1] - p[-2]])
    out = []
    for i in range(1, len(p) - 2):
        m = max(2, int(np.hypot(*(p[i + 1] - p[i])) / step))
        t = np.linspace(0, 1, m, endpoint=False)[:, None]
        a, b, c, d = p[i - 1:i + 3]
        out.append(.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t ** 2 + (3 * b - a - 3 * c + d) * t ** 3))
    return np.vstack(out + [p[-2:-1]])


def stroke(shape, pts, wide, taper=(.35, .35), wob=.09, origin=(0, 0)):
    """One brush stroke, as a mask: uneven, thin where it starts and stops."""
    h, w = shape
    c = curve(pts)
    t = np.linspace(0, 1, len(c))
    r = np.interp(t, [0, .12, .5, .88, 1], [taper[0], .85, 1, .85, taper[1]])
    j = nd.gaussian_filter1d(rng.normal(size=len(c)), 9, mode='nearest')
    r = r * np.clip(1 + wob * j / max(j.std(), 1e-6), .6, 1.4) * wide / 2
    s, m = 4, int(wide + 4)
    x0, y0 = [max(0, int(v) - m) for v in c.min(0) - origin]
    x1, y1 = min(w, int(c[:, 0].max() - origin[0]) + m), min(h, int(c[:, 1].max() - origin[1]) + m)
    full = np.zeros((h, w), np.float32)
    origin = (origin[0] + x0, origin[1] + y0)
    w, h = x1 - x0, y1 - y0
    im = Image.new('L', (w * s, h * s))
    d = ImageDraw.Draw(im)
    for (x, y), q in zip(c, r):
        x, y, q = (x - origin[0]) * s, (y - origin[1]) * s, q * s
        d.ellipse([x - q, y - q, x + q, y + q], fill=255)
    full[y0:y1, x0:x1] = np.array(im.resize((w, h), Image.BOX)).astype(np.float32) / 255
    return full


def lay(a, mask, rgb):
    """Paints rgb over a through the mask; adds to what's there."""
    m = mask[..., None]
    al = a[..., 3:] / 255
    out = m + al * (1 - m)
    a[..., :3] = np.where(out > 1e-4, (np.asarray(rgb, np.float32) * m + a[..., :3] * al * (1 - m)) / np.maximum(out, 1e-4), a[..., :3])
    a[..., 3:] = out * 255


def cloth(box, blur=8):
    """The grain of a clean patch, over the whole drawing, round its own colour."""
    x0, y0, x1, y1 = box
    p = josh[y0:y1, x0:x1, :3]
    mean = np.median(p, (0, 1))
    g = p - nd.gaussian_filter(p, (blur, blur, 0), mode='reflect')
    g = np.clip(g, -14, 14)
    t = np.pad(g, ((0, g.shape[0]), (0, g.shape[1]), (0, 0)), mode='symmetric')
    r = np.tile(t, (Hh // t.shape[0] + 1, Ww // t.shape[1] + 1, 1))[:Hh, :Ww]
    return mean + r


def ink(a, pts, wide, **k):
    lay(a, stroke((Hh, Ww), pts, wide, **k), INK)


R, G, Bl = josh[..., 0], josh[..., 1], josh[..., 2]
solid = josh[..., 3] > 128
dark = (josh[..., :3].max(-1) < 95) & (josh[..., 3] > 40)
lilac = (Bl > G + 18) & (R > 150) & solid
trousers = cloth((534, 936, 604, 1026))
belly = cloth((514, 1388, 604, 1458))
face = cloth((608, 1960, 668, 2020))

# --- the hand on the pocket
l2, _ = nd.label(lilac & poly(H((735, 60), (1070, 60), (1100, 420), (980, 500), (735, 470))).astype(bool))
hand = l2 == l2[int(1100 + 330 / 2), int(400 + 930 / 2)]
hand = nd.binary_closing(hand, iterations=2)
near = nd.distance_transform_edt(~hand)
hand_ink = (near <= 6.5) & dark
hand = nd.binary_fill_holes(hand | hand_ink | (near <= 1.5))
hand = nd.binary_opening(hand, iterations=1)

# --- the taxi, and the arm
taxi = poly(H((980, 112), (1010, 100), (1050, 106), (1100, 148), (1150, 153), (1190, 215), (1185, 295), (1050, 305), (1000, 280), (985, 200))).astype(bool) & ~hand & (josh[..., 3] > 0)
arm = ((xx >= 850) & (yy > 1290) & (yy < 1400) & (josh[..., 3] > 0)) & ~taxi
upper = (yy >= 1400) | hand | arm                        # everything from the belly down, and the hand that's back up on the pocket

J = josh.copy()
J[~upper] = 0
soft = np.clip(nd.gaussian_filter(hand.astype(np.float32), .8) * 1.15, 0, 1)
J[..., 3] = np.where((yy < 1345) & (near < 14) & ~arm, np.minimum(J[..., 3], soft * 255), J[..., 3])

# --- trousers without the hand
edge = H((998, 50), (993, 100), (981, 165), (955, 245), (915, 325), (874, 398), (846, 452))
P = josh.copy()
P[(yy >= 1436) | (hand & ~(yy >= 1400)) | arm | taxi] = 0
P[(yy >= 1400) & (xx > 850)] = 0
inside = poly(curve(edge).tolist() + H((800, 470), (690, 380), (690, 60), (900, 40)))
hole = nd.gaussian_filter((nd.binary_dilation(hand, iterations=4) & (yy < 1345)).astype(np.float32), .6) * inside
lay(P, hole, trousers)
gone = (nd.binary_dilation(taxi | hand, iterations=3)) & (inside < .5) & (yy < 1400) & (xx > 400 + 985 / 2 - 80) & (xx > 780)
P[gone] = 0
ink(P, edge, 5.4, taper=(.8, .6))
lens = H((752, 321), (800, 317), (850, 327), (893, 356), (850, 345), (800, 334))
lay(P, poly(curve(lens + lens[:1]).tolist(), .5), INK)
ink(P, H((690, 340), (745, 320), (800, 315), (850, 325), (898, 358)), 5, taper=(.5, .7))
ink(P, H((800, 205), (826, 232), (838, 262)), 3.6)
ink(P, H((905, 170), (890, 205), (866, 228)), 3.2)
for a, b in [((925, 120), (930, 150)), ((932, 175), (925, 205)), ((915, 228), (902, 256)), ((888, 280), (872, 304))]:
    ink(P, H(a, ((a[0] + b[0]) / 2 + 1, (a[1] + b[1]) / 2), b), 2.8, taper=(.8, .8))


def save(a, name):
    Image.fromarray(np.clip(a, 0, 255).astype(np.uint8)).save(B + name)


def look(a, name, box, k=2, bg=(200, 220, 240)):
    im = Image.fromarray(np.clip(a, 0, 255).astype(np.uint8))
    c = Image.new('RGBA', im.size, bg + (255,))
    c.alpha_composite(im)
    c.convert('RGB').crop(box).resize(((box[2] - box[0]) * k, (box[3] - box[1]) * k), 3).save(B + name)



# --- the slice, and the pocket it leaves behind
lip = H((98, 164), (140, 172), (190, 192), (235, 230), (268, 268), (300, 306))      # the pocket's own edge, over the slice
slice_ = poly(H((98, 160), (140, 176), (186, 198), (228, 234), (262, 268), (205, 312), (150, 345), (140, 372), (132, 398), (104, 398), (92, 465), (66, 476), (46, 455), (40, 345), (30, 330), (60, 230), (90, 170)))
tilt = lambda a, deg: np.array(Image.fromarray(np.clip(a, 0, 255).astype(np.uint8)).rotate(deg, Image.BICUBIC, expand=True)).astype(np.float32)

pizza = josh.copy()
pizza[..., 3] *= slice_
ochre = josh[..., :3] - trousers                          # cloth caught inside the cut isn't pizza
crust_back = curve(H((92, 178), (100, 138), (140, 118), (190, 140), (238, 178), (276, 226), (282, 262), (262, 272))).tolist() + H((228, 240), (180, 200), (130, 182))
base = np.zeros_like(josh)
lay(base, poly(crust_back, .5), (206, 132, 62))
for k in range(26):
    q = rng.uniform(0, 1)
    c = np.array(H((110, 150), (262, 245)))
    p = c[0] * (1 - q) + c[1] * q + rng.normal(size=2) * 5
    m = stroke((Hh, Ww), [p, p + [3, 1.5]], rng.uniform(2, 4.5))
    lay(base, m * .5 * (base[..., 3] > 200), (176, 96, 44))
ink(base, H((96, 190), (93, 150), (116, 122), (158, 120), (205, 148), (250, 188), (282, 236), (280, 266), (258, 276)), 5, taper=(.8, .8))
pal = pizza[..., 3:] / 255
out = pal + base[..., 3:] / 255 * (1 - pal)
whole = np.zeros_like(josh)
whole[..., :3] = (pizza[..., :3] * pal + base[..., :3] * base[..., 3:] / 255 * (1 - pal)) / np.maximum(out, 1e-4)
whole[..., 3:] = out * 255
ink(whole, H((106, 186), (150, 196), (196, 218), (232, 252)), 3, taper=(.4, .4))   # where the cheese stops

P_full = P.copy()
side = H((100, 172), (112, 225), (130, 285), (150, 330), (160, 356))
bare = poly(curve(side).tolist() + H((215, 326), (292, 312), (300, 300), (268, 262), (235, 224), (190, 186), (140, 168)))
away = np.clip(nd.gaussian_filter((nd.binary_dilation(slice_ > .5, iterations=5)).astype(np.float32), .7) * 1.2, 0, 1)
above = poly(curve(lip).tolist() + H((330, 300), (330, 100), (60, 100), (60, 164)))
P[..., 3] *= 1 - away * (1 - above) * (1 - bare)
lay(P, np.clip(bare * (1 - above) * 1.0, 0, 1) * (away > .01), trousers * .80)
corner = H((76, 140), (77, 168), (86, 184), (102, 190), (120, 170))
lay(P, poly(corner, .5), trousers)
ink(P, H((78, 150), (78, 168), (86, 183), (103, 190)), 5, taper=(.9, .6))
ink(P, H((165, 350), (200, 328), (238, 312), (274, 302)), 4.4, taper=(.6, .4))
ink(P, side, 5, taper=(.6, .6))
ink(P, lip, 5.4, taper=(.7, .5))
ink(P, H((196, 322), (232, 308), (268, 304)), 4.2, taper=(.5, .5))
P_empty = P
save(whole[1130:1345, 405:560], 'pizza.png')

# --- the whole taxi: its back half is there, the front is the same thing turned round
cab = josh.copy()
cab[..., 3] *= nd.gaussian_filter(taxi.astype(np.float32), .5)
x0, y0, x1, y1 = [int(v) for v in H((960, 80), (1200, 310))[0] + H((960, 80), (1200, 310))[1]]
half = cab[y0:y1, x0:x1]
half = np.array(Image.fromarray(np.clip(half, 0, 255).astype(np.uint8)).resize(((x1 - x0) * 3, (y1 - y0) * 3), 3))
half = Image.fromarray(half).rotate(7.5, Image.BICUBIC, expand=True)
half = np.array(half).astype(np.float32)
AX = 58                                                  # where it's turned round: the middle of the roof
hh, hw = half.shape[:2]


def fill(shape, pts):
    im = Image.new('L', (shape[1] * 3, shape[0] * 3))
    ImageDraw.Draw(im).polygon([(x * 3, y * 3) for x, y in pts], fill=255)
    return np.array(im.resize((shape[1], shape[0]), Image.BOX)).astype(np.float32) / 255


yellow = np.median(half[(half[..., 3] > 250) & (half[..., 0] > 200) & (half[..., 2] < 90)][:, :3], 0)
back = np.zeros_like(half)
lay(back, fill((hh, hw), [(40, 104), (40, 302), (196, 306), (170, 200), (120, 104)]), yellow)
keep = half[..., 3] / 255 * (nd.binary_erosion(half[..., 3] > 60, iterations=5) | (np.arange(hw)[None] > 172))      # not the hand's outline, which the cut ran along
lay(back, keep, half[..., :3])
lay(back, fill((hh, hw), [(70, 60), (74, 152), (150, 152), (150, 107), (122, 102), (122, 60)]), yellow)               # the old roof sign
back[:101, :150] = 0
lay(back, fill((hh, hw), [(40, 106), (40, 300), (124, 300), (124, 106)]), yellow)
back = back[:, AX:]
at = lambda p: [(x - AX, y) for x, y in p]
win = [(44, 177), (44, 229), (80, 229), (115, 230), (115, 177), (80, 176)]
lay(back, fill(back.shape[:2], at(win)), (50, 46, 58))
for q in ([(80, 221), (96, 187)], [(93, 222), (105, 196)]):
    lay(back, stroke(back.shape[:2], at(q), 4), (225, 225, 230))
lay(back, stroke(back.shape[:2], at(win + win[:1]), 7, taper=(.9, .9)), INK)
lay(back, stroke(back.shape[:2], at([(124, 112), (126, 170), (125, 230), (124, 298)]), 6, taper=(.6, .6)), INK)
zig = [(58 + 11 * i, 246 if i % 2 else 264) for i in range(7)]
for p, q in zip(zig, zig[1:]):
    lay(back, stroke(back.shape[:2], at([p, q]), 8, taper=(1, 1)), INK)
lay(back, stroke(back.shape[:2], at([(40, 104), (90, 102), (140, 104), (172, 116)]), 9, taper=(1, .8)), INK)
lay(back, stroke(back.shape[:2], at([(40, 302), (110, 303), (190, 306)]), 9, taper=(1, .6)), INK)
back[310:, :188 - AX] = 0
front = back[:, ::-1].copy()
red = (front[..., 0] > 150) & (front[..., 1] < 110) & (front[..., 2] < 130)
front[nd.binary_dilation(red, iterations=2) & (front[..., 0] > 120) & (front[..., 1] < 150)] = [255, 244, 190, 255]
car = np.concatenate([front, back], 1)
cw = car.shape[1] // 2
sq = lambda pts: [(cw + x, y) for x, y in pts]
lay(car, fill(car.shape[:2], sq([(-30, 101), (-25, 66), (26, 66), (31, 101)])), (250, 247, 238))
lay(car, stroke(car.shape[:2], sq([(-31, 102), (-26, 66), (26, 67), (32, 102)]), 8, taper=(.9, .9)), INK)
for x in (-12, 2, 14):
    lay(car, stroke(car.shape[:2], sq([(x, 78), (x - 1, 91)]), 5, taper=(.9, .9)), INK)
ys, xs = np.where(car[..., 3] > 30)
cy0, cy1 = ys.min() - 4, ys.max() + 5
car = car[cy0:cy1]
save(car, 'taxi.png')
th = np.radians(7.5)
off = np.array([AX - hw / 2, (cy0 + cy1) / 2 - hh / 2]) / 3
mid = np.array([(x0 + x1) / 2, (y0 + y1) / 2]) + [np.cos(th) * off[0] - np.sin(th) * off[1], np.sin(th) * off[0] + np.cos(th) * off[1]]

# --- faces. calm is the drawing's own
def patch(a, pts):
    m = poly(F(*pts), 1.2)
    lay(a, m, face)


def eyes_off(a):
    patch(a, [(306, 930), (300, 880), (330, 838), (400, 800), (470, 838), (494, 900), (490, 985), (440, 990), (350, 985), (310, 960)])
    patch(a, [(572, 930), (572, 860), (600, 815), (655, 802), (706, 835), (708, 905), (706, 970), (680, 975), (612, 985), (576, 965)])
    ink(a, F((606, 712), (590, 780), (579, 850), (566, 920), (555, 968)), 4.6, taper=(.8, .4))


def dot(a, x, y, rx, ry, rgb, k=0):
    w = [(x + rx * np.cos(t) * (1 + .05 * np.sin(2 * t + k)), y + ry * np.sin(t) * (1 + .05 * np.cos(3 * t + k))) for t in np.linspace(0, 2 * np.pi, 40)]
    lay(a, poly(F(*w), .4), rgb)
    return w


shock = J.copy()
eyes_off(shock)
for x, y, rx, ry, k in [(400, 900, 74, 82, 0), (650, 897, 56, 74, 2)]:
    w = dot(shock, x, y, rx, ry, (252, 250, 244), k)
    ink(shock, F(*w), 4.6, taper=(.8, .8))
    dot(shock, x + 6, y + 4, 13, 14, INK, k)
patch(shock, [(496, 440), (520, 418), (600, 424), (640, 470), (640, 548), (606, 584), (572, 594), (560, 612), (540, 622), (506, 604), (492, 560)])
w = dot(shock, 566, 506, 50, 66, (66, 22, 34), 1)
dot(shock, 566, 476, 30, 24, (222, 84, 84), 1)
ink(shock, F(*w), 4.8, taper=(.8, .8))

blink = J.copy()
eyes_off(blink)
ink(blink, F((318, 905), (360, 925), (420, 930), (476, 910)), 4.6, taper=(.4, .4))
ink(blink, F((582, 905), (612, 922), (660, 924), (704, 908)), 4.6, taper=(.4, .4))
ink(blink, F((345, 938), (356, 952)), 2.6)
ink(blink, F((440, 936), (434, 952)), 2.6)

# --- more arm, for when he's pulled down out of the island
def longer(a):
    out = np.zeros((Hh + TOP, Ww, 4), np.float32)
    out[TOP:] = a
    row = nd.uniform_filter1d(a[104:116].mean(0, keepdims=True), 1, axis=1)
    out[:TOP + 110] = row
    skin = (out[:TOP + 110, :, 0] > 170) & (out[:TOP + 110, :, 3] > 200)
    out[:TOP + 110, :, :3] += rng.normal(size=(TOP + 110, Ww, 1)) * 3 * skin[..., None]
    return out


if __name__ == '__main__':
    import json
    for a, name in [(P_full, 'legs-full'), (P_empty, 'legs-empty')]:
        save(longer(a), name + '.png')
    for a, name in [(J, 'top-calm'), (shock, 'top-shock'), (blink, 'top-blink')]:
        out = np.zeros((Hh + TOP, Ww, 4), np.float32)
        out[TOP:] = a
        save(out, name + '.png')
    for i, name in zip(who[1:], ['ticket', 'coin-a', 'coin-b']):
        s = nd.find_objects(lab)[i - 1]
        a = src.copy()
        a[lab != i] = 0
        save(a[s[0].start - 4:s[0].stop + 4, s[1].start - 4:s[1].stop + 4], name + '.png')
    json.dump({'top': TOP, 'taxi': {'x': float(mid[0]), 'y': float(mid[1]), 'deg': 7.5, 'scale': 1 / 3}, 'pizza': {'x0': 405, 'y0': 1130}}, open(B + 'parts.json', 'w'))
    look(P_empty, 'look-p.png', (400, 1100, 1020, 1460))
    look(J, 'look-j.png', (720, 1100, 1020, 1345), 2)
    look(shock, 'look-shock.png', (520, 1780, 800, 2240), 2)
    look(blink, 'look-blink.png', (520, 1780, 800, 2240), 2)
    look(longer(P_full), 'look-arm.png', (300, 0, 760, 640), 1)
