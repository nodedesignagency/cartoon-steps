"""Makes every sound in the app out of sine waves and noise. python3 tools/sound/make.py
   Then tools/sound/look.py draws them, since a cloud session can't listen."""
import wave
import numpy as np
from scipy import signal

R, OUT = 44100, 'CoughUp/Resources/'
rng = np.random.default_rng(3)
T = lambda s: np.arange(int(s * R)) / R
noise = lambda s: rng.normal(size=int(s * R))
fade = lambda n, a, r: np.interp(np.arange(n) / R, [0, a, max(a, n / R - r), n / R], [0, 1, 1, 0])


def band(x, lo, hi, order=2):
    return signal.sosfilt(signal.butter(order, [lo, min(hi, R * .45)], 'band', fs=R, output='sos'), x)


def low(x, hz): return signal.sosfilt(signal.butter(2, hz, 'low', fs=R, output='sos'), x)


def tone(hz):
    """A sine whose pitch can move."""
    return np.sin(2 * np.pi * np.cumsum(hz) / R)


def mix(*parts):
    """(when, sound) laid over each other."""
    n = max(int(t * R) + len(x) for t, x in parts)
    out = np.zeros(n)
    for t, x in parts:
        i = int(t * R)
        out[i:i + len(x)] += x
    return out


def room(x, wet=.10, long=.16):
    """A small dry room, so they all happen in the same place."""
    ir = noise(long) * np.exp(-T(long) * 34)
    ir = band(ir, 300, 6000) / np.sqrt((ir ** 2).sum())
    y = np.concatenate([x, np.zeros(len(ir))])
    echo = signal.fftconvolve(x, ir)
    y[:len(echo)] += wet * echo
    return y


def ring(parts, long, bright=1.):
    """Struck metal: (pitch, how loud, how fast it dies)."""
    t = T(long)
    x = sum(a * np.sin(2 * np.pi * f * t + rng.uniform(0, 6)) * np.exp(-t * d) for f, a, d in parts)
    return x + bright * .25 * band(noise(long), 5000, 14000) * np.exp(-t * 260)


def thump(hi, lo, long, die):
    t = T(long)
    return tone(lo + (hi - lo) * np.exp(-t * 34)) * np.exp(-t * die)


def save(name, x, peak, drive=1.25):
    """More drive is more middle: a phone's speaker can't play a deep thud, but it can play what the thud does to it."""
    x = x * fade(len(x), .001, .012)
    x = np.tanh(x / np.abs(x).max() * drive) / np.tanh(drive) * peak
    with wave.open(f'{OUT}{name}.wav', 'wb') as f:
        f.setparams((1, 2, R, 0, 'NONE', ''))
        f.writeframes((x * 32767).astype('<i2').tobytes())


# --- him, whistling: one note a file, and the engine plays the tune
for i, hz in enumerate((1174.7, 1318.5, 1480., 1760., 1975.5)):
    t = T(.34)
    bend = hz * (1 - .055 * np.exp(-t * 30)) * (1 + .007 * np.sin(2 * np.pi * 5.6 * t) * np.clip(t / .12, 0, 1))
    env = np.interp(t, [0, .03, .22, .34], [0, 1, .8, 0])
    breath = band(noise(.34), hz * .8, hz * 1.6) * .10 + band(noise(.34), 3000, 9000) * .015
    save(f'whistle-{i}', room((tone(bend) + .05 * tone(bend * 2) + breath) * env, .16), .5, .25)

# --- the app
t = T(.07)
save('tap', tone(880 * np.exp(-t * 9)) * np.exp(-t * 70) + .3 * band(noise(.07), 1500, 5000) * np.exp(-t * 190), .5)
t = T(.11)
save('done', tone(300 + 330 * t / .11) * np.exp(-t * 34) + .2 * band(noise(.11), 1200, 4000) * np.exp(-t * 170), .55)
bell = lambda hz, long=.75, die=6: ring([(hz, 1, die), (hz * 2.0, .35, die * 1.7), (hz * 2.76, .22, die * 2.4), (hz * 5.4, .10, die * 4)], long)
save('paid', room(mix((0, bell(1568, .5, 9) * .8), (.075, bell(2093, .6, 8)))), .42)
clack = band(noise(.05), 900, 5000) * np.exp(-T(.05) * 90)
save('paid-all', room(mix((0, clack), (.05, clack * .7), (.10, bell(2093)), (.105, bell(2637) * .8), (.22, bell(3136, .8, 5) * .6))), .55)

