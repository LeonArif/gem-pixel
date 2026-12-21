import bpy
import bmesh
import math
import os
from mathutils import Vector, Euler, Matrix

OUT_DIR = r"C:\gem roblok\blender"
RENDER_DIR = r"C:\Users\by\.gemini\antigravity-cli\brain\d51cc676-f921-4a31-82cf-0eac1a52bd50\scratch\blender_poc"
os.makedirs(RENDER_DIR, exist_ok=True)


def srgb(r, g, b):
    """Convert 0..255 sRGB color into Blender Linear RGB so colors look EXACTLY like 16-bit pixel palettes (not washed-out grey!)."""
    def ch(v):
        x = v / 255.0
        return x / 12.92 if x <= 0.04045 else ((x + 0.055) / 1.055) ** 2.4
    return (ch(r), ch(g), ch(b))


def make_cel_material(name, base_srgb, shadow_srgb, hi_srgb, emissive=0.0):
    mat = bpy.data.materials.new(name=name)
    mat.use_nodes = True
    nt = mat.node_tree
    nt.nodes.clear()
    out = nt.nodes.new("ShaderNodeOutputMaterial")

    if emissive > 0.0:
        em = nt.nodes.new("ShaderNodeEmission")
        em.inputs["Color"].default_value = (*srgb(*base_srgb), 1.0)
        em.inputs["Strength"].default_value = emissive
        nt.links.new(em.outputs["Emission"], out.inputs["Surface"])
        return mat

    diff = nt.nodes.new("ShaderNodeBsdfDiffuse")
    diff.inputs["Color"].default_value = (1.0, 1.0, 1.0, 1.0)
    s2rgb = nt.nodes.new("ShaderNodeShaderToRGB")
    ramp = nt.nodes.new("ShaderNodeValToRGB")
    ramp.color_ramp.interpolation = "CONSTANT"
    elts = ramp.color_ramp.elements
    elts[0].position = 0.0
    elts[0].color = (*srgb(*shadow_srgb), 1.0)
    elts[1].position = 0.30
    elts[1].color = (*srgb(*base_srgb), 1.0)
    e2 = elts.new(0.74)
    e2.color = (*srgb(*hi_srgb), 1.0)

    em = nt.nodes.new("ShaderNodeEmission")
    em.inputs["Strength"].default_value = 1.0

    nt.links.new(diff.outputs["BSDF"], s2rgb.inputs["Shader"])
    nt.links.new(s2rgb.outputs["Color"], ramp.inputs["Fac"])
    nt.links.new(ramp.outputs["Color"], em.inputs["Color"])
    nt.links.new(em.outputs["Emission"], out.inputs["Surface"])
    return mat


def make_flat_id_mat(name, r, g, b):
    mat = bpy.data.materials.new(name=name)
    mat.use_nodes = True
    nt = mat.node_tree
    nt.nodes.clear()
    out = nt.nodes.new("ShaderNodeOutputMaterial")
    em = nt.nodes.new("ShaderNodeEmission")
    em.inputs["Color"].default_value = (*srgb(r, g, b), 1.0)
    em.inputs["Strength"].default_value = 1.0
    nt.links.new(em.outputs["Emission"], out.inputs["Surface"])
    return mat


def attach_to_bone(obj, arm_obj, bone_name, world_loc, world_rot=(0, 0, 0)):
    obj.parent = None
    obj.location = Vector(world_loc)
    obj.rotation_euler = Euler(world_rot, "XYZ")
    bpy.context.view_layer.update()
    bone = arm_obj.data.bones[bone_name]
    pbone = arm_obj.pose.bones[bone_name]
    bone_mat = arm_obj.matrix_world @ pbone.matrix
    parent_mat = bone_mat @ Matrix.Translation(Vector((0, bone.length, 0)))
    obj.parent = arm_obj
    obj.parent_type = "BONE"
    obj.parent_bone = bone_name
    obj.matrix_parent_inverse = parent_mat.inverted()


