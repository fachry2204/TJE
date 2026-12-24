"""Membuat pohon, palem, semak, dan rumput .glb dari foto daun ambientCG (CC0). python tanaman.py FOLDER_TEKSTUR FOLDER_HASIL"""
import sys, os, math, random, tempfile
import bpy
import numpy as np
from mathutils import Vector
from PIL import Image

TEX, HASIL = sys.argv[1:]


def potong(nama, kotak):
    d = os.path.join(TEX, nama, nama + "_1K-JPG_"); w = Image.open(d + "Color.jpg").convert("RGB"); w.putalpha(Image.open(d + "Opacity.jpg").convert("L")); s = w.width
    return w.crop([int(k * s) for k in kotak])


def rumpun(berkas, n, ukuran, gelap, acak):
    """Ranting berdaun rapat dari foto daun satuan."""
    im = Image.new("RGBA", (512, 512)); D = [potong("LeafSet014", (.03 + .335 * (i % 3), .02 + .48 * (i // 3), .31 + .335 * (i % 3), .49 + .48 * (i // 3))) for i in range(6)]
    for i in range(n):
        d = acak.choice(D); k = ukuran * acak.uniform(.75, 1.2); d = d.resize((int(d.width * k), int(d.height * k)))
        a = np.asarray(d).astype(float); g = gelap * (.55 + .5 * i / n) * acak.uniform(.85, 1.15); a[..., :3] *= np.array([g * acak.uniform(.72, .95), g, g * .55]); d = Image.fromarray(np.clip(a, 0, 255).astype("uint8")).rotate(acak.uniform(0, 360), expand=True)
        t = acak.uniform(0, 6.283); r = 215 * math.sqrt(acak.random()); im.alpha_composite(d, (max(0, min(512 - d.width, int(256 + math.cos(t) * r - d.width / 2))), max(0, min(512 - d.height, int(256 + math.sin(t) * r - d.height / 2)))))
    a = np.asarray(im).copy(); rata = a[a[..., 3] > 200][:, :3].mean(0); a[a[..., 3] < 20, :3] = rata; Image.fromarray(a).save(berkas)


def bahan(nama, berkas=None, warna=None, tembus=False, kasar=.8):
    m = bpy.data.materials.new(nama); m.use_nodes = True; p = next(x for x in m.node_tree.nodes if x.type == "BSDF_PRINCIPLED"); p.inputs["Roughness"].default_value = kasar
    if berkas:
        t = m.node_tree.nodes.new("ShaderNodeTexImage"); t.image = bpy.data.images.load(berkas); m.node_tree.links.new(t.outputs[0], p.inputs["Base Color"])
        if tembus: m.node_tree.links.new(t.outputs[1], p.inputs["Alpha"])
    if warna: p.inputs["Base Color"].default_value = (*warna, 1)
    m.use_backface_culling = False; return m


class Jaring:
    def __init__(self): self.v, self.f, self.uv, self.m, self.n = [], [], [], [], []
    def segi(self, t, uv, m, n=None, ganda=False):
        if ganda: self.segi(t[::-1], uv[::-1], m, (n or [Vector((0, 0, 1))] * 4)[::-1])  # muka belakang dengan arah cahaya yang sama
        i = len(self.v); self.v += [tuple(x) for x in t]; self.f.append(tuple(range(i, i + 4))); self.uv += uv; self.m.append(m); self.n += [tuple(x) for x in (n or [Vector((0, 0, 1))] * 4)]
    def batang(self, a, b, r0, r1, m, sisi=7):
        d = (b - a).normalized(); u = d.orthogonal().normalized(); w = d.cross(u); p = (b - a).length
        for i in range(sisi):
            q = [math.tau * k / sisi for k in (i, i + 1)]; n = [u * math.cos(k) + w * math.sin(k) for k in q]
            self.segi([a + n[0] * r0, a + n[1] * r0, b + n[1] * r1, b + n[0] * r1], [(i / sisi, 0), ((i + 1) / sisi, 0), ((i + 1) / sisi, p), (i / sisi, p)], m, [n[0], n[1], n[1], n[0]])
    def kartu(self, c, arah, ukuran, m, pusat, acak):
        u = arah.orthogonal().normalized(); w = arah.cross(u).normalized(); t = acak.uniform(0, 6.28); u, w = u * math.cos(t) + w * math.sin(t), w * math.cos(t) - u * math.sin(t); s = ukuran / 2
        q = [c - u * s - w * s, c + u * s - w * s, c + u * s + w * s, c - u * s + w * s]
        self.segi(q, [(0, 0), (1, 0), (1, 1), (0, 1)], m, [((x - pusat).normalized() * .8 + Vector((0, 0, .45))).normalized() for x in q], True)
    def simpan(self, nama, bahan2):
        for o in list(bpy.data.objects): bpy.data.objects.remove(o)
        me = bpy.data.meshes.new(nama); me.from_pydata(self.v, [], self.f)
        for m in bahan2: me.materials.append(m)
        uv = me.uv_layers.new(); uv.data.foreach_set("uv", np.array(self.uv, float).ravel())
        for p, m in zip(me.polygons, self.m): p.material_index = m; p.use_smooth = True
        me.normals_split_custom_set(self.n); o = bpy.data.objects.new(nama, me); bpy.context.collection.objects.link(o)
        bpy.ops.export_scene.gltf(filepath=os.path.join(HASIL, nama + ".glb"), export_format="GLB", export_animations=False); print("JADI", nama, len(self.f))


with tempfile.TemporaryDirectory() as T:
    for i, (tinggi, lebar, benih, gelap) in enumerate([(3.0, 2.5, 1, .62), (3.8, 3.1, 5, .5), (2.6, 2.0, 9, .7)]):
        r = random.Random(benih); b = os.path.join(T, "daun%d.png" % i); rumpun(b, 150, .2, gelap, r); j = Jaring(); ujung = []
        def cabang(a, d, p, tebal, sisa):
            for k in range(3):
                d2 = (d + Vector((r.uniform(-.2, .2), r.uniform(-.2, .2), r.uniform(-.05, .15)))).normalized(); c = a + d2 * p / 3; j.batang(a, c, tebal * (1 - k * .12), tebal * (1 - (k + 1) * .12), 0, 8 if sisa > 1 else 5); a, d = c, d2
                if sisa <= 1: ujung.append(c)
            if sisa:
                for k in range(4 if sisa == 2 else 3):
                    t = math.tau * (k + r.random() * .6) / (4 if sisa == 2 else 3); cabang(a, (d * .55 + Vector((math.cos(t), math.sin(t), r.uniform(.1, .55))) * .8).normalized(), p * r.uniform(.5, .68) * (lebar / 2.6 if sisa == 2 else 1), tebal * .5, sisa - 1)
        cabang(Vector((0, 0, -.1)), Vector((0, 0, 1)), tinggi, .17, 2)
        pusat = sum(ujung, Vector()) / len(ujung) - Vector((0, 0, .4))
        for u in ujung:
            for k in range(9):
                c = u + Vector((r.gauss(0, .42), r.gauss(0, .42), r.gauss(.02, .3))); j.kartu(c, Vector((r.gauss(0, 1), r.gauss(0, 1), r.gauss(0, 1))).normalized(), r.uniform(.7, 1.1), 1, pusat, r)
        j.simpan("pohon%d" % (i + 1), [bahan("kulit", os.path.join(TEX, "bark_brown_02_diff.jpg")), bahan("daun", b, None, True, .6)])
    # palem: pelepah dengan anak daun sungguhan
    r = random.Random(3); j = Jaring(); a = Vector((0, 0, -.1))
    for k in range(9):
        c = a + Vector((.03 * k * .3, 0, .72)); j.batang(a, c, .19 - k * .009, .185 - k * .009, 0, 10); a = c
    for k in range(17):
        t = k * 2.4; naik = 1.0 - k * .085; h = Vector((math.cos(t), math.sin(t), 0)); q = a.copy(); d = (h + Vector((0, 0, naik))).normalized(); sisi = Vector((-h.y, h.x, 0))
        for s in range(16):
            d = (d + Vector((0, 0, -.115))).normalized(); c = q + d * .17; j.batang(q, c, .02 * (1 - s / 18), .02 * (1 - (s + 1) / 18), 1, 3); panjang = .62 * math.sin(math.pi * (.12 + .83 * s / 16)) + .1
            for g in (-1, 1):
                for z in (0, .5):
                    o = q + d * .17 * z; e = o + (sisi * g + d * .6 + Vector((0, 0, -.35))).normalized() * panjang; l = d * .024; n = (Vector((0, 0, 1)) + h * .4).normalized(); j.segi([o - l, o + l, e + l * .15, e - l * .15], [(0, 0), (.5, 0), (.5, 1), (0, 1)], 1 + (k + s) % 2, [n] * 4)
            q = c
    j.simpan("palem", [bahan("kulit", os.path.join(TEX, "bark_brown_02_diff.jpg")), bahan("d1", None, (.06, .14, .025), False, .5), bahan("d2", None, (.09, .19, .035), False, .5)])
    # semak pagar
    b = os.path.join(T, "s.png"); rumpun(b, 260, .17, .55, r); j = Jaring()
    for k in range(70):
        t, z = r.uniform(0, 6.28), r.uniform(-.1, 1); s = math.sqrt(max(0, 1 - z * z)); d = Vector((math.cos(t) * s, math.sin(t) * s, z)); j.kartu(Vector((d.x * .62, d.y * .36, .1 + d.z * .52)), d, r.uniform(.45, .65), 0, Vector((0, 0, 0)), r)
    j.simpan("semak", [bahan("daun", b, None, True, .6)])
    # rumput liar
    b = os.path.join(T, "r.png"); im = potong("Foliage001", (0, .02, .8, .98)).resize((512, 512)); a = np.asarray(im).astype(float); a[..., :3] *= [.95, 1.0, .7]; Image.fromarray(np.clip(a, 0, 255).astype("uint8")).save(b); j = Jaring()
    for k in range(4):
        t = k * .8; u = Vector((math.cos(t), math.sin(t), 0)) * .28; m = Vector((r.uniform(-.1, .1), r.uniform(-.1, .1), 0)); o = Vector((r.uniform(-.1, .1), r.uniform(-.1, .1), .34)); j.segi([m - u, m + u, m + u + o, m - u + o], [(0, 0), (1, 0), (1, 1), (0, 1)], 0, None, True)
    j.simpan("rumput", [bahan("daun", b, None, True, .7)])
