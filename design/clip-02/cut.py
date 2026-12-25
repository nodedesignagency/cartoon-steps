"""The ending's pictures. python3 cut.py, after clip-01's cut.py. Pictures go in build/."""
import os
import numpy as np
from PIL import Image
from scipy import ndimage as nd
from brush import INK, cloth, curve, ink, lay, load, look, poly, save, stroke

os.makedirs('build', exist_ok=True)
legs = load('../clip-01/build/legs-empty.png')
S = legs.shape
yy, xx = np.mgrid[0:S[0], 0:S[1]]
R, G, B, A = [legs[..., i] for i in range(4)]
Z = lambda *p: [(300 + x * 1.016 / 3, 430 + y * 1.016 / 3) for x, y in p]      # points read off the fist's close-up

# --- your hand keeps the shoe
near = (yy < 800) & (A > 120)
dark = legs[..., :3].max(-1) < 95
brown = near & (R > 55) & (R < 125) & (R > B + 12) & (G < 90)
coral = near & (R > 190) & (G > 88) & (G < 150) & (B < 150) & (yy < 740)
red = near & (R > 175) & (G <= 88)
keep = nd.binary_opening(coral, iterations=2) | nd.binary_opening(brown, iterations=2)
keep = nd.binary_closing(keep, iterations=2)
hold = keep | ((dark | (A > 0)) & (nd.distance_transform_edt(~keep) <= 6) & ~red & (yy < 735)) | (yy < 640) & (A > 0) & ~red
inside = red & (yy < 655)
inside = nd.binary_dilation(nd.binary_closing(inside, iterations=3), iterations=2) & (yy < 655)
hand = legs.copy()
hand[..., 3] *= np.clip(nd.gaussian_filter((hold | inside).astype(np.float32), .7) * 1.15, 0, 1)
lay(hand, nd.gaussian_filter(inside.astype(np.float32), .7), (40, 26, 26))
hand[nd.gaussian_filter((hold | inside).astype(np.float32), 1) < .2] = 0
lab, n = nd.label(hand[..., 3] > 30)
size = nd.sum(hand[..., 3] > 30, lab, range(1, n + 1))
hand[(lab != np.argmax(size) + 1) & (nd.distance_transform_edt(lab != np.argmax(size) + 1) > 1.5)] = 0
save(hand, 'build/hand.png')

# --- and he keeps the sock
lilac = cloth(legs, (514, 1388 + 240, 604, 1430 + 240))
sock = np.array([232, 56, 54], np.float32) + (lilac - np.median(lilac, (0, 1)))
bare = np.zeros_like(legs)
lay(bare, poly(S, [(508, 690), (582, 690), (584, 770), (506, 770)], .5), lilac)
ink(bare, [(507, 690), (506, 730), (505, 768)], 6, taper=(.9, .9))
ink(bare, [(583, 690), (582, 730), (584, 768)], 6, taper=(.9, .9))
foot = [(496, 706), (505, 668), (486, 632), (446, 612), (410, 600), (392, 578), (398, 552), (430, 540), (480, 548), (540, 560), (586, 584), (603, 622), (596, 664), (597, 706)]
lay(bare, poly(S, curve(foot + foot[:1]).tolist(), .5), sock)
ink(bare, foot, 6.4, taper=(.8, .8))
ink(bare, [(494, 706), (520, 714), (560, 715), (600, 705)], 6, taper=(.7, .7))
for p in ([(508, 690), (545, 698), (588, 690)], [(512, 672), (536, 679), (560, 676)], [(556, 600), (574, 610), (582, 628)], [(420, 562), (414, 575), (421, 588)]):
    ink(bare, p, 4)
hem = legs.copy()
hem[(yy < 790) & ~((R > 170) & (G > 120) & (B < 130) | dark & (nd.distance_transform_edt(~((R > 170) & (G > 120) & (B < 130) & (yy > 735) & (A > 200))) <= 7)) | (yy < 736)] = 0
al = hem[..., 3:] / 255
drop = bare.copy()
out = al + bare[..., 3:] / 255 * (1 - al)
drop[..., :3] = (hem[..., :3] * al + bare[..., :3] * bare[..., 3:] / 255 * (1 - al)) / np.maximum(out, 1e-4)
drop[..., 3:] = out * 255
save(drop, 'build/legs-dropped.png')

# --- the right way up
up = load('art/up.png')
U = up.shape
yy, xx = np.mgrid[0:U[0], 0:U[1]]
R, G, B, A = [up[..., i] for i in range(4)]
C = lambda *p: [(560 + x * 1.016 / 2, 1040 + (y * 1.016 - 1120) / 2) for x, y in p]   # points read off the hand's close-up
F = lambda *p: [(560 + (x * 1.016 - 1370) / 2, 120 + y * 1.016 / 2) for x, y in p]    # and off the face's
skin = (B > G + 18) & (R > 150) & (A > 200) & (poly(U, C((180, 1220), (560, 1220), (672, 1380), (672, 1530), (600, 1560), (180, 1570))) > .5)
lab, _ = nd.label(skin)
palm = lab == lab[int(C((540, 1430))[0][1]), int(C((540, 1430))[0][0])]
far = nd.distance_transform_edt(~palm)
palm = nd.binary_fill_holes(palm | (far <= 6.5) & (up[..., :3].max(-1) < 95) | (far <= 1.5))
sleeve = poly(U, C((612, 1510), (606, 1545), (640, 1572), (700, 1580), (735, 1612), (800, 1634), (900, 1642), (1010, 1668), (1010, 1424), (925, 1426), (880, 1402), (800, 1380), (735, 1392), (700, 1380), (660, 1370), (634, 1386), (655, 1420), (650, 1500))) > .5
piece = palm | sleeve
over = up.copy()
over[..., 3] *= np.clip(nd.gaussian_filter(piece.astype(np.float32), .8) * 1.15, 0, 1)
save(over, 'build/up-hand.png')

