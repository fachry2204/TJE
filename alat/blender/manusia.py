"""Membuat tokoh .glb dari MakeHuman/MPFB (CC0) dan gerak CMU mocap.
Jalankan: BLENDER_USER_EXTENSIONS=... python manusia.py FOLDER_MAKEHUMAN FOLDER_BVH FOLDER_HASIL nama [nama...]
"""
import sys, os, math, tempfile
import bpy, bmesh, addon_utils
import numpy as np
from mathutils import Matrix, Vector
from PIL import Image

MH, BVH, HASIL, *NAMA = sys.argv[1:]
addon_utils.enable("bl_ext.user_default.mpfb", default_set=True)
from bl_ext.user_default.mpfb.services.humanservice import HumanService
from bl_ext.user_default.mpfb.services.targetservice import TargetService

A, F, M, O = "asian", "female", "male", "old"
# umur, kelamin, umur mpfb, berat, otot, tinggi, kulit, warna kulit, rambut, baju, warna kaus, sepatu
TOKOH = {
    "raka": dict(g=1, u=.45, w=.5, m=.62, t=.5, kulit="young_asian_male", tan=(.84, .74, .64), rambut="short04", baju="male_casualsuit06", kaus=(.16, .2, .27), sepatu="shoes04", rompi=(1.0, .36, .04), helm=((1.0, .72, .02), 0)),
    "dirman": dict(g=1, u=.82, w=.6, m=.45, t=.42, kulit="old_asian_male", tan=(.78, .68, .57), rambut="short01", uban=1, baju="male_casualsuit03", sepatu="shoes03"),
    "leha": dict(g=0, u=.68, w=.68, m=.45, t=.42, kulit="middleage_asian_female", tan=(.86, .76, .66), rambut="ponytail01", baju="female_casualsuit01", kaus=(.72, .16, .2), celana=(.4, .34, .3), sepatu="shoes03"),
    "ratna": dict(g=0, u=.42, w=.44, m=.5, t=.52, kulit="young_asian_female", tan=(.92, .83, .74), rambut="ponytail01", baju="female_casualsuit01", kaus=(.93, .92, .88), celana=(.2, .2, .23), sepatu="shoes03"),
    # Tokoh utama yang bisa didandani. Warna dibuat netral, lalu diberi warna di game (scripts/dunia/orang.gd).
    "pemain_pria_kaus": dict(g=1, u=.45, w=.5, m=.62, t=.5, kulit="young_asian_male", tan=(1, 1, 1), pilihan=("short01", "short02", "short03", "short04", "long01", "afro01"), baju="male_casualsuit06", kaus=(.95, .95, .95), celana=(.95, .95, .95), sepatu="shoes04", rompi=(1.0, .36, .04), helm=((1.0, .72, .02), 0), kacamata=1),
    "pemain_pria_kemeja": dict(g=1, u=.45, w=.5, m=.62, t=.5, kulit="young_asian_male", tan=(1, 1, 1), pilihan=("short01", "short02", "short03", "short04", "long01", "afro01"), baju="male_casualsuit03", sepatu="shoes04", rompi=(1.0, .36, .04), helm=((1.0, .72, .02), 0), kacamata=1),
    "pemain_pria_jas": dict(g=1, u=.45, w=.5, m=.62, t=.5, kulit="young_asian_male", tan=(1, 1, 1), pilihan=("short01", "short02", "short03", "short04", "long01", "afro01"), baju="male_elegantsuit01", sepatu="shoes03", rompi=(1.0, .36, .04), helm=((1.0, .72, .02), 0), kacamata=1),
    "pemain_wanita_kaus": dict(g=0, u=.42, w=.46, m=.5, t=.52, kulit="young_asian_female", tan=(1, 1, 1), pilihan=("ponytail01", "long01", "bob01", "bob02", "braid01", "short03"), baju="female_casualsuit01", kaus=(.95, .95, .95), celana=(.95, .95, .95), sepatu="shoes03", rompi=(1.0, .36, .04), helm=((1.0, .72, .02), 0), kacamata=1),
    "pemain_wanita_kemeja": dict(g=0, u=.42, w=.46, m=.5, t=.52, kulit="young_asian_female", tan=(1, 1, 1), pilihan=("ponytail01", "long01", "bob01", "bob02", "braid01", "short03"), baju="female_casualsuit02", sepatu="shoes03", rompi=(1.0, .36, .04), helm=((1.0, .72, .02), 0), kacamata=1),
    "pemain_wanita_jas": dict(g=0, u=.42, w=.46, m=.5, t=.52, kulit="young_asian_female", tan=(1, 1, 1), pilihan=("ponytail01", "long01", "bob01", "bob02", "braid01", "short03"), baju="female_elegantsuit01", sepatu="shoes03", rompi=(1.0, .36, .04), helm=((1.0, .72, .02), 0), kacamata=1),
    "warga1": dict(g=1, u=.4, w=.42, m=.5, t=.5, kulit="young_asian_male", tan=(.8, .7, .6), rambut="short02", baju="male_casualsuit06", kaus=(.62, .14, .12), sepatu="shoes05"),
    "warga2": dict(g=1, u=.6, w=.66, m=.45, t=.46, kulit="middleage_asian_male", tan=(.8, .69, .58), rambut="short01", baju="male_casualsuit01", sepatu="shoes01"),
    "warga3": dict(g=0, u=.42, w=.45, m=.5, t=.5, kulit="young_asian_female", tan=(.88, .78, .68), rambut="long01", baju="female_casualsuit01", kaus=(.86, .62, .2), sepatu="shoes06"),
    "warga4": dict(g=1, u=.45, w=.5, m=.55, t=.56, kulit="young_asian_male", tan=(.86, .76, .66), rambut="short04", baju="male_elegantsuit01", sepatu="shoes03"),
    "warga5": dict(g=0, u=.6, w=.55, m=.5, t=.45, kulit="middleage_asian_female", tan=(.84, .74, .63), rambut="bob01", baju="female_casualsuit01", kaus=(.1, .42, .42), celana=(.3, .27, .24), sepatu="shoes03"),
    # pejalan kaki
    "sekolah1": dict(g=1, u=.32, w=.42, m=.45, t=.42, kulit="young_asian_male", tan=(.8, .7, .6), rambut="short04", hitam=1, baju="male_casualsuit06", kaus=(.93, .93, .92), celana=(.42, .44, .48), sepatu="shoes04", tas=(.08, .14, .32)),
    "sekolah2": dict(g=0, u=.32, w=.42, m=.45, t=.42, kulit="young_asian_female", tan=(.88, .78, .69), rambut="ponytail01", hitam=1, baju="female_casualsuit01", kaus=(.93, .93, .92), celana=(.42, .44, .48), sepatu="shoes04", tas=(.6, .12, .2)),
    "mahasiswa1": dict(g=1, u=.4, w=.45, m=.52, t=.54, kulit="young_asian_male", tan=(.82, .72, .62), rambut="short03", baju="male_casualsuit04", sepatu="shoes05", tas=(.1, .1, .11)),
    "mahasiswa2": dict(g=0, u=.4, w=.46, m=.5, t=.5, kulit="young_asian_female", tan=(.88, .78, .68), rambut="long01", baju="female_casualsuit01", kaus=(.42, .55, .4), sepatu="shoes06", tas=(.32, .24, .16)),
    "kantor1": dict(g=1, u=.5, w=.52, m=.5, t=.52, kulit="young_asian_male", tan=(.82, .72, .62), rambut="short02", baju="male_casualsuit03", sepatu="shoes03"),
    "kantor2": dict(g=0, u=.48, w=.48, m=.5, t=.5, kulit="young_asian_female", tan=(.9, .8, .71), rambut="bob01", baju="female_elegantsuit01", sepatu="shoes03"),
    "ojol": dict(g=1, u=.48, w=.55, m=.55, t=.48, kulit="young_asian_male", tan=(.78, .67, .56), rambut=None, baju="male_casualsuit05", jaket=(.03, .5, .16), sepatu="shoes04"),
    # fans: gambar kaus dipasang saat game jalan lewat data/merek.json
    "fans1": dict(g=1, u=.38, w=.5, m=.5, t=.5, kulit="young_asian_male", tan=(.82, .72, .62), rambut="short04", baju="male_casualsuit06", kaus=(.05, .05, .055), celana=(.62, .56, .46), sepatu="shoes05", sablon=1),
    "fans2": dict(g=1, u=.42, w=.62, m=.5, t=.46, kulit="young_asian_male", tan=(.78, .67, .56), rambut="short01", baju="male_casualsuit06", kaus=(.9, .9, .9), celana=(.35, .35, .38), sepatu="shoes06", sablon=1),
    "fans3": dict(g=0, u=.38, w=.45, m=.5, t=.5, kulit="young_asian_female", tan=(.9, .8, .71), rambut="long01", baju="female_casualsuit01", kaus=(.9, .9, .9), sepatu="shoes05", sablon=1),
    "fans4": dict(g=0, u=.42, w=.55, m=.5, t=.47, kulit="young_asian_female", tan=(.84, .74, .64), rambut="ponytail01", baju="female_casualsuit01", kaus=(.05, .05, .055), celana=(.25, .25, .28), sepatu="shoes06", sablon=1),
    "fans5": dict(g=1, u=.4, w=.45, m=.55, t=.54, kulit="young_asian_male", tan=(.86, .76, .66), rambut="short02", baju="male_casualsuit06", kaus=(.23, .23, .26), sepatu="shoes04", sablon=1),
    # tamu istimewa: lima anak band karangan, bukan tiruan orang asli
    "tamu1": dict(g=1, u=.44, w=.42, m=.6, t=.58, kulit="young_asian_male", tan=(.84, .74, .64), rambut="short04", baju="male_casualsuit06", kaus=(.9, .9, .9), celana=(.2, .2, .22), sepatu="shoes03", kacamata=1, gitar=1, sablon=1),
    "tamu2": dict(g=1, u=.5, w=.55, m=.62, t=.55, kulit="young_asian_male", tan=(.76, .66, .56), rambut="short01", baju="male_casualsuit06", kaus=(.05, .05, .055), celana=(.4, .36, .3), sepatu="shoes03", kacamata=1, topi=1, sablon=1),
    "tamu3": dict(g=1, u=.4, w=.4, m=.5, t=.62, kulit="young_asian_male", tan=(.9, .8, .7), rambut="long01", hitam=1, baju="male_casualsuit05", jaket=(.07, .07, .08), sepatu="shoes03", gitar=1),
    "tamu4": dict(g=1, u=.52, w=.68, m=.55, t=.5, kulit="middleage_asian_male", tan=(.8, .7, .6), rambut="short02", baju="male_casualsuit06", kaus=(.23, .23, .26), celana=(.12, .12, .13), sepatu="shoes05", sablon=1),
    "tamu5": dict(g=1, u=.46, w=.5, m=.68, t=.53, kulit="young_asian_male", tan=(.72, .62, .52), rambut="short03", hitam=1, baju="male_casualsuit06", kaus=(.05, .05, .055), celana=(.25, .28, .34), sepatu="shoes06", kacamata=1, sablon=1),
}
KLIP = {  # nama: berkas, awal, panjang minimum, maksimum (detik), berpindah tempat, berulang
    "jalan": ("07_12", 0, .8, 1.3, True, True), "lari": ("09_01", 0, .55, .95, True, True), "diam": ("40_10", 6, 7, 11, False, True),
    "tunggu": ("40_11", 8, 9, 14, False, True), "ngobrol": ("18_08", 1, 6, 10, False, True), "palu": ("62_07", 1, 2.4, 5, False, True)}
