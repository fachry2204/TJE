"""Tokoh bergaya sinematik: kepala, rambut, baju, dan sepatu dipahat dari rumus; tangan, kaki, dan rangka dari MakeHuman/MPFB (CC0).
Jalankan: BLENDER_USER_EXTENSIONS=... python tokoh.py FOLDER_MAKEHUMAN FOLDER_BVH FOLDER_HASIL nama [nama...]
Daftar tokoh ada di daftar_tokoh.py. Semua wajah karangan.
"""
import sys, os, math
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import manusia as M
from pahat import *
from mathutils import Matrix, Vector
from mathutils.bvhtree import BVHTree
from PIL import Image
from bl_ext.user_default.mpfb.services.humanservice import HumanService
from bl_ext.user_default.mpfb.services.targetservice import TargetService

BAWAAN = dict(g=1, u=.45, w=.48, m=.52, t=.5, kulit=(.80, .56, .42), rambut="quiff", warna_rambut=(.055, .04, .038), benih=1, mata=1., rahang=1., pipi=1., hidung=1., alis=1., bibir=1., telinga=1., senyum=1.,
    lengan="pendek", masuk=0, longgar=1., bawah="celana", sepatu="kets")


JATAH = {"kain": 5200, "rambut": 1900, "kulit": 1600, "kilap": 700}  # segitiga per bagian, supaya laptop biasa kuat


def ringankan(o, jatah):
    """Kurangi segitiga; arah permukaan tetap diambil dari bentuk halusnya supaya cahaya tidak berubah."""
    jml = sum(len(q.vertices) - 2 for q in o.data.polygons)
    if jml <= jatah: return
    p = titik_dari(o); n = np.empty(len(p) * 3); o.data.vertices.foreach_get("normal", n); n = n.reshape(-1, 3)
    bpy.context.view_layer.objects.active = o; m = o.modifiers.new("d", "DECIMATE"); m.ratio = jatah / jml
    while o.modifiers[0] != m: bpy.ops.object.modifier_move_up(modifier="d")
    bpy.ops.object.modifier_apply(modifier="d"); nn = n[cKDTree(p).query(titik_dari(o), 4)[1]].mean(1); nn /= np.maximum(np.linalg.norm(nn, axis=1, keepdims=True), 1e-6)
    for f in o.data.polygons: f.use_smooth = True
    o.data.normals_split_custom_set_from_vertices(nn.tolist())


