"""Semua efek suara dibuat dari hitungan, tanpa rekaman orang lain: python3 alat/suara.py aset/suara
Suara berulang dihitung melingkar (FFT), jadi sambungannya tidak terdengar."""
import subprocess, sys
import numpy as np

SR = 32000
rng = np.random.default_rng(7)
TAU = 2 * np.pi


def simpan(nama, x, puncak=.8):
    x = np.asarray(x); x = x / np.abs(x).max() * puncak
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-f", "f32le", "-ar", str(SR), "-ac", str(1 if x.ndim == 1 else 2), "-i", "-", "-c:a", "libvorbis", "-q:a", "3", "%s/%s.ogg" % (sys.argv[1], nama)], input=x.astype("<f4").tobytes(), check=True)
    print("JADI", nama, round(len(x) / SR, 1), "detik")


def saring(x, kurva):
    """kurva(f) = penguatan tiap frekuensi; melingkar."""
    return np.fft.irfft(np.fft.rfft(x) * kurva(np.fft.rfftfreq(len(x), 1 / SR)), len(x))


pita = lambda a, b, t=.35: lambda f: 1 / (1 + (a / np.maximum(f, 1)) ** (2 / t)) / (1 + (f / b) ** (2 / t))
derau = lambda n, a, b: (lambda y: y / y.std())(saring(rng.normal(size=n), pita(a, b)))
ayun = lambda n, k: sum(np.sin(TAU * (i * np.arange(n) / n + rng.random())) / i ** .5 for i in range(1, k + 1)) / k ** .5


def gema(x, detik, kuat):
    n = int(SR * detik); r = rng.normal(size=n) * np.exp(-np.arange(n) / n * 6); r = saring(r, pita(200, 3500))
    m = len(x) + n; y = np.fft.irfft(np.fft.rfft(x, m) * np.fft.rfft(r / np.sqrt((r ** 2).sum()), m), m); y[:len(x)] = x + y[:len(x)] * kuat; y[len(x):] *= kuat; return y


def mesin(detik, letup, pola, gaung, desir, kasar=.06):
    """`letup` = ledakan per detik; `gaung` = [(frekuensi, redam, kuat)] knalpot dan blok mesin."""
    n = int(SR * detik); x = np.zeros(n); jml = round(letup * detik)
    for i in range(jml):
        p = int((i + rng.normal() * kasar * .25) * n / jml) % n; x[p] += pola[i % len(pola)] * (1 + rng.normal() * kasar)
    t = np.arange(int(SR * .25)) / SR
    h = sum(k * np.sin(TAU * f * t) * np.exp(-t * r) for f, r, k in gaung) + .5 * rng.normal(size=len(t)) * np.exp(-t * 160)
    y = np.fft.irfft(np.fft.rfft(x) * np.fft.rfft(np.pad(h, (0, n - len(h)))), n); y = np.tanh(y / y.std() * .8)
    selubung = np.fft.irfft(np.fft.rfft(np.abs(x)) * np.fft.rfft(np.pad(np.exp(-t * 90), (0, n - len(t)))), n); selubung /= selubung.max()
    return y + sum(k * derau(n, a, b) * (selubung if ikut else 1) for a, b, k, ikut in desir)


def klakson(nada, detik, ketuk=((0, 1),), serak=9):
    n = int(SR * detik); t = np.arange(n) / SR; x = np.zeros(n)
    for f in nada:
        g = f * (1 + .004 * np.sin(TAU * 7 * t)); fase = np.cumsum(g) * TAU / SR
        x += sum(np.sin(k * fase) * np.exp(-((k * f - 2300) / 1500) ** 2) * 1.0 + np.sin(k * fase) * .5 / k for k in range(1, serak + 1))
    s = np.zeros(n)
    for a, b in ketuk: s = np.maximum(s, np.clip((t - a * detik) * 90, 0, 1) * np.clip((b * detik - t) * 45, 0, 1))
    return gema(x * s, .5, .25)


# ---- suara orang: bunyi mirip bicara tanpa kata, dari pita suara dan rongga mulut hitungan ----
VOKAL = {"a": (780, 1300, 2600), "i": (300, 2250, 3000), "u": (330, 850, 2400), "e": (520, 1850, 2600), "o": (500, 950, 2500)}


def ucap(detik, nada, rongga, cepat=5.6):
    n = int(SR * detik); t = np.arange(n) / SR; F = np.zeros((n, 3)); keras = np.zeros(n); desis = np.zeros(n); p, dulu = .04, np.array(VOKAL["a"], float)
    while p < detik - .22:
        d = 1 / cepat * rng.uniform(.75, 1.35); a, b = int(p * SR), int((p + d) * SR); u = np.linspace(0, 1, b - a); ini = np.array(VOKAL[rng.choice(list("aaaiueo"))], float)
        F[a:b] = dulu + (ini - dulu) * np.clip(u * 3, 0, 1)[:, None]; keras[a:b] = np.clip(u * 7, 0, 1) * np.clip((1 - u) * 5, 0, 1) ** .7 * rng.uniform(.65, 1)
        jenis = rng.integers(4)
        if jenis == 0: m = int(.05 * SR); desis[max(a - m, 0):a] += np.hanning(m)[-min(m, a):] * .16  # s
        elif jenis == 1: m = int(.014 * SR); desis[a:a + m] += np.linspace(1, 0, m) * .3  # t, k
        elif jenis == 2: keras[a:b] = np.maximum(keras[a:b], .35 * (u < .3))  # m, n
        dulu = ini; p += d + (rng.uniform(.12, .3) if rng.random() < .13 else 0)
    kosong = F[:, 0] == 0; F[kosong] = VOKAL["a"]; F = F * rongga
    f0 = nada * (1.12 - .2 * t / detik) * (1 + .07 * np.interp(t, np.arange(0, detik + .3, .28), rng.normal(size=len(np.arange(0, detik + .3, .28)))) + .01 * np.sin(TAU * 5.3 * t))
    fase = TAU * np.cumsum(f0) / SR; x = np.zeros(n)
    for k in range(1, int(4200 / nada)):
        f = k * f0; x += np.sin(k * fase) * sum(g / (1 + ((f - F[:, i]) / w) ** 2) for i, (g, w) in enumerate(((1, 80), (.6, 110), (.3, 170)))) / k ** .45
    halus = np.hanning(int(.018 * SR)); keras = np.convolve(keras, halus / halus.sum(), "same")
    return x * keras + derau(n, 2500, 7500) * desis * x.std() * 3 + derau(n, 600, 3500) * keras * x.std() * .05


