"""Membuat aset/pbr/noda.jpg: debu, bekas air mengalir, dan bercak, tersambung di semua tepi. Dikalikan ke semua permukaan."""
import numpy as np
from PIL import Image
N = 1024
r = np.random.default_rng(4)
fx, fy = np.meshgrid(np.fft.fftfreq(N) * N, np.fft.fftfreq(N) * N)

def bising(skala_x, skala_y, pangkat):
    f = np.sqrt((fx * skala_x) ** 2 + (fy * skala_y) ** 2) + 1
    g = np.fft.ifft2(np.fft.fft2(r.normal(size=(N, N))) / f ** pangkat).real
    return (g - g.mean()) / g.std()

awan = bising(1, 1, 1.5)      # bercak besar
alir = bising(0.25, 5, 1.5)   # garis tegak bekas air hujan
butir = bising(1, 1, 0.6)
t = 0.87 + 0.055 * awan - 0.075 * np.clip(alir - 0.35, 0, 2.2) * np.clip(0.6 + 0.4 * awan, 0, 1.4) + 0.018 * butir
t = np.clip(t, 0.45, 1)
gelap = (1 - t)[..., None]
warna = t[..., None] - gelap * np.array([0.0, 0.10, 0.26])  # kotorannya kecokelatan
Image.fromarray((np.clip(warna, 0, 1) * 255).astype('uint8')).save('aset/pbr/noda.jpg', quality=88)