# --- down he comes, and the arm catches him
t = T(.5)
wind = band(noise(.5), 350, 2600) * np.interp(t, [0, .42, .5], [.05, 1, 0]) ** 1.6
save('fall', tone(1500 * np.exp(-t * 2.5) * (1 + .012 * np.sin(2 * np.pi * 7 * t))) * np.interp(t, [0, .05, .42, .5], [0, .55, .5, 0]) + .5 * wind, .4)
t = T(.6)
wobble = 150 * (1 + .45 * np.exp(-t * 7) * np.sin(2 * np.pi * 15 * t))
spring = (tone(wobble) + .45 * tone(wobble * 2.01) + .2 * tone(wobble * 3.02)) * np.exp(-t * 7)
save('caught', room(mix((0, thump(170, 58, .3, 15) * 1.2), (0, low(noise(.08), 900) * np.exp(-T(.08) * 50) * 1.2), (.015, spring * .7))), .8, 2.4)
save('let-go', mix((0, band(noise(.06), 800, 6000) * np.exp(-T(.06) * 90) * .8), (.03, tone(950 * np.exp(-T(.27) * 4.6)) * fade(int(.27 * R), .02, .05) * .6)), .45)

# --- shaking: cloth, with change in it
coin = lambda f, long=.3, die=20: ring([(f, 1, die), (f * 1.013, .7, die * 1.1), (f * 1.52, .6, die * 1.4), (f * 2.31, .4, die * 2), (f * 3.05, .2, die * 3)], long, .6)
for i in range(3):
    c = band(noise(.13), 700 + 150 * i, 4200) * np.interp(T(.13), [0, .03, .13], [.2, 1, 0]) ** 1.5
    jingle = mix(*[(rng.uniform(.01, .08), coin(rng.uniform(3600, 5400), .12, 55) * rng.uniform(.05, .13)) for _ in range(4)])
    save(f'shake-{i}', mix((0, c), (0, jingle)), .34)
t = T(.09)
save('out', tone(260 + 900 * (t / .09) ** 1.6) * np.exp(-t * 26) * fade(len(t), .004, .02), .5)

# --- what lands
flick = band(noise(.05), 1800, 9000) * np.exp(-T(.05) * 85)
save('ticket', mix((0, flick), (.055, flick * .5), (.0, low(noise(.05), 500) * np.exp(-T(.05) * 60) * .5)), .4)
t = T(.26)
gurgle = np.clip(low(noise(.26), 60), 0, None)
wet = band(noise(.26), 250, 1900) * (.35 + 2.2 * gurgle / gurgle.max()) * np.exp(-t * 15)
save('pizza', room(mix((0, thump(190, 70, .16, 24)), (0, wet * 1.5), (.05, band(noise(.1), 900, 3500) * np.exp(-T(.1) * 38) * .35)), .07), .7, 2)
horn = lambda: low(np.sign(tone(np.full(int(.085 * R), 622.))) + np.sign(tone(np.full(int(.085 * R), 784.))), 2600) * fade(int(.085 * R), .004, .012)
body = ring([(310, 1, 26), (523, .8, 30), (847, .6, 36), (1490, .4, 48), (2380, .25, 60)], .25, 1.6)
save('taxi', room(mix((0, thump(150, 62, .2, 20)), (0, body * .7), (.17, body * .3), (.30, horn() * .22), (.41, horn() * .22))), .7)
for i, f in enumerate((4186, 4700, 5270, 3730)):
    save(f'coin-{i}', room(mix((0, coin(f)), (.085, coin(f * 1.01, .22, 30) * .4), (.14, coin(f * .99, .16, 40) * .2)), .06), .28)

# --- the ending
t = T(.42)
heap = mix((0, thump(120, 40, .42, 9) * 1.5), (0, band(noise(.2), 160, 1500) * np.exp(-T(.2) * 20) * 2.2), (.07, thump(105, 48, .22, 18) * .7), (.13, thump(130, 60, .16, 26) * .45),
           *[(.05 + rng.uniform(0, .5), coin(rng.uniform(3500, 5600), .26, 24) * rng.uniform(.04, .11)) for _ in range(11)])
save('crash', room(heap, .14, .22), .95, 2.6)
t = T(.42)
up = 190 + 420 * (1 - np.exp(-t * 9))
up = up * (1 + .22 * np.exp(-t * 6) * np.sin(2 * np.pi * 19 * t))
save('up', room((tone(up) + .4 * tone(up * 2.01)) * np.exp(-t * 8) * fade(len(t), .004, .05)), .5)
for i in range(2):
    s = band(noise(.17), 1700 + 500 * i, 6500) * np.interp(T(.17), [0, .05, .17], [0, 1, 0]) ** 1.4
    save(f'brush-{i}', s, .24)
for i, hz in enumerate((150, 172)):
    sq = T(.09)
    squeak = tone(700 + 500 * sq / .09 + 90 * i) * np.interp(sq, [0, .02, .09], [0, 1, 0]) * .16
    save(f'hop-{i}', room(mix((0, thump(hz * 1.4, hz * .45, .15, 25)), (0, low(noise(.04), 1200) * np.exp(-T(.04) * 90) * .6), (.03, squeak)), .08), .6, 2.2)
