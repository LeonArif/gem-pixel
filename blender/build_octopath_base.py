import bpy
import bmesh
import math
import os
from mathutils import Vector, Euler

OUT_DIR = r"C:\gem roblok\blender"
RENDER_DIR = r"C:\Users\by\.gemini\antigravity-cli\brain\d51cc676-f921-4a31-82cf-0eac1a52bd50\scratch\blender_poc"
os.makedirs(OUT_DIR, exist_ok=True)
os.makedirs(RENDER_DIR, exist_ok=True)


def clear_scene():
    bpy.ops.wm.read_factory_settings(use_empty=True)


def make_cel_material(name, base_rgb, shadow_rgb, hi_rgb, emissive=0.0):
    mat = bpy.data.materials.new(name=name)
    mat.use_nodes = True
    nt = mat.node_tree
    nt.nodes.clear()

    out = nt.nodes.new("ShaderNodeOutputMaterial")
    out.location = (650, 0)

    if emissive > 0.0:
        em = nt.nodes.new("ShaderNodeEmission")
        em.inputs["Color"].default_value = (*base_rgb, 1.0)
        em.inputs["Strength"].default_value = emissive
        nt.links.new(em.outputs["Emission"], out.inputs["Surface"])
        return mat

    # Flat 3-band anime cel shader using Diffuse -> ShaderToRGB -> ColorRamp(CONSTANT)
    diff = nt.nodes.new("ShaderNodeBsdfDiffuse")
    diff.inputs["Color"].default_value = (1.0, 1.0, 1.0, 1.0)
    diff.location = (-300, 0)

    s2rgb = nt.nodes.new("ShaderNodeShaderToRGB")
    s2rgb.location = (-80, 0)

    ramp = nt.nodes.new("ShaderNodeValToRGB")
    ramp.location = (140, 0)
    ramp.color_ramp.interpolation = "CONSTANT"
    elts = ramp.color_ramp.elements
    elts[0].position = 0.0
    elts[0].color = (*shadow_rgb, 1.0)
    elts[1].position = 0.34
    elts[1].color = (*base_rgb, 1.0)
    e2 = elts.new(0.76)
    e2.color = (*hi_rgb, 1.0)

    # Emit directly so no extra ambient wash / AgX muddiness happens
    em = nt.nodes.new("ShaderNodeEmission")
    em.inputs["Strength"].default_value = 1.0
    em.location = (440, 0)

    nt.links.new(diff.outputs["BSDF"], s2rgb.inputs["Shader"])
    nt.links.new(s2rgb.outputs["Color"], ramp.inputs["Fac"])
    nt.links.new(ramp.outputs["Color"], em.inputs["Color"])
    nt.links.new(em.outputs["Emission"], out.inputs["Surface"])
    return mat


def create_tapered_limb(name, r_bot, r_top, length, segs=12, z_offset=0.0, sx=1.0, sy=1.0):
    mesh = bpy.data.meshes.new(name)
    bm = bmesh.new()
    # Create smooth tapered capsule-like cylinder along +Z from z_offset to z_offset + length
    rings = [
        (0.0, r_bot * 0.72),
        (0.08, r_bot * 1.02),
        (0.50, (r_bot + r_top) * 0.50),
        (0.92, r_top * 1.02),
        (1.0, r_top * 0.72),
    ]
    ring_verts = []
    for t, r in rings:
        z = z_offset + t * length
        vs = []
        for i in range(segs):
            ang = 2.0 * math.pi * i / segs
            vs.append(bm.verts.new((math.cos(ang) * r * sx, math.sin(ang) * r * sy, z)))
        ring_verts.append(vs)

    for r_idx in range(len(ring_verts) - 1):
        v0 = ring_verts[r_idx]
        v1 = ring_verts[r_idx + 1]
        for i in range(segs):
            ni = (i + 1) % segs
            bm.faces.new((v0[i], v0[ni], v1[ni], v1[i]))

    bm.faces.new(list(reversed(ring_verts[0])))
    bm.faces.new(ring_verts[-1])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    for f in bm.faces:
        f.smooth = True
    bm.to_mesh(mesh)
    bm.free()
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.collection.objects.link(obj)
    return obj