def lebar(x, kanan):  # mono ke stereo
    return np.stack([x * np.sqrt(1 - kanan), x * np.sqrt(kanan)], 1)


simpan("motor", mesin(2, 42, [1], [(95, 38, 1), (190, 55, .7), (410, 90, .5), (820, 140, .3)], [(300, 2600, .3, 1), (900, 4200, .1, 0)], .1))
simpan("mobil", mesin(3, 64, [1, .9, 1.04, .94], [(64, 26, 1), (128, 40, .5), (240, 70, .22)], [(250, 1100, .55, 0), (1200, 3600, .07, 0)], .03))
simpan("bus", mesin(3, 50, [1, .86, 1.05, .9, 1, .93], [(50, 18, 1), (100, 34, .8), (210, 60, .5), (520, 90, .3)], [(900, 4500, .5, 1), (200, 900, .35, 0)], .08))
n = SR * 3; t = np.arange(n) / SR
simpan("bus_listrik", sum(k * np.sin(TAU * f * t + .8 * np.sin(TAU * 2 * t / 3)) for f, k in ((310, .5), (620, .35), (930, .2), (1860, .09))) + .9 * derau(n, 180, 1000) + .12 * derau(n, 1500, 5000))
simpan("klakson_motor", klakson([415], .55, ((0, .3), (.45, .95))))
simpan("klakson_mobil", klakson([420, 512], .75))
simpan("klakson_bus", klakson([233, 294, 349], 1.2, serak=14))

n = SR * 14
simpan("angin", np.stack([derau(n, 90, 420) * (1.1 + ayun(n, 7) * .55).clip(.15) + derau(n, 500, 1600) * (.35 + ayun(n, 9) * .3).clip(0) * .5 for _ in "ab"], 1))
x = np.stack([derau(n, 900, 9000) * .5 + derau(n, 250, 900) * .3 for _ in "ab"], 1); t = np.arange(int(.03 * SR)) / SR
for _ in range(5200):  # butir hujan jatuh di aspal dan seng
    f = rng.uniform(900, 5200); s = np.sin(TAU * f * t * (1 + t * 6)) * np.exp(-t * rng.uniform(180, 700)) * rng.exponential(.55); k = rng.random(); np.add.at(x, (np.arange(len(s)) + rng.integers(n)) % n, lebar(s, k))
simpan("hujan", x)

n = SR * 16; x = np.zeros((n, 2))
def kicau(f1, f2, d, lengkung=0, getar=0):
    t = np.arange(int(SR * d)) / SR / d; f = f1 + (f2 - f1) * t + lengkung * np.sin(np.pi * t) + getar * np.sin(TAU * 28 * d * t); fase = np.cumsum(f) * TAU / SR
    return (np.sin(fase) + .12 * np.sin(2 * fase)) * np.sin(np.pi * t) ** .7
for _ in range(15):  # gereja: cuit pendek beruntun; kutilang: siulan naik turun
    mulai, k, keras = rng.random() * 16, rng.random(), rng.uniform(.15, .8); kut = rng.random() < .35; pola = [(rng.uniform(1900, 3300), rng.uniform(1900, 3300), rng.uniform(.09, .2), rng.uniform(-400, 500), 60) for _ in range(rng.integers(3, 6))] if kut else [(rng.uniform(4200, 5400), rng.uniform(3200, 4300), .055, 600, 0)] * rng.integers(2, 8)
    for q in pola:
        s = gema(kicau(*q), .5, .22) * keras; np.add.at(x, (np.arange(len(s)) + int(mulai * SR)) % n, lebar(s, k)); mulai += q[2] + (rng.uniform(.03, .09) if kut else rng.uniform(.09, .2))
simpan("burung", x)

n = SR * 12; x = np.zeros((n, 2))
for i in range(16):
    pria = i % 2; nada = rng.uniform(98, 145) if pria else rng.uniform(180, 245)
    for _ in range(3):
        s = gema(ucap(rng.uniform(1.4, 3), nada, 1 if pria else 1.17), .4, .5); np.add.at(x, (np.arange(len(s)) + rng.integers(n)) % n, lebar(s / s.std() * rng.uniform(.3, 1), rng.uniform(.15, .85)))
simpan("ramai", np.stack([saring(x[:, i], pita(150, 2600)) for i in (0, 1)], 1))
for i in range(3):
    simpan("bicara_pria%d" % (i + 1), gema(ucap(1.5, 122, 1, 6), .25, .12)); simpan("bicara_wanita%d" % (i + 1), gema(ucap(1.5, 212, 1.17, 6.2), .25, .12))
