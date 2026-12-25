"""Bones for the ending's two poses, as clip-01/rig.py does for the first. python3 rig.py, after cut.py. Writes build/rigs.json."""
import json
import numpy as np
from PIL import Image
from scipy import ndimage as nd, sparse as sp
from scipy.sparse.csgraph import dijkstra
from scipy.sparse.linalg import splu

Q, CELL = 4, 12
V = lambda x, y: (x * 1.862, y * 1.862)                     # the heap's points, read off a smaller copy
UP = [('foot', -1, (640, 2600), (645, 2400)), ('shin', 0, (645, 2395), (640, 2040)), ('thigh', 1, (640, 2030), (680, 1640)),
      ('back', 2, (742, 1620), (735, 900)), ('head', 3, (734, 850), (734, 500)), ('hair', 4, (734, 470), (717, 160)),
      ('upperL', 3, (549, 989), (452, 1305)), ('foreL', 6, (452, 1310), (383, 1600)), ('handL', 7, (381, 1607), (358, 1820)),
      ('upperR', 3, (940, 989), (1148, 1255)), ('foreR', 9, (1150, 1261), (930, 1240)), ('handR', 10, (912, 1238), (700, 1200)),
      ('thigh2', 2, (890, 1706), (938, 2080)), ('shin2', 12, (945, 2090), (1155, 1850)), ('foot2', 13, (1165, 1830), (1290, 1940))]
HEAP = [('body', -1, V(540, 870), V(520, 440)), ('legL', 0, V(425, 420), V(325, 630)), ('kneeL', 1, V(325, 640), V(292, 335)), ('shinL', 2, V(290, 330), V(205, 490)), ('footL', 3, V(196, 505), V(100, 680)),
        ('legR', 0, V(645, 420), V(800, 665)), ('kneeR', 5, V(805, 670), V(850, 370)), ('shinR', 6, V(855, 370), V(912, 590)), ('footR', 7, V(918, 605), V(1015, 690)),
        ('head', 0, V(400, 800), V(210, 835)), ('hair', 9, V(200, 790), V(70, 860)), ('arm', 0, V(560, 835), V(880, 835)), ('palm', 11, V(890, 830), V(1035, 825))]
FRONT = {'hair': 0, 'foot2': 0, 'shin2': 0, 'thigh2': 1, 'handL': 4, 'foreL': 4, 'upperL': 4, 'upperR': 4, 'foreR': 4, 'handR': 5}