def create_anime_head(name):
    """Stylized Octopath/Anime head: sleek cranium, clean tapered anime chin, flat front face plane."""
    mesh = bpy.data.meshes.new(name)
    bm = bmesh.new()
    bmesh.ops.create_uvsphere(bm, u_segments=24, v_segments=16, radius=0.275)
    for v in bm.verts:
        x, y, z = v.co.x, v.co.y, v.co.z
        x *= 0.94
        y *= 0.92
        z *= 1.04
        if z < -0.04:
            t = min(1.0, (-z - 0.04) / 0.24)
            taper = 1.0 - 0.36 * (t ** 1.35)
            x *= taper
            y *= (1.0 - 0.20 * t)
            if x > 0:
                x += 0.022 * t
        if x > 0.20:
            x = 0.20 + (x - 0.20) * 0.52
        v.co = Vector((x, y, z + 0.285))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    for f in bm.faces:
        f.smooth = True
    bm.to_mesh(mesh)
    bm.free()
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.collection.objects.link(obj)
    return obj


def create_stylized_torso(name):
    """Tapered Octopath anime torso: strong shoulders, trim waist, subtle ribcage depth."""
    mesh = bpy.data.meshes.new(name)
    bm = bmesh.new()
    # Local Z from 0.0 (waist/pelvis) to 0.46 (collar/shoulders)
    # Character forward is +X, width is Y!
    profiles = [
        (0.00, 0.115, 0.155),  # pelvis base
        (0.10, 0.125, 0.175),  # hips
        (0.20, 0.105, 0.140),  # waist taper
        (0.34, 0.135, 0.195),  # chest/ribcage
        (0.43, 0.130, 0.210),  # shoulders
        (0.47, 0.085, 0.115),  # collar top
    ]
    segs = 16
    rings = []
    for z, rx, ry in profiles:
        vs = []
        for i in range(segs):
            ang = 2.0 * math.pi * i / segs
            vs.append(bm.verts.new((math.cos(ang) * rx, math.sin(ang) * ry, z)))
        rings.append(vs)

    for r_idx in range(len(rings) - 1):
        v0, v1 = rings[r_idx], rings[r_idx + 1]
        for i in range(segs):
            ni = (i + 1) % segs
            bm.faces.new((v0[i], v0[ni], v1[ni], v1[i]))
    bm.faces.new(list(reversed(rings[0])))
    bm.faces.new(rings[-1])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    for f in bm.faces:
        f.smooth = True
    bm.to_mesh(mesh)
    bm.free()
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.collection.objects.link(obj)
    return obj


def create_boot(name):
    """Grounded stylized boot extending forward along +X."""
    mesh = bpy.data.meshes.new(name)
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1.0)
    for v in bm.verts:
        x, y, z = v.co.x, v.co.y, v.co.z
        # Stretch forward (+X), slim width (Y), compact height (Z)
        x = (x + 0.18) * 0.26
        y = y * 0.13
        z = (z + 0.5) * 0.12
        # Taper toe slightly on top
        if x > 0.06 and z > 0.06:
            z *= 0.72
            y *= 0.85
        v.co = Vector((x, y, z))
    bmesh.ops.bevel(bm, geom=list(bm.edges), offset=0.018, segments=2, affect="EDGES")
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    for f in bm.faces:
        f.smooth = True
    bm.to_mesh(mesh)
    bm.free()
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.collection.objects.link(obj)
    return obj


