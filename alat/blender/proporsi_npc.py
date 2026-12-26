"""Rapikan kepala NPC pahatan sesudah ekspor GLB, tanpa mengganti rig atau bahan wajah."""
from pathlib import Path
import json
import struct

import numpy as np


def _data(doc, blob, idx, dtype, width):
    a = doc["accessors"][idx]
    v = doc["bufferViews"][a["bufferView"]]
    assert "byteStride" not in v and "sparse" not in a
    offset = v.get("byteOffset", 0) + a.get("byteOffset", 0)
    return np.frombuffer(blob, dtype, a["count"] * width, offset).reshape((-1, width))


def _morf(doc, blob, idx):
    a = doc["accessors"][idx]
    if "sparse" not in a:
        return (slice(None), _data(doc, blob, idx, "<f4", 3)) if "bufferView" in a else (slice(0, 0), np.empty((0, 3), "<f4"))
    s = a["sparse"]
    i = s["indices"]
    v = s["values"]
    offset = lambda x: doc["bufferViews"][x["bufferView"]].get("byteOffset", 0) + x.get("byteOffset", 0)
    dtype = {5121: "u1", 5123: "<u2", 5125: "<u4"}[i["componentType"]]
    ids = np.frombuffer(blob, dtype, s["count"], offset(i))
    values = np.frombuffer(blob, "<f4", s["count"] * 3, offset(v)).reshape(-1, 3)
    return ids, values


def rapikan(berkas):
    path = Path(berkas)
    original = path.read_bytes()
    header, size, kind = struct.unpack_from("<4s8xI4s", original)
    assert header == b"glTF" and kind == b"JSON"
    doc = json.loads(original[20:20 + size])
    meshes = {n["name"]: doc["meshes"][n["mesh"]] for n in doc["nodes"] if "mesh" in n}
    tanda = doc["asset"].setdefault("extras", {})
    if tanda.get("proporsi_npc") or not {"kepala", "mata"} <= meshes.keys():
        return False
    blob = bytearray(original[28 + size:])
    skin, = doc["skins"]
    kepala = next(i for i, j in enumerate(skin["joints"]) if doc["nodes"][j]["name"] == "Head")
    inverse = _data(doc, blob, skin["inverseBindMatrices"], "<f4", 16)[kepala].reshape(4, 4).T
    pivot = np.linalg.inv(inverse)[:3, 3].copy()
    centers = []
    for p in meshes["mata"]["primitives"]:
        eye = doc["accessors"][p["attributes"]["POSITION"]]
        centers.append((np.array(eye["min"]) + eye["max"]) / 2)

    # Seluruh komponen di sekitar mata mengikuti perubahan yang sama supaya kelopak tetap rapat.
    def bentuk(points, bobot):
        ubah = points.astype(np.float64)
        for center in centers:
            jarak = (points - center) / [.041, .040, .053]
            t = np.clip((1.7 - np.linalg.norm(jarak, axis=1)) / .7, 0, 1)
            t = t * t * (3 - 2 * t)
            ubah += (points - center) * [-.15, -.24, -.04] * t[:, None] * bobot
        return ubah + (ubah - pivot) * [-.18, -.10, -.10] * bobot

    for mesh in meshes.values():
        for p in mesh["primitives"]:
            a = p["attributes"]
            if "JOINTS_0" not in a:
                continue
            tipe = {5121: "u1", 5123: "<u2"}[doc["accessors"][a["JOINTS_0"]]["componentType"]]
            joint = _data(doc, blob, a["JOINTS_0"], tipe, 4)
            w = _data(doc, blob, a["WEIGHTS_0"], "<f4", 4)
            bobot = np.sum(w * (joint == kepala), axis=1)[:, None]
            if not np.any(bobot):
                continue
            pos = _data(doc, blob, a["POSITION"], "<f4", 3)
            awal = pos.copy()
            pos[:] = bentuk(awal, bobot)
            doc["accessors"][a["POSITION"]].update(min=pos.min(0).tolist(), max=pos.max(0).tolist())

            # Normal ditransformasikan dengan Jacobian lokal, termasuk transisi di pipi dan leher.
            if "NORMAL" in a:
                normal = _data(doc, blob, a["NORMAL"], "<f4", 3)
                jac = np.stack([(bentuk(awal + v, bobot) - bentuk(awal - v, bobot)) / .0002
                                for v in np.eye(3) * .0001], axis=-1)
                n = np.linalg.solve(jac.transpose(0, 2, 1), normal[..., None])[..., 0]
                normal[:] = n / np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-8)

            for target in p.get("targets", []):
                if "POSITION" in target:
                    idx = target["POSITION"]
                    ids, delta = _morf(doc, blob, idx)
                    if delta.size:
                        base, w = awal[ids], bobot[ids]
                        delta[:] = bentuk(base + delta, w) - bentuk(base, w)
                        doc["accessors"][idx].update(min=np.minimum(delta.min(0), 0).tolist(),
                                                     max=np.maximum(delta.max(0), 0).tolist())

    for m in doc["materials"]:
        nama = m.get("name", "")
        if nama.startswith(("mata", "tokoh_rambut")):
            pbr = m.setdefault("pbrMetallicRoughness", {})
            pbr["roughnessFactor"] = max(pbr.get("roughnessFactor", 1.0), .42 if nama.startswith("mata") else .76)

    tanda["proporsi_npc"] = 1
    metadata = json.dumps(doc, separators=(",", ":"), ensure_ascii=False).encode()
    metadata += b" " * (-len(metadata) % 4)
    path.write_bytes(struct.pack("<4sII", b"glTF", 2, 28 + len(metadata) + len(blob))
                     + struct.pack("<I4s", len(metadata), b"JSON") + metadata
                     + struct.pack("<I4s", len(blob), b"BIN\0") + blob)
    return True


if __name__ == "__main__":
    import sys
    for name in sys.argv[1:]:
        if rapikan(name):
            print(name)
