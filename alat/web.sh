#!/bin/bash
# Membuat paket browser yang kecil: salinan proyek dengan tekstur dikecilkan, lalu di-export.
# bash alat/web.sh FOLDER_KERJA   -> hasil di FOLDER_KERJA/web
set -e
P=$(cd "$(dirname "$0")/.." && pwd); K=$1/proyek; mkdir -p "$K" "$1/web"
cd "$P"; find "$K" -mindepth 1 -maxdepth 1 ! -name .godot -exec rm -rf {} +
tar -c --exclude=.git --exclude=.godot --exclude=./bangun --exclude=./referensi --exclude=./alat . | tar -x -C "$K"
python3 - "$K" <<'PY'
import re, pathlib, sys
for f in pathlib.Path(sys.argv[1]).glob("aset/**/*.import"):
    t = f.read_text(); d = f.parts[-2]
    if 'importer="texture"' not in t: continue
    v = {"compress/mode": 0, "process/size_limit": 1024} if d == "langit" else {"compress/mode": 1, "compress/lossy_quality": .72, "process/size_limit": {"model": 512, "pbr": 512, "textures": 256, "gambar": 1024}.get(d, 512) if not f.name.startswith("bus_") else 1024}
    for k, x in v.items(): t = re.sub(rf"^{k}=.*$", f"{k}={x}", t, flags=re.M)
    f.write_text(t)
for f in pathlib.Path(sys.argv[1]).glob("aset/**/*.gl*.import"):
    f.write_text(f.read_text().replace("meshes/create_shadow_meshes=true", "meshes/create_shadow_meshes=false"))
PY
cd "$K"; godot --headless --path . --import > "$1/impor.log" 2>&1 || true
godot --headless --path . --export-release Web "$1/web/index.html" > "$1/ekspor.log" 2>&1
export K; cd "$1/web"; rm -f index.pck.*; split -b 24M -d -a 1 index.pck index.pck.; rm index.pck
python3 - <<'PY'
import glob, hashlib, json, os, re
n = len(glob.glob("index.pck.*")); s = open("index.html").read()
for f in glob.glob("paket*.bin"): os.remove(f)
# Nama memuat sidik isi: browser yang masih menyimpan versi lama tidak mencampurnya dengan versi baru.
paket = []
for i in range(n):
    paket.append("paket%d-%s.bin" % (i, hashlib.sha256(open("index.pck.%d" % i, "rb").read()).hexdigest()[:10])); os.rename("index.pck.%d" % i, paket[i])
s = re.sub(r"<title>.*?</title>", """<title>Bang TIJE</title>
<meta name="claude:search" content="Bang TIJE, game simulasi 3D di browser. Pemain membuat tokoh sendiri lalu mengelola halte bus di tepi jalan kota Jakarta yang ramai. Tampilan kota 3D dengan bus, mobil, motor, dan ruko.">""", s, count=1, flags=re.S)
# Paket game dipotong supaya tiap berkas di bawah 32 MB; digabung lagi saat diambil mesin game.
s = s.replace('<script src="index.js"></script>', """<script>
const ambilAsli = window.fetch;
window.fetch = (u, o) => {
	if (!String(u.url || u).endsWith('index.pck')) return ambilAsli(u, o);
	const bagian = %s;
	return Promise.resolve(new Response(new ReadableStream({
		async start(c) {
			for (const b of bagian) {
				const j = await ambilAsli(b);
				if (!j.ok) { c.error(new Error('Gagal mengambil ' + b)); return; }
				const r = j.body.getReader();
				for (let x = await r.read(); !x.done; x = await r.read()) c.enqueue(x.value);
			}
			c.close();
		},
	}), { headers: { 'Content-Type': 'application/octet-stream' } }));
};
</script>
<script src="index.js"></script>""" % json.dumps(paket))
# Setelah unduhan penuh, mesin sibuk menyiapkan kota tanpa bisa menggambar apa pun: beri tahu pemain lebih dulu.
s = s.replace('<div id="status-notice"></div>', '<p id="status-teks" style="position:absolute;bottom:14%;width:100%;margin:0;text-align:center;color:#f4ecdc;font:600 18px/1.4 sans-serif">Mengunduh game&hellip;</p>\n\t\t\t<div id="status-notice"></div>')
s = s.replace("statusProgress.max = total;", "statusProgress.max = total;\n\t\t\t\t\tif (current >= total) document.getElementById('status-teks').textContent = 'Menyiapkan kota… bisa sampai 1 menit di laptop lama. Jangan ditutup.';")
s = s.replace("setStatusMode('notice');\n", "setStatusMode('notice');\n\t\tdocument.getElementById('status-teks').textContent = 'Game gagal dimulai. Tekan Ctrl+Shift+R untuk memuat ulang.';\n", 1)
assert s.count("status-teks") == 3
# Wallpaper menyatu di halaman supaya langsung tampil sebelum game terunduh. Nama halte asli terbaca di gambar, jadi hanya untuk profil asli.
import base64
K = os.environ["K"]
if json.load(open(K + "/data/merek.json"))["aktif"] == "asli":
    latar = "linear-gradient(rgba(12,12,12,.15) 45%,rgba(12,12,12,.92)),url(data:image/jpeg;base64," + base64.b64encode(open(K + "/aset/gambar/muat.jpg", "rb").read()).decode() + ") center/cover"
    s = s.replace("</style>", "#status{background:" + latar + " !important}\n</style>", 1)
s = s.replace("</style>", "#status-progress{bottom:9%;height:8px;accent-color:#f26a1b}\n</style>", 1)
assert "paket" in s
open("index.html", "w").write(s)
PY
ls -la "$1/web"
