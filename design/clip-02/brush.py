"""The brush from clip-01/cut.py, for any picture: masks, strokes, and painting through them."""
import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage as nd

INK = np.array([12, 10, 12], np.float32)
rng = np.random.default_rng(11)


def load(path):
    a = np.array(Image.open(path).convert('RGBA')).astype(np.float32)
    a[..., 3][a[..., 3] <= 12] = 0
    return a


def save(a, path):
    Image.fromarray(np.clip(a, 0, 255).astype(np.uint8)).save(path)


def curve(pts, step=.8):
    p = np.array(pts, np.float64)
    p = np.vstack([2 * p[0] - p[1], p, 2 * p[-1] - p[-2]])
    out = []
    for i in range(1, len(p) - 2):
        t = np.linspace(0, 1, max(2, int(np.hypot(*(p[i + 1] - p[i])) / step)), endpoint=False)[:, None]
        a, b, c, d = p[i - 1:i + 3]
        out.append(.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t ** 2 + (3 * b - a - 3 * c + d) * t ** 3))
    return np.vstack(out + [p[-2:-1]])


def poly(shape, pts, soft=0):
    h, w = shape[:2]
    im = Image.new('L', (w * 2, h * 2))
    ImageDraw.Draw(im).polygon([(x * 2, y * 2) for x, y in pts], fill=255)
    a = np.array(im.resize((w, h), Image.BOX)).astype(np.float32) / 255
    return nd.gaussian_filter(a, soft) if soft else a


def stroke(shape, pts, wide, taper=(.35, .35), wob=.09):
    h, w = shape[:2]
    c = curve(pts)
    r = np.interp(np.linspace(0, 1, len(c)), [0, .12, .5, .88, 1], [taper[0], .85, 1, .85, taper[1]])
    j = nd.gaussian_filter1d(rng.normal(size=len(c)), 9, mode='nearest')
    r = r * np.clip(1 + wob * j / max(j.std(), 1e-6), .6, 1.4) * wide / 2
    s, m, full = 4, int(wide + 4), np.zeros((h, w), np.float32)
    x0, y0 = [max(0, int(v) - m) for v in c.min(0)]
    x1, y1 = min(w, int(c[:, 0].max()) + m), min(h, int(c[:, 1].max()) + m)
    im = Image.new('L', ((x1 - x0) * s, (y1 - y0) * s))
    d = ImageDraw.Draw(im)
    for (x, y), q in zip(c, r):
        d.ellipse([(x - x0 - q) * s, (y - y0 - q) * s, (x - x0 + q) * s, (y - y0 + q) * s], fill=255)
    full[y0:y1, x0:x1] = np.array(im.resize((x1 - x0, y1 - y0), Image.BOX)).astype(np.float32) / 255
    return full


def lay(a, mask, rgb):
    m, al = mask[..., None], a[..., 3:] / 255
    out = m + al * (1 - m)
    a[..., :3] = np.where(out > 1e-4, (np.asarray(rgb, np.float32) * m + a[..., :3] * al * (1 - m)) / np.maximum(out, 1e-4), a[..., :3])
    a[..., 3:] = out * 255


def ink(a, pts, wide, **k): lay(a, stroke(a.shape, pts, wide, **k), INK)


def cloth(a, box, blur=8):
    """The grain of a clean patch over a whole picture, round its own colour."""
    x0, y0, x1, y1 = box
    p = a[y0:y1, x0:x1, :3]
    g = np.clip(p - nd.gaussian_filter(p, (blur, blur, 0), mode='reflect'), -14, 14)
    t = np.pad(g, ((0, g.shape[0]), (0, g.shape[1]), (0, 0)), mode='symmetric')
    h, w = a.shape[:2]
    return np.median(p, (0, 1)) + np.tile(t, (h // t.shape[0] + 1, w // t.shape[1] + 1, 1))[:h, :w]


def look(a, box, k=2, bg=(200, 220, 240)):
    c = Image.new('RGBA', (a.shape[1], a.shape[0]), bg + (255,))
    c.alpha_composite(Image.fromarray(np.clip(a, 0, 255).astype(np.uint8)))
    return c.convert('RGB').crop(box).resize((int((box[2] - box[0]) * k), int((box[3] - box[1]) * k)), 3)