C = np.array([[1, 0, 0], [0, 0, -1], [0, 1, 0]], float)  # y ke atas -> z ke atas


def olah(berkas, fungsi, ukuran=1024):
    im = Image.open(berkas)
    im = im.convert("RGBA" if "A" in im.getbands() or im.mode == "P" else "RGB")
    im.thumbnail((ukuran, ukuran))
    a = np.asarray(im).astype(float) / 255
    if fungsi:
        a = a.copy(); a[..., :3] = fungsi(a[..., :3])
    if a.shape[-1] == 4 and a[..., 3].min() > .99: a = a[..., :3]
    n = os.path.join(TMP, "%s_%d.%s" % (os.path.basename(berkas)[:-4], np.random.randint(1e9), "png" if a.shape[-1] == 4 else "jpg"))
    Image.fromarray((np.clip(a, 0, 1) * 255).astype("uint8")).save(n, **({} if n.endswith("png") else {"quality": 90}))
    return n


def bahan(ob, warna, kasar, normal=None, tembus=False):
    m = bpy.data.materials.new(ob.name); m.use_nodes = True
    n = m.node_tree; b = next(x for x in n.nodes if x.type == "BSDF_PRINCIPLED")
    t = n.nodes.new("ShaderNodeTexImage"); t.image = bpy.data.images.load(warna)
    n.links.new(t.outputs[0], b.inputs["Base Color"]); b.inputs["Roughness"].default_value = kasar
    if tembus:
        n.links.new(t.outputs[1], b.inputs["Alpha"])
    if normal and os.path.exists(normal):
        k = n.nodes.new("ShaderNodeTexImage"); k.image = bpy.data.images.load(olah(normal, None, 512)); k.image.colorspace_settings.name = "Non-Color"
        p = n.nodes.new("ShaderNodeNormalMap"); n.links.new(k.outputs[0], p.inputs["Color"]); n.links.new(p.outputs[0], b.inputs["Normal"])
    ob.data.materials.clear(); ob.data.materials.append(m)
    return m


