"""Alat pahat: bentuk dihitung sebagai jarak ke permukaan (SDF) pada kisi 3D, lalu dijadikan jala.
Sambungan antarbagian jadi lembut seperti tanah liat. Satuan meter, z ke atas, muka ke -y."""
import bpy, bmesh, math
import numpy as np
from scipy import ndimage
from scipy.spatial import cKDTree
from skimage import measure

norma = lambda *a: np.sqrt(sum(x * x for x in a))
halus = lambda x, a, b: (lambda t: t * t * (3 - 2 * t))(np.clip((x - a) / (b - a), 0, 1))


def gabung(a, b, k=.01):
    """Gabungan dua bentuk dengan lengkung sambungan selebar k."""
    h = np.maximum(k - np.abs(a - b), 0) / k
    return np.minimum(a, b) - h * h * k * .25


potong = lambda a, b, k=.004: -gabung(-a, b, k)  # a dikurangi b
iris = lambda a, b, k=.003: -gabung(-a, -b, k)


class Kisi:
    def __init__(s, lo, hi, h):
        s.lo, s.h = np.array(lo, float), h; s.n = np.ceil((np.array(hi) - s.lo) / h).astype(int) + 1
        s.x, s.y, s.z = np.meshgrid(*[np.float32(s.lo[i] + np.arange(s.n[i]) * h) for i in range(3)], indexing="ij", sparse=True)
        s.kosong = lambda: np.full(tuple(s.n), 1.0, np.float32)

    def titik(s): return np.stack(np.broadcast_arrays(s.x, s.y, s.z), -1).reshape(-1, 3)
    def bola(s, c, r):  # r angka atau tiga jari-jari
        r = np.broadcast_to(np.array(r, float), 3); a = norma((s.x - c[0]) / r[0], (s.y - c[1]) / r[1], (s.z - c[2]) / r[2])
        return (a - 1) * (r.min() if np.ptp(r) else r[0]) if not np.ptp(r) else a * (a - 1) / np.maximum(norma((s.x - c[0]) / r[0] ** 2, (s.y - c[1]) / r[1] ** 2, (s.z - c[2]) / r[2] ** 2), 1e-6)

    def ruas(s, a, b, ra, rb=None, kotak=None):
        """Tabung bulat dari a ke b, jari-jari ra sampai rb. kotak = irisan kisi supaya cepat."""
        x, y, z = (s.x, s.y, s.z) if kotak is None else (s.x[kotak[0]], s.y[:, kotak[1]], s.z[:, :, kotak[2]])
        a, b = np.array(a, float), np.array(b, float); u = b - a; rb = ra if rb is None else rb
        t = np.clip(((x - a[0]) * u[0] + (y - a[1]) * u[1] + (z - a[2]) * u[2]) / max(u @ u, 1e-9), 0, 1)
        return norma(x - a[0] - t * u[0], y - a[1] - t * u[1], z - a[2] - t * u[2]) - (ra + (rb - ra) * t)

    def irisan(s, titik, tepi):
        a = np.clip(((np.min(titik, 0) - tepi - s.lo) / s.h).astype(int), 0, s.n - 1); b = np.clip(((np.max(titik, 0) + tepi - s.lo) / s.h).astype(int) + 2, 1, s.n)
        return tuple(slice(*q) for q in zip(a, b))

    def balok(s, c, u, r=.01):  # u = setengah ukuran, r = bulat sudut
        q = [np.abs(v - c[i]) - u[i] + r for i, v in enumerate((s.x, s.y, s.z))]
        return norma(*[np.maximum(a, 0) for a in q]) + np.minimum(np.maximum(np.maximum(q[0], q[1]), q[2]), 0) - r

    def baca(s, d, p): return ndimage.map_coordinates(d, ((np.atleast_2d(p) - s.lo) / (s.h * getattr(s, "skala", 1.))).T, order=1, mode="nearest")
    def arah(s, d, p):
        e = np.eye(3) * s.h; g = np.stack([s.baca(d, p + e[i]) - s.baca(d, p - e[i]) for i in range(3)], -1)
        return g / np.maximum(np.linalg.norm(g, axis=1, keepdims=True), 1e-9)

    def derau(s, panjang, benih):
        """Derau halus -1..1 dengan panjang gelombang tertentu."""
        r = np.random.default_rng(benih); d = 0
        for _ in range(5):
            k = r.normal(size=3); k *= 2 * math.pi / panjang / np.linalg.norm(k); d = d + np.sin(s.x * k[0] + s.y * k[1] + s.z * k[2] + r.uniform(0, 6.3))
        return d / 3.2


def jala(kisi, d, nama, warna, kasar=.7, logam=0., segitiga=6000):
    """Ubah bentuk jadi objek Blender: jala dirapatkan seperlunya, arah permukaan diambil dari bentuk aslinya."""
    d = np.broadcast_to(d, tuple(kisi.n)).astype(np.float32)
    d = np.pad(d, 1, constant_values=1.)
    v, f, _, _ = measure.marching_cubes(d, 0, gradient_direction="descent"); v = (v - 1) * kisi.h * getattr(kisi, "skala", 1.) + kisi.lo
    o = dari(nama, v, f, warna, kasar, logam); bpy.context.view_layer.objects.active = o
    if len(f) > segitiga:
        m = o.modifiers.new("d", "DECIMATE"); m.ratio = segitiga / len(f); bpy.ops.object.modifier_apply(modifier="d")
    p = titik_dari(o); n = kisi.arah(d[1:-1, 1:-1, 1:-1], p)
    for q in o.data.polygons: q.use_smooth = True
    o.data.normals_split_custom_set_from_vertices(n.tolist())
    return o


def titik_dari(o):
    a = np.empty(len(o.data.vertices) * 3); o.data.vertices.foreach_get("co", a); return a.reshape(-1, 3)


def dari(nama, v, f, warna, kasar=.7, logam=0., uv=None):
    d = bpy.data.meshes.new(nama); d.from_pydata(np.asarray(v).tolist(), [], np.asarray(f).tolist() if not isinstance(f, list) else f); d.update()
    o = bpy.data.objects.new(nama, d); bpy.context.collection.objects.link(o); bahan(o, nama, warna, kasar, logam)
    for q in d.polygons: q.use_smooth = True
    if uv is not None:
        l = d.uv_layers.new(name="UVMap"); uv = np.asarray(uv)
        for q in d.loops: l.uv[q.index].vector = uv[q.vertex_index]
    return o


def bahan(o, nama, warna, kasar=.7, logam=0.):
    m = bpy.data.materials.get(nama) or bpy.data.materials.new(nama); m.use_nodes = True; b = next(x for x in m.node_tree.nodes if x.type == "BSDF_PRINCIPLED")
    b.inputs["Base Color"].default_value = (*[c ** 2.2 for c in warna], 1); b.inputs["Roughness"].default_value = kasar; b.inputs["Metallic"].default_value = logam
    o.data.materials.clear(); o.data.materials.append(m)


def uv_kotak(o, skala=4.):
    """UV dari enam arah, 1 ubin = 1/skala meter, supaya tekstur kain tidak melar."""
    d = o.data; l = d.uv_layers.new(name="UVMap"); p = titik_dari(o) * skala; hasil = np.empty((len(d.loops), 2))
    for q in d.polygons:
        n = np.abs(q.normal); k = int(np.argmax(n)); a, b = ((1, 2), (0, 2), (0, 1))[k]
        for i in q.loop_indices: hasil[i] = p[d.loops[i].vertex_index][[a, b]]
    l.uv.foreach_set("vector", hasil.ravel())
