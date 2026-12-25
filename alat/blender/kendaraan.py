"""Membuat kendaraan .glb. Jalankan: python kendaraan.py FOLDER_GAMBAR FOLDER_HASIL [nama...]
Kendaraan menghadap +x. Bahan bernama "cat" diwarnai ulang oleh game."""
import sys, os, math, tempfile
import bpy, bmesh
import numpy as np
from mathutils import Vector, Matrix
from mathutils.bvhtree import BVHTree
from PIL import Image

GAMBAR, HASIL, *NAMA = sys.argv[1:]
B = {}


def bahan(nama, warna=(0, 0, 0), kasar=.5, logam=0., lapis=0., pijar=0.):
    if nama in B: return B[nama]
    m = bpy.data.materials.new(nama); m.use_nodes = True
    p = next(x for x in m.node_tree.nodes if x.type == "BSDF_PRINCIPLED").inputs
    p["Base Color"].default_value = (*[c ** 2.2 for c in warna], 1); p["Roughness"].default_value = kasar; p["Metallic"].default_value = logam; p["Coat Weight"].default_value = lapis; p["Coat Roughness"].default_value = .05
    if pijar: p["Emission Color"].default_value = (*[c ** 2.2 for c in warna], 1); p["Emission Strength"].default_value = pijar
    B[nama] = m; return m


def siapkan():
    B.clear()
    for o in list(bpy.data.objects): bpy.data.objects.remove(o)
    for m in list(bpy.data.materials): bpy.data.materials.remove(m)
    bahan("cat", (.6, .6, .6), .32, .25, 1.0); bahan("kaca", (.09, .11, .12), .04, 0, 0); bahan("karet", (.075, .075, .08), .92); bahan("plastik", (.1, .1, .105), .62)
    bahan("velg", (.72, .73, .75), .28, .9); bahan("krom", (.85, .86, .88), .12, 1.); bahan("celah", (.02, .02, .022), .8); bahan("lampu", (.7, .74, .78), .07, .55, 1.)
    bahan("lampu_rem", (.62, .03, .03), .12, 0, 1., .35); bahan("lampu_sein", (.95, .45, .05), .15, 0, 1.); bahan("pelat", (.93, .93, .9), .5); bahan("jok", (.09, .085, .085), .75); bahan("baja", (.5, .51, .53), .38, .85); bahan("velg_gelap", (.17, .17, .18), .4, .7); bahan("strip", (.86, .87, .88), .4); bahan("mesin_abu", (.36, .37, .38), .55, .5)


def mesh(nama, titik, muka, mat, halus=2, lipat=()):
    me = bpy.data.meshes.new(nama); me.from_pydata([tuple(map(float, t)) for t in titik], [], muka)
    o = bpy.data.objects.new(nama, me); bpy.context.collection.objects.link(o)
    mats = [mat] if isinstance(mat, str) else sorted(set(mat))
    for m in mats: me.materials.append(B[m])
    if not isinstance(mat, str):
        for f, m in zip(me.polygons, mat): f.material_index = mats.index(m)
    bm = bmesh.new(); bm.from_mesh(me); bmesh.ops.recalc_face_normals(bm, faces=bm.faces); bm.to_mesh(me); bm.free()
    for f in me.polygons: f.use_smooth = True
    if halus:
        o.modifiers.new("s", "SUBSURF").levels = halus; terap(o)
    return o


def terap(o):
    bpy.context.view_layer.objects.active = o
    for m in list(o.modifiers): bpy.ops.object.modifier_apply(modifier=m.name)


def loft(nama, cincin, mat, halus=2, tutup=True):
    """cincin: daftar penampang; tiap penampang daftar titik 3D yang melingkar."""
    n = len(cincin[0]); t = [p for c in cincin for p in c]; f = []; k = []
    for i in range(len(cincin) - 1):
        for j in range(n):
            f.append((i * n + j, i * n + (j + 1) % n, (i + 1) * n + (j + 1) % n, (i + 1) * n + j)); k.append(mat if isinstance(mat, str) else mat(i, j))
    if tutup:
        for i in (0, len(cincin) - 1):
            c = np.mean(cincin[i], 0); t.append(c)
            for j in range(n): f.append((i * n + j, i * n + (j + 1) % n, len(t) - 1)); k.append(mat if isinstance(mat, str) else mat(-1 if i == 0 else 99, j))
    return mesh(nama, t, f, k if not isinstance(mat, str) else mat, halus)


def bulat(cx, cy, cz, rx, ry, rz, sumbu, n=12, p=2.6):
    """Penampang superelips tegak lurus `sumbu`."""
    h = []
    for i in range(n):
        a = 2 * math.pi * (i + .5) / n; c, s = math.cos(a), math.sin(a)
        u, v = math.copysign(abs(c) ** (2 / p), c), math.copysign(abs(s) ** (2 / p), s)
        h.append({"x": (cx, cy + u * ry, cz + v * rz), "z": (cx + u * rx, cy + v * ry, cz)}[sumbu])
    return h


def kotak(nama, c, u, mat, tumpul=.01, putar=None):
    bpy.ops.mesh.primitive_cube_add(size=1, location=c, rotation=putar or (0, 0, 0)); o = bpy.context.object; o.name = nama; o.scale = u
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True); o.data.materials.append(B[mat])
    if tumpul: m = o.modifiers.new("b", "BEVEL"); m.width = tumpul; m.segments = 2; terap(o)
    for f in o.data.polygons: f.use_smooth = True
    return o


def pipa(nama, titik, r, mat, n=8):
    c = bpy.data.curves.new(nama, "CURVE"); c.dimensions = "3D"; c.bevel_depth = r; c.bevel_resolution = 2; c.resolution_u = 6
    s = c.splines.new("BEZIER"); s.bezier_points.add(len(titik) - 1)
    for b, t in zip(s.bezier_points, titik): b.co = t; b.handle_left_type = b.handle_right_type = "AUTO"
    o = bpy.data.objects.new(nama, c); bpy.context.collection.objects.link(o); bpy.context.view_layer.objects.active = o
    for x in bpy.context.selected_objects: x.select_set(False)
    o.select_set(True); bpy.ops.object.convert(target="MESH"); o = bpy.context.object; o.data.materials.clear(); o.data.materials.append(B[mat]); return o


def bubut(nama, profil, mat, n=36, pusat=(0, 0, 0)):
    """profil [(y, r)] diputar mengelilingi sumbu y (poros roda)."""
    t, f = [], []
    for i in range(n):
        a = 2 * math.pi * i / n
        t += [(math.cos(a) * r + pusat[0], y + pusat[1], math.sin(a) * r + pusat[2]) for y, r in profil]
    m = len(profil)
    for i in range(n):
        for j in range(m - 1): f.append((i * m + j, i * m + j + 1, ((i + 1) % n) * m + j + 1, ((i + 1) % n) * m + j))
    return mesh(nama, t, f, mat, 0)


def gabung(nama, daftar, titik=(0, 0, 0)):
    for x in bpy.context.selected_objects: x.select_set(False)
    for o in daftar: o.select_set(True)
    bpy.context.view_layer.objects.active = daftar[0]; bpy.ops.object.join(); o = bpy.context.object; o.name = nama; o.data.name = nama
    bpy.context.scene.cursor.location = titik; bpy.ops.object.origin_set(type="ORIGIN_CURSOR"); return o


