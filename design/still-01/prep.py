"""Cuts art/josh.png into its loose pieces, bends him for the shake, and makes the ground.
   python3 prep.py   (needs numpy, scipy, pillow). Everything goes in build/."""
import os
import numpy as np
from PIL import Image
from scipy import ndimage as nd

D = os.path.dirname(os.path.abspath(__file__)) + '/'
B = D + 'build/'
os.makedirs(B, exist_ok=True)

im = np.array(Image.open(D + 'art/josh.png')).astype(np.float32)
im[..., 3][im[..., 3] <= 12] = 0                       # stray specks round the drawing
lab, n = nd.label(im[..., 3] > 0, structure=np.ones((3, 3)))
size = nd.sum(im[..., 3] > 0, lab, range(1, n + 1))
box = nd.find_objects(lab)


def save(a, name):
    Image.fromarray(np.clip(a, 0, 255).astype(np.uint8)).save(B + name)


order = np.argsort(-size)
for i, name in zip(order[:4], ['josh', 'ticket', 'coin-a', 'coin-b']):
    a = im.copy()
    a[lab != i + 1] = 0
    if name == 'josh':
        josh = a
        save(a, 'josh.png')
    else:
        s = box[i]
        save(a[max(0, s[0].start - 6):s[0].stop + 6, max(0, s[1].start - 6):s[1].stop + 6], name + '.png')

top = np.where(josh[0, :, 3] > 128)[0]
print('sleeve at the top edge:', top.min(), top.max(), 'of', josh.shape[1])


def bend(amount, name, pad=700, start=430):
    """Slack body: the further from the fist, the later it follows. `amount` is how far the fingertips trail."""
    a = np.pad(josh, ((0, 0), (pad, pad), (0, 0)))
    a[..., :3] *= a[..., 3:] / 255                     # premultiplied, or the edges go dark
    h, w = a.shape[:2]
    y = np.arange(h)
    t = np.clip((y - start) / (h - start), 0, 1)
    out = np.zeros_like(a)
    for r in y:
        x = np.arange(w) - amount * t[r] ** 2
        for c in range(4):
            out[r, :, c] = np.interp(x, np.arange(w), a[r, :, c], left=0, right=0)
    out[..., :3] /= np.maximum(out[..., 3:], 1) / 255
    save(out, name)


bend(-330, 'josh-swing.png')
bend(-60, 'josh-rest.png')

# the ground: flat colour, a rough ink edge, paper grain
rng = np.random.default_rng(4)
W, H = 1179, 540


def noise(size, seed):
    r = np.random.default_rng(seed).normal(size=(H, W))
    g = nd.gaussian_filter(r, size)
    return g / g.std()


def ground(rgb, line, name):
    x = np.arange(W)
    wob = nd.gaussian_filter1d(np.random.default_rng(9).normal(size=W), 60)
    wob = wob / wob.std() * 3.2
    thick = nd.gaussian_filter1d(np.random.default_rng(2).normal(size=W), 26)
    thick = 6 + thick / thick.std() * 1.7
    yy = np.arange(H)[:, None]
    edge = 26 + wob[None]
    a = np.zeros((H, W, 4), np.float32)
    g = noise(.7, 1) * 5.5 + noise(2.2, 2) * 2.5 + noise(40, 3) * 2
    a[..., :3] = np.array(rgb, np.float32) + g[..., None]
    a[..., 3] = np.clip(yy - edge + .5, 0, 1) * 255
    ink = np.clip(thick[None] / 2 - np.abs(yy - edge) + .5, 0, 1)
    dry = np.clip((noise(1.1, 7) + 1.9) * 2, 0, 1)      # the brush runs dry in places
    ink = ink * dry
    a[..., :3] = a[..., :3] * (1 - ink[..., None]) + np.array(line) * ink[..., None]
    a[..., 3] = np.maximum(a[..., 3], ink * 255)
    save(a, name)


for name, rgb in {'pink': (244, 170, 186), 'blue': (122, 170, 214), 'tomato': (232, 98, 66), 'ink': (44, 52, 96), 'yellow': (247, 203, 84)}.items():
    ground(rgb, (20, 18, 22), f'ground-{name}.png')