def build_octopath_rig():
    """
    Master Octopath Proportion Rig (facing +X, right side = -Y, left side = +Y):
    Total bare height = 1.82m (Head 0.67m = 36.8%, Torso 0.48m = 26.4%, Legs 0.67m = 36.8% -> 2.72 heads!)
    """
    arm_data = bpy.data.armatures.new("OctopathRigData")
    arm_obj = bpy.data.objects.new("OctopathRig", arm_data)
    bpy.context.collection.objects.link(arm_obj)
    bpy.context.view_layer.objects.active = arm_obj
    bpy.ops.object.mode_set(mode="EDIT")

    eb = arm_data.edit_bones

    def add_bone(name, head, tail, parent=None, connected=False):
        b = eb.new(name)
        b.head = Vector(head)
        b.tail = Vector(tail)
        if parent:
            b.parent = eb[parent]
            b.use_connect = connected
        return b

    add_bone("Root", (0, 0, 0.0), (0, 0, 0.20))
    add_bone("Pelvis", (0, 0, 0.65), (0, 0, 0.80), "Root")
    add_bone("Torso", (0, 0, 0.67), (0, 0, 1.13), "Pelvis")
    add_bone("Neck", (0, 0, 1.12), (0, 0, 1.19), "Torso")
    add_bone("Head", (0, 0, 1.16), (0, 0, 1.82), "Neck")

    # Left (+Y = far side from camera at -Y) and Right (-Y = near side to camera at -Y)
    for side, sy in [("L", 1.0), ("R", -1.0)]:
        add_bone(f"UpperArm.{side}", (0, sy * 0.22, 1.06), (0, sy * 0.25, 0.80), "Torso")
        add_bone(f"Forearm.{side}", (0, sy * 0.25, 0.80), (0, sy * 0.25, 0.56), f"UpperArm.{side}", True)
        add_bone(f"Hand.{side}", (0, sy * 0.25, 0.56), (0, sy * 0.25, 0.46), f"Forearm.{side}", True)

        add_bone(f"Thigh.{side}", (0, sy * 0.11, 0.65), (0, sy * 0.12, 0.35), "Pelvis")
        add_bone(f"Shin.{side}", (0, sy * 0.12, 0.35), (0, sy * 0.12, 0.09), f"Thigh.{side}", True)
        add_bone(f"Foot.{side}", (0, sy * 0.12, 0.09), (0.14, sy * 0.12, 0.04), f"Shin.{side}", False)

    bpy.ops.object.mode_set(mode="OBJECT")
    return arm_obj


def attach_to_bone(obj, arm_obj, bone_name, local_loc=(0, 0, 0), local_rot=(0, 0, 0)):
    obj.parent = arm_obj
    obj.parent_type = "BONE"
    obj.parent_bone = bone_name
    # Bone parenting places child at bone TAIL by default; shift back by -bone.length along bone's local Y!
    bone = arm_obj.data.bones[bone_name]
    obj.matrix_parent_inverse.identity()
    # Compute exact world-aligned placement relative to bone head using world matrix before parenting:
    # Easier & exact: place object in world space matching bone head, then bind cleanly.
    bpy.context.view_layer.update()
    # Reset parent properly with matrix_parent_inverse so object sits at world coords!
    obj.parent = None
    obj.location = Vector(local_loc)
    obj.rotation_euler = Euler(local_rot, "XYZ")
    bpy.context.view_layer.update()

    # Exact Blender bone parenting keeping world transform:
    pbone = arm_obj.pose.bones[bone_name]
    bone_mat = arm_obj.matrix_world @ pbone.matrix
    # Blender bone-parent space has origin at bone TAIL (shift +Y by bone.length in bone local space)
    tail_offset = Vector((0, bone.length, 0))
    from mathutils import Matrix
    parent_mat = bone_mat @ Matrix.Translation(tail_offset)
    obj.parent = arm_obj
    obj.parent_type = "BONE"
    obj.parent_bone = bone_name
    obj.matrix_parent_inverse = parent_mat.inverted()