def roda(nama, x, y, r, lebar, jari=5, gaya="alloy"):
    """y bertanda: sisi luar menjauhi tengah."""
    s = math.copysign(1, y); w = lebar; motor_ = gaya == "motor"; rv = r * (.68 if not motor_ else .72); vm = "velg" if not motor_ else "velg_gelap"
    P = lambda q: [(y + s * a, b) for a, b in q]
    d = [bubut("ban", P([(-w, rv), (-w * .98, r * .93), (-w * .84, r * .99), (-w * .5, r), (-w * .16, r * .99), (0, r * .93), (.004, r * .84), (-.004, rv * 1.02), (-.03, rv * .97)]), "karet", 40, (x, 0, r)),
         bubut("pelek", P([(-.004, rv * 1.02), (-.012, rv * .96), (-.05, rv * .9), (-w * .95, rv * .92)]), vm, 40, (x, 0, r)),
         bubut("cakram", P([(-.09 if not motor_ else -.02, .0), (-.09 if not motor_ else -.02, rv * (.72 if not motor_ else .5)), (-.11 if not motor_ else -.026, rv * (.74 if not motor_ else .5))]), "baja", 28, (x, 0, r)),
         bubut("pusat", P([(-.012, 0), (-.014, rv * .13), (-.03, rv * .22), (-.08, rv * .24)]), vm, 20, (x, 0, r))]
    if gaya == "bus":
        d.append(bubut("dop", P([(-.02, rv * .3), (-.035, rv * .4), (-.09, rv * .62), (-.085, rv * .93)]), "velg", 36, (x, 0, r)))
        for i in range(10):
            a = 2 * math.pi * i / 10; o = bubut("baut", P([(-.03, 0), (-.03, .018), (-.07, .018)]), "baja", 8, (x + math.cos(a) * rv * .5, 0, r + math.sin(a) * rv * .5)); d.append(o)
    else:
        for i in range(jari):
            for g in ((-.13, .13) if gaya == "alloy" else (-.17, .17)):
                a = 2 * math.pi * i / jari + g; tegak = 1 / math.cos(g)
                o = kotak("jari", (0, 0, 0), (rv * .8, .022, rv * (.13 if gaya == "alloy" else .075)), vm, .006)
                o.data.transform(Matrix.Translation((x, y - s * .03, r)) @ Matrix.Rotation(-a, 4, "Y") @ Matrix.Translation((rv * .55, 0, 0))); d.append(o)
    return gabung(nama, d, (x, y - s * w / 2, r))


class Badan:
    """Objek badan dengan pencari permukaan untuk menempelkan lampu, celah pintu, gagang, dan lis."""
    def __init__(self, objek):
        bm = bmesh.new()
        for o in objek: bm.from_mesh(o.data)
        self.b = BVHTree.FromBMesh(bm); bm.free(); self.hasil = []

    def kena(self, asal, arah):
        p, n, _, _ = self.b.ray_cast(Vector(asal), Vector(arah)); return p, n

    def sisi(self, x, z, s): return self.kena((x, 4 * s, z), (0, -s, 0))

    def garis(self, titik, s, lebar=.009, mat="celah", maju=.0015):
        T = []
        for (x0, z0), (x1, z1) in zip(titik, titik[1:]):
            n = max(2, int(math.hypot(x1 - x0, z1 - z0) / .05)); T += [(x0 + (x1 - x0) * i / n, z0 + (z1 - z0) * i / n) for i in range(n)]
        T.append(titik[-1]); v, f = [], []; lalu = False
        for i, (x, z) in enumerate(T):
            a, b = T[max(i - 1, 0)], T[min(i + 1, len(T) - 1)]; t = Vector((b[0] - a[0], b[1] - a[1])).normalized(); g = Vector((-t.y, t.x)) * lebar / 2
            u = [self.sisi(x + q * g.x, z + q * g.y, s) for q in (-1, 1)]
            if None in (u[0][0], u[1][0]): lalu = False; continue
            v += [p + n * maju for p, n in u]
            if lalu: k = len(v); f.append((k - 4, k - 3, k - 1, k - 2))
            lalu = True
        if f: self.hasil.append(mesh("garis", v, f, mat, 0))

    def bingkai(self, titik, arah, lebar=.03, mat="plastik", tebal=.012):
        """Lis karet menyusuri `titik` 3D, diproyeksikan ke badan searah `arah`, menonjol setebal `tebal`."""
        arah = Vector(arah).normalized(); T = []
        for a, b in zip(titik, titik[1:]):
            a, b = Vector(a), Vector(b); n = max(1, int((b - a).length / .16)); T += [a.lerp(b, i / n) for i in range(n)]
        T.append(Vector(titik[-1])); v, f = [], []; lalu = False
        for i, p in enumerate(T):
            t = (T[min(i + 1, len(T) - 1)] - T[max(i - 1, 0)]).normalized(); g = arah.cross(t) * lebar / 2; k = [self.kena(p + g * q - arah * 6, arah) for q in (-1, 1)]
            if None in (k[0][0], k[1][0]): lalu = False; continue
            (a, na), (b, nb) = k; v += [a, a + na * tebal, b + nb * tebal, b]; m = len(v)
            if lalu: f += [(m - 8 + j, m - 7 + j, m - 3 + j, m - 4 + j) for j in range(3)]
            lalu = True
        if f: self.hasil.append(mesh("bingkai", v, f, mat, 0))

    def kotakan(self, s, x0, x1, z0, z1, **k): self.bingkai([(x0, 0, z0), (x1, 0, z0), (x1, 0, z1), (x0, 0, z1), (x0, 0, z0)], (0, -s, 0), **k)

    def muka(self, x, y0, y1, z0, z1, **k): self.bingkai([(0, y0, z0), (0, y1, z0), (0, y1, z1), (0, y0, z1), (0, y0, z0)], (-x, 0, 0), **k)

    def lensa(self, y, z, r):
        """Lampu bulat bening berbingkai krom di muka."""
        p, n = self.kena((9, y, z), (-1, 0, 0)); c = (p.x - .025, y, z)
        for prof, mat in (([(-.02, r * 1.22), (.022, r * 1.18), (.03, r * 1.02), (.012, r * .98)], "krom"), ([(.01, r), (.028, r * .8), (.038, r * .4), (.04, .001)], "lampu")):
            o = bubut("lensa", prof, mat, 20); o.data.transform(Matrix.Translation(c) @ Matrix.Rotation(-math.pi / 2, 4, "Z")); self.hasil.append(o)

    def tempel(self, sudut, arah, mat, tebal=.006, n=10, jauh=6):
        """sudut: 4 titik 3D di bidang bebas; diproyeksikan ke badan searah `arah`."""
        S = [Vector(q) for q in sudut]; arah = Vector(arah).normalized(); v, f, id = [], [], {}
        for i in range(n + 1):
            for j in range(n + 1):
                a, b = i / n, j / n; q = S[0].lerp(S[1], a).lerp(S[3].lerp(S[2], a), b); p, nn = self.kena(q - arah * jauh, arah)
                if p is None: continue
                pinggir = min(a, b, 1 - a, 1 - b) * 2; id[i, j] = len(v); v.append(p + nn * (.001 + tebal * min(1, pinggir * 5) ** .5))
        for i in range(n):
            for j in range(n):
                k = [(i, j), (i + 1, j), (i + 1, j + 1), (i, j + 1)]
                if all(q in id for q in k): f.append([id[q] for q in k])
        if f: self.hasil.append(mesh("tempel", v, f, mat, 0))


# ---------- Mobil ----------
# profil: (x, z bawah, z kap/sabuk, setengah lebar)
MOBIL = {  # kelas yang umum di Jakarta: moncong pendek dan tegak, tanpa meniru merek tertentu
    "mpv": dict(L=(-2.18, 2.12), poros=(-1.33, 1.4), r=.33, w=.87, dasar=.26, sabuk=1.05, kap=1.02, hidung=.94, atap=1.72, kabin=(-2.1, 1.36), puncak=(-1.96, .5), buntut=1.06, jari=5),
    "suv": dict(L=(-2.3, 2.26), poros=(-1.4, 1.42), r=.4, w=.94, dasar=.34, sabuk=1.18, kap=1.18, hidung=1.1, atap=1.86, kabin=(-2.2, 1.1), puncak=(-2.02, .3), buntut=1.18, jari=6),
    "kecil": dict(L=(-1.78, 1.76), poros=(-1.18, 1.16), r=.3, w=.82, dasar=.22, sabuk=.96, kap=.94, hidung=.86, atap=1.51, kabin=(-1.7, 1.06), puncak=(-1.5, .34), buntut=.97, jari=5),
    "sedan": dict(L=(-2.2, 2.16), poros=(-1.32, 1.34), r=.325, w=.86, dasar=.22, sabuk=.95, kap=.92, hidung=.78, atap=1.48, kabin=(-1.7, 1.16), puncak=(-1.0, .26), buntut=1.0, jari=5),
    "angkot": dict(L=(-1.95, 1.9), poros=(-1.18, 1.3), r=.28, w=.78, dasar=.26, sabuk=1.06, kap=1.08, hidung=1.03, atap=1.86, kabin=(-1.9, 1.62), puncak=(-1.86, 1.2), buntut=1.05, jari=5),
    "mikro": dict(L=(-1.95, 1.9), poros=(-1.18, 1.3), r=.28, w=.78, dasar=.26, sabuk=1.06, kap=1.08, hidung=1.03, atap=1.86, kabin=(-1.9, 1.62), puncak=(-1.86, 1.2), buntut=1.05, jari=5),
    "pikap": dict(L=(-2.05, 1.95), poros=(-1.25, 1.32), r=.29, w=.8, dasar=.28, sabuk=1.08, kap=1.06, hidung=.98, atap=1.8, kabin=(-.02, 1.52), puncak=(.06, 1.02), buntut=.72, jari=5),
}