def rig(layers, bones, reach, join=None):
    """layers: name -> (picture, which bones can be in it). join: where two layers are the same skin."""
    full = {k: np.array(Image.open(f'build/{p}.png'))[..., 3] > 20 for k, (p, _) in layers.items()}
    H, W = next(iter(full.values())).shape
    small = {k: v[:H // Q * Q, :W // Q * Q].reshape(H // Q, Q, W // Q, Q).any((1, 3)) for k, v in full.items()}
    h, w = H // Q, W // Q
    ids, n = {}, 0
    for k, m in small.items():
        ids[k] = np.full((h, w), -1)
        ids[k][m] = np.arange(n, n + m.sum())
        n += m.sum()
    I, J, X = [], [], []
    for m in ids.values():
        for p, q in ((m[1:], m[:-1]), (m[:, 1:], m[:, :-1])):
            ok = (p >= 0) & (q >= 0)
            I.append(p[ok]), J.append(q[ok]), X.append(np.ones(ok.sum()))
    if join:
        a, b, (x0, y0, x1, y1) = join
        p, q = ids[a][y0 // Q:y1 // Q, x0 // Q:x1 // Q], ids[b][y0 // Q:y1 // Q, x0 // Q:x1 // Q]
        ok = (p >= 0) & (q >= 0)
        I.append(p[ok]), J.append(q[ok]), X.append(np.full(ok.sum(), 50.))
    A = sp.coo_matrix((np.concatenate(X), (np.concatenate(I), np.concatenate(J))), (n, n)).tocsr()
    A = A + A.T
    G = A.copy()
    G.data[:] = np.where(G.data > 5, .01, 1.)
    near, owner = np.full(n, np.inf), np.zeros(n, int)
    for i, (name, _, s, e) in enumerate(bones):
        pts = (np.array(s) + (np.array(e) - s) * np.linspace(0, 1, 400)[:, None]) / Q
        for k, (_, has) in layers.items():
            if has is not None and name not in has:
                continue
            on = np.unique([ids[k][int(y), int(x)] for x, y in pts if 0 <= y < h and 0 <= x < w and ids[k][int(y), int(x)] >= 0])
            if len(on):
                d = dijkstra(G, indices=on, min_only=True)
                near, owner = np.where(d < near, d, near), np.where(d < near, i, owner)
    near = np.where(np.isfinite(near), near, 60)
    heat = .55 / np.maximum(near, 1.) ** 2
    lu = splu((sp.diags(np.asarray(A.sum(1)).ravel()) - A + sp.diags(heat)).tocsc())
    wts = np.clip(np.stack([lu.solve(heat * (owner == b)) for b in range(len(bones))], 1), 0, None)
    wts /= wts.sum(1, keepdims=True)
    for b, (name, *_) in enumerate(bones):
        if name in reach:                                    # these turn a long way, and mustn't drag what they're joined to
            t = np.clip((wts[:, b] - .1) / .35, 0, 1)
            wts[:, b] *= t * t * (3 - 2 * t)
    out = {}
    for k in ids:
        m = nd.binary_dilation(full[k], iterations=2)
        back = nd.distance_transform_edt(ids[k] < 0, return_distances=False, return_indices=True)
        at, xy, bi, bw, tri = {}, [], [], [], []

        def v(j, i):
            if (j, i) not in at:
                at[j, i] = len(xy)
                y, x = min(j * CELL // Q, h - 1), min(i * CELL // Q, w - 1)
                r = wts[ids[k][back[0][y, x], back[1][y, x]]]
                o = np.argsort(-r)[:4]
                xy.append((i * CELL, j * CELL)), bi.append([int(z) for z in o]), bw.append([float(z) for z in r[o] / r[o].sum()])
            return at[j, i]
        for j in range(H // CELL + 1):
            for i in range(W // CELL + 1):
                if m[j * CELL:(j + 1) * CELL + 1, i * CELL:(i + 1) * CELL + 1].any():
                    c = [v(j, i), v(j, i + 1), v(j + 1, i), v(j + 1, i + 1)]
                    tri.append((FRONT.get(bones[bi[c[0]][0]][0], 2), [c[0], c[1], c[2], c[1], c[3], c[2]]))
        tri.sort(key=lambda z: z[0])
        out[k] = {'xy': xy, 'b': bi, 'w': bw, 'tri': [z for _, q in tri for z in q]}
        print(k, len(xy), 'points')
    return {'nets': out, 'bones': bones}, ids, wts, (h, w)


ARM = ['foreR', 'handR']
rest = [b[0] for b in UP if b[0] != 'handR']
# the forearm's in both pictures between these: the same sleeve, joined there
u, ids, wts, (h, w) = rig({'up': ('up', rest), 'up-hand': ('up-hand', ARM)}, UP, ('upperL', 'upperR', 'foreR', 'thigh2'), ('up', 'up-hand', (1034, 1160, 1068, 1330)))
p, ids2, wts2, (h2, w2) = rig({'heap': ('heap', None)}, HEAP, ('footL', 'footR', 'shinL', 'shinR'))
json.dump({'up': u, 'heap': p}, open('build/rigs.json', 'w'))
import colorsys
pal = np.array([[255 * c for c in colorsys.hsv_to_rgb(i * .381 % 1, .75, .95)] for i in range(18)])
pic = np.full((max(h, h2), w * 2 + w2, 3), 255.)
for x, m, t in ((0, ids['up'], wts), (w, ids['up-hand'], wts), (2 * w, ids2['heap'], wts2)):
    q = pic[:m.shape[0], x:x + m.shape[1]]
    q[m >= 0] = t[m[m >= 0]] @ pal[:t.shape[1]]
Image.fromarray(pic.astype(np.uint8)).save('build/look-bones.png')