def tekstur(jenis, nama):
    d = os.path.join(MH, jenis, nama)
    c = [f for f in os.listdir(d) if f.endswith(".png") and "diffuse" in f] or [f for f in os.listdir(d) if f.endswith(".png") and "normal" not in f]
    k = [f for f in os.listdir(d) if "normal" in f and f.endswith(".png")]
    return os.path.join(d, c[0]), os.path.join(d, k[0]) if k else None


# ---------- BVH ----------

def rot(sumbu, d):
    d = np.radians(d); c, s = np.cos(d), np.sin(d); o, i = np.zeros_like(c), np.ones_like(c)
    r = {"X": [[i, o, o], [o, c, -s], [o, s, c]], "Y": [[c, o, s], [o, i, o], [-s, o, c]], "Z": [[c, -s, o], [s, c, o], [o, o, i]]}[sumbu]
    return np.moveaxis(np.array(r), -1, 0)


def baca_bvh(nama):
    baris = open(os.path.join(BVH, nama + ".bvh")).read().split("\n")
    tulang, tumpuk, i, kanal = [], [], 0, 0
    while not baris[i].startswith("MOTION"):
        w = baris[i].split(); i += 1
        if not w: continue
        if w[0] in ("ROOT", "JOINT"):
            tulang.append(dict(n=w[1], p=tumpuk[-1] if tumpuk else -1, k=[], a=0)); sekarang = len(tulang) - 1
        elif w[0] == "End": sekarang = -2
        elif w[0] == "{": tumpuk.append(sekarang)
        elif w[0] == "}": tumpuk.pop()
        elif w[0] == "OFFSET" and tumpuk[-1] != -2: tulang[tumpuk[-1]]["o"] = np.array(w[1:4], float)
        elif w[0] == "CHANNELS": tulang[tumpuk[-1]].update(k=w[2:], a=kanal); kanal += int(w[1])
    n = int(baris[i + 1].split()[1])
    d = np.array([list(map(float, b.split())) for b in baris[i + 3:i + 3 + n]])
    d = d[1::4]  # 120 -> 30 bingkai/detik; bingkai pertama adalah pose T
    G, L, pos = {}, {}, {}
    for t in tulang:
        r = np.tile(np.eye(3), (len(d), 1, 1))
        for j, k in enumerate(t["k"]):
            if k.endswith("rotation"): r = r @ rot(k[0], d[:, t["a"] + j])
        ind = tulang[t["p"]]["n"] if t["p"] >= 0 else None
        G[t["n"]] = r if ind is None else G[ind] @ r
        L[t["n"]] = t["o"] + (L[ind] if ind else 0)
        pos[t["n"]] = d[:, :3] if ind is None else pos[ind] + np.einsum("nij,j->ni", G[ind], t["o"])
    return G, L, pos, {t["n"]: [s["n"] for s in tulang if s["p"] >= 0 and tulang[s["p"]] is t] for t in tulang}


ANAK = dict(LeftUpLeg="LeftLeg", LeftLeg="LeftFoot", LeftFoot="LeftToeBase", RightUpLeg="RightLeg", RightLeg="RightFoot", RightFoot="RightToeBase",
            LeftArm="LeftForeArm", LeftForeArm="LeftHand", LeftHand="LeftFingerBase", RightArm="RightForeArm", RightForeArm="RightHand", RightHand="RightFingerBase", LeftShoulder="LeftArm", RightShoulder="RightArm")