def mobil(nama):
    d = MOBIL[nama]; x0, x1 = d["L"]; w = d["w"]; zd, zs = d["dasar"], d["sabuk"]; kb, kd = d["kabin"]; pb, pd = d["puncak"]
    # badan bawah: penampang melintang sepanjang mobil
    st = [(x0, zd + .16, d["buntut"] - .2, w * .8), (x0 + .05, zd + .05, d["buntut"] - .06, w * .9), (x0 + .22, zd, d["buntut"], w * .97), (x0 + .7, zd, d["buntut"] + (0 if nama == "pikap" else .01), w), *([(-.14, zd, d["buntut"], w), (-.08, zd, zs, w * 1.005)] if nama == "pikap" else [(-.4, zd, zs, w * 1.005)]), (kd - .35, zd, zs, w),
          (kd + .02, zd, d["kap"] + .05, w * .99), ((kd + x1 - .18) / 2, zd, (d["kap"] + d["hidung"]) / 2 + .06, w * .965), (x1 - .2, zd, d["hidung"] + .02, w * .9), (x1 - .05, zd + .04, d["hidung"] - .07, w * .8), (x1, zd + .12, d["hidung"] - .2, w * .7)]
    def penampang(x, b, t, l):
        h = t - b; q = [(0, b), (.72 * l, b), (.95 * l, b + .06 * h), (l * .995, b + .22 * h), (l, b + .45 * h), (l * .985, b + .72 * h), (l * .95, b + .92 * h), (l * .84, b + .995 * h), (l * .45, b + 1.02 * h), (0, b + 1.03 * h)]
        return [(x, y, z) for y, z in q] + [(x, -y, z) for y, z in q[-2:0:-1]]
    bawah = loft("badan", [penampang(*s) for s in st], "cat", 2)
    # kabin: cincin mendatar dari sabuk ke atap; kolom sempit menjadi tiang
    za = d["atap"]; H = za - zs
    tiang = [.0, .035, .3, .335, .64, .675, .93, 1.0] if nama in ("mpv", "suv", "angkot", "mikro") else [.0, .05, .34, .375, .9, .925, .97, 1.0]
    def cincin(f, z, ciut):
        a = kb + (pb - kb) * f; b = kd + (pd - kd) * f; l = (w * .945) * (1 - .2 * f ** 1.25) * ciut; m = (a + b) / 2; a = m + (a - m) * ciut; b = m + (b - m) * ciut
        lengkung = .16 * (1 - .4 * f)
        depan = [(b + lengkung * (1 - (k / 2) ** 2) * .55, l * .93 * k / 2, z) for k in (-1, 0, 1)]
        sm = [(b + (a - b) * t, l * (1 - .06 * abs(2 * t - 1) ** 3), z) for t in tiang]
        bel = [(a - .05 * (1 - (k / 2) ** 2), l * .93 * k / 2, z) for k in (1, 0, -1)]
        return depan + sm + bel + [(x, -y, zz) for x, y, zz in sm[::-1]]
    lv = [(-.03, 1), (.03, 1), (.07, 1), (.5, 1), (.87, 1), (.92, .995), (.975, .95), (1.0, .72), (1.005, .3)]
    cc = [cincin(min(max(f, 0), .97), zs - .02 + (H + .02) * (f + .02), c) for f, c in lv]; n = len(cc[0]); m = len(tiang)
    jendela = [i for i, (p, q) in enumerate(zip(tiang, tiang[1:])) if q - p > .1]
    kaca_kol = {0, 1, 2, n - 1, 2 + m, 3 + m, 4 + m, 5 + m} | {3 + i for i in jendela} | {2 * m + 4 - i for i in jendela}
    tengah = [i for i in range(1, m - 2) if i - 1 in jendela and i + 1 in jendela]; hitam_kol = {3 + i for i in tengah} | {2 * m + 4 - i for i in tengah}  # tiang di antara jendela dibuat hitam, seperti mobil sungguhan
    kabin = loft("kabin", cc, lambda i, j: "cat" if i not in (2, 3) else "kaca" if j in kaca_kol else "plastik" if j in hitam_kol else "cat", 2)
    # lubang roda
    for x in d["poros"]:
        for s in (-1, 1):
            bpy.ops.mesh.primitive_cylinder_add(vertices=48, radius=d["r"] + .065, depth=.52, location=(x, s * (w - .08), d["r"] + .01), rotation=(math.pi / 2, 0, 0)); c = bpy.context.object; c.data.materials.append(B["celah"])
            q = bawah.modifiers.new("b", "BOOLEAN"); q.object = c; q.solver = "EXACT"; q.material_mode = "TRANSFER"; terap(bawah); bpy.data.objects.remove(c)
    for f in bawah.data.polygons: f.use_smooth = True
    t = Badan([bawah, kabin]); xs = lambda f: kd + (kb - kd) * f
    for s in (-1, 1):
        # bibir lubang roda dan lis bawah
        for x in d["poros"]:
            R = d["r"] + .085; t.garis([(x + math.cos(a) * R, d["r"] + math.sin(a) * R) for a in np.linspace(-.25, math.pi + .25, 26)], s, .05, "plastik" if nama == "suv" else "cat", .012)
        t.garis([(d["poros"][0] + d["r"] + .12, zd + .1), (d["poros"][1] - d["r"] - .12, zd + .1)], s, .11, "plastik", .012)
        # celah pintu
        pA, pB, pC = xs(tiang[1]) - .0, xs((tiang[2] + tiang[3]) / 2), xs((tiang[4] + tiang[5]) / 2); zb = zd + .2; bl = d["poros"][0] + d["r"] + .1
        atas = zs - .01
        t.garis([(pA + .02, atas), (pA + .05, zs - .3), (pA + .02, zb), (pB, zb), (pB, atas)], s)
        if nama not in ("angkot", "mikro", "pikap"): t.garis([(pB, zb), (max(pC + .12, bl), zb), (max(pC, bl - .06), zb + .22), (pC, zs - .3), (pC, atas)], s)
        for x in (pB + .16, pC + .18): t.tempel([(x - .11, 0, zs - .15), (x + .06, 0, zs - .15), (x + .06, 0, zs - .115), (x - .11, 0, zs - .115)], (0, -s, 0), "krom" if nama == "suv" else "cat", .035, 8)
        t.garis([(kb + .12, zs + .02), (kd - .3, zs + .02)], s, .022, "krom" if nama in ("suv", "sedan") else "plastik", .006)
        # lampu depan membungkus sudut
        zl = d["hidung"] - .1; e = x1
        rumah = [(e, s * w * .44, zl - .07), (e - .4, s * w * 1.0, zl - .035), (e - .46, s * w * 1.0, zl + .05), (e, s * w * .44, zl + .03)]
        t.tempel(rumah, (-1, -s * .55, 0), "plastik", .006, 14)
        t.tempel([(e, s * w * .5, zl - .045), (e - .24, s * w * .9, zl - .03), (e - .24, s * w * .9, zl + .02), (e, s * w * .5, zl + .015)], (-1, -s * .55, 0), "lampu", .016, 10)
        t.tempel([(e, s * w * .46, zl + .022), (e - .42, s * w * 1.0, zl + .04), (e - .43, s * w * 1.0, zl + .052), (e, s * w * .46, zl + .034)], (-1, -s * .55, 0), "krom", .018, 12)
        t.tempel([(e, s * w * .58, zd + .1), (e - .1, s * w * .84, zd + .1), (e - .1, s * w * .8, zd + .26), (e, s * w * .62, zd + .22)], (-1, -s * .3, 0), "plastik", .006, 8)
        t.tempel([(e, s * w * .66, zd + .14), (e - .06, s * w * .75, zd + .14), (e - .06, s * w * .75, zd + .2), (e, s * w * .66, zd + .2)], (-1, -s * .3, 0), "lampu", .014, 6)
        # lampu belakang
        zr = d["buntut"]; tinggi = nama in ("mpv", "suv", "angkot", "mikro")
        t.tempel([(x0, s * w * (.7 if tinggi else .5), zr - .34), (x0 + .16, s * w, zr - .34), (x0 + .2, s * w, zr - .05), (x0, s * w * (.7 if tinggi else .5), zr - .08)], (1, -s * .5, 0), "lampu_rem", .012, 12)
        t.tempel([(x0, s * w * .72, zr - .42), (x0 + .14, s * w, zr - .42), (x0 + .14, s * w, zr - .36), (x0, s * w * .72, zr - .36)], (1, -s * .5, 0), "lampu_sein", .01, 8)
        # spion
        c = loft("spion", [bulat(kd - .33 + a, s * (w + .1), zs + .1, 0, .105 * k, .075 * k, "x", 10) for a, k in ((-.045, .9), (-.02, 1), (.05, .85), (.09, .45))], "cat", 1); t.hasil.append(c)
        t.hasil.append(kotak("kaca_spion", (kd - .379, s * (w + .1), zs + .1), (.006, .16, .1), "krom", .002)); t.hasil.append(kotak("tangkai", (kd - .3, s * (w - .02), zs + .04), (.06, .14, .035), "plastik"))
    e = x1; zl = d["hidung"] - .1
    t.tempel([(e, -w * .3, zl - .24), (e, w * .3, zl - .24), (e, w * .43, zl + .035), (e, -w * .43, zl + .035)], (-1, 0, 0), "plastik", .004, 12)  # kisi atas
    for k in range(-2, 4): t.tempel([(e, -w * (.35 + k * .02), zl - .13 + k * .045), (e, w * (.35 + k * .02), zl - .13 + k * .045), (e, w * (.35 + k * .02), zl - .12 + k * .045), (e, -w * (.35 + k * .02), zl - .12 + k * .045)], (-1, 0, 0), "krom", .012, 6)
    t.tempel([(e, -w * .5, zd + .1), (e, w * .5, zd + .1), (e, w * .46, zd + .27), (e, -w * .46, zd + .27)], (-1, 0, 0), "plastik", .004, 12)
    t.tempel([(e, -.23, zd + .2), (e, .23, zd + .2), (e, .23, zd + .32), (e, -.23, zd + .32)], (-1, 0, 0), "pelat", .02, 4)
    zp = d["buntut"] - .42; t.tempel([(x0, -.23, zp), (x0, .23, zp), (x0, .23, zp + .12), (x0, -.23, zp + .12)], (1, 0, 0), "pelat", .012, 4)
    t.tempel([(x0, -w * .85, zd + .06), (x0, w * .85, zd + .06), (x0, w * .85, zd + .17), (x0, -w * .85, zd + .17)], (1, 0, 0), "plastik", .01, 12)
    t.hasil.append(kotak("kolong", ((x0 + x1) / 2, 0, zd + .02), (x1 - x0 - .5, w * 1.7, .1), "celah"))
    if nama == "pikap":
        z = d["buntut"]; t.hasil.append(kotak("lantai", (-1.08, 0, z + .04), (1.94, w * 2, .06), "plastik"))
        for c, u in (((-1.08, w - .02, z + .22), (1.94, .04, .38)), ((-1.08, -w + .02, z + .22), (1.94, .04, .38)), ((-2.03, 0, z + .22), (.04, w * 2, .38)), ((-.13, 0, z + .22), (.04, w * 2, .38))): t.hasil.append(kotak("bak", c, u, "cat", .012))
        for y in (-.5, 0, .5): t.hasil.append(pipa("rak", [(-.13, y * w, z + .4), (-.13, y * w, d["atap"])], .016, "plastik"))
        t.hasil.append(pipa("rak", [(-.13, -w * .8, d["atap"]), (-.13, w * .8, d["atap"])], .018, "plastik"))
    if nama == "mikro":  # angkot pengumpan: buntut ungu miring, garis kota hijau, rak dan papan di atap
        bahan("ungu", (.25, .27, .82), .35, 0, 1.); bahan("toska", (.2, .75, .6), .5); bahan("muda", (.45, .72, .95), .5); bahan("limau", (.72, .82, .3), .5)
        for s in (-1, 1):
            t.tempel([(-1.93, 0, .3), (.55, 0, .3), (-.02, 0, 1.04), (-1.93, 0, 1.04)], (0, -s, 0), "ungu", .004, 16)
            for g in ([(-1.85, .8), (-1.78, .8), (-1.78, .62), (-1.6, .62), (-1.6, .98), (-1.55, 1.02), (-1.5, .98), (-1.5, .55)], [(-.78, .4), (-.66, .4), (-.66, .62), (-.54, .62), (-.54, .36)]): t.garis(g, s, .022, "toska", .009)
            for x, z, q, m in ((-.3, .62, .085, "muda"), (-.42, .43, .055, "limau")): t.garis([(x + math.cos(k) * q / 2, z + math.sin(k) * q / 2) for k in np.linspace(0, 2 * math.pi, 25)], s, q, m, .009)
            t.hasil.append(pipa("rel", [(.55, s * w * .62, za - .02), (.4, s * w * .62, za + .07), (-1.6, s * w * .62, za + .07), (-1.75, s * w * .62, za - .02)], .017, "krom"))
        for y, m in ((-.3, "muda"), (-.18, "ungu"), (.3, "toska")): t.tempel([(x1 - .02, y * w * 1.6 - .05, 1.02), (x1 - .02, y * w * 1.6 + .05, 1.02), (x1 - .02, y * w * 1.6 + .05, .97), (x1 - .02, y * w * 1.6 - .05, .97)], (-1, 0, 0), m, .012, 6)
        t.hasil.append(kotak("papan", (.72, 0, za + .1), (.22, .62, .17), "pelat", .03))
    if nama == "suv":
        for s in (-1, 1): t.hasil.append(pipa("rel", [(pd - .15, s * w * .68, za - .02), (pd - .3, s * w * .68, za + .06), (pb + .4, s * w * .68, za + .06), (pb + .25, s * w * .68, za - .02)], .017, "krom"))
    t.hasil = [h for h in t.hasil if h]
    gabung("Badan", [bawah, kabin] + t.hasil + (dalam(1, w, -.42, .42, .36, 1.7, 1.2) if nama == "mikro" else []))
    if nama == "mikro": pintu(1, -.42, .42, .36, 1.7, True)
    i = 0
    for x in d["poros"]:
        for s in (-1, 1): i += 1; roda("Roda%d" % i, x, s * (w - .015), d["r"], .2, d["jari"])