def make_hair_spike(name, length, width, thickness, bend=0.05):
    mesh = bpy.data.meshes.new(name)
    bm = bmesh.new()
    segs = 5
    rings = []
    for i in range(segs + 1):
        t = i / segs
        w = width * (1.0 - 0.85 * (t ** 1.25))
        th = thickness * (1.0 - 0.85 * (t ** 1.25))
        z = -t * length
        x = math.sin(t * math.pi * 0.85) * bend
        v0 = bm.verts.new((x + th * 0.5, -w * 0.5, z))
        v1 = bm.verts.new((x + th * 0.5,  w * 0.5, z))
        v2 = bm.verts.new((x - th * 0.5,  w * 0.5, z))
        v3 = bm.verts.new((x - th * 0.5, -w * 0.5, z))
        rings.append((v0, v1, v2, v3))
    for i in range(segs):
        a, b = rings[i], rings[i + 1]
        for k in range(4):
            nk = (k + 1) % 4
            bm.faces.new((a[k], a[nk], b[nk], b[k]))
    bm.faces.new(list(reversed(rings[0])))
    bm.faces.new(rings[-1])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(mesh); bm.free()
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.collection.objects.link(obj)
    return obj


def create_conductor_cap(mat_cap, mat_visor, mat_band, mat_silver):
    objs = []
    mesh = bpy.data.meshes.new("Kage_CapCrown")
    bm = bmesh.new()
    profiles = [
        (0.00, 0.275, 0.270, 0.00),
        (0.07, 0.285, 0.280, 0.01),
        (0.19, 0.350, 0.335, 0.045),
        (0.25, 0.305, 0.295, 0.035),
        (0.28, 0.145, 0.145, 0.02),
    ]
    segs = 20
    rings = []
    for z, rx, ry, ox in profiles:
        vs = []
        for i in range(segs):
            ang = 2.0 * math.pi * i / segs
            vs.append(bm.verts.new((ox + math.cos(ang) * rx, math.sin(ang) * ry, z)))
        rings.append(vs)
    for r in range(len(rings) - 1):
        for i in range(segs):
            ni = (i + 1) % segs
            bm.faces.new((rings[r][i], rings[r][ni], rings[r + 1][ni], rings[r + 1][i]))
    bm.faces.new(list(reversed(rings[0])))
    bm.faces.new(rings[-1])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    for f in bm.faces: f.smooth = True
    bm.to_mesh(mesh); bm.free()
    crown = bpy.data.objects.new("Kage_CapCrown", mesh)
    bpy.context.collection.objects.link(crown)
    crown.data.materials.append(mat_cap)
    objs.append(crown)

    bpy.ops.mesh.primitive_cylinder_add(vertices=20, radius=0.292, depth=0.055)
    band = bpy.context.active_object
    band.name = "Kage_CapBand"
    band.location = Vector((0.01, 0, 0.048))
    band.data.materials.append(mat_band)
    objs.append(band)

    mesh_v = bpy.data.meshes.new("Kage_CapVisor")
    bm = bmesh.new()
    bmesh.ops.create_cone(bm, cap_ends=True, cap_tris=False, segments=16, radius1=0.28, radius2=0.26, depth=0.035)
    for v in bm.verts:
        if v.co.x < 0.02:
            v.co.x = 0.02
        else:
            v.co.x *= 1.32
            v.co.z -= (v.co.x - 0.02) * 0.22
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(mesh_v); bm.free()
    visor = bpy.data.objects.new("Kage_CapVisor", mesh_v)
    bpy.context.collection.objects.link(visor)
    visor.location = Vector((0.05, 0, 0.01))
    visor.data.materials.append(mat_visor)
    objs.append(visor)

    bpy.ops.mesh.primitive_cube_add(size=1.0)
    badge = bpy.context.active_object
    badge.name = "Kage_CapBadge"
    badge.scale = (0.04, 0.115, 0.088)
    badge.location = Vector((0.320, 0, 0.135))
    badge.data.materials.append(mat_silver)
    objs.append(badge)
    return objs