class Pembuat:
    def __init__(s, nama, t):
        s.nama = nama; s.t = {**BAWAAN, **t}; t = s.t; s.acak = np.random.default_rng(t["benih"]); s.benda = []; s.morf = {}
        [bpy.data.objects.remove(o) for o in list(bpy.data.objects)]; [bpy.data.materials.remove(m) for m in list(bpy.data.materials)]
        h = s.h = HumanService.create_human(macro_detail_dict=dict(gender=float(t["g"]), age=t["u"], muscle=t["m"], weight=t["w"], proportions=.6, height=t["t"], cupsize=.4, firmness=.6, race=dict(asian=1.0, caucasian=0.0, african=0.0)))
        TargetService.bake_targets(h); s.rig = HumanService.add_builtin_rig(h, "cmu_mb"); s.T = {b.name: np.array(b.head_local) for b in s.rig.data.bones}
        T = s.T; s.s = T["Hips"][2] / .831; gi = h.vertex_groups["body"].index
        badan = {v.index for v in h.data.vertices if any(x.group == gi for x in v.groups)}; s.co = titik_dari(h)
        s.tinggi = s.co[list(badan), 2].max(); s.K = t.get("kepala", 1.15 if t["u"] >= .3 else 1.08) * (1 if t["g"] else .96)
        # jarak ke badan: jala badan dirapatkan, lalu bidang singgung titik terdekat
        bm = bmesh.new(); bm.from_mesh(h.data); bm.verts.ensure_lookup_table(); bmesh.ops.delete(bm, geom=[v for v in bm.verts if v.index not in badan], context="VERTS")
        d = bpy.data.meshes.new("b"); bm.to_mesh(d); bm.free(); o = bpy.data.objects.new("b", d); bpy.context.collection.objects.link(o); bpy.context.view_layer.objects.active = o
        q = o.modifiers.new("s", "SUBSURF"); q.levels = 2; bpy.ops.object.modifier_apply(modifier="s"); s.bp = titik_dari(o); s.bn = np.empty(len(s.bp) * 3); o.data.vertices.foreach_get("normal", s.bn); s.bn = s.bn.reshape(-1, 3)
        bpy.data.objects.remove(o); s.pohon = cKDTree(s.bp); s.badan = badan
        s.wt = cKDTree(s.co[sorted(badan)]); urut = sorted(badan); nama_t = [g.name for g in h.vertex_groups]; tulang = {b.name for b in s.rig.data.bones}; s.tulang = [b.name for b in s.rig.data.bones]; ix = {n: i for i, n in enumerate(s.tulang)}
        s.W = np.zeros((len(urut), len(s.tulang)), np.float32)
        for i, v in enumerate(urut):
            for g in h.data.vertices[v].groups:
                if nama_t[g.group] in tulang: s.W[i, ix[nama_t[g.group]]] = g.weight
        s.W /= np.maximum(s.W.sum(1, keepdims=True), 1e-6)
        s.tengah = T["Spine1"][1] * .3; s.O = np.array([0, T["Neck"][1] - .022 * s.s, T["Neck"][2] + (.158 if t["u"] >= .3 else .137) * s.K])

    def jarak_badan(s, k, sigma=1.):
        k0, k = k, Kisi(k.lo, k.lo + (k.n + 1) * k.h, k.h * 2); q = k.titik()  # dihitung di kisi separuh rapat, lalu diperhalus: delapan kali lebih cepat
        d, i = s.pohon.query(q, distance_upper_bound=.16); jauh = i == len(s.bp); i[jauh] = 0
        r = np.einsum("ij,ij->i", q - s.bp[i], s.bn[i]); d = np.where(jauh, .16, np.where(np.abs(r) > d * .55, r, np.sign(r) * d)).astype(np.float32)
        d = ndimage.gaussian_filter(d.reshape(tuple(k.n)), sigma / 2); return ndimage.map_coordinates(d, np.meshgrid(*[np.arange(n) / 2 for n in k0.n], indexing="ij"), order=1, mode="nearest")

    def pasang(s, o, bobot=None, warna=None):
        """Daftarkan benda: bobot tulang, warna titik (dikali bayangan sela nanti), dan UV."""
        n = len(o.data.vertices); p = titik_dari(o)
        if bobot is None:
            d, i = s.wt.query(p, 6); w = 1 / np.maximum(d, .004) ** 2; bobot = np.einsum("ij,ijk->ik", w / w.sum(1, keepdims=True), s.W[i])
        elif isinstance(bobot, str): w = np.zeros((n, len(s.tulang))); w[:, s.tulang.index(bobot)] = 1; bobot = w
        if not o.data.uv_layers: uv_kotak(o)
        s.benda.append((o, bobot, np.ones((n, 3)) if warna is None else warna)); return o

    def campur(s, p, ke, b):
        """Bobot badan terdekat dicampur ke satu tulang sebesar b."""
        d, i = s.wt.query(p, 6); w = 1 / np.maximum(d, .004) ** 2; W = np.einsum("ij,ijk->ik", w / w.sum(1, keepdims=True), s.W[i]); b = np.asarray(b)[:, None]
        W = W * (1 - b); W[:, s.tulang.index(ke)] += b[:, 0]; return W

    # ---------------------------------------------------------------- kepala
    def kepala(s):
        t, K, O = s.t, s.K, s.O; anak = float(np.clip((.33 - t["u"]) / .25, 0, 1)); wanita = 1 - t["g"]; rj, pp = t["rahang"] * (.95 - .09 * wanita), t["pipi"] * (.95 + .15 * anak + .02 * wanita)
        L = s.L = lambda x, y, z: O + K * np.array([x, y, z]); bawah = s.T["LeftArm"][2] + .012 * s.s
        k = s.kk = Kisi((-.135 * K, O[1] - .16 * K, bawah), (.135 * K, O[1] + .15 * K, O[2] + .155 * K), .0026 * K); B = lambda c, r: k.bola(L(*c), np.array(r) * K if np.ndim(r) else r * K)
        d = B((0, .014, .034), (.090, .102, .090)); d = gabung(d, B((0, -.012, -.022), (.078 * (.5 + .5 * rj), .078, .078)), .05 * K)
        d = gabung(d, B((0, -.046, -.083), (.034 * rj, .030, .025)), .06 * K)
        for q in (-1, 1):
            d = gabung(d, B((q * .046 * pp, -.046, -.036), .034 * pp), .045 * K); d = gabung(d, B((q * .058 * rj, -.004, -.060), .018), .05 * K)
        d = gabung(d, B((0, -.062, .048), (.055, .030, .034)), .04 * K)
        # hidung
        hd = t["hidung"]; d = gabung(d, k.ruas(L(0, -.080, .012), L(0, -.099, -.024), .006 * K, .009 * K), .022 * K); d = gabung(d, B((0, -.103, -.029), (.0125 * hd, .0115, .0105)), .012 * K)
        for q in (-1, 1): d = gabung(d, B((q * .0125 * hd, -.093, -.031), (.0075, .009, .0072)), .008 * K); d = potong(d, B((q * .0062 * hd, -.1, -.0405), (.0034, .0052, .003)), .004 * K)
        # bibir dan lekuk di sekitar mulut
        zb = s.zb = -.0655; by = t["bibir"]; d = potong(d, B((0, -.1035, -.049), (.004, .007, .008)), .012 * K)
        d = gabung(d, B((0, -.0835, zb + .0045), (.021, .0125, .0065 * by)), .008 * K); d = gabung(d, B((0, -.082, zb - .0062), (.0165, .0125, .0075 * by)), .008 * K); d = potong(d, B((0, -.0985, zb - .0185), (.014, .008, .005)), .012 * K)
        # mata: gundukan kelopak lalu lubang berbentuk kacang almon
        m = s.m = t["mata"] * (1 + .10 * anak + .05 * wanita); s.mata_p = [(q * .0365, -.0585, -.001) for q in (1, -1)]; R = s.Rm = .0262 * m; s.a, s.b = .0212 * m, .0150 * m * (1.03 if wanita else .97)
        for c in s.mata_p:
            d = potong(d, B((c[0], -.098, -.002), (.026, .014, .022)), .03 * K); d = gabung(d, B(c, R + .0032), .008 * K)
        for c in s.mata_p: d = potong(d, np.maximum(s.almon(k, c, 0), (k.y - L(*c)[1] + .001) ), .0016 * K)
        for c in s.mata_p: d = potong(d, B(c, R + .0004), .001 * K)
        # telinga
        for q in (-1, 1):
            e = t["telinga"]; c = np.array([q * .0945, .012, -.008]); u = B(c, (.0085, .0195 * e, .0275 * e)); u = gabung(u, B(c + [q * -.004, -.006, -.021], (.006, .009, .009)), .012 * K); u = potong(u, B(c + [q * .0075, -.003, .002], (.0065, .0115 * e, .0175 * e)), .005 * K)
            d = gabung(d, u, .009 * K)
        # leher menyatu ke dada
        lh = (.0425 if t["g"] else .037) * (1 - .12 * anak) * K; dk = B((0, -.046, -.083), .001); n = s.T["Neck"]
        d = gabung(d, k.ruas(L(0, .018, -.055), (0, n[1] + .012 * s.s, n[2] - .05 * s.s), lh, lh * 1.12), .022 * K); s.dkepala = d.copy()
        bd = s.jarak_badan(k, 1.5); d = gabung(d, np.where(np.broadcast_to(k.z, bd.shape) < n[2] + .015 * s.s, bd + .002, 1.), .03 * s.s)
        s.dk = d; o = jala(k, d, "kulit", t["kulit"], .5, segitiga=3600); p = titik_dari(o); q = (p - O) / K; s.q = q
        g = lambda c, r: np.exp(-(((q - np.array(c)) / r) ** 2).sum(1))
        w = np.ones((len(p), 3)); tambah = lambda b, c: w.__imul__(1 - b[:, None] * (1 - np.array(c)))
        for z in (1, -1): tambah(.55 * g((z * .05, -.075, -.034), .024), (1.06, .74, .68)); tambah(.5 * g((z * .1, .012, -.008), (.014, .02, .026)), (1., .72, .64)); tambah(.35 * g((z * .0365, -.085, .012), (.024, .03, .01)), (.92, .78, .72))
        tambah(.45 * g((0, -.108, -.029), .014), (1.04, .74, .68))
        bz = np.exp(-(((q[:, 2] - zb + .0004) / (.0092 * by)) ** 4) - (q[:, 0] / .0225) ** 6) * (q[:, 1] < -.07); tambah(bz * (.75 if wanita else .42), (.98, .60, .56) if wanita else (.95, .70, .64))
        if t.get("janggut"): tambah(.55 * np.exp(-((q[:, 0] / .017) ** 4) - (((q[:, 2] + .092) / .013) ** 4)) * (q[:, 1] < -.04), (.35, .3, .3))
        if t["u"] > .65:
            for z in (1, -1): tambah(.4 * np.exp(-((np.abs(q[:, 0] * z - .035 - .35 * (-.04 - q[:, 2])) / .0022) ** 2)) * ((q[:, 2] < -.036) & (q[:, 2] > -.066) & (q[:, 1] < -.05)), (.75, .66, .62))
        H = s.tulang.index("Head"); bb = s.campur(p, "Head", halus(p[:, 2], n[2] + .01 * s.s, n[2] + .055 * s.s))
        s.pasang(o, bb, np.clip(w, 0, 1.06)); o["kepala"] = 1
        # ekspresi: geseran titik di sekitar mulut dan pipi
        sn, bk = np.zeros_like(p), np.zeros_like(p)
        for z in (1, -1):
            sn += g((z * .022, -.082, zb), (.012, .02, .012))[:, None] * np.array([z * .0045, .002, .0055]); sn += g((z * .043, -.07, -.036), .022)[:, None] * np.array([z * .002, -.003, .004])
        bk += (halus(-q[:, 2], -zb + .001, -zb + .006) * np.exp(-(q[:, 0] / .045) ** 4) * halus(-q[:, 1], .015, .06) * (q[:, 2] > -.13))[:, None] * np.array([0, .003, -.0135])
        s.morf[o.name] = {"senyum": sn * K, "buka": bk * K}
        s.muka(anak, wanita)

    def almon(s, k, c, tutup):
        """Bukaan mata di bidang x-z, sudut luar sedikit naik."""
        x = (k.x - s.L(*c)[0]) / s.K * np.sign(c[0]); z = (k.z - s.L(*c)[2]) / s.K - .06 * x; a, b = s.a, s.b
        return ((np.abs(x / a) ** 2.2 + np.abs(np.where(z > 0, z / b, z / (b * .92))) ** 2.) ** .5 - 1) * b * s.K

    def tepi_almon(s, u, naik):
        """Titik (x, z) di tepi bukaan untuk u -1..1 (dalam ke luar); naik 1 = kelopak atas, -1 = bawah."""
        x = u * s.a; b = s.b if naik > 0 else s.b * .92; return x, naik * b * np.sqrt(np.maximum(1 - np.abs(u) ** 2.2, 0)) + .06 * x

    def di_bola(s, c, x, z, r):
        """Titik di permukaan bola mata berjari-jari r untuk geseran (x, z) dari pusat, sisi depan."""
        x = np.asarray(x) * np.sign(c[0]); y = -np.sqrt(np.maximum(r * r - x * x - np.asarray(z) ** 2, 1e-8)); return s.O + s.K * np.stack([c[0] + x, c[1] + y, c[2] + z], -1)

    def di_muka(s, x, z, naik=.0):
        """Titik di permukaan muka pada (x, z), ditarik dari depan."""
        x, z = np.broadcast_arrays(np.asarray(x, float), np.asarray(z, float)); y = np.linspace(-.13, .0, 90); p = s.O + s.K * np.stack([np.repeat(x.ravel()[:, None], 90, 1), np.repeat(y[None], x.size, 0), np.repeat(z.ravel()[:, None], 90, 1)], -1)
        d = s.kk.baca(s.dk, p.reshape(-1, 3)).reshape(-1, 90); i = np.argmax(d < 0, 1); i = np.where((d < 0).any(1), np.maximum(i, 1), 45); r = np.arange(len(i)); a, b = d[r, i - 1], d[r, i]
        yy = y[i - 1] + (y[1] - y[0]) * np.clip(a / np.maximum(a - b, 1e-9), 0, 1) - naik; return (s.O + s.K * np.stack([x.ravel(), yy, z.ravel()], -1)).reshape(*x.shape, 3)

    def lembar(s, nama, f0, morf, n, m, warna, kasar, bobot="Head", uv=False):
        """Lembar berparameter u -1..1, v 0..1 supaya bisa berubah bentuk (kelopak, bulu mata, mulut, alis)."""
        u, v = np.meshgrid(np.linspace(-1, 1, n), np.linspace(0, 1, m), indexing="ij"); p = f0(u, v).reshape(-1, 3); f = [(i * m + j, i * m + j + 1, (i + 1) * m + j + 1, (i + 1) * m + j) for i in range(n - 1) for j in range(m - 1)]
        c, e = p[f[len(f) // 2][0]], np.cross(p[f[len(f) // 2][1]] - p[f[len(f) // 2][0]], p[f[len(f) // 2][3]] - p[f[len(f) // 2][0]])
        if e[1] > 0: f = [q[::-1] for q in f]
        o = dari(nama, p, f, warna, kasar, uv=np.stack([(u.ravel() + 1) / 2, v.ravel()], -1)); s.pasang(o, bobot); s.morf[o.name] = {a: (b(u, v).reshape(-1, 3) - p) for a, b in morf.items()}; return o

    def muka(s, anak, wanita):
        t, K = s.t, s.K; R = s.Rm; kul = np.array(t["kulit"]); rb = np.array(t["warna_rambut"])
        # bola mata
        y, x = np.mgrid[-1:1:512j, -1:1:512j]; y = -y; J = .55; a = np.ones((512, 512, 3)) * np.array([.93, .925, .91]); d = np.hypot(x, y); T = lambda j, l=.02: np.clip((j - d) / l + .5, 0, 1)[..., None]
        iris_w = np.array(t.get("iris", (.30, .155, .07))); jalur = 1 + .16 * np.sin(np.arctan2(y, x) * 34 + 3 * np.sin(np.arctan2(y, x) * 7)) * np.clip((d - .2) / .2, 0, 1)
        i = iris_w * (.55 + 1.15 * np.clip(-y / J * .6 + .35, 0, 1) ** 1.3)[..., None] * jalur[..., None]; a = a * (1 - T(J)) + iris_w * .22 * T(J, .03); a = a * (1 - T(J * .88, .05)) + i * T(J * .88, .05); a = a * (1 - T(J * .50, .025)) + .012 * T(J * .50, .025)
        for px, py, j, kuat in ((-.15, .19, .085, 1), (.15, -.17, .045, .55)):
            q = np.clip((j - np.hypot(x - px, y - py)) / .02 + .5, 0, 1)[..., None] * kuat; a = a * (1 - q) + q
        a *= (1 - .42 * np.clip((y - .25) / .45, 0, 1))[..., None]; berkas = os.path.join(M.TMP, "mata.png"); Image.fromarray((np.clip(a, 0, 1) * 255).astype("uint8")).save(berkas)
        for c in s.mata_p:
            n, m = 25, 13; w, r = np.meshgrid(np.linspace(0, 2 * math.pi, n), np.linspace(0, 1, m), indexing="ij"); rr = np.sin(r * 1.35) * R; X, Z = np.cos(w) * rr, np.sin(w) * rr; p = s.O + K * np.stack([c[0] + X, c[1] - np.cos(r * 1.35) * R, c[2] + Z], -1)
            f = [(i * m + j, i * m + j + 1, (i + 1) * m + j + 1, (i + 1) * m + j) for i in range(n - 1) for j in range(m - 1)]; geser = -np.sign(c[0]) * .0012  # sedikit melihat ke tengah
            o = dari("mata", p.reshape(-1, 3), [q[::-1] for q in f], (1, 1, 1), .08, uv=np.stack([(X.ravel() - geser) / R / 2 + .5, Z.ravel() / R / 2 + .5], -1)); o.data.materials.clear(); b = M.bahan(o, berkas, .08); b.name = "mata"; s.pasang(o, "Head"); o["polos"] = 1
            if o.data.polygons[40].normal.y > 0: o.data.flip_normals()
            # kelopak tersembunyi di balik kelopak pahatan, turun saat berkedip
            def kelopak(u, v, tutup): xx, za = s.tepi_almon(u * 1.06, 1); xx, zb = s.tepi_almon(np.clip(u * 1.06, -1, 1), -1); atas = za + .004; ujung = np.where(tutup, zb - .001, za + .0015); return s.di_bola(c, u * s.a * 1.1, atas + (ujung - atas) * v, R + .0012)
            s.lembar("kelopak", lambda u, v: kelopak(u, v, 0), {"kedip": lambda u, v: kelopak(u, v, 1)}, 13, 7, kul * (.97, .93, .92), .5)
            tb = (.0034 if wanita else .0021) * (1 - .25 * anak * t["g"])
            def bulu(u, v, tutup):
                xx, za = s.tepi_almon(u * 1.04, 1); _, zb = s.tepi_almon(u * 1.04, -1); z0 = zb if tutup else za; l = tb * (.35 + .65 * halus(u, -1.1, .5)) * (1 + (.5 * wanita) * halus(u, .3, 1.1)); x = u * s.a * 1.05 + (.0035 * wanita * np.maximum(u - .6, 0) / .4) * v
                return s.di_bola(c, x, z0 - .0006 + v * l, R + .0042 + .0022 * v * (1 - v) * 4)
            s.lembar("bulu", lambda u, v: bulu(u, v, 0), {"kedip": lambda u, v: bulu(u, v, 1)}, 17, 4, rb * .6, .7)
            # alis tebal mengikuti lekuk dahi
            ab = t["alis"] * (.78 if wanita else 1.) * (1 - .22 * anak); sg = np.sign(c[0])
            def alis(u, v, naik, miring):
                e = (u + 1) / 2; x = sg * (.0135 + .046 * e); z = .0385 + .0085 * np.sin(math.pi * e ** .85) - .0045 * e + naik + miring * (.5 - e); l = .0062 * ab * (1 - e ** 2.6 * .82) * (.55 + .45 * halus(e, 0, .15)); w = (v - .5) * 2
                return s.di_muka(x, z + w * l, 0) + np.stack([np.zeros_like(e), -K * (.0012 + .0034 * ab * np.sqrt(np.maximum(1 - w * w, 0)) * np.sin(np.clip(e * 1.05 + .06, 0, 1) * math.pi) ** .4), np.zeros_like(e)], -1)
            s.lembar("alis", lambda u, v: alis(u, v, 0, 0), {"alis_naik": lambda u, v: alis(u, v, .0065, 0), "alis_marah": lambda u, v: alis(u, v, -.004, -.009)}, 17, 7, rb * 1.1, .8)
        # mulut: garis senyum yang bisa membuka
        sm = .0072 * t["senyum"]; lebar = .0205 * (1 - .12 * anak); zb = s.zb
        def mulut(u, v, buka, sen):
            x = u * lebar * (1 + .16 * sen - .12 * buka); z = zb + (sm + .0045 * sen) * u * u; h = np.sqrt(np.maximum(1 - u * u, 0)); atas = z + .0006 * h + .0035 * buka * h; bw = z - .0008 * h - (.0165 * buka + .003 * sen) * h; return s.di_muka(x, bw + (atas - bw) * v, .0032 * max(buka, sen * .9) - .0020)
        y, x = np.mgrid[1:0:128j, -1:1:128j]; a = np.zeros((128, 128, 3)) + np.array([.23, .05, .055]); a[y > .64] = (.95, .94, .91); l = np.clip((.42 - np.hypot(x * .55, y + .02)) * 20, 0, 1)[..., None]; a = a * (1 - l) + np.array([.72, .30, .29]) * l
        berkas = os.path.join(M.TMP, "mulut.png"); Image.fromarray((a * 255).astype("uint8")).save(berkas)
        o = s.lembar("mulut", lambda u, v: mulut(u, v, 0, 0), {"buka": lambda u, v: mulut(u, v, 1, 0), "senyum": lambda u, v: mulut(u, v, 0, 1)}, 21, 7, (1, 1, 1), .5); o.data.materials.clear(); M.bahan(o, berkas, .4).name = "mulut"; o["polos"] = 1
        def garis(u, v, buka, sen): x = u * lebar * (1 + .16 * sen - .12 * buka); z = zb + (sm + .0045 * sen) * u * u + .0036 * buka * np.sqrt(np.maximum(1 - u * u, 0)); return s.di_muka(x, z + (v - .5) * .0025 * (1 - .75 * np.abs(u) ** 3), .0008 + .0012 * max(buka, sen))
        s.lembar("garis_mulut", lambda u, v: garis(u, v, 0, 0), {"buka": lambda u, v: garis(u, v, 1, 0), "senyum": lambda u, v: garis(u, v, 0, 1)}, 21, 3, kul * (.42, .28, .28), .6)
        if t.get("kumis"):
            for q in (-1, 1):
                def kumis(u, v): e = (u + 1) / 2; w = (v - .5) * 2; l = .0062 * (1 - e ** 2 * .75); z = zb + .0155 - .010 * e ** 1.6; return s.di_muka(q * (.0015 + .026 * e), z + w * l, 0) - np.stack([0 * e, K * (.0015 + .0045 * np.sqrt(np.maximum(1 - w * w, 0)) * (1 - .6 * e)), 0 * e], -1)
                s.lembar("kumis", kumis, {}, 13, 7, t["kumis"], .8)

    # ---------------------------------------------------------------- rambut
    def garis_rambut(s, k):
        q = [(v - s.O[i]) / s.K for i, v in enumerate((k.x, k.y, k.z))]; f = np.abs(np.arctan2(q[0], -(q[1] - .012))); w = 1 - s.t["g"]
        return s.O[2] + s.K * np.interp(f, [0, .55, .95, 1.2, 1.42, 1.75, 2.2, math.pi], [.082, .078, .055, .012, -.020 - .015 * w, .018, -.052, -.066 - .03 * w])

    def rambut(s, gaya, nama="rambut", tutup=0.):
        """Rambut pahatan dari banyak untai tebal. tutup > 0: dipotong rata di bawah topi atau helm."""
        t, K, O, r = s.t, s.K, s.O, np.random.default_rng(s.t["benih"] + 7); panjang = gaya in ("panjang", "bob", "kuncir", "gelombang")
        k = Kisi((-.17 * K, O[1] - .17 * K, O[2] - (.30 if panjang else .14) * K), (.17 * K, O[1] + (.25 if gaya == "kuncir" else .19) * K, O[2] + .21 * K), .0031 * K); q = k.titik(); dk = s.kk.baca(np.minimum(s.dkepala, 9), q).reshape(tuple(k.n))
        lu = np.maximum(np.maximum(s.kk.lo[2] - k.z, k.z - (s.kk.lo[2] + (s.kk.n[2] - 1) * s.kk.h)), np.maximum(np.abs(k.x) + s.kk.lo[0], np.maximum(s.kk.lo[1] - k.y, k.y - (s.kk.lo[1] + (s.kk.n[1] - 1) * s.kk.h)))); dk = dk + np.maximum(lu, 0)
        garis = s.garis_rambut(k); tebal = dict(cepak=.007, ikal=.014, pendek=.010).get(gaya, .011) * K; d = iris(dk - tebal, (garis - k.z) * .75, .008 * K); belah = -.030
        # titik tumbuh merata di kulit kepala
        n = dict(cepak=0, pendek=150, quiff=135, ikal=360, panjang=190, gelombang=190, bob=190, kuncir=190)[gaya]; i = np.arange(900); z = 1 - 1.55 * (i + .5) / 900; f = i * 2.399963; a = np.stack([np.sqrt(1 - z * z) * np.cos(f), np.sqrt(1 - z * z) * np.sin(f), z], -1)
        p = O + K * (np.array([0, .014, .03]) + a * .13)
        for _ in range(6): p = p - s.kk.arah(s.dkepala, p) * (s.kk.baca(s.dkepala, p)[:, None] - .006 * K)
        kg = Kisi(k.lo, k.lo + (k.n - 1) * k.h, k.h); batas = kg.baca(np.broadcast_to(garis, tuple(k.n)), p); p = p[p[:, 2] > batas - .002 * K]; p = p[r.permutation(len(p))][:n]
        for p0 in p:
            q = (p0 - O) / K; nrm = s.kk.arah(s.dkepala, p0[None])[0]; sisi = 1. if q[0] > belah else -1.; atas = halus(q[2], .055, .10); depan = halus(-q[1], .0, .07); L, rr, lengkung, gel = .060, .0105, .5, .006
            if gaya in ("quiff", "pendek"):
                v = np.array([sisi * .8, .55 - .75 * depan, .35 * depan]) * atas + np.array([0, .30, -1.]) * (1 - atas); L = (.026 + .062 * atas * (.75 + .25 * depan)) * r.uniform(.85, 1.15); angkat = .02 + 1.05 * atas * (.45 + .55 * depan); gel = .001 + .010 * atas; rr = .0115 + .0055 * atas
                if gaya == "pendek": L *= .75; angkat *= .35; gel *= .5; v = v + np.array([0, -.5, -.1]) * atas
            elif gaya == "ikal": v = r.normal(0, 1, 3) * .8 + nrm * .4 + np.array([0, 0, -.35]); L = r.uniform(.045, .065); rr = .0078; angkat = .75; gel = .011
            else:
                v = np.array([sisi * 1., .35 - .1 * depan, -.15]) * atas + np.array([.12 * sisi, .30 + .35 * depan, -1.]) * (1 - atas); angkat = .22 + .12 * atas; rr = .0125
                L = dict(panjang=.33, gelombang=.33, bob=.20, kuncir=.12)[gaya] * r.uniform(.9, 1.05) * (.8 + .2 * atas); gel = dict(panjang=.005, gelombang=.015, bob=.006, kuncir=.003)[gaya]
                if gaya == "kuncir": tuju = np.array([0, .125, .045]) - q; v = tuju / np.linalg.norm(tuju); L = np.linalg.norm(tuju) * 1.02; angkat = .1
            nn = 9 if gaya != "ikal" else 11; pj = L * K / nn; x = p0.copy(); fa = r.uniform(0, 6.3) if gaya in ("ikal", "quiff", "pendek") else (q[0] * 30 + q[1] * 22); jalan = [x.copy()]; v = v / np.linalg.norm(v)
            for j in range(nn):
                e = j / nn; g = s.kk.arah(s.dkepala, x[None])[0]; dd = s.kk.baca(s.dkepala, x[None])[0] / K; dalam = x[2] > s.kk.lo[2] + .02
                w = v + g * angkat * (1 - 1.7 * e)
                if gaya == "ikal": u1 = np.cross(g, [0, 0, 1.]) + 1e-4; u1 /= np.linalg.norm(u1); w = np.cos(fa + e * 8) * u1 + np.sin(fa + e * 8) * np.cross(g, u1) + g * .55 + np.array([0, 0, -.12])
                elif panjang and gaya != "kuncir": w = w * (1 - halus(e, .15, .5)) + np.array([np.sign(q[0]) * .05, .05, -1.]) * halus(e, .15, .5)
                if gaya != "ikal": w = w - g * np.clip((dd - .012 - (0 if panjang else .040 * atas * (.35 + .65 * depan) * math.sin(math.pi * min(e + .15, 1)))) / .012, 0, 1.3) * (dalam and (not panjang or gaya == "kuncir" or x[2] > O[2] - .02 * K))
                if dd < .0125 and dalam: w = w - g * min(w @ g, 0) + g * .3
                w = w / np.linalg.norm(w); x = x + w * pj; si = np.cross(w, g); jalan.append(x + (si * math.sin(fa + e * (9 if gaya == "gelombang" else 6.5)) + g * .6 * math.cos(fa + e * 7)) * gel * K * halus(e, 0, .35))
                if gaya in ("bob",) and e > .6: jalan[-1] = jalan[-1] - np.array([np.sign(q[0]) * .012, 0, 0]) * K * (e - .6) / .4
            jalan = np.array(jalan); rj = rr * K * r.uniform(.85, 1.2) * np.sqrt(np.clip(1.05 - (np.arange(nn + 1) / nn) ** 2.4, .02, 1)); bx = k.irisan(jalan, rr * K * 2.2)
            if any(b.stop <= b.start for b in bx): continue
            dl = np.min([k.ruas(jalan[j], jalan[j + 1], rj[j], rj[j + 1], bx) for j in range(nn)], 0); d[bx] = gabung(d[bx], dl, .0045 * K)
        if gaya == "kuncir":
            d = gabung(d, k.bola(s.L(0, .125, .045), .021 * K), .01 * K)
            for j in range(16):
                f = j / 16 * 6.28; jl = np.array([s.L(math.cos(f) * .012 * (1 - e) + math.cos(f + e * 3) * .021 * math.sin(e * 2.6), .13 + .05 * math.sin(e * 2.4), .05 - .24 * e + .01 * math.sin(f)) for e in np.linspace(0, 1, 10)]); bx = k.irisan(jl, .04 * K); d[bx] = gabung(d[bx], np.min([k.ruas(jl[a], jl[a + 1], .012 * K * (1.05 - (a / 9) ** 3), .012 * K * (1.02 - ((a + 1) / 9) ** 3), bx) for a in range(9)], 0), .005 * K)
        # muka dan telinga tetap terbuka
        qx, qy, qz = [(v - O[i]) / K for i, v in enumerate((k.x, k.y, k.z))]
        d = potong(d, np.maximum(np.maximum((np.sqrt((qx / .066) ** 2 + ((qz + .012) / .088) ** 2) - 1) * .06, qy + .035) * K, -1), .008 * K)
        for z in (-1, 1): d = potong(d, k.bola(s.L(z * .112, .006, -.012), np.array([.022, .024, .036]) * K), .008 * K) if gaya not in ("panjang", "gelombang", "bob") else d
        if gaya in ("panjang", "gelombang", "bob"): d = potong(d, np.maximum(np.maximum(np.abs(qx) - .062, qy + .03) * K, k.z - s.L(0, 0, -.02)[2]), .02 * K)
        if tutup: d = iris(d, (k.z - s.L(0, 0, tutup)[2]), .004)
        d = np.maximum(d, -(dk + .001)); o = jala(k, d, nama, t["warna_rambut"], .42, segitiga=13000 if n else 7000); p = titik_dari(o); lebih = halus((O[2] - .09 * K) - p[:, 2], 0, .12 * K); ln = np.clip(.72 + .5 * halus((p[:, 2] - O[2]) / K, -.05, .14), 0, 1.25)[:, None] * np.ones(3)
        b = np.zeros((len(p), len(s.tulang))); b[:, s.tulang.index("Head")] = 1 - .45 * lebih; b[:, s.tulang.index("Neck1")] = .45 * lebih; return s.pasang(o, b, ln)

    def hijab(s, warna):
        K, O = s.K, s.O; dada = s.T["LeftArm"][2]; k = Kisi((-.24 * K, O[1] - .2 * K, dada - .13 * s.s), (.24 * K, O[1] + .2 * K, O[2] + .16 * K), .0036 * K); bd = s.jarak_badan(k, 2.)
        B = lambda c, r: k.bola(s.L(*c), np.array(r) * K); d = B((0, .016, .026), (.116, .119, .114)); d = gabung(d, B((0, .0, -.05), (.088, .094, .07)), .06 * K); lengan = np.abs(k.x) - .185 * s.s * (1.05 if s.t["g"] else .9)
        zl = s.L(0, 0, -.125)[2]; kerucut = norma(k.x / 1.25, k.y - O[1] - .0) - (.068 * K + np.clip(zl + .055 * K - k.z, 0, 1) * .62); d = gabung(d, np.maximum(kerucut, np.maximum(k.z - zl - .05 * K, dada - .03 - k.z)), .05 * K)
        selimut = np.maximum(bd - .021 * s.s, dada - .058 * s.s - k.z - .035 * s.s * np.clip(np.where(k.y < O[1], 1 - np.abs(k.x) / (.13 * s.s), .3), 0, 1)); d = gabung(d, np.maximum(selimut, lengan), .035 * s.s)
        z = np.broadcast_to(k.z, d.shape); f = np.arctan2(k.x, -(k.y - O[1])); env = halus(s.L(0, 0, -.075)[2] - z, 0, .05); dr = k.derau(.16, s.t["benih"] + 3)
        d = d + .0055 * env * np.sin((z - .10 * np.abs(np.sin(f * .5 + .6)) * 1.) / .0085 / K * .75 + 2.2 * dr) + .002 * dr
        # lubang muka, lalu ciput gelap di dalamnya
        qx, qy, qz = [(v - O[i]) / K for i, v in enumerate((k.x, k.y, k.z))]; buka = np.maximum((np.sqrt((qx / .0655) ** 2 + ((qz + .012) / .083) ** 2) - 1) * .066, qy + .012) * K
        d = gabung(d, np.maximum(np.abs(buka + .001) - .006 * K, np.maximum(d - .004, qy * K + .03 * K)), .006); d = potong(d, buka, .006 * K); dk = s.kk.baca(s.dkepala, k.titik()).reshape(d.shape)
        o = jala(k, d, "hijab", warna, .85, segitiga=11000); p = titik_dari(o); s.pasang(o, s.campur(p, "Head", halus(p[:, 2], O[2] - .125 * K, O[2] - .07 * K)))
        c = np.maximum(dk - .0045 * K, -(dk - .0002)); garis = O[2] + K * .066; c = np.maximum(c, np.maximum((garis - k.z) * .8, k.y - O[1])); s.pasang(jala(k, c, "ciput", np.array(warna) * .35, .9, segitiga=1500), "Head")

    # ---------------------------------------------------------------- baju
    def lengan(s, k):
        """Jarak sepanjang lengan (dari bahu) dan jarak ke sumbu lengan, kiri dan kanan digabung lewat |x|."""
        A, B, C = [s.T["Left" + n] * (1, 1, 1) for n in ("Arm", "ForeArm", "Hand")]; x = np.abs(k.x); e1, e2 = B - A, C - B; l1, l2 = np.linalg.norm(e1), np.linalg.norm(e2); e1, e2 = e1 / l1, e2 / l2
        p = lambda O, e: (x - O[0]) * e[0] + (k.y - O[1]) * e[1] + (k.z - O[2]) * e[2]
        t1, t2 = p(A, e1), p(B, e2); r1 = norma(x - A[0] - t1 * e1[0], k.y - A[1] - t1 * e1[1], k.z - A[2] - t1 * e1[2]); r2 = norma(x - B[0] - t2 * e2[0], k.y - B[1] - t2 * e2[1], k.z - B[2] - t2 * e2[2]); depan = t2 > 0
        return np.where(depan, l1 + t2, t1), np.where(depan, r2, r1), l1, l1 + l2

    def atasan(s, warna, bahan_nama="atasan"):
        t, S, T = s.t, s.s, s.T; panjang = {"pendek": .62, "panjang": 1.96, "gulung": 1.28, "tanpa": .05}[t["lengan"]]; jaket = t.get("jaket"); tebal = (.0135 if not jaket else .021) * (S ** .5) * t["longgar"]
        zp = s.zp = T["Hips"][2] + .098 * S; hem = t.get("hem", zp - .012 * S if t["masuk"] else T["Hips"][2] - (.035 if not jaket else .02) * S); xl = abs(T["LeftHand"][0]) + .06 * S
        k = s.ka = Kisi((-xl, s.tengah - .24 * S, min(hem, T["LeftHand"][2]) - .05 * S), (xl, s.tengah + .23 * S, T["Neck"][2] + .055 * S), .0052 * max(S, .75)); bd = s.bd = s.jarak_badan(k, 1.5); lebar = s.jarak_badan(k, 7 * S); tl, rl, l1, l12 = s.lengan(k); s.tl, s.rl, s.l1 = tl, rl, l1
        z = np.broadcast_to(k.z, bd.shape); dr = k.derau(.2 * S, t["benih"]); dr2 = k.derau(.09 * S, t["benih"] + 1); tubuh = np.abs(k.x) - abs(T["LeftArm"][0]) - .012 * S
        bahu = T["LeftArm"][2]; turun = halus(bahu - z, .08 * S, .34 * S); lp = np.minimum(bd, lebar * .9 + .004) - tebal - (.012 * S * turun if not t["masuk"] else .010 * S * turun * halus(z, zp, zp + .07 * S))
        if not t["masuk"]:
            U = T["LeftUpLeg"]; lp = gabung(lp, np.maximum(norma(np.maximum(np.abs(k.x) - U[0] * .9, 0), k.y - s.tengah - .012 * S) - ((.098 if not jaket else .106) * S - .30 * np.clip(z - U[2] - .03 * S, 0, 1)), z - U[2] - .30 * S), .05 * S)
        # lipatan: melintang di pinggang dan siku, menjuntai dari bahu
        lip = lambda f: (1 - np.abs(np.sin(f))) ** 1.5; lebat = np.clip(.62 + .9 * dr2, 0, 1.5); a1 = np.exp(-((z - zp - (.035 if t["masuk"] else .01) * S) / (.045 * S)) ** 2) * (.0085 if t["masuk"] else .0065) * S
        lp = lp - a1 * (lip((z + .35 * np.abs(k.x)) / (.024 * S) + 3.6 * dr) - .4) * lebat - .0036 * S * (lip(np.abs(k.x) / (.05 * S) + (bahu - z) / (.075 * S) + 1.6 * dr) - .5) * halus(bahu - z, .03 * S, .12 * S)
        d1 = np.maximum(np.maximum(lp, hem - z + .004 * dr2 * S), -9); d1 = iris(d1, tubuh, .035 * S)
        Tl = panjang * l1 if panjang <= 1 else l1 + (panjang - 1) * (l12 - l1); mekar = .011 * S * halus(tl, 0, Tl) if panjang < 1 else .006 * S * halus(tl, 0, l1 * .5)
        siku = np.exp(-((tl - l1) / (.055 * S)) ** 2) * .0095 * S + (.0028 * S if panjang > 1 else .002 * S); lg = bd - tebal * (1. if panjang > 1 else 1.05) - mekar - siku * (lip(tl / (.020 * S) + 3.4 * dr) - .4) * lebat
        if t["lengan"] == "gulung": g = np.exp(-((tl - Tl + .018 * S) / (.02 * S)) ** 6); lg = lg - g * (.0062 * S + .0018 * S * np.sin((tl - Tl) / (.0032 * S)))
        elif panjang > 1: g = np.exp(-((tl - Tl + .018 * S) / (.02 * S)) ** 6); lg = np.where(g > .4, bd - .010 * S - (.004 * S if jaket else 0), lg)
        d2 = np.maximum(np.maximum(lg, tl - Tl), np.maximum(rl - .105 * S, -tl)); d2 = potong(d2, np.maximum(bd - .0045 * S, Tl - .022 * S - tl), .002)
        d = gabung(d1, d2, .045 * S); n = T["Neck"]; kerah = t.get("kerah", "bulat")
        # leher baju
        yl = n[1] + .008 * S; rr = norma(k.x, (k.y - yl)); lh = (.062 if t["g"] else .056) * S * (1.05 if t["u"] >= .3 else 1.12); mir = z - (n[2] + .004 * S) - (k.y - yl) * .42; lubang = np.maximum(rr - lh * 1.06, -(mir + .06 * S))
        if kerah == "bulat": d = np.maximum(d, mir - .012 * S); d = potong(d, np.maximum(rr - lh * 1.02, -mir - .03 * S), .003); cin = np.maximum(np.abs(rr - lh * 1.10) - .0055 * S, np.abs(mir + .0 * S) - .0115 * S); d = gabung(d, cin, .003)
        elif kerah == "tegak": d = np.maximum(d, mir - .0 * S); d = gabung(d, np.maximum(np.abs(rr - lh * 1.12) - .006 * S, np.abs(mir - .012 * S) - .026 * S), .006 * S); d = potong(d, np.maximum(rr - lh * 1.02, -mir - .02 * S), .003)
        else:  # kemeja atau jaket terbuka: bukaan V dan daun kerah
            v = (.050 if kerah == "kemeja" else .034) * S; dalam = t.get("buka", .045) * S; V = np.maximum(np.abs(k.x) - np.clip((z - (n[2] - .035 * S - dalam)) / max(dalam, .001), 0, 1) * v, k.y - yl); d = np.maximum(d, mir - .008 * S); d = potong(d, np.maximum(np.minimum(rr - lh * 1.0, V), -(mir + np.where(k.y < yl, dalam * 1.5 + .03 * S, .014 * S))), .003)
        s.d_atas = d
        o = jala(k, d, bahan_nama, warna, .82, segitiga=13000); s.pasang(o)
        if kerah in ("kemeja", "jaket"):
            w = t.get("warna_kerah", warna); lb = (.024 if kerah == "kemeja" else .036) * S
            k = Kisi((-.13 * S, yl - .13 * S, n[2] - .10 * S), (.13 * S, yl + .13 * S, n[2] + .07 * S), .0030 * max(S, .75)); z = k.z; rr = norma(k.x, (k.y - yl)); mir = z - (n[2] + .004 * S) - (k.y - yl) * .42
            tegak = np.maximum(np.abs(rr - lh * 1.13 - np.clip(-mir, 0, 1) * .35) - .0042 * S, np.maximum(mir - .024 * S, -mir - .035 * S)); lereng = np.maximum(np.abs(rr - lh * 1.20 - np.clip(.022 * S - mir, 0, 1) * .62) - .0036 * S, np.maximum(mir - .023 * S, -mir - lb * np.where(k.y < yl, .45 + .75 * np.clip(1 - np.abs(np.abs(k.x) / S - .040) / .040, 0, 1), .45) - .012 * S)); c = gabung(tegak, lereng, .005 * S)
            celah = np.maximum(np.abs(k.x) - (.006 * S + np.clip(z - (n[2] - .07 * S), 0, 1) * (.22 if kerah == "kemeja" else .5)), k.y - yl); c = potong(c, celah, .004 * S); s.pasang(jala(k, c, bahan_nama if w is warna else "kerah", w, .82, segitiga=2600), s.bobot_kerah)
        return o

    bobot_kerah = None

    def jala_ruas(s, titik, jr, nama, warna, kasar=.5, bobot="Head", h=.0018, logam=0., segitiga=1800, k_=.002):
        """Batang melengkung lewat titik-titik (daftar beberapa garis)."""
        semua = np.concatenate([np.asarray(t) for t in titik]); k = Kisi(semua.min(0) - jr * 3, semua.max(0) + jr * 3, h); d = k.kosong()
        for t in titik:
            for a, b in zip(t[:-1], t[1:]): bx = k.irisan([a, b], jr * 3); d[bx] = gabung(d[bx], k.ruas(a, b, jr, jr, bx), k_)
        return s.pasang(jala(k, d, nama, warna, kasar, logam, segitiga), bobot)

    def tempel_dada(s, tebal, daerah, nama, warna, kasar=.8, segitiga=1500, logam=0., dasar=None):
        """Benda tipis yang mengikuti permukaan baju: max(baju - tebal, daerah)."""
        d = s.d_atas if dasar is None else dasar; k = s.ka if dasar is None else s.kb; g = np.broadcast_to(daerah, d.shape); a = (g < k.h * 2) & (np.abs(d) < .035); i = np.argwhere(a); lo, hi = np.maximum(i.min(0) - 2, 0), i.max(0) + 3
        x = tuple(slice(*q) for q in zip(lo, hi)); d, g = [ndimage.zoom(np.asarray(q[x], np.float32), 2, order=1) for q in (d, g)]; q = Kisi(k.lo + lo * k.h, k.lo + lo * k.h + .001, 1.); q.h = k.h * ((np.array(x[0].stop - x[0].start) - 1) / (d.shape[0] - 1))
        n = [x[c].stop - x[c].start for c in range(3)]; q.n = np.array(d.shape); q.skala = k.h * (np.array(n) - 1) / (q.n - 1) / q.h; m = np.maximum(np.maximum(d - tebal * s.s, g), -(d + .004)); return s.pasang(jala(q, m, nama, warna, kasar, logam, segitiga))

    def bawahan(s, warna):
        t, S, T = s.t, s.s, s.T; jenis = t["bawah"]; zp = T["Hips"][2] + .098 * S; k = s.kb = Kisi((-.36 * S, s.tengah - .30 * S, -.01), (.36 * S, s.tengah + .28 * S, zp + .02 * S), .0055 * max(S, .72)); bd = s.jarak_badan(k, 1.5); s.bdb = bd; z = np.broadcast_to(k.z, bd.shape); dr = k.derau(.2 * S, t["benih"] + 5); lebat = np.clip(.62 + .9 * k.derau(.1 * S, t["benih"] + 6), 0, 1.5)
        lip = lambda f: (1 - np.abs(np.sin(f))) ** 1.5; U, L, F = [T["Left" + n] for n in ("UpLeg", "Leg", "Foot")]; yc = s.tengah
        if jenis == "rok":
            bw = t.get("panjang_rok", .10) * S; h = np.clip((zp - z) / (zp - bw), 0, 1); f = np.arctan2(k.x, -(k.y - yc)); rx, ry = np.interp(h, [0, .16, .3, 1], np.array([.128, .172, .182, .235 * t.get("mekar", 1.)]) * S * (1 + (t["w"] - .48) * .8)), np.interp(h, [0, .16, .3, 1], np.array([.098, .128, .138, .195 * t.get("mekar", 1.)]) * S * (1 + (t["w"] - .48) * .8))
            r = norma(k.x / rx, (k.y - yc) / ry); lipit = t.get("lipit", 22); g = np.abs(((f * lipit / 6.2832 + .25 * dr) % 1) - .5) * 2; d = (r - 1) * np.minimum(rx, ry) + (.010 * S * (g - .5) + .004 * S * np.sin(f * 7 + 2 * dr)) * halus(h, .03, .5)
            d = np.minimum(d, np.maximum(bd - .011 * S, .4 * S - z)) if False else d; d = np.maximum(d, np.maximum(bw - z, z - zp)); d = potong(d, np.maximum((r - 1) * np.minimum(rx, ry) + .020 * S, z - bw - .06 * S), .003)
        else:
            x = np.abs(k.x); lb = t.get("lebar_celana", 1.) * S; pendek = jenis == "pendek"; bw = (L[2] + t.get("panjang_celana", .045) * S) if pendek else (.050 * S if t["sepatu"] != "lars" else .10 * S)
            def ruas(A, B, a, b): u = B - A; q = np.clip(((x - A[0]) * u[0] + (k.y - A[1]) * u[1] + (z - A[2]) * u[2]) / (u @ u), 0, 1.2); return norma(x - A[0] - q * u[0], k.y - A[1] - q * u[1], z - A[2] - q * u[2]) - (a + (b - a) * q)
            K0 = L + np.array([0, .012 * S, 0]); F0 = F + np.array([-.002 * S, .006 * S, -.03 * S]); kaki = gabung(ruas(U + np.array([.002, 0, 0]), K0, .082 * lb, .066 * lb if not pendek else .088 * lb), ruas(K0, F0, .066 * lb, (.060 if not t.get("cutbray") else .085) * lb) if not pendek else np.float32(1.), .02 * S)
            d = gabung(np.minimum(bd - .010 * S, 1), np.maximum(kaki, z - U[2] - .05 * S), .02 * S)
            tk = np.exp(-((z - bw) / (.075 * S)) ** 2) * (.012 if not pendek else .002) * S + np.exp(-((z - L[2]) / (.06 * S)) ** 2) * .0075 * S * (not pendek) + .0018 * S; d = d - tk * (lip((z + .25 * k.y) / (.021 * S) + 3.6 * dr + np.sign(k.x) * 1.1) - .4) * lebat
            kr = np.exp(-((z - U[2] + .015 * S) / (.05 * S)) ** 2) * .0045 * S; d = d - kr * (lip((x * .8 + z * 1.) / (.014 * S) + 2 * dr) - .5)
            d = np.maximum(d, np.maximum(bw - z, z - zp)); d = potong(d, np.maximum(bd - .004 * S, z - bw - .03 * S), .002) if pendek else d; tl = np.abs(np.abs(k.x) - (U[0] + (F[0] - U[0]) * np.clip((U[2] - z) / (U[2] - F[2]), 0, 1)) - .075 * lb)
            if t.get("lipat_bawah"): d = gabung(d, np.maximum(d - .004 * S, np.abs(z - bw - .018 * S) - .016 * S), .002)
        s.d_bawah = d; o = jala(k, d, "bawahan", warna, .85, segitiga=11000); p = titik_dari(o); b = None
        if jenis == "rok":  # rok ikut kedua paha dengan perpindahan halus
            b = np.zeros((len(p), len(s.tulang))); h = halus(U[2] + .05 * S - p[:, 2], 0, .16 * S) * .92; kk = halus(L[2] + .02 * S - p[:, 2], 0, .3 * S) * .30; ki = halus(p[:, 0], -.11 * S, .11 * S)
            for n, w in (("Hips", 1 - h), ("LeftUpLeg", h * ki * (1 - kk)), ("RightUpLeg", h * (1 - ki) * (1 - kk)), ("LeftLeg", h * ki * kk), ("RightLeg", h * (1 - ki) * kk)): b[:, s.tulang.index(n)] = w
        s.pasang(o, b)
        if t.get("sabuk"):
            z = np.broadcast_to(k.z, d.shape); r = np.maximum(d - .0055 * S, np.abs(z - zp + .017 * S) - .0165 * S); s.pasang(jala(k, np.maximum(r, -(d + .006)), "sabuk", t["sabuk"], .5, segitiga=1800), "Hips"); g = np.maximum(np.maximum(np.abs(k.x) - .021 * S, np.abs(z - zp + .017 * S) - .0185 * S), k.y - yc); g = np.maximum(g, -np.maximum(np.abs(k.x) - .014 * S, np.abs(z - zp + .017 * S) - .012 * S)); s.pasang(jala(k, np.maximum(np.maximum(d - .0095 * S, g), -d), "logam", (.72, .71, .69), .3, .85, 500), "Hips")

    def daftar_jadi(s, o):
        """Benda buatan manusia.tempel(): sudah punya bobot satu tulang."""
        n = o.vertex_groups[0].name; o.modifiers.clear(); [o.vertex_groups.remove(g) for g in list(o.vertex_groups)]; [q.data.uv_layers.remove(l) for q in [o] for l in list(q.data.uv_layers)]; s.pasang(o, n); o["polos"] = 1

    # ---------------------------------------------------------------- sepatu
    def sepatu(s, warna, sol=(.93, .92, .89)):
        S, T, jenis = s.s, s.T, s.t["sepatu"]; F, J = T["LeftFoot"], T["LeftToeBase"]; u = (J - F) * (1, 1, 0); u /= np.linalg.norm(u); v = np.array([-u[1], u[0], 0]); L = .262 * S * (1.12 if s.t["u"] < .3 else 1.05); tumit = F - u * .062 * S; tumit[2] = 0
        k = Kisi(np.minimum(tumit, tumit + u * L) - (.09 * S, .05 * S, .003), np.maximum(tumit, tumit + u * L) + (.09 * S, .05 * S, .20 * S), .0036 * max(S, .7)); a = ((k.x - tumit[0]) * u[0] + (k.y - tumit[1]) * u[1]) / L; b = ((k.x - tumit[0]) * v[0] + (k.y - tumit[1]) * v[1]); z = k.z
        lb = np.interp(a, [-.05, 0, .12, .35, .62, .78, .92, 1., 1.05], np.array([.0, .024, .034, .032, .043, .046, .036, .020, 0]) * S * 1.08); pusat = np.interp(a, [0, .5, .8, 1], np.array([0, .002, .004, .010]) * S) * -1 * np.sign(v[0]); e = np.maximum(np.maximum(a - 1, -a) * L, -1); tepi = np.maximum(np.abs(b - pusat) - lb, e)
        ts = {"kets": .024, "pantofel": .017, "lars": .030, "sandal": .017}[jenis] * S; dasar = iris(tepi - .0035 * S, np.maximum(z - ts, -z + .001), .004 * S)
        nb = s.wt
        if jenis != "sandal":
            tg = {"kets": .098, "pantofel": .088, "lars": .175}[jenis] * S; atas = np.interp(a, [0, .1, .30, .45, .62, .8, .93, 1.], np.array([1, 1.02, 1.0, 0, 0, 0, 0, 0])) * tg + np.interp(a, [.30, .45, .62, .8, .93, 1.], np.array([0, .098, .078, .062, .050, .034])) * S * (a > .3); z0 = ts * .6; hh = np.maximum(atas - z0, .012 * S); q = np.clip((z - z0) / hh, 0, 1); w = lb * np.sqrt(np.maximum(1 - q ** (2.6 if jenis != "lars" else 3.2) * np.interp(a, [.2, .5], [.35, 1.]), 0.001)); d = np.maximum(np.maximum(np.abs(b - pusat) - w, z - atas), np.maximum(e, z0 - z)); d = ndimage.gaussian_filter(np.broadcast_to(d, tuple(k.n)), 2.)
            d = gabung(d, k.ruas((F[0], F[1], .05 * S), (F[0], F[1] + .004 * S, tg), .040 * S, .043 * S), .02 * S); d = np.maximum(d, z - tg - .008 * S * np.sin(a * 6)); lub = k.ruas((F[0], F[1], tg - .02 * S), (F[0], F[1], tg + .06 * S), .034 * S, .036 * S); d = potong(d, lub, .006 * S)
            if jenis == "kets": d = d + .0018 * S * np.exp(-((a - .80 - .5 * (b / S) ** 2 * 60) / .008) ** 2); d = potong(d, np.maximum(np.maximum(np.abs(b - pusat) - .015 * S, np.maximum(.42 - a, a - .74) * L), -d - .0035 * S), .003 * S)
        def dua(o, bobot="Foot"):
            p = titik_dari(o); aa = ((p - tumit) @ u) / L; bw = np.zeros((len(p), len(s.tulang))); j = halus(aa, .62, .78); bw[:, s.tulang.index("LeftFoot")] = 1 - j; bw[:, s.tulang.index("LeftToeBase")] = j; s.pasang(o, bw)
            c = o.copy(); c.data = o.data.copy(); bpy.context.collection.objects.link(c); p2 = p * (-1, 1, 1); c.data.vertices.foreach_set("co", p2.ravel()); c.data.flip_normals(); n = np.array([x.vector for x in o.data.vertex_normals]) * (-1, 1, 1); c.data.normals_split_custom_set_from_vertices(n.tolist()); bk = np.zeros_like(bw); bk[:, s.tulang.index("RightFoot")] = 1 - j; bk[:, s.tulang.index("RightToeBase")] = j; s.pasang(c, bk)
        dua(jala(k, dasar, "sol", sol, .8, segitiga=900))
        if jenis == "sandal":
            kaki = s.jarak_badan(k, 1.); tali = np.minimum(k.ruas(tumit + u * L * .74 + (0, 0, .03 * S), tumit + u * L * .44 + v * .040 * S + (0, 0, .018 * S), .010 * S), k.ruas(tumit + u * L * .74 + (0, 0, .03 * S), tumit + u * L * .44 - v * .040 * S + (0, 0, .018 * S), .010 * S)); x = norma(np.maximum(np.minimum(np.abs((a - .74) * 1.0 + np.abs(b) / S * 7.), 9) * L * .5 - .008 * S, 0)); r = np.maximum(np.maximum(kaki - .007 * S, x), np.maximum(-(kaki + .003), np.maximum(ts - z, np.maximum(.42 - a, a - .78) * L))); dua(jala(k, r, "sepatu", warna, .7, segitiga=900)); return
        dua(jala(k, d, "sepatu", warna, .45 if jenis == "pantofel" else .7, segitiga=2600))
        if jenis != "pantofel":  # tali
            tl = np.full(tuple(k.n), 1., np.float32)
            for i in range(5 if jenis == "kets" else 4):
                a0 = .46 + i * .055; h = np.interp(a0, [.45, .62, .8], [.098, .080, .064]) * S; A = tumit + u * L * a0 + (0, 0, h); tl = np.minimum(tl, np.minimum(k.ruas(A - v * .019 * S - (0, 0, .008 * S), A + u * .008 * S + (0, 0, .001 * S), .0034 * S), k.ruas(A + v * .019 * S - (0, 0, .008 * S), A + u * .008 * S + (0, 0, .001 * S), .0034 * S)))
            dua(jala(k, tl, "tali_sepatu", (.95, .94, .92) if jenis == "kets" else np.array(warna) * .5, .85, segitiga=700))
        if s.t.get("kaus_kaki"):
            kk = s.jarak_badan(k, 1.); s_ = Kisi((F[0] - .08 * S, F[1] - .08 * S, .05 * S), (F[0] + .08 * S, F[1] + .09 * S, .175 * S), .004 * S); kd = s.jarak_badan(s_, 1.); r = np.maximum(kd - .0055 * S - .0012 * S * np.sin(s_.z / (.0028 * S)), np.maximum(s_.z - .165 * S, .055 * S - s_.z)); dua(jala(s_, r, "kaus_kaki", (.95, .95, .95), .9, segitiga=900))

    # ---------------------------------------------------------------- anggota badan dari MakeHuman
    def kulit_badan(s):
        """Tangan (dan kaki bila terlihat) diambil dari jala MakeHuman; bagian yang tertutup baju dibuang."""
        t, S, T = s.t, s.s, s.T; c = s.co; A, B, C = [T["Left" + n] for n in ("Arm", "ForeArm", "Hand")]; x = np.abs(c[:, 0]); e1, e2 = (B - A) / np.linalg.norm(B - A), (C - B) / np.linalg.norm(C - B); q = np.stack([x, c[:, 1], c[:, 2]], -1); l1 = np.linalg.norm(B - A); l2 = np.linalg.norm(C - B); t2 = (q - B) @ e2; tl = np.where(t2 > 0, l1 + t2, (q - A) @ e1)
        mulai = {"pendek": .40 * l1, "panjang": l1 + .80 * l2, "gulung": l1 + .05 * l2, "tanpa": -.05}[t["lengan"]]; lengan = (tl > mulai) & (x > A[0]) & (c[:, 2] > T["LeftHand"][2] - .3 * S) & (x > .17 * S if t["lengan"] != "tanpa" else True)
        buka = t["bawah"] == "pendek" or (t["bawah"] == "rok" and t.get("panjang_rok", .1) > .12); kaki = (c[:, 2] < ((T["LeftLeg"][2] + .12 * S if t["bawah"] == "pendek" else t.get("panjang_rok", .1) * S + .03 * S) if buka else .13 * S)) & (c[:, 2] > (.0 if t["sepatu"] == "sandal" else .06 * S)) & ~lengan; pakai = lengan | (kaki if buka or t["sepatu"] == "sandal" else False)
        g = {n.name: n.index for n in s.h.vertex_groups}; idx = [i for i in sorted(s.badan) if pakai[i]]; peta = {v: i for i, v in enumerate(idx)}; f = [tuple(peta[v] for v in q.vertices) for q in s.h.data.polygons if all(v in peta for v in q.vertices)]
        p = c[idx]; ts = p.copy()
        o = dari("tangan", p, f, t["kulit"], .5); o.data.materials.clear(); o.data.materials.append(bpy.data.materials["kulit"]); urut = sorted(s.badan); posisi = {v: i for i, v in enumerate(urut)}; W = s.W[[posisi[i] for i in idx]]; w = np.ones((len(p), 3)); jari = np.array([W[:, s.tulang.index(n)] for n in s.tulang if "Finger" in n or "Thumb" in n]).sum(0)[:, None]; w *= 1 - .16 * jari * (0, 1, 1.1)
        bpy.context.view_layer.objects.active = o; s.pasang(o, W, w)

    # ---------------------------------------------------------------- penyelesaian
    def satukan(s):
        """Gabungkan puluhan benda jadi beberapa saja supaya game ringan. Warna bahan dipindah ke warna titik."""
        grup = {}
        for o, *_ in s.benda:
            n = o.name.split(".")[0]; m = o.data.materials[0]; b = next(x for x in m.node_tree.nodes if x.type == "BSDF_PRINCIPLED"); kasar = b.inputs["Roughness"].default_value
            if n in ("mata", "mulut"): grup.setdefault(n, []).append(o); continue
            k = "kepala" if o.get("kepala") else "muka" if o.name in s.morf else "kulit" if n == "tangan" else "rambut" if n == "rambut" else "kilap" if kasar < .56 else "kain"; grup.setdefault(k, []).append(o)
            if k in ("kepala", "kulit"): continue
            w = np.empty(len(o.data.vertices) * 4); a = o.data.color_attributes["Color"].data; a.foreach_get("color", w); w = w.reshape(-1, 4); w[:, :3] *= np.array(b.inputs["Base Color"].default_value)[:3]; a.foreach_set("color", w.ravel()); bahan(o, "tokoh_" + k, (1, 1, 1), {"kain": .84, "kilap": .32, "rambut": .42, "muka": .6}[k])
        for o, *_ in s.benda:  # disimpan sRGB supaya warna gelap tidak pecah di 8 bit; Orang.gd menyalakan vertex_color_is_srgb
            w = np.empty(len(o.data.vertices) * 4); d = o.data.color_attributes["Color"].data; d.foreach_get("color", w); w = w.reshape(-1, 4); w[:, :3] = np.clip(w[:, :3], 0, 1) ** (1 / 2.2); d.foreach_set("color", w.ravel())
        for k, isi in grup.items():
            bpy.ops.object.select_all(action="DESELECT"); [o.select_set(True) for o in isi]; bpy.context.view_layer.objects.active = isi[0]
            if len(isi) > 1: bpy.ops.object.join()
            isi[0].name = k; isi[0].data.name = k
            if k in JATAH: ringankan(isi[0], 16000 if k == "kain" and "hijab" in s.t else JATAH[k])  # kerudung dan celemek tipis berlapis, mudah pecah

    def selesai(s, berkas):
        semua_v, semua_f, n0 = [], [], 0
        for o, *_ in s.benda:
            p = titik_dari(o); semua_v += p.tolist(); semua_f += [tuple(v + n0 for v in q.vertices) for q in o.data.polygons]; n0 += len(p)
        b = BVHTree.FromPolygons(semua_v, semua_f); r = np.random.default_rng(2); a = r.normal(size=(14, 3)); a /= np.linalg.norm(a, axis=1, keepdims=True)
        gab = {}
        for o, W, w in s.benda:
            p = titik_dari(o); n = np.array([x.vector for x in o.data.vertex_normals])
            if not o.get("polos"):  # bayangan sela: sinar pendek dari tiap titik
                ao = np.empty(len(p))
                for i, (x, m) in enumerate(zip(p, n)):
                    m = Vector(m); x = Vector(x) + m * .003; kena = 0
                    for q in a:
                        q = Vector(q); q = q if q.dot(m) > 0 else -q; j = b.ray_cast(x, (q + m * .35).normalized(), .11)[3]; kena += 0 if j is None else 1 - j / .11
                    ao[i] = 1 - kena / len(a)
                ao = np.clip(ao * 1.12, 0, 1) ** .9; w = w * (.42 + .58 * ao)[:, None] if o.name.split(".")[0] not in ("kulit", "tangan", "kelopak") else w * (1 - (1 - ao)[:, None] * (.42, .56, .60))
            l = o.data.color_attributes.new("Color", "FLOAT_COLOR", "POINT"); l.data.foreach_set("color", np.concatenate([np.clip(w, 0, 1.2) ** 1.6, np.ones((len(p), 1))], 1).ravel()); o.data.color_attributes.active_color = l
            W = np.where(W < np.sort(W, 1)[:, -4][:, None], 0, W); W = W / np.maximum(W.sum(1, keepdims=True), 1e-6)
            for j in np.nonzero(W.max(0) > .004)[0]:
                g = o.vertex_groups.new(name=s.tulang[j]); i = np.nonzero(W[:, j] > .004)[0]
                for v in i: g.add([int(v)], float(W[v, j]), "REPLACE")
            o.parent = s.rig; o.modifiers.new("Armature", "ARMATURE").object = s.rig
            for nama, geser in s.morf.get(o.name, {}).items():
                if not o.data.shape_keys: o.shape_key_add(name="Basis")
                q = o.shape_key_add(name=nama); q.data.foreach_set("co", (p + geser).ravel()); q.value = 0  # bawaan 1 membuat semua ekspresi aktif
        s.satukan(); s.rig.name = "Human.rig"; bpy.data.objects.remove(s.h)
        if s.nama == "raka":
            for k in M.KLIP: M.gerak(s.rig, k)
        jml = sum(len(o.data.polygons) for o in bpy.data.objects if o.type == "MESH")
        bpy.ops.export_scene.gltf(filepath=berkas, export_format="GLB", export_apply=False, export_animations=s.nama == "raka", export_animation_mode="NLA_TRACKS", export_force_sampling=False, export_yup=True, export_morph=True, export_morph_normal=False, export_vertex_color="ACTIVE", export_extras=False)
        from proporsi_npc import rapikan
        rapikan(berkas)
        print("JADI", s.nama, jml, round(s.O[2] + .125 * s.K, 2), os.path.getsize(berkas) // 1024, "KB")


if __name__ == "__main__":
    from daftar_tokoh import TOKOH, bangun
    for n in M.NAMA or TOKOH:
        p = Pembuat(n, TOKOH[n]); bangun(p); p.selesai(os.path.join(M.HASIL, n + ".glb"))