# ---------- Pintu yang bisa dibuka ----------

def dalam(sisi, W, x0, x1, z0, z1, jauh):
    """Ruang di balik pintu: lantai, langit-langit, dan tiga dinding, terbuka ke luar."""
    bahan("dalam", (.62, .64, .66), .7); bahan("lantai_dalam", (.2, .21, .23), .8); bahan("tiang", (.95, .72, .1), .4)
    a, b = sisi * (W - .1), sisi * (W - jauh); t = [(x, y, z) for x in (x0 - .02, x1 + .02) for y in (a, b) for z in (z0 - .01, z1 + .02)]
    d = [mesh("dalam", t, [(0, 4, 6, 2), (1, 3, 7, 5), (2, 6, 7, 3), (0, 2, 3, 1), (4, 5, 7, 6)], ["lantai_dalam"] + ["dalam"] * 4, 0)]
    for x in (x0 + .06, x1 - .06): d.append(pipa("tiang", [(x, sisi * (W - .5), z0), (x, sisi * (W - .5), z1)], .016, "tiang"))
    return d


def pintu(sisi, x0, x1, z0, z1, geser=False):
    """Kulit Badan di kotak itu dipotong jadi daun pintu terpisah: dua daun lipat berengsel di tepi, atau satu daun geser."""
    o = bpy.data.objects["Badan"]; bm = bmesh.new(); bm.from_mesh(o.data); tanda = [i for i, m in enumerate(o.data.materials) if m.name in ("dalam", "lantai_dalam", "tiang")]
    luar = lambda f: f.material_index not in tanda and f.calc_center_median().y * sisi > .55
    xt = [x0, x1] if geser else [x0, (x0 + x1) / 2, x1]
    for titik, arah in [((x, 0, 0), (1, 0, 0)) for x in xt] + [((0, 0, z), (0, 0, 1)) for z in (z0, z1)]:
        f = [f for f in bm.faces if luar(f)]; bmesh.ops.bisect_plane(bm, geom=f + list({e for q in f for e in q.edges}) + list({v for q in f for v in q.verts}), plane_co=titik, plane_no=arah, dist=1e-5)
    bm.to_mesh(o.data); buang = set()
    for i, (a, b) in enumerate(zip(xt, xt[1:])):
        def kena(f): c = f.calc_center_median(); return luar(f) and a < c.x < b and z0 < c.z < z1
        ambil = {f.index for f in bm.faces if kena(f)}; assert ambil; buang |= ambil
        n = o.copy(); n.data = o.data.copy(); n.name = "Pintu%d" % (i + 1); bpy.context.collection.objects.link(n)
        q = bmesh.new(); q.from_mesh(n.data); bmesh.ops.delete(q, geom=[f for f in q.faces if f.index not in ambil], context="FACES"); q.to_mesh(n.data); q.free()
        for x in bpy.context.selected_objects: x.select_set(False)
        n.select_set(True); bpy.context.view_layer.objects.active = n; bpy.ops.object.material_slot_remove_unused()
        bpy.context.scene.cursor.location = (b if i else a, max((v.co.y * sisi for v in n.data.vertices)) * sisi, 0); bpy.ops.object.origin_set(type="ORIGIN_CURSOR")
    bm.faces.ensure_lookup_table(); bmesh.ops.delete(bm, geom=[bm.faces[i] for i in buang], context="FACES"); bm.to_mesh(o.data); bm.free()


