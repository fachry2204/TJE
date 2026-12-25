"""Meringankan model di tempat. Jalankan sekali setelah model dibuat ulang oleh manusia.py atau kendaraan.py:
python ringankan.py tokoh model.glb ...      -> tiap tokoh sekitar 12 ribu segitiga; kulit, baju, tulang, dan gambar tetap
python ringankan.py kendaraan model.glb ...  -> bagian kecil disatukan jadi bahan "rinci" berwarna titik; bodi disederhanakan"""
import sys, bpy, bmesh, numpy as np

TETAP = ("cat", "kaca", "lampu", "livery")  # dipakai Armada.gd atau punya gambar sendiri


def sederhanakan(o, rasio, grup=""):
    bpy.context.view_layer.objects.active = o; m = o.modifiers.new("d", "DECIMATE"); m.ratio = min(1, rasio); m.vertex_group = grup
    bpy.ops.object.modifier_move_to_index(modifier="d", index=0); bpy.ops.object.modifier_apply(modifier="d")


def satukan(o):
    """Semua bahan polos selain TETAP jadi satu bahan; warnanya pindah ke titik dalam sRGB."""
    d = o.data; warna = np.ones((len(d.loops), 4)); rinci = bpy.data.materials.get("rinci")
    if not rinci:
        rinci = bpy.data.materials.new("rinci"); rinci.use_nodes = True; b = rinci.node_tree.nodes["Principled BSDF"]; b.inputs["Roughness"].default_value = .5; a = rinci.node_tree.nodes.new("ShaderNodeVertexColor"); a.layer_name = "Color"; rinci.node_tree.links.new(a.outputs[0], b.inputs["Base Color"])
    lama = [m.name.split(".")[0] for m in d.materials]; dasar = [next(n for n in m.node_tree.nodes if n.type == "BSDF_PRINCIPLED").inputs["Base Color"].default_value[:3] for m in d.materials]; tetap = [i for i, n in enumerate(lama) if n in TETAP]; bahan = [d.materials[i] for i in tetap] + [rinci]; ke = np.empty(len(d.polygons), int); d.polygons.foreach_get("material_index", ke)
    for p in d.polygons:
        if ke[p.index] not in tetap: warna[p.loop_start:p.loop_start + p.loop_total, :3] = np.array(dasar[ke[p.index]]) ** (1 / 2.2)
    c = d.color_attributes.new("Color", "FLOAT_COLOR", "CORNER"); c.data.foreach_set("color", warna.ravel()); d.color_attributes.active_color = c
    baru = np.array([tetap.index(i) if i in tetap else len(tetap) for i in ke]); d.materials.clear(); [d.materials.append(m) for m in bahan]; d.polygons.foreach_set("material_index", baru)


if __name__ == "__main__":
    for f in sys.argv[2:]:
        bpy.ops.wm.read_factory_settings(use_empty=True); bpy.ops.import_scene.gltf(filepath=f); jala = [o for o in bpy.data.objects if o.type == "MESH"]
        if sys.argv[1] == "tokoh":
            [bpy.data.objects.remove(o) for o in jala if not o.find_armature()]; jala = [o for o in bpy.data.objects if o.type == "MESH"]
        n = lambda: sum(len(o.data.polygons) for o in jala); awal = n()
        assert sys.argv[1] == "tokoh" or not any("rinci" in m.name for o in jala for m in o.data.materials), f + " sudah diringankan"
        for o in jala:
            if sys.argv[1] == "tokoh":
                if len(o.data.polygons) >= 300: sederhanakan(o, 12000 / awal)
                continue
            satukan(o); bm = bmesh.new(); bm.from_mesh(o.data); bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-5); bm.to_mesh(o.data); bm.free()
            grup = ""
            if not o.name.startswith("Roda"):  # titik di batas dua bahan dikunci supaya tepi kaca tetap lurus
                ada = [set() for _ in o.data.vertices]; [ada[v].add(p.material_index) for p in o.data.polygons for v in p.vertices]
                grup = "bebas"; o.vertex_groups.new(name=grup).add([i for i, x in enumerate(ada) if len(x) < 2], 1, "REPLACE")
            sederhanakan(o, (1100 if any(k in f for k in ("matic", "bebek")) else 650) / len(o.data.polygons) if o.name.startswith("Roda") else (14000 if any(k in f for k in ("mikro", "angkot", "mpv", "suv", "sedan", "kecil", "pikap", "matic", "bebek")) else 6000) / len(o.data.polygons) if not any(m.name.startswith("livery") for m in o.data.materials) else 1, grup)
            for p in o.data.polygons: p.use_smooth = True
            bpy.context.view_layer.objects.active = o; [x.select_set(x is o) for x in bpy.data.objects]; bpy.ops.object.shade_smooth_by_angle(angle=.6)
        bpy.ops.export_scene.gltf(filepath=f, export_format="GLB", export_animations=False, export_image_format="AUTO", export_vertex_color="ACTIVE", export_all_vertex_colors=False, export_apply=True); print("RINGAN", f.split("/")[-1], awal, "->", n(), "bahan", [len(o.data.materials) for o in jala])
