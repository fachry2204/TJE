"""Membuat helm motor half-face. python helm.py FOLDER_HASIL
Titik nol = tulang kepala, 4,5 cm di bawah mata; muka menghadap -y. Ukuran dari kepala tokoh warga."""
import sys, os, math
import bpy

bpy.ops.wm.read_factory_settings(use_empty=True)
P = (0, .004, .045)  # tengah kepala


def bahan(nama, warna, kasar, tembus=1.0):
    m = bpy.data.materials.new(nama); m.use_nodes = True
    b = next(n for n in m.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
    b.inputs["Base Color"].default_value = (*warna, 1); b.inputs["Roughness"].default_value = kasar; b.inputs["Alpha"].default_value = tembus
    return m


def kulit(nama, m, jari, sudut, tinggi, ada, tebal):
    """Potongan elipsoid: `sudut` keliling (0 = muka) dan `tinggi`, derajat; `ada(s, t)` memilih petaknya."""
    v, f, idx = [], [], {}
    def titik(s, t):
        if (s % 360, t) not in idx:
            a, e = math.radians(s), math.radians(t); idx[(s % 360, t)] = len(v)
            v.append((P[0] + jari[0] * math.sin(a) * math.cos(e), P[1] - jari[1] * math.cos(a) * math.cos(e), P[2] + jari[2] * math.sin(e)))
        return idx[(s % 360, t)]
    for s0, s1 in zip(sudut, sudut[1:]):
        for t0, t1 in zip(tinggi, tinggi[1:]):
            if ada((s0 + s1) / 2, (t0 + t1) / 2): f.append((titik(s0, t0), titik(s1, t0), titik(s1, t1), titik(s0, t1)))
    d = bpy.data.meshes.new(nama); d.from_pydata(v, [], f); d.materials.append(m)
    o = bpy.data.objects.new(nama, d); bpy.context.collection.objects.link(o); bpy.context.view_layer.objects.active = o
    x = o.modifiers.new("tebal", "SOLIDIFY"); x.thickness = tebal; x.offset = -1
    b = o.modifiers.new("bulat", "BEVEL"); b.width = .003; b.segments = 2; b.limit_method = "ANGLE"; b.angle_limit = .9
    for p in d.polygons: p.use_smooth = True
    for mod in ("tebal", "bulat"): bpy.ops.object.modifier_apply(modifier=mod)
    return o


keliling = [-180, -165, -150, -135, -120, -105, -90, -78, -66, -55, -44, -33, -22, -11, 0]; keliling += [-x for x in keliling[-2::-1]]
atas = [-54, -46, -36, -24, -12, 0, 11, 22, 33, 44, 55, 66, 77, 89.5]
R = (.108, .126, .131); luar = lambda d: tuple(r + d for r in R)
lis = bahan("lis", (.02, .02, .022), .5)
bagian = [kulit("batok", bahan("cat", (.5, .5, .5), .25), R, keliling, atas, lambda s, t: abs(s) > 66 or t > 22, .014),
    kulit("bawah", lis, luar(.002), keliling, [-57, -52], lambda s, t: abs(s) > 66, .018),
    kulit("dahi", lis, luar(.002), keliling, [20, 24], lambda s, t: abs(s) < 78, .006),
    kulit("kaca", bahan("kaca", (.1, .13, .16), .05, .2), luar(.005), [x for x in keliling if abs(x) <= 78], [-26, -18, -8, 2, 12, 24], lambda s, t: True, .002)]
for s in (-1, 1):
    bpy.ops.mesh.primitive_cylinder_add(vertices=24, radius=.017, depth=.01, location=(s * (R[0] + .004), P[1] - .012, P[2] + .012), rotation=(0, math.pi / 2, 0)); bpy.context.object.data.materials.append(lis); bagian.append(bpy.context.object)
bpy.ops.object.select_all(action="DESELECT")
for o in bagian: o.select_set(True)
bpy.context.view_layer.objects.active = bagian[0]; bpy.ops.object.join(); bpy.context.object.name = "Helm"
bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
bpy.ops.export_scene.gltf(filepath=os.path.join(sys.argv[1], "helm.glb"), export_format="GLB", export_animations=False)
print("JADI helm", len(bpy.context.object.data.polygons))
