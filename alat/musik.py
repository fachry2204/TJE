# Musik orisinal, dibuat dari kode: python3 alat/musik.py aset/suara/latar.ogg
# Musik pengeras suara halte: python3 alat/musik.py aset/suara/musik_halte.ogg halte
import subprocess, sys
import numpy as np
HALTE = sys.argv[2:] == ["halte"]
SR, BPM = 44100, 112 if HALTE else 84
ketuk = 60 / BPM
total = int(SR * ketuk * 32)
x = np.zeros((total + SR * 3, 2))
rng = np.random.default_rng(4)
hz = lambda n: 440 * 2 ** ((n - 69) / 12)
def taruh(t, s, vol, pan=0.0):
    i = int(t * ketuk * SR)
    x[i:i + len(s), 0] += s * vol * (1 - pan) ; x[i:i + len(s), 1] += s * vol * (1 + pan)
def petik(n, d=1.6):  # senar gitar, Karplus-Strong
    p = int(SR / hz(n)); b = rng.uniform(-1, 1, p); b = (b + np.roll(b, 1) + np.roll(b, 2)) / 3; o = np.empty(int(SR * d))
    for i in range(0, len(o), p):
        o[i:i + p] = b[:len(o) - i]; b = 0.996 * (b + np.roll(b, 1)) / 2
    return o * np.linspace(1, 0, len(o)) ** .5
def bas(n, d):
    t = np.arange(int(SR * d)) / SR; return (np.sin(2 * np.pi * hz(n) * t) + .25 * np.sin(4 * np.pi * hz(n) * t)) * np.exp(-2.2 * t) * np.minimum(t * 200, 1)
def desis(d, k):
    t = np.arange(int(SR * d)) / SR; n = rng.uniform(-1, 1, len(t)); return np.diff(n, prepend=0) * np.exp(-k * t)
def tendang():
    t = np.arange(int(SR * .25)) / SR; return np.sin(2 * np.pi * (48 * t + 5 * (1 - np.exp(-28 * t)))) * np.exp(-13 * t)
# G - Em7 - C - D, dua putaran dengan melodi berbeda
akor = [[43, 55, 59, 62, 67], [40, 52, 59, 62, 67], [36, 55, 60, 64, 67], [38, 57, 62, 66, 69]]
melodi = [[(0, 74), (1.5, 71), (2, 74), (3, 76)], [(0, 79), (1.5, 76), (3, 74)], [(.5, 72), (1.5, 74), (2, 76), (3.5, 74)], [(0, 74), (2, 69), (3, 71)]]
if HALTE:  # C - Am7 - F - G, lebih riang, melodi dari awal
    akor = [[36, 55, 60, 64, 67], [33, 55, 60, 64, 69], [41, 57, 60, 65, 69], [43, 55, 59, 62, 67]]
    melodi = [[(0, 76), (1, 79), (1.5, 76), (2.5, 72), (3, 74)], [(0, 72), (1.5, 76), (2, 81), (3, 79)], [(0, 77), (.5, 76), (1.5, 72), (2.5, 69), (3, 72)], [(0, 74), (1, 71), (2, 74), (3, 79), (3.5, 77)]]
for b in range(8):
    a = akor[b % 4]
    taruh(b * 4, bas(a[0], 1.4), .30); taruh(b * 4 + 2.5, bas(a[0], .8), .22)
    for i, k in enumerate([1, 3, 2, 4, 1, 3, 2, 3]): taruh(b * 4 + i * .5 + (.03 if i % 2 else 0), petik(a[k]), .20 if i % 4 else .27, -.3)
    if b >= 4 or HALTE:
        for t, n in melodi[b % 4]: taruh(b * 4 + t, petik(n, 1.9), .30, .3)
    for q in range(4):
        taruh(b * 4 + q + .5, desis(.05, 90), .05, .4); taruh(b * 4 + q, desis(.03, 140), .03, .4)
    for q in (0, 2.5): taruh(b * 4 + q, tendang(), .30)
    for q in (1, 3): taruh(b * 4 + q, desis(.12, 38), .08, .1)
x[:len(x) - total] += x[total:]; x = x[:total]  # ekor suara disambung ke awal supaya putarannya mulus
x = np.tanh(x / np.abs(x).max() * 1.3) * .75
subprocess.run(['ffmpeg', '-y', '-loglevel', 'error', '-f', 'f32le', '-ar', str(SR), '-ac', '2', '-i', '-', '-c:a', 'libvorbis', '-q:a', '3', sys.argv[1]], input=x.astype('<f4').tobytes(), check=True)