# ---------- Bus: lekuk badan 3D, gambar sisi dari alat/gambar.mjs ----------

def corak(o, nama, X, W, a, b):
    """Lembar dari alat/gambar.mjs dibungkus ke badan sepanjang 2X, dari tinggi b sampai a."""
    im = Image.open(os.path.join(GAMBAR, "bus_%s.png" % nama)).convert("RGB"); A = np.asarray(im).astype(float) / 255
    L = A @ np.array([.3, .59, .11]); jenuh = A.max(-1) - A.min(-1); kaca = np.clip((.36 - L) * 9, 0, 1) * np.clip((.2 - jenuh) * 12, 0, 1)
    orm = np.stack([np.ones_like(L), .34 - .29 * kaca, np.zeros_like(L)], -1); p1, p2 = os.path.join(TMP, nama + ".jpg"), os.path.join(TMP, nama + "_orm.jpg")
    im.save(p1, quality=92); Image.fromarray((orm * 255).astype("uint8")).save(p2, quality=90)
    m = bpy.data.materials.new("livery"); m.use_nodes = True; nt = m.node_tree; pr = next(x for x in nt.nodes if x.type == "BSDF_PRINCIPLED")
    t = nt.nodes.new("ShaderNodeTexImage"); t.image = bpy.data.images.load(p1); nt.links.new(t.outputs[0], pr.inputs["Base Color"])
    r = nt.nodes.new("ShaderNodeTexImage"); r.image = bpy.data.images.load(p2); r.image.colorspace_settings.name = "Non-Color"; sp = nt.nodes.new("ShaderNodeSeparateColor"); nt.links.new(r.outputs[0], sp.inputs[0]); nt.links.new(sp.outputs[1], pr.inputs["Roughness"]); nt.links.new(sp.outputs[2], pr.inputs["Metallic"])
    o.data.materials[0] = m
    uv = (o.data.uv_layers.active or o.data.uv_layers.new()).data
    for f in o.data.polygons:
        n = f.normal
        for li in f.loop_indices:
            x, y, z = o.data.vertices[o.data.loops[li].vertex_index].co; v = min(max((a - z) / (a - b), .004), .996) * 112
            if abs(n.z) > .8 and f.center.z > 2.6: q = (250, 280)
            elif n.x > .72: q = ((W - (-y)) / (2 * W) * 100, 228 + v)
            elif n.x < -.72: q = (110 + (W - y) / (2 * W) * 100, 228 + v)
            elif n.y < 0: q = (min(max((x + X) / (2 * X), .001), .999) * 480, v)   # sisi kanan = -y di Blender
            else: q = (min(max((X - x) / (2 * X), .001), .999) * 480, 114 + v)
            uv[li].uv = (q[0] / 480, 1 - q[1] / 340)


def rinci_bus(o, X, W, jendela, pintu_, kaca, muka, belakang, lampu, sambung):
    """Yang di foto terlihat timbul: lis karet kaca, bingkai pintu, celah panel, lampu, kisi mesin, bemper, dan pelat."""
    t = Badan([o]); d = t.hasil; z0, z1 = kaca
    for s in (-1, 1):
        for a, b in jendela:
            t.kotakan(s, a, b, z0, z1, lebar=.035, tebal=.01); t.bingkai([(a, 0, z1 - .3), (b, 0, z1 - .3)], (0, -s, 0), lebar=.022, mat="krom", tebal=.012)
        for a, b, bawah, atas, sisi in pintu_:
            if sisi not in (0, s): continue
            t.kotakan(s, a, b, bawah, atas, lebar=.05, tebal=.02); m = (a + b) / 2
            for x in ([m] if b - a > .86 or X > 5 else []): t.bingkai([(x, 0, bawah), (x, 0, atas)], (0, -s, 0), lebar=.045, tebal=.016)
        for x in sambung: t.garis([(x, .42), (x, z0 - .1)], s, .022, "celah", .006)
        t.garis([(-X + .25, z0 - .1), (X - .35, z0 - .1)], s, .02, "plastik", .008); t.garis([(-X + .3, .5), (X - .4, .5)], s, .06, "plastik", .016)
        t.garis([(sambung[0] + .2, .95), (sambung[0] + .8, .95), (sambung[0] + .8, .65), (sambung[0] + .2, .65), (sambung[0] + .2, .95)], s, .012, "celah", .006)
    y, a, b = muka; t.muka(1, -y, y, a, b, lebar=.045, tebal=.014)
    for y, z, r in lampu:
        for s in (-1, 1): t.lensa(s * y, z, r)
    y, a, b, (l0, l1, la, lb) = belakang; t.muka(-1, -y, y, a, b, lebar=.045, tebal=.014)
    for i in range(8): d.append(kotak("kisi_mesin", (-X - .005, 0, 1.02 + i * .08), (.03, 1.45 if X > 5 else 1.2, .028), "plastik", 0, (0, .5, 0)))
    t.muka(-1, -.8 if X > 5 else -.68, .8 if X > 5 else .68, .97, 1.66, lebar=.02, mat="celah", tebal=.004)
    for s in (-1, 1):
        d.append(kotak("rem", (-X + .012, s * (l0 + l1) / 2, (la + lb) / 2 + .1), (.07, l1 - l0, lb - la - .2), "lampu_rem", .02)); d.append(kotak("sein_b", (-X + .012, s * (l0 + l1) / 2, la + .085), (.07, l1 - l0, .15), "lampu_sein", .02))
        d.append(kotak("pemantul", (-X - .05, s * (W - .3), .43), (.03, .16, .05), "lampu_rem", .005)); d.append(kotak("kabut", (X + .035, s * (W - .32), .42), (.03, .16, .07), "lampu", .012))
    d.append(pipa("knalpot", [(-X + .3, -W + .35, .3), (-X - .07, -W + .35, .27)], .045, "baja"))
    for x in (-.45 * X, .32 * X): d.append(kotak("palka", (x + .9, 0, .0), (.7, .7, .06), "plastik", .02))
    atas = t.kena((.32 * X + .9, 0, 9), (0, 0, -1))[0].z
    for q in d[-2:]: q.data.transform(Matrix.Translation((0, 0, atas)))
    d.append(pipa("antena", [(X - .9, .5, atas - .02), (X - 1.05, .5, atas + .45)], .008, "plastik")); return d