def gerak(rig, nama):
    berkas, awal, pmin, pmaks, pindah, _ = KLIP[nama]
    G, L, pos, _ = baca_bvh(berkas)
    urut = [b for b in rig.data.bones if b.name in G]
    rest = {b.name: np.array(b.matrix_local.to_3x3()) for b in rig.data.bones}
    kaki = L["Hips"][1] - L["LeftToeBase"][1]
    tinggi = rig.data.bones["Hips"].head_local.z / kaki
    dunia = {}
    for b in urut:
        S = np.eye(3)
        if b.name in ANAK and ANAK[b.name] in rig.data.bones:
            asal = b.parent.name if b.name.endswith("Hand") else b.name  # tulang jari di BVH panjangnya nol
            ke = Vector(C @ (L[b.name if asal != b.name else ANAK[b.name]] - L[asal]))
            dari = rig.data.bones[ANAK[b.name]].head_local - b.head_local
            S = np.array(dari.rotation_difference(ke).to_matrix())
        dunia[b.name] = (C @ G[b.name] @ C.T) @ S @ rest[b.name]
    for b in rig.pose.bones: b.rotation_mode = "QUATERNION"
    n = len(pos["Hips"]); awal = int(awal * 30)
    # putar badan supaya menghadap -y (arah jalan, atau arah dada rata-rata)
    hip = (C @ pos["Hips"].T).T * tinggi
    dada = np.einsum("nij,j->ni", C @ G["Hips"] @ C.T, np.array([0, -1, 0]))
    arah = hip[-5] - hip[5] if pindah else dada[awal:].mean(0)
    Y = np.array(Matrix.Rotation(-math.pi / 2 - math.atan2(arah[1], arah[0]), 3, "Z"))
    hip = (Y @ hip.T).T
    for k in dunia: dunia[k] = Y @ dunia[k]
    if pindah:  # pinggul MakeHuman lebih sempit: kaki jadi menyilang dan lengan maju terus. Derajat dipilih dengan mata.
        for sisi, s in (("Left", 1), ("Right", -1)):
            R = lambda x, y: np.array(Matrix.Rotation(math.radians(y * s), 3, "Y") @ Matrix.Rotation(math.radians(x), 3, "X"))
            for b in ("UpLeg", "Leg"): dunia[sisi + b] = R(0, -4) @ dunia[sisi + b]
            for b in ("Arm", "ForeArm", "Hand"): dunia[sisi + b] = R(16, -7) @ dunia[sisi + b]
    # potongan yang ujungnya paling cocok
    kunci = [k for k in dunia if "Thumb" not in k and "Finger" not in k]
    P = np.concatenate([dunia[k][:, :, 1] for k in kunci], 1)
    Pv = np.gradient(P, axis=0) * 6
    P = np.concatenate([P, Pv, hip[:, 2:] * 4], 1)
    terbaik = (1e9, 0, 0)
    for a in range(awal, n - int(pmin * 30) - 3):
        for p in range(int(pmin * 30), min(int(pmaks * 30), n - a - 3)):
            e = np.abs(P[a] - P[a + p]).mean()
            if e < terbaik[0]: terbaik = (e, a, p)
    e, a, p = terbaik
    laju = np.linalg.norm(hip[a + p, :2] - hip[a, :2]) / (p / 30)
    print("KLIP %s: %.2f dtk, beda ujung %.3f, laju %.2f m/dtk" % (nama, p / 30, e, laju))
    trend = np.linspace(0, 1, p + 1)[:, None]
    h = hip[a:a + p + 1].copy()
    h[:, :2] -= h[0, :2] + trend * (h[-1, :2] - h[0, :2]) if pindah else h[:, :2].mean(0)
    campur = np.clip((np.arange(p + 1) - (p - 6)) / 6, 0, 1)
    act = bpy.data.actions.new(nama); rig.animation_data_create(); rig.animation_data.action = act
    from bpy_extras import anim_utils
    def kurva(jalur, i, v):
        f = act.fcurve_ensure_for_datablock(rig, jalur, index=i); f.keyframe_points.add(p + 1)
        x = np.empty((p + 1) * 2); x[0::2] = np.arange(p + 1); x[1::2] = v
        f.keyframe_points.foreach_set("co", x); f.update()
    pose = {}
    for b in rig.data.bones:
        ind = b.parent.name if b.parent else None
        relatif = rest[ind].T @ rest[b.name] if ind else rest[b.name]
        ikut = (pose[ind] @ relatif) if ind else np.tile(relatif, (p + 1, 1, 1))
        if b.name not in dunia or "Finger" in b.name or "Thumb" in b.name or b.name.endswith("ToeBase"):
            pose[b.name] = ikut
            if b.name.endswith(("FingerBase", "HandFinger1")):  # jari sedikit menekuk, tidak mekar kaku
                sumbu = rest[b.name].T @ (np.array([.39, .81, -.44]) if b.name.startswith("Left") else np.array([.39, -.81, .44])); q = Matrix.Rotation(math.radians(30), 3, Vector(sumbu)).to_quaternion()
                for i in range(4): kurva(rig.pose.bones[b.name].path_from_id("rotation_quaternion"), i, np.full(p + 1, q[i]))
            continue
        w = dunia[b.name][a:a + p + 1]
        pose[b.name] = w
        q = [Matrix(m).to_quaternion() for m in np.transpose(ikut, (0, 2, 1)) @ w]
        for i in range(1, len(q)):
            if q[i].dot(q[i - 1]) < 0: q[i].negate()
        q0 = q[0].copy()
        if q0.dot(q[-1]) < 0: q0.negate()
        q = np.array([q[i].slerp(q0, campur[i]) if campur[i] else q[i] for i in range(p + 1)])
        jalur = rig.pose.bones[b.name].path_from_id("rotation_quaternion")
        for i in range(4): kurva(jalur, i, q[:, i])
    h -= np.array([0, 0, rig.data.bones["Hips"].head_local.z])
    h = h * (1 - campur[:, None]) + h[0] * campur[:, None]
    lokal = (rest["Hips"].T @ h.T).T
    for i in range(3): kurva(rig.pose.bones["Hips"].path_from_id("location"), i, lokal[:, i])
    act.use_fake_user = True
    t = rig.animation_data.nla_tracks.new(); t.name = nama; t.strips.new(nama, 0, act); t.mute = True
    rig.animation_data.action = None


