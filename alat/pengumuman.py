"""Pengumuman pengeras suara halte dari data/rute.json. Butuh: pip install supertonic, dan ffmpeg.
Jalankan: python alat/pengumuman.py aset/suara"""
import json, os, subprocess, sys, tempfile
import numpy as np, soundfile as sf

SR = 44100
t = np.arange(int(SR * 1.5)) / SR
bel = sum(np.where(t > m, np.sin(2 * np.pi * f * (t - m)) * np.exp(-(t - m) * 4), 0) for f, m in ((784, 0), (659, .35), (523, .7))) * .22
with tempfile.TemporaryDirectory() as d:
    for nama, teks in [("%s_%s" % (p["kode"].lower(), k.split("_")[1]), p["teks"]) for k, isi in json.load(open("data/rute.json"))["pengumuman"].items() for p in isi]:
        a, b = os.path.join(d, "a.wav"), os.path.join(d, "b.wav")
        subprocess.run([os.path.join(os.path.dirname(sys.executable), "supertonic"), "tts", teks, "-o", a, "--voice", "F3", "--lang", "id", "--steps", "16", "--speed", "0.98"], check=True, stdout=subprocess.DEVNULL)
        x, sr = sf.read(a); assert sr == SR
        sf.write(b, np.concatenate([bel, x / abs(x).max() * .8]), SR)
        subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", b, "-af", "highpass=f=260,lowpass=f=5200,aecho=0.9:0.5:38|71:0.22|0.12,loudnorm=I=-16", "-ac", "1", "-ar", "24000", "-c:a", "libvorbis", "-q:a", "2", os.path.join(sys.argv[1], "umum_%s.ogg" % nama)], check=True)