def bus(nama):
    X, W, b, a = 6.0, 1.25, .32, 3.12
    def penampang(x, k, turun):  # sudut atas melengkung
        l = W * k; t = a - turun; q = [(0, b), (l * .9, b), (l, b + .06), (l, b + .7), (l, 1.6), (l, 2.45), (l * .985, t - .28), (l * .93, t - .1), (l * .82, t - .015), (l * .4, t), (0, t)]
        return [(x, y, z) for y, z in q] + [(x, -y, z) for y, z in q[-2:0:-1]]
    st = [(-X, .86, .14), (-X + .015, .93, .06), (-X + .07, .985, .02), (-X + .22, 1, 0), (-3, 1, 0), (0, 1, 0), (3, 1, 0), (X - .5, 1, 0), (X - .2, .985, .01), (X - .06, .93, .05), (X, .84, .12)]
    o = loft("badan", [penampang(*s) for s in st], "cat", 0)
    for v in o.data.vertices:  # kaca depan rebah sedikit
        if v.co.x > X - .55 and v.co.z > 1.4: v.co.x -= (v.co.z - 1.4) * .1 * (v.co.x - X + .55) / .55
    o.modifiers.new("s", "SUBSURF").levels = 2; terap(o)
    for f in o.data.polygons: f.use_smooth = True
    for x in (-3.55, 2.65):
        for s in (-1, 1):
            bpy.ops.mesh.primitive_cylinder_add(vertices=48, radius=.56, depth=.7, location=(x, s * 1.1, .47), rotation=(math.pi / 2, 0, 0)); c = bpy.context.object; c.data.materials.append(B["celah"])
            q = o.modifiers.new("b", "BOOLEAN"); q.object = c; q.solver = "EXACT"; q.material_mode = "TRANSFER"; terap(o); bpy.data.objects.remove(c)
    corak(o, nama, X, W, a, b)
    px = lambda q: q / 120 - 6
    d = [o] + rinci_bus(o, X, W, [(px(p), px(q)) for p, q in ((18, 140), (256, 360), (372, 537), (549, 632), (802, 891), (903, 1065), (1080, 1168), (1212, 1392))],
                        [(-4.8, -3.9, 1.02, 2.88, 0), (-.7, .65, 1.05, 2.86, 0), (4.8, 5.72, .42, 2.88, 1)], (1.69, 2.84), (1.08, 1.36, 2.5), (.97, 2.0, 2.78, (1.03, 1.18, .87, 1.77)), [(1.0, .8, .085), (.79, .8, .085)], (-2.25, -.88, 1.5, 3.45))
    if nama == "diesel":
        d.append(kotak("ac", (-1.2, 0, 3.2), (2.8, 1.65, .24), "putih", .06))
    else:
        d += [kotak("ac", (-3.6, 0, 3.24), (2.7, 1.85, .3), "putih", .07), kotak("baterai", (.2, 0, 3.21), (3.5, 1.75, .24), "putih", .06)]
        for i in range(9):
            for s in (-1, 1): d.append(kotak("kisi", (-4.6 + i * .25, s * .925, 3.24), (.15, .012, .09), "plastik", 0))
    for s in (-1, 1):
        d.append(pipa("tangkai", [(5.72, s * 1.12, 2.86), (6.12, s * 1.32, 2.92), (6.3, s * 1.42, 2.7), (6.3, s * 1.42, 2.45)], .024, "plastik"))
        d.append(kotak("spion", (6.3, s * 1.42, 2.2), (.13, .25, .54), "plastik", .045)); d.append(kotak("cermin", (6.232, s * 1.42, 2.22), (.008, .2, .42), "krom", .004))
        for x in (2.65, -3.55):
            v = []
            for a_ in np.linspace(-.1, math.pi + .1, 25): v += [(x + math.cos(a_) * R, s * 1.262, .47 + math.sin(a_) * R) for R in (.55, .6)]
            d.append(mesh("bibir", v, [(2 * i, 2 * i + 1, 2 * i + 3, 2 * i + 2) for i in range(24)], "plastik", 0))
        for x in (-5.2, -2, 0, 1.6, 4.6): d.append(kotak("sein", (x, s * 1.252, .62), (.09, .012, .035), "lampu_sein", 0))
    for y in (-.45, .45): d.append(pipa("wiper", [(6.02, y, 1.2), (6.0, y + .25, 1.42), (5.93, y + .6, 1.7)], .012, "plastik"))
    d.append(kotak("bemper", (5.96, 0, .4), (.14, 2.2, .2), "plastik", .05)); d.append(kotak("bemper2", (-5.97, 0, .42), (.12, 2.2, .22), "plastik", .05)); d.append(kotak("kolong", (0, 0, .36), (11, 2.3, .1), "celah", 0))
    letak = -1, -.66, .61, 1.09, 2.8
    d += dalam(-1, W, *letak[1:], 1.8); gabung("Badan", d); pintu(*letak); i = 0
    for x in (-3.55, 2.65):
        for s in (-1, 1): i += 1; roda("Roda%d" % i, x, s * 1.225, .48, .3, gaya="bus")


def bus_kecil(_):
    """Bus kecil lantai rendah, 7,4 m: pintu di depan roda depan dan di belakang roda belakang, tanpa pintu tengah yang tinggi."""
    X, W, b, a = 3.7, 1.08, .28, 2.85
    def penampang(x, k, turun):
        l = W * k; t = a - turun; q = [(0, b), (l * .9, b), (l, b + .06), (l, .98), (l, 1.5), (l * .995, 2.2), (l * .98, t - .28), (l * .93, t - .1), (l * .82, t - .015), (l * .4, t), (0, t)]
        return [(x, y, z) for y, z in q] + [(x, -y, z) for y, z in q[-2:0:-1]]
    st = [(-X, .86, .16), (-X + .02, .93, .07), (-X + .08, .985, .02), (-X + .25, 1, 0), (-1.5, 1, 0), (1.2, 1, 0), (X - .6, 1, 0), (X - .25, .985, .02), (X - .08, .93, .08), (X, .84, .18)]
    o = loft("badan", [penampang(*s) for s in st], "cat", 0)
    for v in o.data.vertices:
        if v.co.x > X - .45 and v.co.z > 1.3: v.co.x -= (v.co.z - 1.3) * .12 * (v.co.x - X + .45) / .45
    o.modifiers.new("s", "SUBSURF").levels = 2; terap(o)
    for f in o.data.polygons: f.use_smooth = True
    poros = (-1.44, 2.21)
    for x in poros:
        for s in (-1, 1):
            bpy.ops.mesh.primitive_cylinder_add(vertices=48, radius=.46, depth=.6, location=(x, s * .95, .38), rotation=(math.pi / 2, 0, 0)); c = bpy.context.object; c.data.materials.append(B["celah"])
            q = o.modifiers.new("b", "BOOLEAN"); q.object = c; q.solver = "EXACT"; q.material_mode = "TRANSFER"; terap(o); bpy.data.objects.remove(c)
    corak(o, "kecil", X, W, a, b); px = lambda q: q / 1440 * 7.4 - 3.7
    d = [o] + rinci_bus(o, X, W, [(px(p), px(q)) for p, q in ((36, 156), (340, 466), (477, 623), (637, 890), (904, 1244))], [(px(160), px(326), .4, 2.42, 0), (2.74, 3.56, .4, 2.42, 0)], (1.77, 2.67), (.92, 1.4, 2.36), (.85, 1.8, 2.6, (.83, .96, .8, 1.47)), [(.84, .785, .075), (.65, .785, .075)], (-.5, .8, 1.62)) + [kotak("ac", (-.9, 0, 2.93), (2.2, 1.35, .22), "putih", .06), kotak("bemper", (3.66, 0, .38), (.12, 1.8, .18), "plastik", .05), kotak("bemper2", (-3.67, 0, .38), (.1, 1.8, .18), "plastik", .04), kotak("kolong", (0, 0, .32), (6.6, 1.9, .1), "celah", 0)]
    for s in (-1, 1):
        d.append(pipa("tangkai", [(3.4, s * 1.0, 2.5), (3.75, s * 1.16, 2.52), (3.92, s * 1.22, 2.25)], .022, "plastik")); d.append(kotak("spion", (3.92, s * 1.22, 2.0), (.11, .22, .5), "plastik", .04)); d.append(kotak("cermin", (3.86, s * 1.22, 2.01), (.008, .17, .4), "krom", .004))
        for x in poros:
            v = []
            for q in np.linspace(-.1, math.pi + .1, 25): v += [(x + math.cos(q) * R, s * 1.092, .38 + math.sin(q) * R) for R in (.45, .49)]
            d.append(mesh("bibir", v, [(2 * k, 2 * k + 1, 2 * k + 3, 2 * k + 2) for k in range(24)], "plastik", 0))
    for y in (-.35, .35): d.append(pipa("wiper", [(3.72, y, 1.2), (3.71, y + .2, 1.34), (3.67, y + .45, 1.55)], .011, "plastik"))
    d += dalam(1, W, 2.75, 3.55, .36, 2.42, 1.5); gabung("Badan", d); pintu(1, 2.75, 3.55, .36, 2.42); i = 0
    for x in poros:
        for s in (-1, 1): i += 1; roda("Roda%d" % i, x, s * 1.055, .38, .25, gaya="bus")


