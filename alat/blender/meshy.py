"""Memasang rangka game ke model Meshy: diringankan, diberi bobot tulang dari badan MakeHuman, lalu disimpan .glb.
Jalankan: BLENDER_USER_EXTENSIONS=... python meshy.py FOLDER_MAKEHUMAN FOLDER_BVH FOLDER_HASIL nama=berkas.glb[,kelamin,umur,tinggi]
Syarat model: pose A, menghadap depan, tangan kosong."""
import sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from tokoh import *

SEGITIGA = 12000


def pasang_rangka(nama, berkas, g=1., u=.45, tinggi=1.66):
    [bpy.data.objects.remove(o) for o in list(bpy.data.objects)]
    bpy.ops.import_scene.gltf(filepath=berkas); o = next(x for x in bpy.data.objects if x.type == "MESH"); bpy.context.view_layer.objects.active = o
    m = np.array(o.matrix_world); p = titik_dari(o) @ m[:3, :3].T + m[:3, 3]; k = tinggi / np.ptp(p[:, 2]); p = (p - [(p[:, 0].min() + p[:, 0].max()) / 2, 0, p[:, 2].min()]) * k
    kaki = p[p[:, 2] < .12 * tinggi]; o.matrix_world = Matrix.Identity(4); o.parent = None
    h = HumanService.create_human(macro_detail_dict=dict(gender=g, age=u, muscle=.5, weight=.5, proportions=.6, height=.5, cupsize=.4, firmness=.6, race=dict(asian=1.0, caucasian=0.0, african=0.0))); TargetService.bake_targets(h); rig = HumanService.add_builtin_rig(h, "cmu_mb")
    B = rig.data.bones; lama = {b.name: np.array(b.matrix_local) for b in B}; anak = {b.name: [c.name for c in b.children_recursive] for b in B}; c = titik_dari(h); gi = h.vertex_groups["body"].index; badan = [v.index for v in h.data.vertices if any(x.group == gi for x in v.groups)]
    zz = np.arange(.74, .92, .01) * tinggi; lebar = [np.ptp(p[np.abs(p[:, 2] - a) < .006, 0]) for a in zz]; leher = zz[int(np.argmin(lebar))]
    s = leher / (lama["Neck"][2, 3] + .045); print("LEHER", leher.round(3), "skala", s.round(3)); T = {n: x[:3, 3] * s for n, x in lama.items()}; tengah = np.median(p[(p[:, 2] > .55 * tinggi) & (p[:, 2] < .75 * tinggi) & (np.abs(p[:, 0]) < .1), 1]) - np.median(c[badan][(c[badan][:, 2] * s > .55 * tinggi) & (c[badan][:, 2] * s < .75 * tinggi) & (np.abs(c[badan][:, 0]) < .1), 1]) * s; p[:, 1] -= tengah
    # sumbu lengan dari tengah irisan-irisan model
    x = np.abs(p[:, 0]); ujung = x.max(); atas = p[:, 2] > .38 * tinggi; iris_l = []; turun = ujung < .25 * tinggi
    for a in np.linspace(.62, .97, 0 if turun else 12) * ujung:
        q = p[atas & (np.abs(p[:, 0] - a) < .012)]; q = q[q[:, 2] > np.median(q[:, 2]) - .12]; iris_l.append([(q[:, i].min() + q[:, i].max()) / 2 for i in range(3)])
    pj = lambda a, b: np.linalg.norm(b - a)
    if turun:  # tangan menggantung di samping badan: ikuti sisi luar lengan dari bawah ke atas
        luar = lambda z, r: (lambda q: np.array([q[:, 0].max() - r, (q[q[:, 0] > q[:, 0].max() - r * 1.3][:, 1].min() + q[q[:, 0] > q[:, 0].max() - r * 1.3][:, 1].max()) / 2, z]))(p[np.abs(p[:, 2] - z) < .012]); tepi = p[p[:, 0] > .62 * ujung]; bawah = tepi[(tepi[:, 2] > .25 * tinggi)][:, 2].min()
        ruas_t = luar(bawah + .012, .03); ruas_t[2] = bawah; tangan = luar(bawah + .115 * tinggi, .042); bahu = np.array([T["LeftArm"][0] * .95, T["LeftArm"][1], T["LeftArm"][2]]); siku = luar((bahu[2] + tangan[2]) / 2, .052)
    else:
        iris_l = np.array(iris_l); u0 = iris_l.mean(0); arah = np.linalg.svd(iris_l - u0)[2][0]; arah *= np.sign(arah[0]); di = lambda a: u0 + arah * (a - u0[0]) / arah[0]
        ruas_t = di(ujung); bahu = di(T["LeftArm"][0] * 1.0); bahu[1] = (bahu[1] + T["LeftArm"][1]) / 2; tangan = ruas_t - arah * .115 * tinggi; siku = (bahu + tangan) / 2 + np.array([0, .008, 0]);
    print("LENGAN bahu", bahu.round(3), "siku", siku.round(3), "tangan", tangan.round(3), "ujung", ruas_t.round(3))
    baru = {n: np.block([[x[:3, :3], (x[:3, 3] * s)[:, None]], [np.zeros((1, 3)), np.ones((1, 1))]]) for n, x in lama.items()}; skala = {n: s for n in lama}
    for sisi, z in (("Left", 1), ("Right", -1)):
        M_ = np.array([z, 1, 1]); titik = [bahu * M_, siku * M_, tangan * M_, ruas_t * M_]
        for i, n in enumerate(("Arm", "ForeArm", "Hand")):
            n = sisi + n; asal = lama[n][:3, 3]; b0 = lama[sisi + ("ForeArm", "Hand")[i]][:3, 3] - asal if i < 2 else np.mean([c[j] for j in badan if np.sign(c[j][0]) == z and abs(c[j][0]) > np.abs(c[badan, 0]).max() - .015], 0) - asal; b1 = titik[i + 1] - titik[i]; R = np.array(Vector(b0).rotation_difference(Vector(b1)).to_matrix())
            sk = pj(0, b1) / pj(0, b0); baru[n][:3, :3] = R @ lama[n][:3, :3]; baru[n][:3, 3] = titik[i]; skala[n] = sk
            for a in anak[n]: baru[a][:3, :3] = R @ lama[a][:3, :3]; baru[a][:3, 3] = titik[i] + R @ (lama[a][:3, 3] - asal) * sk; skala[a] = sk
        for n, zz in (("UpLeg", None), ("Leg", None), ("Foot", None), ("ToeBase", None)):  # kaki digeser ke tengah irisan
            z0 = baru[sisi + n][2, 3]; q = p[(np.abs(p[:, 2] - max(z0, .05 * tinggi)) < .012) & (np.abs(p[:, 0]) < .16 * tinggi) & (p[:, 0] * z > .004)]
            if n in ("Leg", "Foot"): baru[sisi + n][0, 3] = (q[:, 0].min() + q[:, 0].max()) / 2; d = baru[sisi + n][0, 3] - T[sisi + n][0]
            if n == "Foot": baru[sisi + "ToeBase"][0, 3] += d
    bpy.context.view_layer.objects.active = rig; [x.select_set(x is rig) for x in bpy.data.objects]; bpy.ops.object.mode_set(mode="EDIT")
    for e in rig.data.edit_bones: e.use_connect = False
    for e in rig.data.edit_bones: l = e.length * skala[e.name]; e.matrix = Matrix(baru[e.name].tolist()); e.length = l
    bpy.ops.object.mode_set(mode="OBJECT")
    # badan MakeHuman ikut pose model, jadi sumber bobot
    tulang = [b.name for b in rig.data.bones]; ix = {n: i for i, n in enumerate(tulang)}; W = np.zeros((len(badan), len(tulang))); gn = [x.name for x in h.vertex_groups]
    for i, v in enumerate(badan):
        for y in h.data.vertices[v].groups:
            if gn[y.group] in ix: W[i, ix[gn[y.group]]] = y.weight
    W /= np.maximum(W.sum(1, keepdims=True), 1e-6); c1 = np.c_[c[badan], np.ones(len(badan))]; cb = np.zeros((len(badan), 3))
    for n, i in ix.items():
        X = baru[n] @ np.diag([skala[n]] * 3 + [1]) @ np.linalg.inv(lama[n]); cb += W[:, i:i + 1] * (c1 @ X.T)[:, :3]
    bpy.data.objects.remove(h)
    # ringankan; arah permukaan diambil dari model asli
    o.data.vertices.foreach_set("co", p.ravel()); o.data.update(); tinggi_f = [tuple(q.vertices) for q in o.data.polygons]; asli = o.data.copy(); bm = bmesh.new(); bm.from_mesh(o.data); bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-6); bm.to_mesh(o.data); bm.free()
    q = o.modifiers.new("d", "DECIMATE"); q.ratio = min(1, SEGITIGA / len(o.data.polygons)); bpy.context.view_layer.objects.active = o; bpy.ops.object.modifier_apply(modifier="d"); pt = titik_dari(o); n = np.empty(len(p) * 3); asli.vertices.foreach_get("normal", n); n = n.reshape(-1, 3); d, i = cKDTree(p).query(pt, 6); nn = n[i].mean(1); nn /= np.maximum(np.linalg.norm(nn, axis=1, keepdims=True), 1e-6)
    for f in o.data.polygons: f.use_smooth = True
    o.data.normals_split_custom_set_from_vertices(nn.tolist())
    # bobot: titik badan terdekat yang arahnya searah, lalu dihaluskan sepanjang jala
    d, i = cKDTree(cb).query(pt, 8); w = 1 / np.maximum(d, .006) ** 2; V = np.einsum("ij,ijk->ik", w / w.sum(1, keepdims=True), W[i]); e = np.array([k.vertices[:] for k in o.data.edges]); jml = np.bincount(e.ravel(), minlength=len(pt))[:, None]
    for _ in range(6):
        t = np.zeros_like(V); np.add.at(t, e[:, 0], V[e[:, 1]]); np.add.at(t, e[:, 1], V[e[:, 0]]); V = V * .4 + t / np.maximum(jml, 1) * .6
    kp = halus(pt[:, 2], baru["Neck"][2, 3] + .015, baru["Neck"][2, 3] + .07)[:, None]; V *= 1 - kp; V[:, ix["Head"]] += kp[:, 0]
    V = np.where(V < np.sort(V, 1)[:, -4][:, None], 0, V); V /= V.sum(1, keepdims=True); o.vertex_groups.clear()
    for j in np.nonzero(V.max(0) > .004)[0]:
        y = o.vertex_groups.new(name=tulang[j])
        for v in np.nonzero(V[:, j] > .004)[0]: y.add([int(v)], float(V[v, j]), "REPLACE")
    o.name = o.data.name = "meshy"; o.parent = rig; o.modifiers.new("Armature", "ARMATURE").object = rig; rig.name = "Human.rig"; mt = o.data.materials[0]; mt.name = "meshy"; mt.use_backface_culling = True
    for im in bpy.data.images:
        if im.size[0] > 2048: im.scale(2048, 2048)
    hasil = os.path.join(M.HASIL, nama + ".glb"); [bpy.data.objects.remove(x) for x in list(bpy.data.objects) if x not in (o, rig)]
    bpy.ops.export_scene.gltf(filepath=hasil, export_format="GLB", export_animations=False, export_image_format="JPEG", export_yup=True); print("JADI", nama, len(o.data.polygons), os.path.getsize(hasil) // 1024, "KB")


if __name__ == "__main__":
    for a in M.NAMA: n, b = a.split("="); b, *x = b.split(","); pasang_rangka(n, b, *map(float, x))
