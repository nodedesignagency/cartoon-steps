"""Puts the demo's sounds under previews/demo.mp4, where the engine says they happen. What plays when is in Noise.swift: change both."""
import json
import os
import re
import subprocess
import wave
import numpy as np

R, tune, turn = 44100, [0, 2, 3, 2, 4, 3, 2, 1], {}
takes = {'shake': 3, 'coin': 4, 'brush': 2, 'hop': 2}
plays = {'tap': [('tap', 1)], 'lend': [('tap', 1)], 'done': [('done', 1)], 'fall': [('fall', 1)], 'caught': [('caught', 1)], 'grab': [('shake', .6)], 'tick': [('shake', 1)],
         'out': [('out', 1)], 'land(ticket)': [('ticket', 1), ('paid', 1)], 'land(pizza)': [('pizza', 1), ('paid', 1)], 'land(taxi)': [('taxi', 1), ('paid-all', 1)],
         'coin': [('coin', .7)], 'letGo': [('let-go', 1)], 'crash': [('crash', 1)], 'up': [('up', 1)], 'brush': [('brush', 1)], 'hop': [('hop', 1)]}


def sound(name):
    with wave.open(f'CoughUp/Resources/{name}.wav') as f:
        return np.frombuffer(f.readframes(f.getnframes()), '<i2') / 32768


long = float(subprocess.check_output(['ffprobe', '-v', 'error', '-show_entries', 'format=duration', '-of', 'csv=p=0', 'previews/demo.mp4']))
track, count = np.zeros(int(long * R) + R), 0
for beat in json.load(open('build/sounds.json')):
    note = re.match(r'whistle\((\d+)\)', beat['name'])
    for name, loud in [(f"whistle-{tune[int(note[1]) % 8]}", .55)] if note else plays[beat['name']]:
        if name in takes:
            turn[name], name = turn.get(name, 0) + 1, f"{name}-{turn.get(name, 0) % takes[name]}"
        x, i = sound(name) * loud, int(beat['time'] * R)
        x = x[:max(0, len(track) - i)]
        track[i:i + len(x)] += x
        count += 1
track = np.tanh(track[:int(long * R)] * .9)
with wave.open('build/track.wav', 'wb') as f:
    f.setparams((1, 2, R, 0, 'NONE', ''))
    f.writeframes((track * 32767 * .95).astype('<i2').tobytes())
subprocess.check_call(['ffmpeg', '-v', 'error', '-y', '-i', 'previews/demo.mp4', '-i', 'build/track.wav', '-map', '0:v', '-map', '1:a', '-c:v', 'copy', '-c:a', 'aac', '-b:a', '160k', '-movflags', '+faststart', 'build/demo.mp4'])
os.replace('build/demo.mp4', 'previews/demo.mp4')
print(count, 'sounds, loudest', round(float(np.abs(track).max()), 2))