def populate_base_mannequin_meshes(arm_obj):
    mat_head = make_cel_material("Mannequin_Head", (0.95, 0.87, 0.80), (0.72, 0.58, 0.54), (1.0, 0.96, 0.92))
    mat_torso = make_cel_material("Mannequin_Torso", (0.42, 0.46, 0.58), (0.24, 0.26, 0.36), (0.62, 0.67, 0.78))
    mat_limb = make_cel_material("Mannequin_Limb", (0.58, 0.62, 0.72), (0.34, 0.36, 0.46), (0.78, 0.82, 0.90))
    mat_boot = make_cel_material("Mannequin_Boot", (0.26, 0.28, 0.36), (0.14, 0.15, 0.22), (0.42, 0.45, 0.54))
    mat_eye = make_cel_material("Mannequin_EyeGuide", (0.18, 0.22, 0.34), (0.12, 0.14, 0.24), (0.32, 0.38, 0.52))

    # Head
    head = create_anime_head("Base_Head")
    head.data.materials.append(mat_head)
    attach_to_bone(head, arm_obj, "Head", (0, 0, 1.15))

    # Clean eye-line guide blocks on mannequin face (+X front) so facial direction & eye scale are obvious
    for sy in (-0.082, 0.082):
        bpy.ops.mesh.primitive_cube_add(size=1.0)
        e = bpy.context.active_object
        e.name = f"Base_EyeGuide_{'R' if sy < 0 else 'L'}"
        e.scale = (0.04, 0.052, 0.078)
        e.data.materials.append(mat_eye)
        attach_to_bone(e, arm_obj, "Head", (0.215, sy, 1.355))

    # Neck
    neck = create_tapered_limb("Base_Neck", 0.075, 0.072, 0.10)
    neck.data.materials.append(mat_head)
    attach_to_bone(neck, arm_obj, "Neck", (0, 0, 1.10))

    # Torso
    torso = create_stylized_torso("Base_Torso")
    torso.data.materials.append(mat_torso)
    attach_to_bone(torso, arm_obj, "Torso", (0, 0, 0.66))

    # Limbs
    for side, sy in [("L", 1.0), ("R", -1.0)]:
        ua = create_tapered_limb(f"Base_UpperArm.{side}", 0.068, 0.080, 0.27)
        ua.data.materials.append(mat_limb)
        attach_to_bone(ua, arm_obj, f"UpperArm.{side}", (0, sy * 0.22, 0.80))

        fa = create_tapered_limb(f"Base_Forearm.{side}", 0.056, 0.066, 0.25)
        fa.data.materials.append(mat_limb)
        attach_to_bone(fa, arm_obj, f"Forearm.{side}", (0, sy * 0.25, 0.56))

        bpy.ops.mesh.primitive_uv_sphere_add(segments=12, ring_count=8, radius=0.068)
        hand = bpy.context.active_object
        hand.name = f"Base_Hand.{side}"
        hand.data.materials.append(mat_head)
        attach_to_bone(hand, arm_obj, f"Hand.{side}", (0, sy * 0.25, 0.52))

        th = create_tapered_limb(f"Base_Thigh.{side}", 0.084, 0.104, 0.32)
        th.data.materials.append(mat_limb)
        attach_to_bone(th, arm_obj, f"Thigh.{side}", (0, sy * 0.115, 0.35))

        sh = create_tapered_limb(f"Base_Shin.{side}", 0.068, 0.082, 0.29)
        sh.data.materials.append(mat_limb)
        attach_to_bone(sh, arm_obj, f"Shin.{side}", (0, sy * 0.12, 0.07))

        boot = create_boot(f"Base_Boot.{side}")
        boot.data.materials.append(mat_boot)
        attach_to_bone(boot, arm_obj, f"Foot.{side}", (0.01, sy * 0.12, 0.0))


