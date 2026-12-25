"""Gives the cut-out drawing its bones: how much each point of a fine net follows each bone. python3 rig.py, after cut.py."""
import json
import numpy as np
from PIL import Image
from scipy import ndimage as nd, sparse as sp
from scipy.sparse.csgraph import dijkstra
from scipy.sparse.linalg import splu

B = 'build/'
TOP, Q, CELL = 240, 4, 12
# name, parent, where it turns, where it ends: in the drawing's own pixels
BONES = [
    ('arm', -1, (600, -238), (590, 220)), ('fist', 0, (590, 220), (545, 465)),
    ('shin', 1, (545, 475), (552, 825)), ('thigh', 2, (552, 830), (590, 1060)), ('hips', 3, (600, 1060), (640, 1320)),
    ('belly', 4, (636, 1330), (636, 1495)), ('chest', 5, (636, 1500), (640, 1760)),
    ('head', 6, (645, 1800), (670, 2175)), ('hair', 7, (668, 2190), (660, 2410)),
    ('thigh2', 4, (760, 1120), (940, 795)), ('shin2', 9, (950, 790), (1095, 1075)), ('foot', 10, (1105, 1090), (1300, 1110)),
    ('upperL', 6, (500, 1760), (457, 2055)), ('foreL', 12, (455, 2060), (470, 2365)), ('handL', 13, (470, 2375), (475, 2610)),
    ('upperR', 6, (800, 1700), (1035, 1540)), ('foreR', 15, (1040, 1535), (928, 1340)), ('handR', 16, (922, 1330), (840, 1200))]
OVER = {'hair': 0, 'head': 1, 'belly': 2, 'chest': 2, 'upperL': 3, 'foreL': 3, 'handL': 3, 'upperR': 4, 'foreR': 4, 'handR': 5,
        'foot': 0, 'shin2': 0, 'thigh2': 1, 'hips': 2, 'thigh': 2, 'shin': 2, 'arm': 3, 'fist': 4}
LEGS = [0, 1, 2, 3, 4, 5, 9, 10, 11]

a = lambda f: np.array(Image.open(B + f))[..., 3] > 20
full = {'legs': a('legs-full.png') | a('legs-empty.png'), 'top': a('top-calm.png')}
H, W = full['legs'].shape
small = {k: v[:H // Q * Q, :W // Q * Q].reshape(H // Q, Q, W // Q, Q).any((1, 3)) for k, v in full.items()}
h, w = small['legs'].shape

ids, count = {}, 0
for k, m in small.items():
    ids[k] = np.full((h, w), -1)
    ids[k][m] = np.arange(count, count + m.sum())
    count += m.sum()
I, Jx, V = [], [], []
for m in ids.values():
    for p, q in ((m[1:], m[:-1]), (m[:, 1:], m[:, :-1])):
        ok = (p >= 0) & (q >= 0)
        I.append(p[ok]), Jx.append(q[ok]), V.append(np.ones(ok.sum()))
y0, y1 = (1400 + TOP) // Q + 1, (1436 + TOP) // Q - 1       # the belly is in both halves: the same skin, so it's joined there
p, q = ids['legs'][y0:y1], ids['top'][y0:y1]
ok = (p >= 0) & (q >= 0)
I.append(p[ok]), Jx.append(q[ok]), V.append(np.full(ok.sum(), 50.))
I, Jx, V = map(np.concatenate, (I, Jx, V))
A = sp.coo_matrix((V, (I, Jx)), (count, count)).tocsr()
A = A + A.T

near = np.full(count, np.inf)
owner = np.zeros(count, int)
G = A.copy()
G.data[:] = np.where(G.data > 5, .01, 1.)
for b, (_, _, s, e) in enumerate(BONES):
    t = np.linspace(0, 1, 400)[:, None]
    pts = ((np.array(s) * (1 - t) + np.array(e) * t + [0, TOP]) / Q).astype(int)
    m = ids['legs' if b in LEGS else 'top']
    on = np.unique([m[y, x] for x, y in pts if 0 <= y < h and 0 <= x < w and m[y, x] >= 0])
    d = dijkstra(G, indices=on, min_only=True)
    closer = d < near
    near[closer], owner[closer] = d[closer], b
near = np.where(np.isfinite(near), near, 60)
heat = .55 / np.maximum(near, 1.) ** 2
L = sp.diags(np.asarray(A.sum(1)).ravel()) - A
lu = splu((L + sp.diags(heat)).tocsc())
wts = np.stack([lu.solve(heat * (owner == b)) for b in range(len(BONES))], 1)
wts = np.clip(wts, 0, None)
wts /= wts.sum(1, keepdims=True)
for b, (name, *_) in enumerate(BONES):                      # an arm turns a long way: it mustn't drag his side along with it
    if name[-1] in 'LR':
        k = np.clip((wts[:, b] - .1) / .35, 0, 1)
        wts[:, b] *= k * k * (3 - 2 * k)
wts /= wts.sum(1, keepdims=True)

out = {'w': W, 'h': H, 'top': TOP, 'bones': [{'name': n, 'parent': p, 'a': s, 'b': e} for n, p, s, e in BONES], 'nets': {}}
for k in ids:
    m = full[k]
    gh, gw = H // CELL, W // CELL + 1
    grown = nd.binary_dilation(m, iterations=2)
    cells = [(j, i) for j in range(gh) for i in range(gw) if grown[j * CELL:(j + 1) * CELL + 1, i * CELL:(i + 1) * CELL + 1].any()]
    back = nd.distance_transform_edt(ids[k] < 0, return_distances=False, return_indices=True)
    vert, xy, bi, bw = {}, [], [], []

    def v(j, i):
        if (j, i) not in vert:
            vert[j, i] = len(xy)
            y, x = min(j * CELL // Q, h - 1), min(i * CELL // Q, w - 1)
            r = wts[ids[k][back[0][y, x], back[1][y, x]]]
            o = np.argsort(-r)[:4]
            xy.append((i * CELL, j * CELL - TOP))
            bi.append([int(z) for z in o])
            bw.append([round(float(z), 4) for z in r[o] / r[o].sum()])
        return vert[j, i]
    tri = []
    for j, i in cells:
        c = [v(j, i), v(j, i + 1), v(j + 1, i), v(j + 1, i + 1)]
        tri.append((OVER[BONES[bi[c[0]][0]][0]], [c[0], c[1], c[2], c[1], c[3], c[2]]))
    tri.sort(key=lambda z: z[0])
    out['nets'][k] = {'xy': xy, 'b': bi, 'w': bw, 'tri': [z for _, q in tri for z in q]}
    print(k, len(xy), 'points')
open(B + 'rig.js', 'w').write('const RIG=' + json.dumps(out, separators=(',', ':')) + ',PARTS=' + open(B + 'parts.json').read() + ';')

pal = np.array([[int(255 * c) for c in __import__('colorsys').hsv_to_rgb(i * .381 % 1, .75, .95)] for i in range(len(BONES))])
pic = np.full((h, w * 2, 3), 255.)
for n, k in enumerate(ids):
    m = ids[k] >= 0
    pic[:, n * w:(n + 1) * w][m] = wts[ids[k][m]] @ pal
Image.fromarray(pic.astype(np.uint8)).save(B + 'look-bones.png')