def rompi(baju, rig, warna):
    """Rompi keselamatan: salinan bagian badan baju, digembungkan sedikit, dengan dua strip pantul."""
    pinggul, leher = rig.data.bones["Hips"].head_local.z, rig.data.bones["Neck"].head_local.z
    r = baju.copy(); r.data = baju.data.copy(); r.name = "rompi"; bpy.context.collection.objects.link(r)
    lebar = abs(rig.data.bones["LeftArm"].head_local.x) * .93
    import bmesh
    bm = bmesh.new(); bm.from_mesh(r.data)
    # potong rata di pinggul dan di kedua bahu
    for titik, arah in (((0, 0, pinggul + .005), (0, 0, -1)), ((0, 0, leher + .02), (0, 0, 1)), ((lebar, 0, leher), (1, 0, .12)), ((-lebar, 0, leher), (-1, 0, .12))):
        bmesh.ops.bisect_plane(bm, geom=bm.verts[:] + bm.edges[:] + bm.faces[:], plane_co=titik, plane_no=arah, clear_outer=True)
    bm.normal_update()
    for v in bm.verts: v.co += v.normal * .011
    uv = bm.loops.layers.uv.active
    for f in bm.faces:
        f.smooth = True
        for l in f.loops: l[uv].uv = (l.vert.co.x * 2 + .5, (l.vert.co.z - pinggul) / (leher - pinggul))
    bm.to_mesh(r.data); bm.free()
    a = np.ones((512, 64, 3)) * np.array(warna)
    for y in (.3, .62):
        i = int((1 - y) * 512); a[i - 34:i + 34] = (.85, .95, .1); a[i - 20:i + 20] = (.86, .88, .9)
    a *= np.random.default_rng(1).normal(1, .03, (512, 64, 1))
    n = os.path.join(TMP, "rompi.png"); Image.fromarray((np.clip(a, 0, 1) * 255).astype("uint8")).save(n)
    bahan(r, n, .7)


def sablon(baju, rig):
    """Bidang gambar di dada, mengikuti lekuk kaus. Gambarnya dipasang dari game."""
    import bmesh
    leher = rig.data.bones["Neck"].head_local.z; bahu = abs(rig.data.bones["LeftArm"].head_local.x)
    r = baju.copy(); r.data = baju.data.copy(); r.name = "sablon"; bpy.context.collection.objects.link(r)
    w, t, b = bahu * .86, leher - bahu * .5, leher - bahu * 2.35
    bm = bmesh.new(); bm.from_mesh(r.data)
    for titik, arah in (((w, 0, 0), (1, 0, 0)), ((-w, 0, 0), (-1, 0, 0)), ((0, 0, t), (0, 0, 1)), ((0, 0, b), (0, 0, -1))):
        bmesh.ops.bisect_plane(bm, geom=bm.verts[:] + bm.edges[:] + bm.faces[:], plane_co=titik, plane_no=arah, clear_outer=True)
    bm.normal_update()
    y = sum(v.co.y for v in bm.verts) / len(bm.verts)
    bmesh.ops.delete(bm, geom=[f for f in bm.faces if f.normal.y > -.1 or f.calc_center_median().y > y], context="FACES")
    for v in bm.verts: v.co += v.normal * .003
    uv = bm.loops.layers.uv.active
    for f in bm.faces:
        for l in f.loops: l[uv].uv = ((l.vert.co.x + w) / (2 * w), (l.vert.co.z - b) / (t - b))
    bm.to_mesh(r.data); bm.free()
    r.data.materials.clear(); r.data.materials.append(bpy.data.materials.new("sablon"))


def tempel(rig, tulang, nama, warna, kasar, logam=0.0):
    """Menyelesaikan benda yang baru dibuat (objek aktif): bahan polos, ikut satu tulang."""
    o = bpy.context.object; o.name = nama
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    m = bpy.data.materials.new(nama); m.use_nodes = True; b = next(x for x in m.node_tree.nodes if x.type == "BSDF_PRINCIPLED")
    b.inputs["Base Color"].default_value = (*[c ** 2.2 for c in warna], 1); b.inputs["Roughness"].default_value = kasar; b.inputs["Metallic"].default_value = logam
    o.data.materials.clear(); o.data.materials.append(m)
    o.vertex_groups.new(name=tulang).add(range(len(o.data.vertices)), 1, "REPLACE")
    o.modifiers.new("Armature", "ARMATURE").object = rig; o.parent = rig
    return o