def create_trenchcoat_skirt(mat_coat):
    mesh = bpy.data.meshes.new("Kage_CoatTails")
    bm = bmesh.new()
    segs = 18
    a_start = math.radians(32)
    a_end = math.radians(328)
    levels = [
        (0.00, 0.175, 0.205),
        (-0.18, 0.225, 0.250),
        (-0.42, 0.285, 0.305),
    ]
    outer_rings, inner_rings = [], []
    thick = 0.032
    for z, rx, ry in levels:
        o_row, i_row = [], []
        for s in range(segs + 1):
            ang = a_start + (a_end - a_start) * (s / segs)
            ca, sa = math.cos(ang), math.sin(ang)
            o_row.append(bm.verts.new((ca * rx, sa * ry, z)))
            i_row.append(bm.verts.new((ca * (rx - thick), sa * (ry - thick), z)))
        outer_rings.append(o_row)
        inner_rings.append(i_row)

    for r in range(len(levels) - 1):
        for s in range(segs):
            bm.faces.new((outer_rings[r][s], outer_rings[r][s + 1], outer_rings[r + 1][s + 1], outer_rings[r + 1][s]))
            bm.faces.new((inner_rings[r][s + 1], inner_rings[r][s], inner_rings[r + 1][s], inner_rings[r + 1][s + 1]))
    for s in range(segs):
        bm.faces.new((outer_rings[-1][s], outer_rings[-1][s + 1], inner_rings[-1][s + 1], inner_rings[-1][s]))
    for r in range(len(levels) - 1):
        bm.faces.new((inner_rings[r][0], outer_rings[r][0], outer_rings[r + 1][0], inner_rings[r + 1][0]))
        bm.faces.new((outer_rings[r][-1], inner_rings[r][-1], inner_rings[r + 1][-1], outer_rings[r + 1][-1]))

    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(mesh); bm.free()
    coat = bpy.data.objects.new("Kage_CoatTails", mesh)
    bpy.context.collection.objects.link(coat)
    coat.data.materials.append(mat_coat)
    return coat


def create_cursed_katana(mat_handle, mat_silver, mat_blade, mat_violet_glow, mat_violet_core):
    parts = []
    bpy.ops.mesh.primitive_cylinder_add(vertices=8, radius=0.026, depth=0.28)
    hilt = bpy.context.active_object
    hilt.rotation_euler = Euler((0, math.radians(90), 0), "XYZ")
    hilt.location = Vector((-0.10, 0, 0))
    hilt.data.materials.append(mat_handle)
    parts.append(hilt)

    bpy.ops.mesh.primitive_cylinder_add(vertices=10, radius=0.065, depth=0.024)
    guard = bpy.context.active_object
    guard.rotation_euler = Euler((0, math.radians(90), 0), "XYZ")
    guard.location = Vector((0.05, 0, 0))
    guard.data.materials.append(mat_silver)
    parts.append(guard)

    # Sharp curved dark-silver katana blade
    mesh = bpy.data.meshes.new("Katana_Blade")
    bm = bmesh.new()
    pts = [
        (0.06, 0.00, 0.028, 0.012),
        (0.42, 0.018, 0.026, 0.011),
        (0.82, 0.050, 0.023, 0.010),
        (1.10, 0.095, 0.006, 0.005),
    ]
    rings = []
    for x, z, hh, th in pts:
        rings.append((
            bm.verts.new((x, -th, z - hh)),
            bm.verts.new((x,  th, z - hh)),
            bm.verts.new((x,  th, z + hh)),
            bm.verts.new((x, -th, z + hh)),
        ))
    for i in range(len(rings) - 1):
        a, b = rings[i], rings[i + 1]
        for k in range(4):
            nk = (k + 1) % 4
            bm.faces.new((a[k], a[nk], b[nk], b[k]))
    bm.faces.new(rings[-1])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(mesh); bm.free()
    blade = bpy.data.objects.new("Katana_Blade", mesh)
    bpy.context.collection.objects.link(blade)
    blade.data.materials.append(mat_blade)
    parts.append(blade)

    # Continuous jagged violet energy edge ribbon along blade (sleek, not polka dots!)
    mesh_e = bpy.data.meshes.new("Katana_Energy")
    bm = bmesh.new()
    e_pts = [
        (0.18, 0.02), (0.34, 0.06), (0.48, 0.01), (0.64, 0.08),
        (0.78, 0.03), (0.94, 0.12), (1.08, 0.09), (1.18, 0.13),
    ]
    for i in range(len(e_pts) - 1):
        x0, z0 = e_pts[i]; x1, z1 = e_pts[i + 1]
        v0 = bm.verts.new((x0, -0.018, z0 - 0.018))
        v1 = bm.verts.new((x0, -0.018, z0 + 0.018))
        v2 = bm.verts.new((x1, -0.018, z1 + 0.018))
        v3 = bm.verts.new((x1, -0.018, z1 - 0.018))
        bm.faces.new((v0, v1, v2, v3))
        v4 = bm.verts.new((x0, 0.018, z0 - 0.018))
        v5 = bm.verts.new((x0, 0.018, z0 + 0.018))
        v6 = bm.verts.new((x1, 0.018, z1 + 0.018))
        v7 = bm.verts.new((x1, 0.018, z1 - 0.018))
        bm.faces.new((v7, v6, v5, v4))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(mesh_e); bm.free()
    ene = bpy.data.objects.new("Katana_Energy", mesh_e)
    bpy.context.collection.objects.link(ene)
    ene.data.materials.append(mat_violet_glow)
    parts.append(ene)

    bpy.ops.object.select_all(action="DESELECT")
    for p in parts: p.select_set(True)
    bpy.context.view_layer.objects.active = blade
    bpy.ops.object.join()
    blade.name = "Kage_Katana"
    return blade