def setup_pixel_camera_and_lighting(res=128, ortho_scale=2.70):
    scene = bpy.context.scene
    scene.render.engine = "BLENDER_EEVEE_NEXT"
    scene.eevee.taa_render_samples = 1
    scene.eevee.use_taa_reprojection = False
    scene.render.resolution_x = res
    scene.render.resolution_y = res
    scene.render.resolution_percentage = 100
    scene.render.film_transparent = True
    scene.render.filter_size = 0.01
    scene.render.image_settings.file_format = "PNG"
    scene.render.image_settings.color_mode = "RGBA"

    # CRITICAL: Standard color management (never AgX/Filmic for crisp pixel art!)
    scene.view_settings.view_transform = "Standard"
    scene.view_settings.look = "None"
    scene.view_settings.exposure = 0.0

    # Pure clean directional Sun key light from upper-front-left (classic 16-bit JRPG light direction)
    sun_data = bpy.data.lights.new("KeySun", type="SUN")
    sun_data.energy = 3.2
    sun_obj = bpy.data.objects.new("KeySun", sun_data)
    bpy.context.collection.objects.link(sun_obj)
    sun_obj.rotation_euler = Euler((math.radians(42), math.radians(-22), math.radians(38)), "XYZ")

    # Subtle world ambient so shadows never clip to pure dead black
    world = bpy.data.worlds.new("PixelWorld")
    scene.world = world
    world.use_nodes = True
    bg = world.node_tree.nodes.get("Background")
    if bg:
        bg.inputs["Color"].default_value = (0.18, 0.18, 0.22, 1.0)
        bg.inputs["Strength"].default_value = 0.35

    # Orthographic side-3/4 battle camera (character faces +X, turned ~25 deg toward -Y camera!)
    cam_data = bpy.data.cameras.new("PixelCam")
    cam_data.type = "ORTHO"
    cam_data.ortho_scale = ortho_scale
    cam_obj = bpy.data.objects.new("PixelCam", cam_data)
    bpy.context.collection.objects.link(cam_obj)
    cam_obj.location = Vector((0.05, -6.5, 1.12))
    cam_obj.rotation_euler = Euler((math.radians(86), 0.0, 0.0), "XYZ")
    scene.camera = cam_obj


def reset_pose(arm_obj):
    arm_obj.rotation_euler = Euler((0, 0, 0), "XYZ")
    for pb in arm_obj.pose.bones:
        pb.rotation_mode = "QUATERNION"
        pb.rotation_quaternion = (1.0, 0.0, 0.0, 0.0)
        pb.location = Vector((0, 0, 0))


def set_bone_rot(arm_obj, name, wx_deg, wy_deg, wz_deg):
    """Apply intuitive WORLD-AXIS rotation (X=side-spread, Y=forward/back swing, Z=horizontal twist) to any bone."""
    pb = arm_obj.pose.bones[name]
    bone = arm_obj.data.bones[name]
    pb.rotation_mode = "QUATERNION"
    # Convert world-space Euler delta into bone's exact rest-local frame
    b_rot = bone.matrix_local.to_3x3()
    w_rot = Euler((math.radians(wx_deg), math.radians(wy_deg), math.radians(wz_deg)), "XYZ").to_matrix()
    local_rot = b_rot.inverted() @ w_rot @ b_rot
    pb.rotation_quaternion = local_rot.to_quaternion()


def set_bone_world_offset(arm_obj, name, dx, dy, dz):
    pb = arm_obj.pose.bones[name]
    bone = arm_obj.data.bones[name]
    b_rot = bone.matrix_local.to_3x3()
    pb.location = b_rot.inverted() @ Vector((dx, dy, dz))