def pelengkap(h, rig, t, pakai):
    leher = rig.data.bones["Head"].head_local
    mata = next(o for o in bpy.data.objects if "low-poly" in o.name or "eye" in o.name.lower() and "brow" not in o.name and "lash" not in o.name)
    kepala = [v.co for v in h.data.vertices if v.co.z > leher.z + .02 and abs(v.co.x) < .12][:]
    grup = h.vertex_groups.get("body")
    if grup: kepala = [v.co for v in h.data.vertices if v.co.z > leher.z + .02 and any(g.group == grup.index for g in v.groups)]
    lo = Vector([min(c[i] for c in kepala) for i in range(3)]); hi = Vector([max(c[i] for c in kepala) for i in range(3)])
    tengah = (lo + hi) / 2; zm = sum(v.co.z for v in mata.data.vertices) / len(mata.data.vertices); ym = min(v.co.y for v in mata.data.vertices)
    xm = max(v.co.x for v in mata.data.vertices) * .62
    if "helm" in t:
        warna, penuh = t["helm"]
        rx, ry = (hi.x - lo.x) / 2 + (.035 if penuh else .02), (hi.y - lo.y) / 2 + (.03 if penuh else .02)
        dasar = zm - .06 if penuh else zm + .042
        rz = hi.z + (.035 if penuh else .03) - dasar
        cy = (lo.y + hi.y) / 2 + .008
        bpy.ops.mesh.primitive_uv_sphere_add(segments=32, ring_count=20, radius=1, location=(tengah.x, cy, dasar if not penuh else dasar + rz * .42), scale=(rx, ry, rz if not penuh else rz * .6))
        import bmesh
        o = bpy.context.object; bm = bmesh.new(); bm.from_mesh(o.data)
        bmesh.ops.bisect_plane(bm, geom=bm.verts[:] + bm.edges[:] + bm.faces[:], plane_co=(0, 0, -.62 if penuh else 0), plane_no=(0, 0, -1), clear_outer=True)
        if penuh:
            bmesh.ops.delete(bm, geom=[f for f in bm.faces if f.calc_center_median().y < -.42 and -.9 < f.calc_center_median().z < .32], context="FACES")
        bm.to_mesh(o.data); bm.free()
        o.modifiers.new("tebal", "SOLIDIFY").thickness = .09
        bpy.ops.object.modifier_apply(modifier="tebal")
        if not penuh:  # buang sisa di bawah pet supaya mata tidak tertutup
            bm = bmesh.new(); bm.from_mesh(o.data); bmesh.ops.bisect_plane(bm, geom=bm.verts[:] + bm.edges[:] + bm.faces[:], plane_co=(0, 0, 0), plane_no=(0, 0, -1), clear_outer=True); bm.to_mesh(o.data); bm.free()
        tempel(rig, "Head", "helm", warna, .28)
        if not penuh:
            bpy.ops.mesh.primitive_uv_sphere_add(segments=32, ring_count=10, radius=1, location=(tengah.x, cy - .022, dasar + .004), scale=(rx + .012, ry + .036, .012)); tempel(rig, "Head", "pet", warna, .28)
            for s in (-.3, 0, .3):
                bpy.ops.mesh.primitive_uv_sphere_add(segments=12, ring_count=20, radius=1, location=(tengah.x + s * rx, cy, dasar), scale=(.009, ry * (1 - abs(s) * .1) + .006, rz * (1 - abs(s) * .14) + .006)); 
                o = bpy.context.object; bm = bmesh.new(); bm.from_mesh(o.data); bmesh.ops.bisect_plane(bm, geom=bm.verts[:] + bm.edges[:] + bm.faces[:], plane_co=(0, 0, 0), plane_no=(0, 0, -1), clear_outer=True); bm.to_mesh(o.data); bm.free(); tempel(rig, "Head", "rusuk", warna, .28)
        else:
            bpy.ops.mesh.primitive_uv_sphere_add(segments=24, ring_count=12, radius=1, location=(tengah.x, cy - .012, zm + .075), scale=(rx + .004, ry + .012, .04)); tempel(rig, "Head", "kaca", (.03, .035, .04), .08)
    if "kacamata" in t:
        for s in (-1, 1):
            bpy.ops.mesh.primitive_uv_sphere_add(segments=20, ring_count=10, radius=1, location=(s * xm, ym - .012, zm - .003), scale=(.026, .005, .021)); tempel(rig, "Head", "lensa", (.02, .02, .025), .05)
            bpy.ops.mesh.primitive_cube_add(size=1, location=(s * (xm + .036), ym + .035, zm + .006), scale=(.004, .1, .006)); tempel(rig, "Head", "gagang", (.03, .03, .03), .3)
        bpy.ops.mesh.primitive_cube_add(size=1, location=(0, ym - .014, zm + .006), scale=(.026, .004, .005)); tempel(rig, "Head", "jembatan", (.03, .03, .03), .3)
    if "topi" in t:
        o = pakai("clothes", "fedora01", "Clothes"); c, k = tekstur("clothes", "fedora01"); bahan(o, olah(c, lambda a: a * .45, 512), .8, k)
    if "tas" in t:  # ransel: badan tas dan kantong depan
        dada = rig.data.bones["Spine1"].head_local; y = max(v.co.y for v in h.data.vertices if abs(v.co.z - dada.z) < .08 and abs(v.co.x) < .1) + .07
        for dy, z, s in ((0, .02, (.145, .075, .2)), (.085, -.05, (.11, .03, .1))):
            bpy.ops.mesh.primitive_cube_add(size=2, location=(0, y + dy, dada.z + z), scale=s)
            o = bpy.context.object; bpy.ops.object.transform_apply(location=False, rotation=False); o.modifiers.new("b", "BEVEL").width = .045 if dy == 0 else .025; o.modifiers["b"].segments = 4
            bpy.ops.object.modifier_apply(modifier="b"); tempel(rig, "Spine1", "tas", t["tas"], .8)
    if "gitar" in t:
        dada = rig.data.bones["Spine1"].head_local; y = max(v.co.y for v in h.data.vertices if abs(v.co.z - dada.z) < .08 and abs(v.co.x) < .1) + .085
        for z, sx, sz in ((-.2, .17, .2), (.06, .13, .15), (.34, .05, .28)):
            bpy.ops.mesh.primitive_cube_add(size=2, location=(z * -.18, y, dada.z + z), scale=(sx, .055, sz), rotation=(0, -.18, 0))
            o = bpy.context.object; o.modifiers.new("b", "BEVEL").width = .1 if sx > .1 else .03; o.modifiers["b"].segments = 5
            bpy.ops.object.modifier_apply(modifier="b"); tempel(rig, "Spine1", "gitar", (.05, .05, .06), .75)