def dress_kage_v2(arm_obj):
    # True 16-bit sRGB Midnight Conductor Palette (deep obsidian/indigo shadows, crisp highlights!)
    mat_skin   = make_cel_material("Kage_Skin",   (246, 206, 180), (194, 144, 128), (255, 232, 214))
    mat_hair   = make_cel_material("Kage_Hair",   ( 34,  30,  52), ( 16,  14,  28), ( 68,  60, 102))
    mat_coat   = make_cel_material("Kage_Coat",   ( 44,  40,  62), ( 22,  20,  34), ( 78,  72, 106))
    mat_visor  = make_cel_material("Kage_Visor",  ( 24,  22,  36), ( 12,  10,  20), ( 64,  62,  88))
    mat_pants  = make_cel_material("Kage_Pants",  ( 30,  28,  44), ( 15,  14,  24), ( 52,  48,  74))
    mat_boot   = make_cel_material("Kage_Boot",   ( 54,  44,  58), ( 26,  20,  30), ( 88,  74,  96))
    mat_silver = make_cel_material("Kage_Silver", (190, 194, 218), (112, 118, 146), (242, 244, 255))
    mat_purple = make_cel_material("Kage_Purple", (134,  76, 212), ( 72,  36, 128), (186, 134, 255))
    mat_v_glow = make_cel_material("Kage_VGlow",  (196, 112, 255), (140, 60, 220), (255, 220, 255), emissive=1.15)
    mat_v_core = make_cel_material("Kage_VCore",  (248, 230, 255), (240, 220, 255), (255, 255, 255), emissive=1.35)
    mat_eye_w  = make_cel_material("Kage_EyeW",   (246, 246, 255), (220, 222, 240), (255, 255, 255), emissive=1.0)
    mat_eye_i  = make_cel_material("Kage_EyeI",   ( 74,  62, 168), ( 40,  32, 102), (142, 122, 255), emissive=1.0)
    mat_lash   = make_cel_material("Kage_Lash",   ( 20,  16,  34), ( 10,   8,  18), ( 34,  28,  52), emissive=1.0)

    # Assign Part-ID groups for crisp 1px internal pixel crease outlines!
    id_map = {}

    def assign(obj, mat, id_group):
        obj.data.materials.clear()
        obj.data.materials.append(mat)
        id_map[obj] = id_group

    recolor = {
        "Base_Head": (mat_skin, "HEAD"), "Base_Neck": (mat_skin, "HEAD"),
        "Base_Torso": (mat_coat, "TORSO"),
        "Base_UpperArm.L": (mat_coat, "ARM_L"), "Base_Forearm.L": (mat_coat, "ARM_L"), "Base_Hand.L": (mat_visor, "ARM_L"),
        "Base_UpperArm.R": (mat_coat, "ARM_R"), "Base_Forearm.R": (mat_coat, "ARM_R"), "Base_Hand.R": (mat_visor, "ARM_R"),
        "Base_Thigh.L": (mat_pants, "LEG_L"), "Base_Shin.L": (mat_pants, "LEG_L"), "Base_Boot.L": (mat_boot, "BOOT_L"),
        "Base_Thigh.R": (mat_pants, "LEG_R"), "Base_Shin.R": (mat_pants, "LEG_R"), "Base_Boot.R": (mat_boot, "BOOT_R"),
    }
    for obj_name, (mat, grp) in recolor.items():
        o = bpy.data.objects.get(obj_name)
        if o: assign(o, mat, grp)

    for en in ("Base_EyeGuide_L", "Base_EyeGuide_R"):
        eo = bpy.data.objects.get(en)
        if eo: bpy.data.objects.remove(eo, do_unlink=True)

    # Crisp Readable Anime Eyes (positioned cleanly below bangs so BOTH eyes shine clearly in 3/4 view!)
    for side, sy in [("R", -0.088), ("L", 0.088)]:
        bpy.ops.mesh.primitive_cube_add(size=1.0)
        sc = bpy.context.active_object
        sc.name = f"Kage_Sclera.{side}"
        sc.scale = (0.026, 0.072, 0.098)
        assign(sc, mat_eye_w, "SKIP")
        attach_to_bone(sc, arm_obj, "Head", (0.220, sy, 1.335))

        bpy.ops.mesh.primitive_cube_add(size=1.0)
        ir = bpy.context.active_object
        ir.name = f"Kage_Iris.{side}"
        ir.scale = (0.028, 0.052, 0.086)
        assign(ir, mat_eye_i, "SKIP")
        attach_to_bone(ir, arm_obj, "Head", (0.228, sy + (0.008 if sy < 0 else -0.004), 1.332))

        bpy.ops.mesh.primitive_cube_add(size=1.0)
        hl = bpy.context.active_object
        hl.name = f"Kage_EyeHi.{side}"
        hl.scale = (0.028, 0.022, 0.022)
        assign(hl, mat_eye_w, "SKIP")
        attach_to_bone(hl, arm_obj, "Head", (0.234, sy + 0.012, 1.358))

        bpy.ops.mesh.primitive_cube_add(size=1.0)
        la = bpy.context.active_object
        la.name = f"Kage_Lash.{side}"
        la.scale = (0.030, 0.082, 0.026)
        assign(la, mat_lash, "SKIP")
        attach_to_bone(la, arm_obj, "Head", (0.230, sy, 1.388))

    # Hair Cap + Clean Parted Anime Bangs (leaving eyes 100% open & readable!) + Neat Nape Hair (no weird sticking horn!)
    bpy.ops.mesh.primitive_uv_sphere_add(segments=18, ring_count=12, radius=0.292)
    hdome = bpy.context.active_object
    hdome.name = "Kage_HairDome"
    hdome.scale = (0.98, 0.98, 0.94)
    assign(hdome, mat_hair, "HAIR")
    attach_to_bone(hdome, arm_obj, "Head", (-0.025, 0, 1.47))

    bangs_spec = [
        ("Bang_C",  0.14, 0.065, 0.055, 0.03, (0.22,  0.00, 1.52), (0, -0.10, 0)),
        ("Bang_L1", 0.16, 0.070, 0.055, 0.04, (0.19,  0.12, 1.53), (0.15, -0.10, 0.25)),
        ("Bang_R1", 0.16, 0.070, 0.055, 0.04, (0.19, -0.12, 1.53), (-0.15, -0.10, -0.25)),
        ("Side_L",  0.26, 0.095, 0.075, 0.02, (0.06,  0.23, 1.48), (0.12, 0.0, 0.5)),
        ("Side_R",  0.26, 0.095, 0.075, 0.02, (0.06, -0.23, 1.48), (-0.12, 0.0, -0.5)),
        ("Back_L",  0.26, 0.13,  0.095, -0.03, (-0.21,  0.14, 1.44), (0.10, 0.08, 0)),
        ("Back_C",  0.28, 0.15,  0.105, -0.04, (-0.24,  0.00, 1.44), (0.0,  0.10, 0)),
        ("Back_R",  0.26, 0.13,  0.095, -0.03, (-0.21, -0.14, 1.44), (-0.10, 0.08, 0)),
    ]
    for bname, blen, bw, bth, bend, bloc, brot in bangs_spec:
        sp = make_hair_spike(f"Kage_{bname}", blen, bw, bth, bend)
        assign(sp, mat_hair, "HAIR")
        attach_to_bone(sp, arm_obj, "Head", bloc, brot)

    # Peaked Conductor Cap
    cap_parts = create_conductor_cap(mat_coat, mat_visor, mat_purple, mat_silver)
    for cp in cap_parts:
        id_map[cp] = "CAP"
        loc = cp.location + Vector((-0.02, 0, 1.56))
        attach_to_bone(cp, arm_obj, "Head", loc, (0, math.radians(-8), 0))

    # Coat Collar, Lapel Silver Trim, Purple Talisman, Belt & Buckle
    bpy.ops.mesh.primitive_cylinder_add(vertices=16, radius=0.142, depth=0.11)
    collar = bpy.context.active_object
    assign(collar, mat_coat, "TORSO")
    attach_to_bone(collar, arm_obj, "Torso", (0.0, 0, 1.11))

    for sy in (-0.072, 0.072):
        bpy.ops.mesh.primitive_cube_add(size=1.0)
        st = bpy.context.active_object
        st.scale = (0.03, 0.028, 0.34)
        assign(st, mat_silver, "SKIP")
        attach_to_bone(st, arm_obj, "Torso", (0.132, sy, 0.91))

    bpy.ops.mesh.primitive_cube_add(size=1.0)
    talisman = bpy.context.active_object
    talisman.scale = (0.032, 0.062, 0.11)
    assign(talisman, mat_v_glow, "SKIP")
    attach_to_bone(talisman, arm_obj, "Torso", (0.142, -0.072, 0.96))

    bpy.ops.mesh.primitive_cylinder_add(vertices=16, radius=0.175, depth=0.065)
    belt = bpy.context.active_object
    belt.scale = (0.82, 1.0, 1.0)
    assign(belt, mat_visor, "BELT")
    attach_to_bone(belt, arm_obj, "Pelvis", (0, 0, 0.74))

    bpy.ops.mesh.primitive_cube_add(size=1.0)
    buckle = bpy.context.active_object
    buckle.scale = (0.04, 0.080, 0.060)
    assign(buckle, mat_silver, "SKIP")
    attach_to_bone(buckle, arm_obj, "Pelvis", (0.148, 0, 0.74))

    tails = create_trenchcoat_skirt(mat_coat)
    id_map[tails] = "COAT_TAIL"
    attach_to_bone(tails, arm_obj, "Pelvis", (0, 0, 0.72))

    katana = create_cursed_katana(mat_visor, mat_silver, mat_silver, mat_v_glow, mat_v_core)
    id_map[katana] = "WEAPON"
    attach_to_bone(katana, arm_obj, "Hand.R", (0.06, -0.25, 0.50), (0, math.radians(14), math.radians(-10)))

    return id_map