under = up.copy()
side = C((712, 1320), (716, 1380), (721, 1450), (728, 1530), (736, 1625))
torso = poly(U, curve(side).tolist() + C((200, 1640), (150, 1500), (190, 1220), (560, 1220)))
hole = nd.binary_dilation(palm, iterations=3) | nd.binary_dilation(sleeve, iterations=7) & (xx < C((925, 0))[0][0])
wool = cloth(up, (592, 1229, 644, 1255))
m = np.clip(nd.gaussian_filter(hole.astype(np.float32), .7) * 1.1, 0, 1)
inside = m * torso
under[..., 3] *= 1 - m * (1 - torso)
lay(under, inside, wool)
cream = np.array([236, 221, 183], np.float32)
for pts, w in ((C((170, 1281), (300, 1283), (430, 1277), (560, 1262), (720, 1254)), 20), (C((170, 1412), (300, 1421), (430, 1417), (560, 1400), (724, 1380)), 17), (C((170, 1560), (330, 1580), (480, 1578), (600, 1566), (735, 1558)), 20)):
    lay(under, stroke(U, pts, w, taper=(1, 1), wob=.05) * inside, cream)
ink(under, side, 6.4, taper=(.8, .8))
save(under, 'build/up.png')

fskin = cloth(up, (640, 480, 700, 530))


def closed(a):
    b = a.copy()
    for cx in (1588, 1782):
        lay(b, poly(U, curve(F((cx - 66, 905), (cx - 40, 880), (cx, 872), (cx + 44, 878), (cx + 66, 905), (cx + 52, 950), (cx, 968), (cx - 48, 952), (cx - 66, 905))).tolist(), 1), fskin)
        ink(b, F((cx - 56, 912), (cx - 24, 928), (cx + 18, 930), (cx + 56, 910)), 5.4, taper=(.4, .4))
        ink(b, F((cx - 50, 886), (cx - 6, 872), (cx + 44, 882)), 3.4)
    ink(b, F((1708, 868), (1699, 905), (1712, 960), (1722, 1010)), 5.6, taper=(.4, .9))
    return b


def sideways(a):
    """Looking over at the list."""
    b = a.copy()
    for cx in (1588, 1782):
        lay(b, poly(U, curve(F((cx - 44, 918), (cx, 916), (cx + 46, 918), (cx + 30, 940), (cx, 947), (cx - 32, 938), (cx - 44, 918))).tolist(), .6), (252, 250, 244))
        lay(b, poly(U, curve(F((cx - 40, 914), (cx - 8, 914), (cx - 10, 930), (cx - 24, 935), (cx - 38, 928), (cx - 40, 914))).tolist(), .5), INK)
        ink(b, F((cx - 56, 914), (cx, 911), (cx + 56, 913)), 5.2, taper=(.6, .6))
    return b


save(closed(under), 'build/up-blink.png')
for n, a in (('peek', sideways(up)), ('peek-blink', closed(up))):
    save(a[100:830, 550:900], f'build/{n}.png')

# four fingers over the edge
fing = np.zeros((130, 260, 4), np.float32)
fs = fskin[:130, :260]
for i, (x, t) in enumerate(((44, 26), (98, 16), (152, 18), (206, 30))):
    q = [(x - 21, 120), (x - 23, t + 34), (x - 17, t + 10), (x, t), (x + 17, t + 9), (x + 23, t + 33), (x + 21, 120)]
    lay(fing, poly(fing.shape, curve(q).tolist(), .5), fs)
    ink(fing, q, 6.6, taper=(.7, .7))
    ink(fing, [(x - 8, t + 46), (x, t + 42), (x + 9, t + 47)], 3.4)
save(fing, 'build/fingers.png')
save(load('art/heap.png'), 'build/heap.png')

if __name__ == '__main__':
    c = Image.new('RGB', (2000, 1500), (200, 220, 240))
    c.paste(look(hand, (300, 380, 740, 800), 1.6), (0, 0))
    c.paste(look(drop, (300, 480, 740, 900), 1.6), (720, 0))
    c.paste(look(under, (560, 1040, 1240, 1420), 1.2), (0, 690))
    c.paste(look(over, (560, 1040, 1240, 1420), 1.2), (0, 1100))
    c.paste(look(load('build/peek.png'), (0, 0, 350, 730), 1), (900, 700))
    c.paste(look(load('build/peek-blink.png'), (0, 0, 350, 730), 1), (1260, 700))
    c.paste(look(fing, (0, 0, 260, 130), 1.4), (1620, 700))
    c.save('build/look.png')
