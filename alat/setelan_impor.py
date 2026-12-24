"""Menyetel impor gambar 3D: kompresi VRAM, mipmap, dan peta normal. Jalankan setelah menambah model, lalu impor ulang."""
import re, pathlib

for f in pathlib.Path(__file__).parent.parent.glob("aset/**/*.import"):
    if f.parts[-2] in ("model", "pbr", "langit", "textures") and not f.name.endswith((".glb.import", ".gltf.import")):
        t = f.read_text(); normal = bool(re.search("nor_gl|normal", f.name, re.I))
        for k, v in {"compress/mode": 3 if f.name.endswith(".hdr.import") else 2, "mipmaps/generate": "true", "compress/normal_map": 1 if normal else 2, "detect_3d/compress_to": 0, "process/size_limit": 0 if f.parts[-2] == "langit" else 1024}.items():
            t = re.sub(rf"^{k}=.*$", f"{k}={v}", t, flags=re.M)
        f.write_text(t)
