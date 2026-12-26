"""Membuat tokoh .glb dari MakeHuman/MPFB (CC0) dan gerak CMU mocap.
Jalankan: BLENDER_USER_EXTENSIONS=... python manusia.py FOLDER_MAKEHUMAN FOLDER_BVH FOLDER_HASIL nama [nama...]
"""
import sys, os, math, tempfile
import bpy, bmesh, addon_utils
import numpy as np
from mathutils import Matrix, Vector
from PIL import Image, ImageFilter

MH, BVH, HASIL, *NAMA = sys.argv[1:]
addon_utils.enable("bl_ext.user_default.mpfb", default_set=True)
from bl_ext.user_default.mpfb.services.humanservice import HumanService
from bl_ext.user_default.mpfb.services.targetservice import TargetService

A, F, M, O = "asian", "female", "male", "old"
# umur, kelamin, umur mpfb, berat, otot, tinggi, kulit, warna kulit, rambut, baju, warna kaus, sepatu
TOKOH = {
    "raka": dict(g=1, u=.45, w=.5, m=.62, t=.5, kulit="young_asian_male", tan=(.84, .74, .64), rambut="short04", baju="male_casualsuit06", kaus=(.16, .2, .27), sepatu="shoes04", rompi=(1.0, .36, .04), helm=((1.0, .72, .02), 0)),
    "dirman": dict(g=1, u=.72, w=.56, m=.5, t=.46, kulit="middleage_asian_male", tan=(.78, .67, .56), rambut="short01", uban=1, baju="male_casualsuit01", kemeja1=(.52, .45, .36), celana=(.3, .25, .21), sepatu="shoes01", cokelat=1, rompi=(1.0, .36, .04), helm=((1.0, .72, .02), 0), kumis=(.2, .19, .18)),
    "leha": dict(g=0, u=.55, w=.6, m=.45, t=.44, kulit="young_asian_female", tan=(.9, .8, .7), rambut=None, baju="female_casualsuit01", kaus=(.66, .58, .48), celana=(.27, .16, .14), sepatu="shoes03", hijab=(.72, .47, .08), celemek=(.27, .16, .14)),
    "ratna": dict(g=0, u=.42, w=.44, m=.5, t=.52, kulit="young_asian_female", tan=(.92, .83, .74), rambut="ponytail01", baju="female_casualsuit01", kaus=(.93, .92, .88), celana=(.2, .2, .23), sepatu="shoes03"),
    # Tokoh utama yang bisa didandani. Warna dibuat netral, lalu diberi warna di game (scripts/dunia/orang.gd).
    "pemain_pria_kaus": dict(sablon=1, g=1, u=.45, w=.5, m=.62, t=.5, kulit="young_asian_male", tan=(1, 1, 1), pilihan=("short01", "short02", "short03", "short04", "long01", "afro01"), baju="male_casualsuit06", kaus=(.95, .95, .95), celana=(.95, .95, .95), sepatu="shoes04", rompi=(1.0, .36, .04), helm=((1.0, .72, .02), 0), kacamata=1),
    "pemain_pria_kemeja": dict(g=1, u=.45, w=.5, m=.62, t=.5, kulit="young_asian_male", tan=(1, 1, 1), pilihan=("short01", "short02", "short03", "short04", "long01", "afro01"), baju="male_casualsuit03", sepatu="shoes04", rompi=(1.0, .36, .04), helm=((1.0, .72, .02), 0), kacamata=1),
    "pemain_pria_jas": dict(g=1, u=.45, w=.5, m=.62, t=.5, kulit="young_asian_male", tan=(1, 1, 1), pilihan=("short01", "short02", "short03", "short04", "long01", "afro01"), baju="male_elegantsuit01", sepatu="shoes03", rompi=(1.0, .36, .04), helm=((1.0, .72, .02), 0), kacamata=1),
    "pemain_wanita_kaus": dict(sablon=1, g=0, u=.42, w=.46, m=.5, t=.52, kulit="young_asian_female", tan=(1, 1, 1), pilihan=("ponytail01", "long01", "bob01", "bob02", "braid01", "short03"), baju="female_casualsuit01", kaus=(.95, .95, .95), celana=(.95, .95, .95), sepatu="shoes03", rompi=(1.0, .36, .04), helm=((1.0, .72, .02), 0), kacamata=1),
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
    "kantor1": dict(g=1, u=.46, w=.46, m=.52, t=.56, kulit="young_asian_male", tan=(.88, .78, .68), rambut="short04", hitam=1, baju="male_casualsuit01", kemeja1=(.84, .82, .88), celana=(.13, .13, .16), sepatu="shoes04", kacamata="bening", jam=1, kartu=1, selempang=(.09, .09, .1)),
    "kantor2": dict(g=0, u=.42, w=.44, m=.5, t=.52, kulit="young_asian_female", tan=(.95, .86, .77), rambut="long01", baju="female_casualsuit01", kaus=(.74, .66, .57), celana=(.3, .42, .6), sepatu="shoes03", selempang=(.38, .2, .13), jam=1),
    "ojol": dict(g=1, u=.48, w=.55, m=.55, t=.48, kulit="young_asian_male", tan=(.78, .67, .56), rambut=None, baju="male_casualsuit05", jaket=(.03, .5, .16), sepatu="shoes04"),
    "ojol1": dict(g=1, u=.42, w=.45, m=.55, t=.55, kulit="young_asian_male", tan=(.86, .76, .66), rambut="short01", hitam=1, ikal=.8, baju="male_casualsuit05", jaket=(.12, .5, .16), kemeja=(.1, .1, .11), celana=(.13, .13, .15), sepatu="shoes04", helm_tangan=1, tali_dada=(.08, .08, .09)),
    "satpam": dict(g=1, u=.44, w=.52, m=.62, t=.56, kulit="young_asian_male", tan=(.84, .73, .62), rambut="short01", hitam=1, baju="male_casualsuit06", kaus=(.1, .12, .2), celana=(.1, .12, .2), sepatu="shoes04", pet=(.09, .11, .19), lencana=1),
    # fans: gambar kaus dipasang saat game jalan lewat data/merek.json
    "fans1": dict(g=1, u=.38, w=.5, m=.5, t=.5, kulit="young_asian_male", tan=(.82, .72, .62), rambut="short04", baju="male_casualsuit06", kaus=(.05, .05, .055), celana=(.62, .56, .46), sepatu="shoes05", sablon=1),
    "fans2": dict(g=1, u=.42, w=.62, m=.5, t=.46, kulit="young_asian_male", tan=(.78, .67, .56), rambut="short01", baju="male_casualsuit06", kaus=(.9, .9, .9), celana=(.35, .35, .38), sepatu="shoes06", sablon=1),
    "fans3": dict(g=0, u=.38, w=.45, m=.5, t=.5, kulit="young_asian_female", tan=(.9, .8, .71), rambut="long01", baju="female_casualsuit01", kaus=(.9, .9, .9), sepatu="shoes05", sablon=1),
    "fans4": dict(g=0, u=.42, w=.55, m=.5, t=.47, kulit="young_asian_female", tan=(.84, .74, .64), rambut="ponytail01", baju="female_casualsuit01", kaus=(.05, .05, .055), celana=(.25, .25, .28), sepatu="shoes06", sablon=1),
    "fans5": dict(g=1, u=.4, w=.45, m=.55, t=.54, kulit="young_asian_male", tan=(.86, .76, .66), rambut="short02", baju="male_casualsuit06", kaus=(.23, .23, .26), sepatu="shoes04", sablon=1),
    # tamu istimewa: baju, rambut, dan alat musik dari lembar tokoh pemilik proyek; wajah karangan, bukan tiruan orang asli
    "tamu1": dict(g=1, u=.45, w=.47, m=.55, t=.55, kulit="young_asian_male", tan=(.86, .76, .66), rambut="short02", hitam=1, baju="male_casualsuit05", jaket=(.36, .1, .12), kemeja=(.93, .92, .89), celana=(.13, .17, .27), sepatu="shoes01", cokelat=1),
    "tamu2": dict(g=1, u=.47, w=.55, m=.58, t=.5, kulit="young_asian_male", tan=(.8, .69, .58), rambut="afro01", hitam=1, ikal=1, baju="male_casualsuit05", jaket=(.27, .31, .17), kemeja=(.2, .2, .21), celana=(.11, .11, .12), sepatu="shoes01", cokelat=1, jam=1),
    "tamu3": dict(g=1, u=.48, w=.48, m=.52, t=.53, kulit="young_asian_male", tan=(.88, .78, .68), rambut="short04", hitam=1, baju="male_casualsuit06", kaus=(.13, .13, .14), garis=(.88, .87, .84), celana=(.17, .2, .27), sepatu="shoes04", jam=1, stik=1),
    "tamu4": dict(g=1, u=.47, w=.64, m=.56, t=.49, kulit="young_asian_male", tan=(.84, .73, .62), rambut="short01", hitam=1, ikal=.72, baju="male_casualsuit05", jaket=(.1, .1, .11), kemeja=(.24, .24, .25), celana=(.13, .14, .16), sepatu="shoes04", gitar="bas"),
    "tamu5": dict(g=1, u=.45, w=.46, m=.5, t=.5, kulit="young_asian_male", tan=(.8, .69, .58), rambut="afro01", hitam=1, ikal=1, baju="male_casualsuit05", jaket=(.29, .35, .2), kemeja=(.92, .92, .9), celana=(.16, .2, .28), sepatu="shoes01", cokelat=1, kacamata="bening", gitar="akustik"),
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
    ob["gambar"] = warna; m = bpy.data.materials.new(ob.name); m.use_nodes = True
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


def ikal(rambut, rig, besar=1):
    """Ganti rambut lurus dengan ikal: untai spiral pendek yang tumbuh dari permukaan model rambut."""
    acak = np.random.default_rng(8); v = [x for x in rambut.data.vertices]; pusat = sum((x.co for x in v), Vector()) / len(v)
    muka = min(x.co.y for x in v); titik = []
    for i in acak.permutation(len(v)):
        c = v[i].co
        if all((c - q).length > .0135 for q in titik): titik.append(c.copy())
        if len(titik) >= 330: break
    k = bpy.data.curves.new("ikal", "CURVE"); k.dimensions = "3D"; k.bevel_depth = .0036; k.bevel_resolution = 0; k.resolution_u = 1
    for c in titik:
        luar = (c - pusat).normalized(); turun = Vector((0, 0, -1)); arah = (luar * acak.uniform(.35, .9) + turun * acak.uniform(.5, 1) + Vector(acak.normal(0, .3, 3))).normalized()
        if c.y < muka + .05 and c.z > pusat.z: arah = (luar + Vector((acak.choice([-1, 1]) * .8, 0, .25))).normalized()  # poni tidak menutup mata
        u = arah.orthogonal().normalized(); w = arah.cross(u); jj = acak.uniform(.006, .0105); f = acak.uniform(0, 6.3); panjang = acak.uniform(.028, .05) * besar
        sp = k.splines.new("POLY"); sp.points.add(11); dasar = pusat + (c - pusat) * .9
        for n in range(12):
            a = f + n * .95; e = n / 11; q = dasar + arah * panjang * e + (u * math.cos(a) + w * math.sin(a)) * jj * (1 - e * .35)
            sp.points[n].co = (*q, 1); sp.points[n].radius = 1.15 - e * .7
    o = bpy.data.objects.new("ikal", k); bpy.context.collection.objects.link(o)
    bpy.ops.object.select_all(action="DESELECT"); o.select_set(True); bpy.context.view_layer.objects.active = o; bpy.ops.object.convert(target="MESH")
    for f in bpy.context.object.data.polygons: f.use_smooth = True
    tempel(rig, "Head", "ikal", (.045, .04, .038), .5)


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
            if t["kacamata"] == "bening":
                bpy.ops.mesh.primitive_torus_add(major_radius=.025, minor_radius=.0022, major_segments=20, minor_segments=6, location=(s * xm, ym - .012, zm - .003), rotation=(math.pi / 2, 0, 0)); tempel(rig, "Head", "bingkai", (.12, .08, .06), .3)
            else:
                bpy.ops.mesh.primitive_uv_sphere_add(segments=20, ring_count=10, radius=1, location=(s * xm, ym - .012, zm - .003), scale=(.026, .005, .021)); tempel(rig, "Head", "lensa", (.02, .02, .025), .05)
            bpy.ops.mesh.primitive_cube_add(size=1, location=(s * (xm + .036), ym + .035, zm + .006), scale=(.004, .1, .006)); tempel(rig, "Head", "gagang", (.03, .03, .03), .3)
        bpy.ops.mesh.primitive_cube_add(size=1, location=(0, ym - .014, zm + .006), scale=(.026, .004, .005)); tempel(rig, "Head", "jembatan", (.03, .03, .03), .3)
    if "topi" in t:
        o = pakai("clothes", "fedora01", "Clothes"); c, k = tekstur("clothes", "fedora01"); bahan(o, olah(c, lambda a: a * .45, 512), .8, k)
    if "jam" in t:
        tangan, siku = rig.data.bones["LeftHand"].head_local, rig.data.bones["LeftForeArm"].head_local; arah = (siku - tangan).normalized()
        putar = arah.to_track_quat("Z", "Y").to_euler()
        bpy.ops.mesh.primitive_torus_add(major_radius=.033, minor_radius=.006, location=tangan + arah * .035, rotation=putar); tempel(rig, "LeftForeArm", "tali", (.06, .05, .05), .7)
    if "tas" in t:  # ransel: badan tas dan kantong depan
        dada = rig.data.bones["Spine1"].head_local; y = max(v.co.y for v in h.data.vertices if abs(v.co.z - dada.z) < .08 and abs(v.co.x) < .1) + .07
        for dy, z, s in ((0, .02, (.145, .075, .2)), (.085, -.05, (.11, .03, .1))):
            bpy.ops.mesh.primitive_cube_add(size=2, location=(0, y + dy, dada.z + z), scale=s)
            o = bpy.context.object; bpy.ops.object.transform_apply(location=False, rotation=False); o.modifiers.new("b", "BEVEL").width = .045 if dy == 0 else .025; o.modifiers["b"].segments = 4
            bpy.ops.object.modifier_apply(modifier="b"); tempel(rig, "Spine1", "tas", t["tas"], .8)
    kotak = lambda pos, uk, nama, warna, kasar=.7, tulang="Spine1", b=.004: (bpy.ops.mesh.primitive_cube_add(size=1, location=pos, scale=uk), bpy.ops.object.transform_apply(location=False, rotation=False), setattr(bpy.context.object.modifiers.new("b", "BEVEL"), "width", b), bpy.ops.object.modifier_apply(modifier="b"), tempel(rig, tulang, nama, warna, kasar))
    baju = next((o for o in bpy.data.objects if "suit" in o.name.lower()), h)
    def depan(x, z):  # titik permukaan baju di dada
        k = baju.ray_cast(baju.matrix_world.inverted() @ Vector((x, -1, z)), Vector((0, 1, 0))); return (baju.matrix_world @ k[1]).y if k[0] else -.1
    dd = rig.data.bones["Spine1"].head_local; bahu = rig.data.bones["LeftArm"].head_local; ping = rig.data.bones["Hips"].head_local
    if "pet" in t:
        rx, ry = (hi.x - lo.x) / 2 + .016, (hi.y - lo.y) / 2 + .014; cy = (lo.y + hi.y) / 2 + .006; dasar = zm + .036
        bpy.ops.mesh.primitive_uv_sphere_add(segments=32, ring_count=16, radius=1, location=(tengah.x, cy, dasar), scale=(rx, ry, hi.z + .022 - dasar)); o = bpy.context.object
        bm = bmesh.new(); bm.from_mesh(o.data); bmesh.ops.bisect_plane(bm, geom=bm.verts[:] + bm.edges[:] + bm.faces[:], plane_co=(0, 0, 0), plane_no=(0, 0, -1), clear_outer=True); bm.to_mesh(o.data); bm.free(); tempel(rig, "Head", "pet", t["pet"], .85)
        bpy.ops.mesh.primitive_uv_sphere_add(segments=28, ring_count=10, radius=1, location=(tengah.x, cy - ry * .78, dasar + .002), rotation=(.16, 0, 0), scale=(rx * .8, ry * .62, .006)); tempel(rig, "Head", "pet", t["pet"], .8)
    if "kumis" in t:
        for s in (-1, 1):
            bpy.ops.mesh.primitive_uv_sphere_add(segments=14, ring_count=8, radius=1, location=(s * .0125, ym - .004, zm - .056), rotation=(0, s * .32, s * -.35), scale=(.0165, .006, .0058)); tempel(rig, "Head", "kumis", t["kumis"], .8)
    if "lencana" in t:
        for s in (-1, 1):
            z = dd.z + .1; kotak((s * bahu.x * .5, depan(s * bahu.x * .5, z) - .002, z), (.09, .012, .085), "saku", (.085, .1, .17), .85)
            bpy.ops.mesh.primitive_uv_sphere_add(segments=10, ring_count=6, radius=.006, location=(s * bahu.x * .5, depan(s * bahu.x * .5, z) - .01, z + .025)); tempel(rig, "Spine1", "kancing", (.8, .65, .25), .25, .8)
            kotak((s * .15, ping.y - .03, ping.z + .06), (.05, .08, .09), "kantong", (.05, .05, .055), .5, "Hips", .012)
        kotak((0, depan(0, ping.z + .06) - .004, ping.z + .065), (.05, .01, .036), "gesper", (.65, .6, .5), .25, "Hips")
    if "kartu" in t:
        z = dd.z + .02; kotak((0, depan(0, z) - .012, z), (.055, .004, .08), "kartu", (.92, .93, .95), .4)
        for s in (-1, 1):
            a, b = Vector((s * .055, depan(s * .055, dd.z + .2) - .006, dd.z + .2)), Vector((0, depan(0, z + .04) - .01, z + .045)); arah = b - a
            for i in range(6):  # tali mengikuti lekuk dada
                p, q = a + arah * i / 6, a + arah * (i + 1) / 6; p.y = depan(p.x, p.z) - .005; q.y = depan(q.x, q.z) - .005; m = (p + q) / 2
                bpy.ops.mesh.primitive_cube_add(size=1, location=m, rotation=(q - p).to_track_quat("Z", "Y").to_euler(), scale=(.011, .003, (q - p).length * 1.08)); tempel(rig, "Spine1", "tali", (.1, .18, .42), .7)
    if "selempang" in t:
        kotak((-bahu.x * 1.02 - .02, ping.y, ping.z - .03), (.07, .24, .24), "tas", t["selempang"], .55, "Hips", .025); sabuk(h, rig, t["selempang"])
    if "tali_dada" in t: sabuk(h, rig, t["tali_dada"])
    if "helm_tangan" in t:
        p = rig.data.bones["RightHand"].head_local + Vector((.0, -.05, -.1))
        bpy.ops.mesh.primitive_uv_sphere_add(segments=28, ring_count=18, radius=1, location=p, scale=(.125, .145, .135)); tempel(rig, "RightHand", "helmtangan", (.07, .07, .08), .2)
        bpy.ops.mesh.primitive_uv_sphere_add(segments=24, ring_count=14, radius=1, location=p + Vector((0, -.022, .012)), scale=(.108, .13, .07)); tempel(rig, "RightHand", "helmtangan", (.22, .25, .3), .05)
    if "hijab" in t: hijab(h, rig, t["hijab"], zm)
    if "celemek" in t: celemek(baju, rig, t["celemek"])
    if "stik" in t:
        tangan, jari = rig.data.bones["RightHand"].head_local, rig.data.bones["RightFingerBase"].head_local; pegang = tangan.lerp(jari, .9) + Vector((0, -.012, -.02))
        for a in (-.1, .12):
            bpy.ops.mesh.primitive_cone_add(vertices=8, radius1=.0075, radius2=.004, depth=.4, location=pegang + Vector((a * .06, -.09, a * .1)), rotation=(math.pi / 2 + a, 0, a)); tempel(rig, "RightHand", "stik", (.82, .66, .42), .5)
    if "gitar" in t: gitar(h, rig, t["gitar"] == "bas")


def gitar(h, rig, bas):
    """Gitar akustik atau bas disandang di punggung, leher serong ke atas, dengan tali di dada."""
    dada = rig.data.bones["Spine1"].head_local; y = max(v.co.y for v in h.data.vertices if abs(v.co.z - dada.z) < .12 and abs(v.co.x) < .12) + (.055 if bas else .085)
    P = Matrix.Translation((0, y, dada.z - .1)) @ Matrix.Rotation(-.5, 4, "Y"); tebal = .021 if bas else .048
    def lempeng(titik, tb, yy, warna, kasar, nama="gitar"):
        bm = bmesh.new(); f = bm.faces.new([bm.verts.new((a, yy - tb, b)) for a, b in titik]); e = bmesh.ops.extrude_face_region(bm, geom=[f])
        bmesh.ops.translate(bm, vec=(0, 2 * tb, 0), verts=[v for v in e["geom"] if isinstance(v, bmesh.types.BMVert)]); bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
        d = bpy.data.meshes.new(nama); bm.to_mesh(d); bm.free(); o = bpy.data.objects.new(nama, d); bpy.context.collection.objects.link(o); o.matrix_world = P
        bpy.ops.object.select_all(action="DESELECT"); o.select_set(True); bpy.context.view_layer.objects.active = o; return tempel(rig, "Spine1", nama, warna, kasar)
    def badan(k):
        n = []
        for i in range(40):
            a = i / 40 * 2 * math.pi; z = -math.cos(a)
            lebar = (.15 + .035 * math.cos(a) - .045 * math.exp(-((z - .15) / .28) ** 2)) if not bas else (.135 + .02 * math.cos(a) - .03 * math.exp(-((z - .1) / .3) ** 2))
            n.append((math.sin(a) * lebar * 1.12 * k, z * (.22 if not bas else .2) * k))
        return n
    # punggung alat menempel di badan; muka (papan suara) menghadap ke luar
    lempeng(badan(1), tebal, 0, (.24, .09, .04), .25); lempeng(badan(.985), .002, tebal, (.36, .14, .05), .2); lempeng(badan(.8), .002, tebal + .0015, (.72, .36, .1), .2)
    if bas: lempeng([(-.075, -.13), (.06, -.13), (.085, .02), (.05, .13), (-.03, .13), (-.06, 0)], .0015, tebal + .003, (.3, .06, .04), .3)
    else: lempeng([(math.cos(a / 24 * 6.2832) * .042, math.sin(a / 24 * 6.2832) * .042 + .05) for a in range(24)], .001, tebal + .003, (.03, .02, .015), .6)
    pj = .62 if bas else .47; w = .02 if bas else .026
    lempeng([(-w, .1), (w, .1), (w * .8, .2 + pj), (-w * .8, .2 + pj)], .009, tebal + .008, (.12, .06, .04), .4)
    lempeng([(-w * 1.1, .2 + pj), (w * 1.1, .2 + pj), (w * 1.6, .36 + pj), (-w * 1.3, .37 + pj)], .007, tebal + .004, (.7, .5, .28) if bas else (.2, .09, .05), .35)
    lempeng([(-.05, -.12), (.05, -.12), (.05, -.1), (-.05, -.1)], .006, tebal + .005, (.75, .75, .77) if bas else (.1, .05, .03), .3)
    for i in range(4 if bas else 6):
        x = (i - (1.5 if bas else 2.5)) * w * (.42 if bas else .3); lempeng([(x - .0008, -.11), (x + .0008, -.11), (x + .0008, .2 + pj), (x - .0008, .2 + pj)], .0006, tebal + .019, (.8, .8, .78), .25)
        s = -1 if bas or i < 3 else 1; z = .225 + pj + (i if bas else i % 3) * .035
        lempeng([(s * w, z), (s * (w + .03), z), (s * (w + .03), z + .013), (s * w, z + .013)], .004, tebal + .004, (.8, .8, .8), .2)


def sabuk(h, rig, warna):
    """Tali menyilang dada, dari pundak kiri ke pinggang kanan, mengikuti permukaan baju."""
    from mathutils.bvhtree import BVHTree
    dada = rig.data.bones["Spine1"].head_local; lengan = rig.data.bones["LeftArm"].head_local; bm = bmesh.new()
    pohon = BVHTree.FromObject(next((o for o in bpy.data.objects if "suit" in o.name.lower()), h), bpy.context.evaluated_depsgraph_get())
    poros = Vector((0, dada.y, dada.z + .04)); atas = Vector((lengan.x * .55, 0, lengan.z + .02 - poros.z)).normalized(); lama = None
    for i in range(41):
        a = i / 40 * 2 * math.pi; arah = atas * math.cos(a) + Vector((0, -1, 0)) * math.sin(a); kena = pohon.ray_cast(poros + arah * .6, -arah)[0]
        if kena is None: continue
        q = kena + arah * .012; sisi = atas.cross(Vector((0, -1, 0))).normalized() * .022; kini = (bm.verts.new(q - sisi), bm.verts.new(q + sisi))
        if lama: bm.faces.new((lama[0], lama[1], kini[1], kini[0]))
        lama = kini
    d = bpy.data.meshes.new("tali"); bm.to_mesh(d); bm.free(); o = bpy.data.objects.new("tali", d); bpy.context.collection.objects.link(o)
    bpy.ops.object.select_all(action="DESELECT"); o.select_set(True); bpy.context.view_layer.objects.active = o; o.modifiers.new("t", "SOLIDIFY").thickness = .004; bpy.ops.object.modifier_apply(modifier="t"); tempel(rig, "Spine1", "tali", warna, .8)



def hijab(h, rig, warna, zm):
    """Kerudung: salinan kulit kepala sampai dada atas, dihaluskan dan digembungkan, dengan lubang muka."""
    bahu = rig.data.bones["LeftArm"].head_local; r = h.copy(); r.data = h.data.copy(); r.name = "hijab"; bpy.context.collection.objects.link(r)
    grup = h.vertex_groups["body"].index; badan = {v.index for v in h.data.vertices if any(g.group == grup for g in v.groups)}
    bm = bmesh.new(); bm.from_mesh(r.data); bm.verts.ensure_lookup_table()
    bmesh.ops.delete(bm, geom=[v for v in bm.verts if v.index not in badan or v.co.z < bahu.z - .075 or abs(v.co.x) > bahu.x * 1.02], context="VERTS")
    muka = min(v.co.y for v in bm.verts)
    bmesh.ops.delete(bm, geom=[f for f in bm.faces if f.calc_center_median().y < muka + .1 and (f.calc_center_median().x / .06) ** 2 + ((f.calc_center_median().z - zm + .03) / .082) ** 2 < 1], context="FACES")
    for v in list(bm.verts):
        if not v.link_faces: bm.verts.remove(v)
    for _ in range(14): bmesh.ops.smooth_vert(bm, verts=[v for v in bm.verts if not v.is_boundary], factor=.5, use_axis_x=True, use_axis_y=True, use_axis_z=True)
    bm.normal_update()
    for v in bm.verts:
        t = np.clip((zm - .06 - v.co.z) / .16, 0, 1); v.co += v.normal * (.017 + .02 * t + .004 * math.sin(v.co.z * 130 + v.co.x * 34) * t)
    bm.to_mesh(r.data); bm.free()
    r.data.materials.clear(); m = bpy.data.materials.new("hijab"); m.use_nodes = True; b = next(x for x in m.node_tree.nodes if x.type == "BSDF_PRINCIPLED"); b.inputs["Base Color"].default_value = (*[c ** 2.2 for c in warna], 1); b.inputs["Roughness"].default_value = .9; r.data.materials.append(m)
    bpy.ops.object.select_all(action="DESELECT"); r.select_set(True); bpy.context.view_layer.objects.active = r
    k = r.modifiers.new("tebal", "SOLIDIFY"); k.thickness = .008; bpy.ops.object.modifier_move_to_index(modifier="tebal", index=0); bpy.ops.object.modifier_apply(modifier="tebal")


def celemek(baju, rig, warna):
    """Celemek: bidang dada dari salinan baju, rok lurus sampai lutut, dan ikatan pinggang."""
    ping, dada = rig.data.bones["Hips"].head_local, rig.data.bones["Spine1"].head_local; r = baju.copy(); r.data = baju.data.copy(); r.name = "celemek"; bpy.context.collection.objects.link(r)
    lutut = rig.data.bones["LeftLeg"].head_local.z; bm = bmesh.new(); bm.from_mesh(r.data)
    for titik, arah in (((.105, 0, 0), (1, 0, 0)), ((-.105, 0, 0), (-1, 0, 0)), ((0, 0, dada.z + .11), (0, 0, 1)), ((0, 0, ping.z + .05), (0, 0, -1)), ((0, dada.y, 0), (0, 1, 0))):
        bmesh.ops.bisect_plane(bm, geom=bm.verts[:] + bm.edges[:] + bm.faces[:], plane_co=titik, plane_no=arah, clear_outer=True)
    bm.normal_update()
    for v in bm.verts: v.co += v.normal * .008
    bm.to_mesh(r.data); bm.free(); r.data.materials.clear(); m = bpy.data.materials.new("celemek"); m.use_nodes = True; b = next(x for x in m.node_tree.nodes if x.type == "BSDF_PRINCIPLED"); b.inputs["Base Color"].default_value = (*[c ** 2.2 for c in warna], 1); b.inputs["Roughness"].default_value = .9; r.data.materials.append(m)
    lebar = max(abs(v.co.x) for v in baju.data.vertices if abs(v.co.z - ping.z) < .04) + .012; tebal = (max(v.co.y for v in baju.data.vertices if abs(v.co.z - ping.z) < .04) - min(v.co.y for v in baju.data.vertices if abs(v.co.z - ping.z) < .04)) / 2 + .016; cy = sum(v.co.y for v in baju.data.vertices if abs(v.co.z - ping.z) < .04) / max(1, sum(1 for v in baju.data.vertices if abs(v.co.z - ping.z) < .04))
    bm = bmesh.new(); lama = None
    for i in range(8):
        e = i / 7; z = ping.z + .075 + (lutut + .06 - ping.z - .075) * e; k = .88 + .3 * e ** .7
        kini = [bm.verts.new((math.sin(a) * lebar * k, cy - math.cos(a) * tebal * k * (1 + .1 * e), z)) for a in np.linspace(-2.6, 2.6, 33)]
        if lama: [bm.faces.new((lama[j], lama[j + 1], kini[j + 1], kini[j])) for j in range(32)]
        lama = kini
    d = bpy.data.meshes.new("rok"); bm.to_mesh(d); bm.free(); o = bpy.data.objects.new("rok", d); bpy.context.collection.objects.link(o)
    bpy.ops.object.select_all(action="DESELECT"); o.select_set(True); bpy.context.view_layer.objects.active = o; o.modifiers.new("t", "SOLIDIFY").thickness = .005; bpy.ops.object.modifier_apply(modifier="t"); tempel(rig, "Hips", "rok", warna, .9)
    for s in (-1, 1):  # simpul
        bpy.ops.mesh.primitive_uv_sphere_add(segments=12, ring_count=8, radius=1, location=(s * .03, cy - tebal * .95 - .01, ping.z + .07), rotation=(0, s * .3, 0), scale=(.03, .01, .014)); tempel(rig, "Hips", "simpul", [c * 1.25 for c in warna], .9)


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


KEPALA = 1.32  # proporsi untuk NPC yang memakai gaya kartun


def mata_kartun(rig, ma, muka, warna):
    """Bola mata besar dengan iris cokelat yang digambar sendiri, ditambah kelopak atas sewarna kulit."""
    y, x = np.mgrid[-1:1:256j, -1:1:256j]; y = -y; d = np.hypot(x, y * 1.12 + .02); a = np.ones((256, 256, 3)) * np.array([.96, .955, .94])
    tepi = lambda j, l=.02: np.clip((j - d) / l + .5, 0, 1)[..., None]
    iris = np.array([.33, .17, .08]) * (1.25 - .75 * np.clip(y / .5 + .4, 0, 1))[..., None]
    a = a * (1 - tepi(.6)) + np.array([.1, .05, .03]) * tepi(.6); a = a * (1 - tepi(.53, .06)) + iris * tepi(.53, .06); a = a * (1 - tepi(.29)) + .015 * tepi(.29)
    for px, py, j in ((.17, .2, .11), (-.16, -.18, .05)):
        k = np.clip((j - np.hypot(x - px, y - py)) / .03 + .5, 0, 1)[..., None]; a = a * (1 - k) + k
    a *= (1 - .35 * np.clip((y - .35) / .5, 0, 1))[..., None]
    n = os.path.join(TMP, "mata_kartun.png"); Image.fromarray((a * 255).astype("uint8")).save(n); hasil = []
    R = np.array([.0205, .0125, .0245])
    for e in ma:
        s = np.sign(e[0]); pusat = (e[0] + s * .0015, muka + .0085, e[2] - .001)
        for nama, k, potong in (("bolamata", 1, None), ("kelopak", 1.07, .5), ("bulu", 1.1, .42)):
            bpy.ops.mesh.primitive_uv_sphere_add(segments=28, ring_count=18, radius=1); o = bpy.context.object; bm = bmesh.new(); bm.from_mesh(o.data)
            bmesh.ops.delete(bm, geom=[v for v in bm.verts if v.co.y > .55], context="VERTS")
            if potong is not None:
                arah = Vector((s * .18, 0, 1)); bmesh.ops.bisect_plane(bm, geom=bm.verts[:] + bm.edges[:] + bm.faces[:], plane_co=arah * potong, plane_no=-arah, clear_outer=True)
                if nama == "bulu": bmesh.ops.bisect_plane(bm, geom=bm.verts[:] + bm.edges[:] + bm.faces[:], plane_co=arah * (potong + .13), plane_no=arah, clear_outer=True)
            uv = bm.loops.layers.uv.verify()
            for f in bm.faces:
                for l in f.loops: l[uv].uv = (l.vert.co.x / 2 + .5, l.vert.co.z / 2 + .5)
            bm.to_mesh(o.data); bm.free(); o.scale = R * k; o.location = pusat
            tempel(rig, "Head", nama, warna if nama == "kelopak" else (.05, .04, .04), .45 if nama == "kelopak" else .6)
            if nama == "bolamata": o.data.materials.clear(); bahan(o, n, .1)


def kartun(h, rig):
    """Gaya kartun 3D untuk semua tokoh: kepala dan mata besar, alis tebal, hidung kecil, senyum tipis. Berlaku ke semua benda di kepala."""
    mata = next(o for o in bpy.data.objects if "low-poly" in o.name); em = np.array([v.co for v in mata.data.vertices])
    ma = [em[em[:, 0] * s > 0].mean(0) for s in (1, -1)]; zm = ma[0][2]; muka = em[:, 1].min(); xm = abs(ma[0][0])
    for o in [o for o in bpy.data.objects if o is mata or "eyelash" in o.name]: bpy.data.objects.remove(o)
    kulit = np.array([v.co for v in h.data.vertices]); wajah = kulit[(np.abs(kulit[:, 0]) < .012) & (kulit[:, 2] < zm) & (kulit[:, 2] > zm - .06)]
    hidung = wajah[wajah[:, 1].argmin()]
    im = np.asarray(Image.open(h["gambar"]).convert("RGB")).astype(float) / 255; uv = h.data.uv_layers.active.data; pipi = Vector((xm * 1.2, muka + .015, zm - .035))
    dekat = min(h.data.loops, key=lambda l: (h.data.vertices[l.vertex_index].co - pipi).length); u = uv[dekat.index].uv
    mata_kartun(rig, ma, muka, im[int((1 - u[1]) * (im.shape[0] - 1)), int(u[0] * (im.shape[1] - 1))] * .93)
    leher = np.array(rig.data.bones["Head"].head_local)
    bola = lambda c, p, j: np.exp(-(((c - p) / j) ** 2).sum(1))[:, None]
    for o in [o for o in bpy.data.objects if o.type == "MESH" and o.name != "gitar"]:
        n = len(o.data.vertices); c = np.empty(n * 3); o.data.vertices.foreach_get("co", c); c = c.reshape(-1, 3)
        g = o.vertex_groups.get("Head"); w = np.zeros((n, 1))
        if g:
            for v in o.data.vertices:
                for x in v.groups:
                    if x.group == g.index: w[v.index] = x.weight
        a = c.copy()
        if "eyebrow" in o.name: a[:, 2] = zm + .034 + (a[:, 2] - zm - .02) * 1.5; a[:, 1] -= .006
        if o.name.startswith(("bingkai", "jembatan", "gagang", "lensa")): a[:, 1] -= .008
        if o.name.startswith(("bingkai", "lensa")):
            e = c.mean(0); a = a + (c - e) * np.array([.12, 0, .3])
        if o is h:
            a += (hidung + np.array([0, .012, .004]) - c) * np.array([.1, .3, .22]) * bola(c, hidung, .02) * w  # hidung lebih kecil dan bulat
            for s in (1, -1): a += np.array([s * .005, .001, .009]) * bola(c, np.array([s * xm * .78, muka + .012, zm - .069]), .011) * w  # ujung bibir naik
            for s in (1, -1): a += np.array([s * .008, -.003, 0]) * bola(c, np.array([s * xm * 1.35, muka + .025, zm - .05]), .03) * w  # pipi
        a = leher + (a - leher) * (1 + (KEPALA - 1) * w) + np.array([0, 0, .018]) * w
        o.data.vertices.foreach_set("co", a.ravel()); o.data.update()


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
    def halus(a):  # kulit kartun: pori dan noda dihaluskan, rona tetap
        b = np.asarray(Image.fromarray((np.clip(a, 0, 1) * 255).astype("uint8")).filter(ImageFilter.GaussianBlur(5))).astype(float) / 255
        b = b * .85 + a * .15; return b + (b - b.mean(-1, keepdims=True)) * .18
    d = os.path.join(MH, "skins", t["kulit"]); bahan(h, olah(os.path.join(d, next(f for f in sorted(os.listdir(d)) if f.endswith(".png"))), lambda a: halus(a) * kulit * 1.08), .42)
    b = pakai("clothes", t["baju"], "Clothes"); c, k = tekstur("clothes", t["baju"])
    def warnai(a):
        if "kaus" in t:  # paruh atas gambar adalah kaus; bawaannya bergambar logo, jadi diganti kain polos
            y, x = np.mgrid[0:a.shape[0], 0:a.shape[1]] / np.array([a.shape[0], a.shape[1]])[:, None, None]
            atas = (y < .43) | ((x > .725) & (y > .55) & (y < .88))
            kain = np.random.default_rng(3).normal(1, .035, a.shape[:2])
            a = np.where(atas[..., None], kain[..., None] * np.array(t["kaus"]), a)
            if "garis" in t: a = np.where((atas & (y * 27 % 1 > .5))[..., None], kain[..., None] * np.array(t["garis"]), a)
            if "celana" in t: a = np.where(atas[..., None], a, (abu(a) / .42)[..., None] * np.array(t["celana"]))
            return a
        if "kemeja1" in t:  # kemeja biru dan celana abu di gambar yang sama; dipisah dari kebiruannya
            m = np.clip(((a[..., 2] - a[..., 0]) - .07) * 18, 0, 1)[..., None]; g = abu(a)[..., None]
            return m * np.clip(g / .33, .4, 1.25) * np.array(t["kemeja1"]) + (1 - m) * np.clip(g / .3, .25, 1.6) * np.array(t["celana"])
        if "jaket" in t:
            s = (a[..., 2] - a[..., 0]) ; m = np.clip((.06 - s) * 14, 0, 1) * np.clip((abu(a) - .1) * 8, 0, 1)
            y, x = np.mgrid[0:a.shape[0], 0:a.shape[1]] / np.array([a.shape[0], a.shape[1]])[:, None, None]
            g = abu(a); jins = (y > .55) & (x < .6)
            a = a * (1 - m[..., None]) + np.clip(g / .3, 0, 1.6)[..., None] * np.array(t["jaket"]) * m[..., None]
            if "celana" in t: a = np.where(jins[..., None], np.clip(g / .42, .3, 1.5)[..., None] * np.array(t["celana"]), a)
            if "kemeja" in t:  # potongan kemeja dalam di gambar baju ini
                dalam = ((x < .18) & (y > .12) & (y < .22)) | ((x > .57) & (x < .71) & (y < .32)) | ((x > .82) & (x < .96) & (y > .25) & (y < .57)) | ((x > .6) & (x < .81) & (y > .55) & (y < .635))
                a = np.where(dalam[..., None], np.random.default_rng(5).normal(1, .03, g.shape)[..., None] * np.array(t["kemeja"]), a)
            return a
        return a
    bahan(b, olah(c, warnai), .85, k)
    s = pakai("clothes", t["sepatu"], "Clothes"); c, k = tekstur("clothes", t["sepatu"]); bahan(s, olah(c, (lambda a: a * np.array([.62, .6, .62])) if "cokelat" in t else None, 512), .6, k)
    for n in t.get("pilihan", ()):  # semua model rambut ikut; game menampilkan satu
        r = pakai("hair", n, "Hair"); c, _ = tekstur("hair", n)
        def terang(a):
            g = abu(a); return np.repeat((np.clip(g / max(np.percentile(g, 90), .05), 0, 1) * .9)[..., None], 3, 2)
        bahan(r, olah(c, terang, 512), .5, None, True); r.name = "rambut_" + n
    if t.get("rambut"):
        r = pakai("hair", t["rambut"], "Hair"); c, _ = tekstur("hair", t["rambut"])
        bahan(r, olah(c, lambda a: (abu(a)[..., None] * np.array([1.5, 1.5, 1.45]) + .12) if t.get("uban") else abu(a)[..., None] * (np.array([.5, .47, .45]) if not t.get("hitam") else .3)), .5, None, True)
        if "ikal" in t: ikal(r, rig, t["ikal"])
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
    if nama.startswith("pemain_"):
        # Semua setelan pemain memakai proporsi kepala asli. Longgarkan pundak dan lengan atas.
        coords = np.array([v.co for v in b.data.vertices])
        atas = coords[:, 2].max()
        def transisi(a, awal, akhir):
            x = np.clip((a - awal) / (akhir - awal), 0, 1)
            return x * x * (3 - 2 * x)
        bobot = transisi(coords[:, 2], atas - .34, atas - .18) * transisi(np.abs(coords[:, 0]), .085, .15)
        for v, jarak in zip(b.data.vertices, .009 * bobot):
            v.co += v.normal * float(jarak)
    else:
        kartun(h, rig)
    for o in [x for x in bpy.data.objects if x.type == "MESH"]:
        for p in o.data.polygons: p.use_smooth = True
        for m in list(o.modifiers):
            if m.type == "SUBSURF": o.modifiers.remove(m)
    if nama == "raka":
        for k in KLIP: gerak(rig, k)
    bpy.ops.export_scene.gltf(filepath=os.path.join(HASIL, nama + ".glb"), export_format="GLB", export_apply=True, export_image_format="AUTO", export_animations=nama == "raka",
        export_animation_mode="NLA_TRACKS", export_force_sampling=False, export_yup=True, export_morph=False, export_extras=False)
    print("TINGGI", nama, round(max(v.co.z for v in h.data.vertices), 2)); print("JADI", nama, sum(len(o.data.polygons) for o in bpy.data.objects if o.type == "MESH"), round(h.dimensions.z, 2), os.path.getsize(os.path.join(HASIL, nama + ".glb")) // 1024, "KB")


TMP = tempfile.mkdtemp()
if __name__ == "__main__":
    for n in NAMA or TOKOH: buat(n)