def set_rot(arm, name, wx, wy, wz):
    pb = arm.pose.bones[name]
    bone = arm.data.bones[name]
    pb.rotation_mode = "QUATERNION"
    b_rot = bone.matrix_local.to_3x3()
    w_rot = Euler((math.radians(wx), math.radians(wy), math.radians(wz)), "XYZ").to_matrix()
    pb.rotation_quaternion = (b_rot.inverted() @ w_rot @ b_rot).to_quaternion()


def set_world_offset(arm, name, dx, dy, dz):
    pb = arm.pose.bones[name]
    bone = arm.data.bones[name]
    b_rot = bone.matrix_local.to_3x3()
    pb.location = b_rot.inverted() @ Vector((dx, dy, dz))


def apply_kage_frame(arm, anim, idx):
    # Classic 16-bit JRPG Front-3/4 angle (-48 deg toward camera!) so BOTH eyes & full outfit shine!
    arm.rotation_euler = Euler((0, 0, math.radians(-48)), "XYZ")
    for pb in arm.pose.bones:
        pb.rotation_mode = "QUATERNION"
        pb.rotation_quaternion = (1.0, 0.0, 0.0, 0.0)
        pb.location = Vector((0, 0, 0))

    if anim == "idle":
        bob = [0.0, -0.02, -0.035, -0.015][idx]
        set_world_offset(arm, "Pelvis", 0, 0, -0.04 + bob)
        set_rot(arm, "Torso", 0, 6 + idx * 1.0, 6)
        set_rot(arm, "Head", 0, -4 - idx * 0.7, -8)
        set_rot(arm, "Thigh.L", 0, -20, 0); set_rot(arm, "Shin.L", 0, 22, 0)
        set_rot(arm, "Thigh.R", 0, 18, 0);  set_rot(arm, "Shin.R", 0, -14, 0)
        set_rot(arm, "UpperArm.R", -16, 18 + idx * 2, 0)
        set_rot(arm, "Forearm.R", 0, -48 - idx * 2, 0)
        set_rot(arm, "UpperArm.L", 16, -16, 0)
        set_rot(arm, "Forearm.L", 0, -28, 0)

    elif anim == "attack":
        if idx == 0:
            set_world_offset(arm, "Pelvis", -0.10, 0, -0.09)
            set_rot(arm, "Torso", 0, 14, -22)
            set_rot(arm, "Head", 0, -10, 20)
            set_rot(arm, "Thigh.L", 0, -28, 0); set_rot(arm, "Shin.L", 0, 34, 0)
            set_rot(arm, "Thigh.R", 0, 26, 0);  set_rot(arm, "Shin.R", 0, -22, 0)
            set_rot(arm, "UpperArm.R", -32, 58, -18)
            set_rot(arm, "Forearm.R", 0, -80, 0)
            set_rot(arm, "UpperArm.L", 22, -42, 0)
        elif idx == 1:
            set_world_offset(arm, "Pelvis", 0.20, 0, -0.06)
            set_rot(arm, "Torso", 0, 20, 20)
            set_rot(arm, "Head", 0, -14, -18)
            set_rot(arm, "Thigh.L", 0, -34, 0); set_rot(arm, "Shin.L", 0, 26, 0)
            set_rot(arm, "Thigh.R", 0, 34, 0);  set_rot(arm, "Shin.R", 0, -16, 0)
            set_rot(arm, "UpperArm.R", -12, -84, 14)
            set_rot(arm, "Forearm.R", 0, -16, 0)
            set_rot(arm, "UpperArm.L", 18, 34, 0)
        elif idx == 2:
            set_world_offset(arm, "Pelvis", 0.24, 0, -0.10)
            set_rot(arm, "Torso", 0, 24, 34)
            set_rot(arm, "Head", 0, -16, -28)
            set_rot(arm, "Thigh.L", 0, -38, 0); set_rot(arm, "Shin.L", 0, 32, 0)
            set_rot(arm, "Thigh.R", 0, 32, 0);  set_rot(arm, "Shin.R", 0, -22, 0)
            set_rot(arm, "UpperArm.R", 16, -34, 36)
            set_rot(arm, "Forearm.R", 0, -20, 0)
            set_rot(arm, "UpperArm.L", 24, 42, 0)
        else:
            set_world_offset(arm, "Pelvis", 0.05, 0, -0.05)
            set_rot(arm, "Torso", 0, 8, 2)
            set_rot(arm, "Head", 0, -6, -4)
            set_rot(arm, "Thigh.L", 0, -22, 0); set_rot(arm, "Shin.L", 0, 24, 0)
            set_rot(arm, "Thigh.R", 0, 20, 0);  set_rot(arm, "Shin.R", 0, -18, 0)
            set_rot(arm, "UpperArm.R", -14, 12, 0)
            set_rot(arm, "Forearm.R", 0, -44, 0)
            set_rot(arm, "UpperArm.L", 14, -18, 0)

    bpy.context.view_layer.update()


