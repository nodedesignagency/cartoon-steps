"""Draws every sound, and checks what can be checked without ears: length, loudness, clipping, clicks, silence. python3 tools/sound/look.py"""
import glob
import wave
import numpy as np
from PIL import Image, ImageDraw
from scipy import signal
names = sorted(glob.glob('CoughUp/Resources/*.wav'))
W, H, C = 300, 150, 6
pic = Image.new('RGB', (W * C, H * -(-len(names) // C)), 'white')
d, bad = ImageDraw.Draw(pic), 0
for i, n in enumerate(names):
    with wave.open(n) as f:
        R, x = f.getframerate(), np.frombuffer(f.readframes(f.getnframes()), '<i2') / 32768
    f, t, s = signal.spectrogram(x, R, nperseg=512, noverlap=448)
    power, peak = s.sum(1), np.abs(x).max()
    mid = f[np.searchsorted(np.cumsum(power), power.sum() / 2)]
    said = []
    if peak > .97: said.append('clips')
    if abs(x[0]) > .02 or abs(x[-1]) > .02: said.append('clicks at an end')
    if np.argmax(np.abs(x) > peak * .25) / R > .12 and 'fall' not in n: said.append('starts late')
    if np.isnan(x).any() or peak < .1: said.append('is silent')
    bad += len(said)
    X, Y = i % C * W, i // C * H
    img = np.clip((10 * np.log10(s + 1e-12) + 95) / 60, 0, 1)[:160][::-1]
    pic.paste(Image.fromarray((255 - img * 235).astype(np.uint8)).resize((W - 10, 84)).convert('RGB'), (X + 5, Y + 20))
    w = np.array_split(x, W - 10)
    for k, c in enumerate(w):
        if len(c): d.line([(X + 5 + k, Y + 126 - c.max() * 20), (X + 5 + k, Y + 126 - c.min() * 20)], fill=(200, 40, 40))
    d.text((X + 6, Y + 5), f"{n.split('/')[-1][:-4]}  {len(x) / R:.2f}s  {mid:.0f}Hz  {peak:.2f} {' '.join(said)}", fill='black')
pic.save('build/sounds.png')
print(len(names), 'sounds,', bad, 'wrong,', sum(len(open(n, 'rb').read()) for n in names) // 1024, 'KB')