def genggam(h):
    """Memisah tangan dari badan: "tangan" terbuka dan "kepal" menggenggam batang. Game menampilkan salah satu."""
    import json, bl_ext.user_default.mpfb as mpfb
    bobot = json.load(open(os.path.join(os.path.dirname(mpfb.__file__), "data", "rigs", "standard", "weights.default.json")))["weights"]
    n = len(h.data.vertices); co = np.array([v.co for v in h.data.vertices]); baru = co.copy(); milik = np.zeros(n)
    def w(nama):
        a = np.zeros(n)
        for i, x in bobot.get(nama, []): a[i] = x
        return a
    for sisi, S in (("l", "L"), ("r", "R")):
        def sendi(j, k):
            g = h.vertex_groups["joint-%s-finger-%d-%d" % (sisi, j, k)].index
            return np.mean([v.co for v in h.data.vertices if any(x.group == g for x in v.groups)], 0)
        J = {j: [sendi(j, k) for k in (1, 2, 3, 4)] for j in range(1, 6)}
        lintang = J[5][0] - J[2][0]; lintang /= np.linalg.norm(lintang)
        tekuk = np.mean([np.cross(J[j][1] - J[j][0], J[j][3] - J[j][2]) for j in (2, 3, 4, 5)], 0)
        if tekuk @ lintang < 0: lintang = -lintang
        maju = np.mean([J[j][0] for j in (2, 3, 4, 5)], 0) - co[w("wrist." + S) > .5].mean(0); maju /= np.linalg.norm(maju)
        telapak = np.cross(lintang, maju)
        pusat = np.mean([J[j][0] for j in (2, 3, 4, 5)], 0) + telapak * .03 + maju * .004
        for j in range(1, 6):
            T = Matrix.Identity(4); total = np.zeros(n); hasil = np.zeros((n, 3))
            for k in range(3):
                if j == 1:  # jempol melingkar dari sisi seberang
                    arah = J[1][k + 1] - J[1][k]; sumbu = np.cross(arah, [pusat - J[1][2] + maju * .02, pusat - J[1][2] + maju * .03, pusat - J[1][2] + maju * .03][k]); sudut = (18, 28, 38)[k]
                else: sumbu = lintang; sudut = (62, 78, 48)[k]
                p = Vector(J[j][k]); T = T @ Matrix.Translation(p) @ Matrix.Rotation(math.radians(sudut), 4, Vector(sumbu).normalized()) @ Matrix.Translation(-p)
                b = w("finger%d-%d.%s" % (j, k + 1, S)); total += b; m = np.array(T); hasil += b[:, None] * (co @ m[:3, :3].T + m[:3, 3])
            baru += hasil - total[:, None] * co
        jari = sum(w("finger%d-%d.%s" % (j, k, S)) for j in range(1, 6) for k in (1, 2, 3)); milik += jari + sum(w("metacarpal%d.%s" % (j, S)) for j in range(1, 5)) + w("wrist." + S)
        tangan = {"L": "Left", "R": "Right"}[S] + "Hand"
        sendi0 = np.array(next(m.object for m in h.modifiers if m.type == "ARMATURE").data.bones[tangan].head_local)
        print("GENGGAM", S, "pusat", (pusat - sendi0).round(3), "sumbu", lintang.round(2), "maju", maju.round(2))
    def salin(nama):
        o = h.copy(); o.data = h.data.copy(); o.name = nama; bpy.context.collection.objects.link(o); return o
    def buang(o, f):
        bm = bmesh.new(); bm.from_mesh(o.data); bm.verts.ensure_lookup_table()
        bmesh.ops.delete(bm, geom=[x for x in bm.faces if f(all(milik[v.index] > .5 for v in x.verts))], context="FACES"); bm.to_mesh(o.data); bm.free()
    kepal, terbuka = salin("kepal"), salin("tangan")
    for v, c in zip(kepal.data.vertices, baru): v.co = c
    for S, nama in (("L", "LeftHand"), ("R", "RightHand")):  # kepalan kaku: semua jari ikut tulang tangan
        tj = kepal.vertex_groups[nama]; anak = [g for g in kepal.vertex_groups if g.name.startswith((nama + "F", nama.replace("Hand", "FingerBase"), "%sThumb" % S, nama + "Thumb"))]
        for v in kepal.data.vertices:
            x = sum(g.weight for g in v.groups if any(g.group == a.index for a in anak))
            if x > 0: tj.add([v.index], x, "ADD"); [a.remove([v.index]) for a in anak]
    buang(kepal, lambda d: not d); buang(terbuka, lambda d: not d); buang(h, lambda d: d)