def apply_pose(arm_obj, pose_name):
    reset_pose(arm_obj)
    # Base 3/4 battle turn around World Z (turn character -28 deg toward camera at -Y so chest & eyes read cleanly!)
    arm_obj.rotation_euler = Euler((0, 0, math.radians(-28)), "XYZ")

    if pose_name == "caster":
        # Relaxed upright Octopath caster stance: slight weight shift, front arm raised holding lantern/orb
        set_bone_world_offset(arm_obj, "Pelvis", 0, 0, -0.02)
        set_bone_rot(arm_obj, "Torso", 0, -4, 6)
        set_bone_rot(arm_obj, "Head", 0, 4, -8)
        set_bone_rot(arm_obj, "Thigh.L", 0, -14, 0)  # front leg forward (+X)
        set_bone_rot(arm_obj, "Shin.L", 0, 14, 0)
        set_bone_rot(arm_obj, "Thigh.R", 0, 14, 0)   # back leg back (-X)
        set_bone_rot(arm_obj, "Shin.R", 0, -10, 0)
        set_bone_rot(arm_obj, "UpperArm.L", 10, -42, 0)  # raised forward (+X)
        set_bone_rot(arm_obj, "Forearm.L", 0, -38, 0)
        set_bone_rot(arm_obj, "UpperArm.R", -12, 16, 0)  # relaxed back
        set_bone_rot(arm_obj, "Forearm.R", 0, -28, 0)

    elif pose_name == "sword":
        # Classic Octopath / Kage grounded sword stance: wide planted legs, slight lean, right arm poised forward
        set_bone_world_offset(arm_obj, "Pelvis", 0, 0, -0.05)
        set_bone_rot(arm_obj, "Torso", 0, 8, -12)
        set_bone_rot(arm_obj, "Head", 0, -6, 14)
        set_bone_rot(arm_obj, "Thigh.L", 0, -24, 0)
        set_bone_rot(arm_obj, "Shin.L", 0, 26, 0)
        set_bone_rot(arm_obj, "Thigh.R", 0, 22, 0)
        set_bone_rot(arm_obj, "Shin.R", 0, -18, 0)
        set_bone_rot(arm_obj, "UpperArm.R", -16, 22, 0)
        set_bone_rot(arm_obj, "Forearm.R", 0, -56, 0)
        set_bone_rot(arm_obj, "UpperArm.L", 16, -22, 0)
        set_bone_rot(arm_obj, "Forearm.L", 0, -34, 0)

    elif pose_name == "brawler":
        # Dynamic athletic boxing guard: knees bent wide, torso forward, both fists raised high in guard!
        set_bone_world_offset(arm_obj, "Pelvis", 0, 0, -0.09)
        set_bone_rot(arm_obj, "Torso", 0, 14, -10)
        set_bone_rot(arm_obj, "Head", 0, -12, 10)
        set_bone_rot(arm_obj, "Thigh.L", 0, -34, 0)
        set_bone_rot(arm_obj, "Shin.L", 0, 42, 0)
        set_bone_rot(arm_obj, "Thigh.R", 0, 28, 0)
        set_bone_rot(arm_obj, "Shin.R", 0, -24, 0)
        set_bone_rot(arm_obj, "UpperArm.R", -22, -32, 0)
        set_bone_rot(arm_obj, "Forearm.R", 0, -86, 0)
        set_bone_rot(arm_obj, "UpperArm.L", 18, -58, 0)
        set_bone_rot(arm_obj, "Forearm.L", 0, -78, 0)

    bpy.context.view_layer.update()


def main():
    clear_scene()
    arm = build_octopath_rig()
    populate_base_mannequin_meshes(arm)
    setup_pixel_camera_and_lighting(res=128, ortho_scale=2.70)

    # Save clean rest-pose Master Base Rig .blend
    reset_pose(arm)
    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(OUT_DIR, "octopath_base_rig.blend"))

    # Render 3 distinct archetype poses from the EXACT SAME empty base rig!
    for pose in ("caster", "sword", "brawler"):
        apply_pose(arm, pose)
        out_path = os.path.join(RENDER_DIR, f"base_mannequin_{pose}_raw.png")
        bpy.context.scene.render.filepath = out_path
        bpy.ops.render.render(write_still=True)
        print("RENDERED:", out_path)


if __name__ == "__main__":
    main()