# ---------- Motor matik ----------

def motor(nama):
    d = []; T = lambda n, c, mat, h=2: d.append(loft(n, c, mat, h))
    if nama == "bebek":
        T("buntut", [bulat(-.9, 0, .74, 0, .03, .03, "x", 10), bulat(-.82, 0, .72, 0, .08, .06, "x", 10), bulat(-.55, 0, .64, 0, .105, .11, "x", 10), bulat(-.25, 0, .56, 0, .1, .14, "x", 10), bulat(.0, 0, .5, 0, .08, .1, "x", 10), bulat(.2, 0, .5, 0, .05, .06, "x", 10), bulat(.4, 0, .66, 0, .05, .07, "x", 10)], "cat")
        for s in (-1, 1): T("sayap", [bulat(.2, s * .15, .36, .05, .012, 0, "z", 10), bulat(.3, s * .19, .5, .1, .018, 0, "z", 10), bulat(.36, s * .17, .66, .11, .02, 0, "z", 10), bulat(.38, s * .1, .82, .06, .03, 0, "z", 10), bulat(.36, s * .05, .92, .03, .03, 0, "z", 10)], "cat")
        T("mesin", [bulat(-.2, 0, .3, 0, .09, .07, "x", 10), bulat(-.05, 0, .32, 0, .12, .11, "x", 10), bulat(.15, 0, .34, 0, .1, .09, "x", 10), bulat(.28, 0, .37, 0, .06, .06, "x", 10)], "baja")
        d.append(pipa("pijak", [(-.02, -.26, .31), (-.02, .26, .31)], .018, "karet")); d.append(pipa("lengan", [(-.1, .1, .36), (-.64, .1, .3)], .025, "baja"))
    else:  # skutik matic masa kini: moncong runcing di atas roda, lampu V, bodi dua warna, mesin terbuka di bawah
        T("buntut", [bulat(-.95, 0, .845, 0, .018, .014, "x", 12), bulat(-.86, 0, .81, 0, .075, .036, "x", 12), bulat(-.6, 0, .705, 0, .135, .08, "x", 12, 3.4), bulat(-.3, 0, .62, 0, .155, .11, "x", 12, 3.4), bulat(-.1, 0, .56, 0, .14, .135, "x", 12, 3.4), bulat(.0, 0, .5, 0, .11, .11, "x", 12)], "cat")
        T("kolong", [bulat(-.7, 0, .6, 0, .08, .03, "x", 10), bulat(-.45, 0, .53, 0, .125, .07, "x", 10), bulat(-.15, 0, .44, 0, .135, .1, "x", 10), bulat(.0, 0, .38, 0, .13, .08, "x", 10)], "plastik")
        T("dek", [bulat(-.2, 0, .33, 0, .13, .06, "x", 10), bulat(.0, 0, .32, 0, .165, .045, "x", 10, 4), bulat(.25, 0, .32, 0, .165, .045, "x", 10, 4), bulat(.34, 0, .36, 0, .13, .06, "x", 10)], "plastik")
        for s in (-1, 1): T("lis", [bulat(-.12, s * .15, .345, 0, .018, .03, "x", 8), bulat(.1, s * .17, .325, 0, .016, .034, "x", 8), bulat(.28, s * .165, .345, 0, .016, .045, "x", 8), bulat(.35, s * .14, .42, 0, .012, .03, "x", 8)], "cat")
        def perisai(z, xd, xs, w): h = [(xd, 0), (xd - .006, .3 * w), (xd * .72 + xs * .28, .68 * w), (xs + .012, .97 * w), (xs - .02, .98 * w), (xs - .03, .5 * w), (xs - .03, 0)]; return [(x, y, z) for x, y in h] + [(x, -y, z) for x, y in h[-2:0:-1]]
        T("tameng", [perisai(*q) for q in ((.31, .33, .3, .1), (.42, .345, .31, .15), (.54, .385, .33, .195), (.62, .455, .35, .22), (.68, .505, .355, .23), (.77, .505, .345, .225), (.86, .455, .325, .19), (.93, .385, .3, .13), (.98, .33, .285, .085))], "cat")
        T("dada", [bulat(.27, 0, .36, .03, .12, 0, "z", 12), bulat(.3, 0, .6, .045, .19, 0, "z", 12, 3.4), bulat(.285, 0, .8, .045, .18, 0, "z", 12, 3.4), bulat(.25, 0, .93, .03, .08, 0, "z", 12)], "plastik")
        d.append(kotak("laci", (.247, -.09, .76), (.012, .13, .1), "celah", .008)); d.append(kotak("kunci", (.24, .08, .84), (.015, .045, .045), "baja", .01)); d.append(pipa("gantungan", [(.25, 0, .72), (.22, 0, .7), (.23, 0, .74)], .006, "krom"))
        t = Badan([o for o in d if o.name.startswith(("tameng", "buntut"))])
        for s in (-1, 1):
            V = lambda *q: [(0, s * y, z) for y, z in q]
            t.tempel(V((.0, .79), (.205, .85), (.2, .725), (.0, .645)), (-1, 0, 0), "plastik", .006, 14); t.tempel(V((.022, .765), (.19, .825), (.182, .755), (.022, .69)), (-1, 0, 0), "lampu", .016, 12)
            t.tempel(V((.13, .7), (.205, .705), (.19, .655), (.12, .665)), (-1, 0, 0), "lampu_sein", .012, 8); t.tempel(V((.0, .625), (.1, .64), (.07, .585), (.0, .57)), (-1, 0, 0), "celah", .003, 8)
            t.tempel([(-.12, 0, .66), (-.52, 0, .755), (-.56, 0, .725), (-.14, 0, .6)], (0, -s, 0), "strip", .002, 14); t.tempel([(-.2, 0, .575), (-.66, 0, .715), (-.68, 0, .695), (-.22, 0, .545)], (0, -s, 0), "plastik", .002, 14)
            t.garis([(-.02, .6), (-.3, .69), (-.62, .77), (-.86, .83)], s, .006); t.garis([(-.42, .73), (-.46, .63)], s, .006); t.garis([(.36, .5), (.4, .62), (.42, .74), (.4, .88)], s, .006)
        d += t.hasil
        # blok CVT kiri, silinder bersirip, saringan udara, dan peredam kejut
        d.append(kotak("cvt", (-.41, .125, .3), (.42, .075, .1), "mesin_abu", .025)); d += [bubut("tutup", [(.075, r_ * .98), (.17, r_), (.182, r_ * .82), (.184, .001)], "mesin_abu", 22, (x, 0, z)) for x, z, r_ in ((-.2, .305, .085), (-.62, .29, .075))]
        d += [bubut("baut", [(.18, .011), (.192, .011), (.192, .001)], "baja", 8, (x, 0, z)) for x, z in ((-.2, .305), (-.62, .29), (-.33, .335), (-.33, .27), (-.48, .33), (-.48, .265))]
        d.append(kotak("bak_mesin", (-.16, 0, .29), (.26, .17, .17), "mesin_abu", .03)); d += [kotak("sirip", (-.0 + i * .022, 0, .3), (.008, .16, .13), "baja", 0) for i in range(5)]
        d.append(kotak("saringan", (-.5, .13, .43), (.3, .09, .1), "plastik", .025)); d.append(pipa("selah", [(-.3, .19, .3), (-.27, .215, .24), (-.33, .23, .21)], .009, "baja"))
        d.append(pipa("per", [(-.69 + .1 * i / 40 + math.cos(i * .95) * .028, .15 + math.sin(i * .95) * .028, .38 + .28 * i / 40) for i in range(41)], .006, "lampu_rem", 4)); d.append(pipa("as_per", [(-.69, .15, .34), (-.59, .15, .68)], .012, "baja"))
        d.append(pipa("standar", [(-.1, .13, .25), (-.2, .17, .22), (-.34, .18, .2)], .011, "baja")); d.append(kotak("pelindung", (-.62, -.232, .38), (.26, .008, .075), "krom", .003, (0, .12, 0)))
        T("spakbor_b", [bulat(-.45, .0, .575, 0, .05, .015, "x", 10), bulat(-.65, .0, .6, 0, .06, .015, "x", 10), bulat(-.85, .0, .5, 0, .055, .012, "x", 10), bulat(-.93, .0, .4, 0, .05, .01, "x", 10)], "plastik")
    T("jok", [bulat(-.8, 0, .83, 0, .07, .03, "x", 10), bulat(-.7, 0, .82, 0, .115, .05, "x", 10), bulat(-.4, 0, .775, 0, .13, .055, "x", 10), bulat(-.12, 0, .745, 0, .1, .055, "x", 10), bulat(-.02, 0, .72, 0, .06, .035, "x", 10)], "jok")
    T("sepatbor", [bulat(.45, 0, .52, 0, .04, .02, "x", 10), bulat(.55, 0, .595, 0, .06, .025, "x", 10), bulat(.68, 0, .6, 0, .065, .025, "x", 10), bulat(.83, 0, .53, 0, .055, .02, "x", 10), bulat(.92, 0, .43, 0, .035, .015, "x", 10)], "cat")
    T("knalpot", [bulat(-.85, -.17, .4, 0, .03, .035, "x", 10), bulat(-.82, -.17, .39, 0, .055, .065, "x", 10), bulat(-.5, -.17, .35, 0, .055, .065, "x", 10), bulat(-.4, -.16, .32, 0, .03, .03, "x", 10)], "plastik")
    # batok setang menyatu dengan leher; setang keluar dari sisi kiri dan kanannya
    T("leher", [bulat(.33, 0, .84, .07, .1, 0, "z", 12), bulat(.3, 0, .93, .07, .09, 0, "z", 12), bulat(.28, 0, 1.03, .07, .1, 0, "z", 12)], "cat")
    T("batok", [bulat(.15, 0, 1.075, 0, .09, .02, "x", 12), bulat(.18, 0, 1.06, 0, .16, .045, "x", 12), bulat(.25, 0, 1.045, 0, .2, .068, "x", 12), bulat(.33, 0, 1.025, 0, .185, .08, "x", 12), bulat(.4, 0, 1.0, 0, .14, .074, "x", 12), bulat(.43, 0, .99, 0, .115, .06, "x", 12)], "cat")
    if nama == "bebek":
        T("bingkai", [bulat(.405, 0, .995, 0, .101, .072, "x", 14), bulat(.442, 0, .988, 0, .097, .068, "x", 14)], "plastik", 1); T("lampu", [bulat(.42, 0, .99, 0, .085, .058, "x", 14), bulat(.45, 0, .986, 0, .0825, .055, "x", 14), bulat(.462, 0, .985, 0, .06, .038, "x", 14)], "lampu", 1)
    else:
        T("visor", [bulat(.39, 0, 1.01, 0, .115, .05, "x", 14), bulat(.425, 0, 1.0, 0, .095, .04, "x", 14), bulat(.436, 0, .995, 0, .06, .02, "x", 14)], "plastik", 1)
    d.append(kotak("panel", (.185, 0, 1.105), (.09, .16, .02), "plastik", .008, (0, .35, 0)))
    T("rem", [bulat(-.86, 0, .78, 0, .095, .042, "x", 12), bulat(-.915, 0, .78, 0, .085, .036, "x", 12), bulat(-.935, 0, .78, 0, .05, .02, "x", 12)], "lampu_rem", 1)
    d.append(pipa("setang", [(.2, -.33, 1.03), (.27, -.17, 1.05), (.27, .17, 1.05), (.2, .33, 1.03)], .013, "plastik"))
    for s in (-1, 1):
        d.append(pipa("gagang", [(.22, s * .25, 1.04), (.17, s * .37, 1.02)], .021, "karet")); d.append(pipa("garpu", [(.64, s * .065, .3), (.5, s * .06, .62), (.44, s * .05, .75)], .02, "baja"))
        d.append(pipa("t", [(.26, s * .2, 1.06), (.22, s * .26, 1.2)], .007, "plastik")); d.append(kotak("spion", (.215, s * .28, 1.25), (.02, .13, .08), "plastik", .02)); d.append(kotak("c", (.203, s * .28, 1.25), (.004, .11, .062), "krom", .002))
        d.append(pipa("pegangan", [(-.45, s * .15, .78), (-.8, s * .12, .85), (-.88, 0, .86)], .012, "baja")); d.append(kotak("sein", (.4, s * .155, .995), (.05, .035, .04), "lampu_sein", .01)); d.append(kotak("sein2", (-.87, s * .115, .775), (.05, .04, .04), "lampu_sein", .01))
    d.append(kotak("pelat", (-.93, 0, .55), (.008, .2, .1), "pelat", 0)); d.append(kotak("spb", (-.88, 0, .5), (.06, .1, .25), "plastik", .02, (0, .35, 0)))
    if nama == "matic_boks":
        B["hijau"] = bahan("hijau", (.06, .42, .16), .7); d.append(kotak("tas", (-.72, 0, 1.08), (.46, .46, .46), "hijau", .04)); d.append(kotak("lis", (-.72, 0, 1.24), (.467, .467, .03), "pelat", .004))
    gabung("Badan", d); r = .3 if nama == "bebek" else .285; d = []; roda("Roda1", -.62, .05, r, .08 if nama == "bebek" else .1, 5, "motor"); roda("Roda2", .64, .045, r, .07 if nama == "bebek" else .085, 5, "motor")


with tempfile.TemporaryDirectory() as TMP:
    for n in NAMA or [*MOBIL, "matic", "matic_boks", "bebek", "sag_biru", "sag_merah", "byd", "diesel", "bus_kecil"]:
        siapkan(); bahan("putih", (.9, .91, .91), .4)
        (bus_kecil if n == "bus_kecil" else mobil if n in MOBIL else motor if n.startswith(("matic", "bebek")) else bus)(n)
        nama = n if not n.startswith(("sag", "byd", "diesel")) else "bus_" + n
        bpy.ops.export_scene.gltf(filepath=os.path.join(HASIL, nama + ".glb"), export_format="GLB", export_animations=False)
        print("JADI", nama, sum(len(o.data.loop_triangles) or len(o.data.polygons) for o in bpy.data.objects if o.type == "MESH"), os.path.getsize(os.path.join(HASIL, nama + ".glb")) // 1024, "KB")