def buat(nama):
    t = TOKOH[nama]; [bpy.data.objects.remove(o) for o in list(bpy.data.objects)]
    h = HumanService.create_human(macro_detail_dict=dict(gender=float(t["g"]), age=t["u"], muscle=t["m"], weight=t["w"], proportions=.6, height=t["t"], cupsize=.5, firmness=.5, race=dict(asian=1.0, caucasian=0.0, african=0.0)))
    TargetService.bake_targets(h)
    rig = HumanService.add_builtin_rig(h, "cmu_mb")
    def pakai(jenis, n, tipe, **k):
        d = os.path.join(MH, jenis, n)
        return HumanService.add_mhclo_asset(os.path.join(d, next(f for f in os.listdir(d) if f.endswith(".mhclo"))), h, asset_type=tipe, subdiv_levels=0, material_type="NONE", **k)
    abu = lambda a: a @ np.array([.3, .59, .11])
    kulit = np.array(t["tan"])
    d = os.path.join(MH, "skins", t["kulit"]); bahan(h, olah(os.path.join(d, next(f for f in sorted(os.listdir(d)) if f.endswith(".png"))), lambda a: a * kulit * 1.08), .55)
    b = pakai("clothes", t["baju"], "Clothes"); c, k = tekstur("clothes", t["baju"])
    def warnai(a):
        if "kaus" in t:  # paruh atas gambar adalah kaus; bawaannya bergambar logo, jadi diganti kain polos
            y, x = np.mgrid[0:a.shape[0], 0:a.shape[1]] / np.array([a.shape[0], a.shape[1]])[:, None, None]
            atas = (y < .43) | ((x > .725) & (y > .55) & (y < .88))
            kain = np.random.default_rng(3).normal(1, .035, a.shape[:2])
            a = np.where(atas[..., None], kain[..., None] * np.array(t["kaus"]), a)
            if "celana" in t: a = np.where(atas[..., None], a, (abu(a) / .42)[..., None] * np.array(t["celana"]))
            return a
        if "jaket" in t:
            s = (a[..., 2] - a[..., 0]) ; m = np.clip((.06 - s) * 14, 0, 1) * np.clip((abu(a) - .1) * 8, 0, 1)
            return a * (1 - m[..., None]) + np.clip(abu(a) / .3, 0, 1.6)[..., None] * np.array(t["jaket"]) * m[..., None]
        return a
    bahan(b, olah(c, warnai), .85, k)
    s = pakai("clothes", t["sepatu"], "Clothes"); c, k = tekstur("clothes", t["sepatu"]); bahan(s, olah(c, None, 512), .6, k)
    for n in t.get("pilihan", ()):  # semua model rambut ikut; game menampilkan satu
        r = pakai("hair", n, "Hair"); c, _ = tekstur("hair", n)
        def terang(a):
            g = abu(a); return np.repeat((np.clip(g / max(np.percentile(g, 90), .05), 0, 1) * .9)[..., None], 3, 2)
        bahan(r, olah(c, terang, 512), .5, None, True); r.name = "rambut_" + n
    if t.get("rambut"):
        r = pakai("hair", t["rambut"], "Hair"); c, _ = tekstur("hair", t["rambut"])
        bahan(r, olah(c, lambda a: (abu(a)[..., None] * np.array([1.5, 1.5, 1.45]) + .12) if t.get("uban") else abu(a)[..., None] * (np.array([.5, .47, .45]) if not t.get("hitam") else .3)), .5, None, True)
    for jenis, n, tipe in (("eyes", "low-poly", "Eyes"), ("eyebrows", "eyebrow001", "Eyebrows"), ("eyelashes", "eyelashes01", "Eyelashes")):
        o = pakai(jenis, n, tipe)
        c = os.path.join(MH, "eyes", "materials", "brown_eye.png") if jenis == "eyes" else tekstur(jenis, n)[0]
        bahan(o, olah(c, None if jenis == "eyes" else lambda a: a * .4, 256), .12 if jenis == "eyes" else .8, None, jenis != "eyes")
    if "rompi" in t: rompi(b, rig, t["rompi"])
    if "sablon" in t: sablon(b, rig)
    pelengkap(h, rig, t, pakai)
    if nama.startswith(("warga", "ojol")): genggam(h)
    if "pilihan" in t:
        h.name = "kulit"; b.name = "baju"
        if "kaus" in t:  # celana jadi bahan sendiri supaya warnanya terpisah; pembagian UV sama dengan warnai()
            m = b.data.materials[0]; m.name = "kaus"; m2 = m.copy(); m2.name = "celana"; b.data.materials.append(m2); uv = b.data.uv_layers.active.data
            for p in b.data.polygons:
                x, y = np.mean([uv[l].uv for l in p.loop_indices], 0); y = 1 - y
                p.material_index = 0 if y < .43 or (x > .725 and .55 < y < .88) else 1
    for o in [x for x in bpy.data.objects if x.type == "MESH"]:
        for p in o.data.polygons: p.use_smooth = True
        for m in list(o.modifiers):
            if m.type == "SUBSURF": o.modifiers.remove(m)
    if nama == "raka":
        for k in KLIP: gerak(rig, k)
    bpy.ops.export_scene.gltf(filepath=os.path.join(HASIL, nama + ".glb"), export_format="GLB", export_apply=True, export_image_format="AUTO", export_animations=nama == "raka",
        export_animation_mode="NLA_TRACKS", export_force_sampling=False, export_yup=True, export_morph=False, export_extras=False)
    print("TINGGI", nama, round(max(v.co.z for v in h.data.vertices), 2)); print("JADI", nama, sum(len(o.data.polygons) for o in bpy.data.objects if o.type == "MESH"), round(h.dimensions.z, 2), os.path.getsize(os.path.join(HASIL, nama + ".glb")) // 1024, "KB")


with tempfile.TemporaryDirectory() as TMP:
    for n in NAMA or TOKOH: buat(n)