def main():
    bpy.ops.wm.open_mainfile(filepath=os.path.join(OUT_DIR, "octopath_base_rig.blend"))
    arm = bpy.data.objects["OctopathRig"]
    id_map = dress_kage_v2(arm)

    bpy.context.scene.camera.data.ortho_scale = 2.95
    bpy.context.scene.camera.location = Vector((0.12, -6.5, 1.08))
    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(OUT_DIR, "poc_kage_v2.blend"))

    # Create distinct Part-ID materials for crisp internal 1px crease detection!
    id_colors = {
        "HEAD":      make_flat_id_mat("ID_HEAD",  255,  40,  40),
        "HAIR":      make_flat_id_mat("ID_HAIR",  200,  80, 255),
        "CAP":       make_flat_id_mat("ID_CAP",    40,  80, 255),
        "TORSO":     make_flat_id_mat("ID_TORSO", 255, 220,  40),
        "BELT":      make_flat_id_mat("ID_BELT",  180, 120,  40),
        "COAT_TAIL": make_flat_id_mat("ID_TAIL",   40, 200, 220),
        "ARM_L":     make_flat_id_mat("ID_ARML",  255, 120, 180),
        "ARM_R":     make_flat_id_mat("ID_ARMR",  120, 255, 180),
        "LEG_L":     make_flat_id_mat("ID_LEGL",  140,  60, 120),
        "LEG_R":     make_flat_id_mat("ID_LEGR",   60, 140, 120),
        "BOOT_L":    make_flat_id_mat("ID_BOOTL",  80,  80, 200),
        "BOOT_R":    make_flat_id_mat("ID_BOOTR", 200,  80,  80),
        "WEAPON":    make_flat_id_mat("ID_WEAP",  255, 140,   0),
        "SKIP":      make_flat_id_mat("ID_SKIP",    0, 255,   0), # pure green = no internal dark crease over eyes/glow!
    }

    # Backup original material lists for dual-pass render (Color pass + Part-ID pass)
    orig_mats = {}
    for obj in id_map:
        orig_mats[obj] = list(obj.data.materials)

    # Pass 1: Color render for all 8 frames
    for anim in ("idle", "attack"):
        for idx in range(4):
            apply_kage_frame(arm, anim, idx)
            bpy.context.scene.render.filepath = os.path.join(RENDER_DIR, f"kage_v2_{anim}_{idx}_col.png")
            bpy.ops.render.render(write_still=True)

    # Pass 2: Fast Part-ID render (0.05s/frame!) for crisp internal 1px pixel outlines
    for obj, grp in id_map.items():
        obj.data.materials.clear()
        obj.data.materials.append(id_colors[grp])

    for anim in ("idle", "attack"):
        for idx in range(4):
            apply_kage_frame(arm, anim, idx)
            bpy.context.scene.render.filepath = os.path.join(RENDER_DIR, f"kage_v2_{anim}_{idx}_id.png")
            bpy.ops.render.render(write_still=True)

    # Restore color materials & re-save clean .blend
    for obj, mats in orig_mats.items():
        obj.data.materials.clear()
        for m in mats: obj.data.materials.append(m)
    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(OUT_DIR, "poc_kage_v2.blend"))
    print("KAGE_V2_DONE")


if __name__ == "__main__":
    main()
