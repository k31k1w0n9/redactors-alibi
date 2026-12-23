"""Builds 2 realistic, anatomically accurate, clothed, 53-bone rigged 1968 bureau
characters (Corinne Marsh #ADM-04 and Tomas Reyes #ARC-17) using Blender
4.2.23 LTS, MPFB v2.0.18, and 100% CC0 MakeHuman asset packs + photographic
CC0 skins + seamless procedural micro-pore skin normal map + real woven wool
suits + wet-specular eyes + relaxed curled hands + flush crimson pins.
"""
import importlib
import math
import os
import sys

SCRIPT_DIR = os.path.dirname(os.path.abspath(__file__))
if SCRIPT_DIR not in sys.path:
    sys.path.insert(0, SCRIPT_DIR)

import bpy
from mathutils import Euler, Matrix, Quaternion, Vector
import blender_common as bc


def _dyn_import(pkg_suffix: str, symbol: str):
    for mod_name in list(sys.modules):
        if mod_name.endswith(pkg_suffix):
            mod = importlib.import_module(mod_name)
            if hasattr(mod, symbol):
                return getattr(mod, symbol)
    raise RuntimeError(f"Could not dynamically import {pkg_suffix}.{symbol} from MPFB2")


HumanService = _dyn_import("mpfb.services.humanservice", "HumanService")
TargetService = _dyn_import("mpfb.services.targetservice", "TargetService")
AssetService = _dyn_import("mpfb.services.assetservice", "AssetService")
HumanObjectProperties = _dyn_import("mpfb.entities.objectproperties", "HumanObjectProperties")

MARSH_SKIN_DIFF = os.path.join(
    bc.MPFB_ASSETS_DIR, "skins", "middleage_caucasian_female", "middleage_lightskinned_female_diffuse.png"
)
REYES_SKIN_DIFF = os.path.join(
    bc.MPFB_ASSETS_DIR, "skins", "young_caucasian_male", "young_lightskinned_male_diffuse.png"
)


def _reset_scene_keep_mpfb() -> None:
    bpy.ops.object.select_all(action="SELECT")
    bpy.ops.object.delete(use_global=True)
    for col in (bpy.data.meshes, bpy.data.armatures, bpy.data.materials, bpy.data.images, bpy.data.lights, bpy.data.cameras):
        for item in list(col):
            if item.users == 0:
                col.remove(item)


def _ensure_skin_micro_normal() -> str:
    """Generates a seamless 512x512 tangent-space micro-pore skin normal PNG
    via numpy (no Pillow needed) so skin reads organically under chiaroscuro.
    """
    os.makedirs(bc.TINTED_TEX_DIR, exist_ok=True)
    out_path = os.path.join(bc.TINTED_TEX_DIR, "skin_micro_normal.png")
    if os.path.exists(out_path) and os.path.getsize(out_path) > 4096:
        return out_path
    import numpy as np

    size = 512
    rng = np.random.default_rng(1968)
    # Periodic multi-octave pore noise synthesized directly in FFT space
    fy = np.fft.fftfreq(size)[:, None]
    fx = np.fft.fftfreq(size)[None, :]
    freq = np.sqrt(fx * fx + fy * fy)
    # Band-pass centered around fine skin pores (~25-95 cycles per tile)
    band_fine = np.exp(-0.5 * ((freq - 0.14) / 0.055) ** 2)
    band_mid = np.exp(-0.5 * ((freq - 0.055) / 0.025) ** 2) * 0.55
    spectrum = (rng.normal(size=(size, size)) + 1j * rng.normal(size=(size, size))) * (band_fine + band_mid)
    spectrum[0, 0] = 0.0
    h = np.fft.ifft2(spectrum).real
    h = (h - h.mean()) / (h.std() + 1e-6)

    # Central-difference gradients wrapped seamlessly across tile edges
    dx = (np.roll(h, -1, axis=1) - np.roll(h, 1, axis=1)) * 0.22
    dy = (np.roll(h, -1, axis=0) - np.roll(h, 1, axis=0)) * 0.22
    nx = -dx
    ny = -dy
    nz = np.ones_like(h)
    inv_len = 1.0 / np.sqrt(nx * nx + ny * ny + nz * nz)
    rgb = np.stack([nx * inv_len * 0.5 + 0.5, ny * inv_len * 0.5 + 0.5, nz * inv_len * 0.5 + 0.5], axis=-1)
    rgba = np.concatenate([np.clip(rgb, 0.0, 1.0), np.ones((size, size, 1), dtype=np.float32)], axis=-1).astype(np.float32)

    img = bpy.data.images.new("skin_micro_normal.png", width=size, height=size, alpha=False)
    img.pixels.foreach_set(rgba.ravel())
    img.filepath_raw = out_path
    img.file_format = "PNG"
    img.save()
    bpy.data.images.remove(img)
    return out_path


def _apply_realistic_skin(basemesh, diffuse_path: str, tag: str) -> None:
    """Applies a real CC0 MakeHuman photographic skin diffuse texture + subtle
    seamless micro-pore normal map + soft Cycles SSS (clean glTF 2.0 export).
    """
    if not os.path.exists(diffuse_path):
        raise FileNotFoundError(f"Missing MakeHuman CC0 skin diffuse texture: {diffuse_path}")
    normal_path = _ensure_skin_micro_normal()

    mat = bpy.data.materials.new(name=f"mat_{tag}_skin_pbr")
    mat.use_nodes = True
    nt = mat.node_tree
    nt.nodes.clear()

    out = nt.nodes.new("ShaderNodeOutputMaterial")
    out.location = (520, 0)
    bsdf = nt.nodes.new("ShaderNodeBsdfPrincipled")
    bsdf.location = (180, 0)
    nt.links.new(bsdf.outputs["BSDF"], out.inputs["Surface"])

    diff_img = bpy.data.images.load(diffuse_path, check_existing=True)
    diff_img.colorspace_settings.name = "sRGB"
    # Very gentle naturalization (keep real lips, eyelids, warmth & shading!)
    diff_node = nt.nodes.new("ShaderNodeTexImage")
    diff_node.location = (-320, 220)
    diff_node.image = diff_img
    nt.links.new(diff_node.outputs["Color"], bsdf.inputs["Base Color"])

    nrm_coord = nt.nodes.new("ShaderNodeTexCoord")
    nrm_coord.location = (-780, -200)
    nrm_map = nt.nodes.new("ShaderNodeMapping")
    nrm_map.location = (-580, -200)
    nrm_map.inputs["Scale"].default_value = (12.0, 12.0, 1.0)
    nrm_img = bpy.data.images.load(normal_path, check_existing=True)
    nrm_img.colorspace_settings.name = "Non-Color"
    nrm_tex = nt.nodes.new("ShaderNodeTexImage")
    nrm_tex.location = (-320, -200)
    nrm_tex.image = nrm_img
    nrm_node = nt.nodes.new("ShaderNodeNormalMap")
    nrm_node.location = (-60, -200)
    nrm_node.inputs["Strength"].default_value = 0.18
    nt.links.new(nrm_coord.outputs["UV"], nrm_map.inputs["Vector"])
    nt.links.new(nrm_map.outputs["Vector"], nrm_tex.inputs["Vector"])
    nt.links.new(nrm_tex.outputs["Color"], nrm_node.inputs["Color"])
    nt.links.new(nrm_node.outputs["Normal"], bsdf.inputs["Normal"])

    bsdf.inputs["Roughness"].default_value = 0.44
    if "Specular IOR Level" in bsdf.inputs:
        bsdf.inputs["Specular IOR Level"].default_value = 0.48
    if "Subsurface Weight" in bsdf.inputs:
        bsdf.inputs["Subsurface Weight"].default_value = 0.26
    if "Subsurface Scale" in bsdf.inputs:
        bsdf.inputs["Subsurface Scale"].default_value = 0.014
    if "Subsurface Radius" in bsdf.inputs:
        bsdf.inputs["Subsurface Radius"].default_value = (1.0, 0.35, 0.20)

    basemesh.data.materials.clear()
    basemesh.data.materials.append(mat)


def _find_upstream_tex_image(socket):
    """Follows Base Color link directly or through a MIX/MIX_RGB node to find
    the real source ShaderNodeTexImage (so MPFB2 suit textures are never lost).
    """
    visited = set()
    cur = socket
    while cur is not None and cur.is_linked:
        node = cur.links[0].from_node
        if node in visited:
            break
        visited.add(node)
        if node.type == "TEX_IMAGE" and node.image is not None:
            return node.image
        if node.type in ("MIX_RGB", "MIX"):
            # MPFB2 connects diffuse texture to Color2 / B
            next_sock = None
            for cand in ("Color2", "B", "Color1", "A"):
                inp = node.inputs.get(cand)
                if inp is not None and inp.is_linked:
                    next_sock = inp
                    break
            cur = next_sock
        else:
            break
    return None


def _grade_material_keep_alpha(
    obj,
    tint_hex: str = None,
    tint_strength: float = 0.0,
    sat_mul: float = 1.0,
    val_mul: float = 1.0,
    roughness: float = 0.72,
    metallic: float = 0.0,
    specular: float = 0.28,
    coat_weight: float = 0.0,
    coat_roughness: float = 0.02,
    unlink_rough_spec: bool = False,
    solid_color_hex: str = None,
    tag: str = "x",
) -> None:
    """Restyles MakeHuman/MPFB2 materials cleanly for glTF 2.0 export:
    - Traces upstream through MIX/MIX_RGB nodes to keep real cloth/hair/eye textures
    - Plugs graded PNG directly into Base Color (never drops textures on export!)
    - Preserves Alpha & Normal sockets
    - Optionally unlinks noisy specular-to-roughness chains (fixes vinyl suits)
    """
    for slot_idx, slot in enumerate(obj.material_slots):
        mat = slot.material
        if mat is None or not mat.use_nodes:
            continue
        nt = mat.node_tree
        bsdf = next((n for n in nt.nodes if n.type == "BSDF_PRINCIPLED"), None)
        if bsdf is None:
            continue

        if unlink_rough_spec:
            for sock_name in ("Roughness", "Specular IOR Level"):
                if sock_name in bsdf.inputs:
                    for lk in list(bsdf.inputs[sock_name].links):
                        nt.links.remove(lk)

        if "Roughness" in bsdf.inputs and not bsdf.inputs["Roughness"].is_linked:
            bsdf.inputs["Roughness"].default_value = roughness
        if "Metallic" in bsdf.inputs and not bsdf.inputs["Metallic"].is_linked:
            bsdf.inputs["Metallic"].default_value = metallic
        if "Specular IOR Level" in bsdf.inputs and not bsdf.inputs["Specular IOR Level"].is_linked:
            bsdf.inputs["Specular IOR Level"].default_value = specular
        if "Coat Weight" in bsdf.inputs:
            bsdf.inputs["Coat Weight"].default_value = coat_weight
        if "Coat Roughness" in bsdf.inputs:
            bsdf.inputs["Coat Roughness"].default_value = coat_roughness

        if "Base Color" in bsdf.inputs:
            bc_in = bsdf.inputs["Base Color"]
            if solid_color_hex is not None:
                for lk in list(bc_in.links):
                    nt.links.remove(lk)
                bc_in.default_value = bc.hex_to_rgba(solid_color_hex, 1.0)
            else:
                orig_img = _find_upstream_tex_image(bc_in)
                if orig_img is not None:
                    need_grade = (
                        (tint_hex and tint_strength > 0.0)
                        or abs(sat_mul - 1.0) > 0.01
                        or abs(val_mul - 1.0) > 0.01
                    )
                    final_img = orig_img
                    if need_grade:
                        graded = bc.grade_image_pixels(
                            orig_img,
                            f"{tag}_{slot_idx}.png",
                            tint_hex=tint_hex,
                            tint_strength=tint_strength,
                            sat_mul=sat_mul,
                            val_mul=val_mul,
                        )
                        if graded is not None:
                            final_img = graded
                    for lk in list(bc_in.links):
                        nt.links.remove(lk)
                    tex_node = nt.nodes.new("ShaderNodeTexImage")
                    tex_node.location = (-360, 220)
                    tex_node.image = final_img
                    nt.links.new(tex_node.outputs["Color"], bc_in)

        # Clean NORMAL_MAP -> BUMP -> Normal into direct NORMAL_MAP -> Normal for glTF export
        if "Normal" in bsdf.inputs and bsdf.inputs["Normal"].is_linked:
            n_src = bsdf.inputs["Normal"].links[0].from_node
            if n_src.type == "BUMP" and n_src.inputs.get("Normal") and n_src.inputs["Normal"].is_linked:
                upstream_nrm = n_src.inputs["Normal"].links[0].from_socket
                nt.links.new(upstream_nrm, bsdf.inputs["Normal"])


def _safe_add_asset(basemesh, subdir: str, filename: str, asset_type: str):
    path = AssetService.find_asset_absolute_path(filename, asset_subdir=subdir)
    if path is None:
        print(f"[WARN] Missing MPFB asset: {subdir}/{filename}")
        return None
    return HumanService.add_mhclo_asset(path, basemesh, asset_type=asset_type, set_up_rigging=True)


def _orient_character_front_neg_y(rig) -> None:
    rig.location = Vector((0.0, 0.0, 0.0))


def _rotate_pose_bone_world_axis(rig, bname: str, axis_world: Vector, angle_deg: float) -> None:
    pb = rig.pose.bones.get(bname)
    if pb is None or axis_world.length < 1e-5 or abs(angle_deg) < 0.01:
        return
    q = Quaternion(axis_world.normalized(), math.radians(angle_deg)).to_matrix().to_4x4()
    mat_local = pb.matrix.copy()
    head_pos = mat_local.translation.copy()
    rot_centered = mat_local.copy()
    rot_centered.translation = Vector((0.0, 0.0, 0.0))
    posed = q @ rot_centered
    posed.translation = head_pos
    pb.matrix = posed
    bpy.context.view_layer.update()


def _relax_a_pose_and_bake(rig, meshes: list, arm_drop_deg: float = 42.0, elbow_bend_deg: float = 10.0) -> None:
    """Relaxes A-pose arms and curls fingers naturally inward toward the palms,
    flattens shape keys, applies MASK (strips hidden skin) & ARMATURE permanently,
    bakes posed state as Frame 0 rest pose, and re-attaches Armature modifiers.
    """
    bpy.ops.object.select_all(action="DESELECT")
    rig.select_set(True)
    bpy.context.view_layer.objects.active = rig
    bpy.ops.object.mode_set(mode="POSE")

    def rot_bone_world(bname: str, rx_deg: float = 0.0, ry_deg: float = 0.0, rz_deg: float = 0.0):
        pb = rig.pose.bones.get(bname)
        if pb is None:
            return
        rot_world = Euler((math.radians(rx_deg), math.radians(ry_deg), math.radians(rz_deg)), "XYZ").to_matrix().to_4x4()
        mat_local = pb.matrix.copy()
        head_pos = mat_local.translation.copy()
        rot_centered = mat_local.copy()
        rot_centered.translation = Vector((0.0, 0.0, 0.0))
        posed = rot_world @ rot_centered
        posed.translation = head_pos
        pb.matrix = posed
        bpy.context.view_layer.update()

    for side in ("l", "r"):
        sign_x = 1.0 if side == "l" else -1.0
        cb = rig.pose.bones.get(f"clavicle_{side}")
        if cb is not None:
            cdx = cb.tail.x - cb.head.x
            csign_y = 1.0 if cdx > 0.0 else -1.0
            rot_bone_world(f"clavicle_{side}", ry_deg=csign_y * 5.0)
        ub = rig.pose.bones.get(f"upperarm_{side}")
        if ub is not None:
            dx = ub.tail.x - ub.head.x
            sign_y = 1.0 if dx > 0.0 else -1.0
            rot_bone_world(f"upperarm_{side}", ry_deg=sign_y * arm_drop_deg, rx_deg=-4.0)
        lb = rig.pose.bones.get(f"lowerarm_{side}")
        if lb is not None:
            dx = lb.tail.x - lb.head.x
            sign_y = 1.0 if dx > 0.0 else -1.0
            rot_bone_world(f"lowerarm_{side}", ry_deg=sign_y * 5.0, rx_deg=-elbow_bend_deg)
        hb = rig.pose.bones.get(f"hand_{side}")
        if hb is not None:
            # Slight inward wrist roll so hands sit naturally beside thighs
            rot_bone_world(f"hand_{side}", rx_deg=-6.0, rz_deg=-sign_x * 8.0)

        # Curl fingers gently inward toward palm using geometric cross product
        inward_palm = Vector((-sign_x, 0.0, 0.0))
        for finger, base_ang in (("index", 16.0), ("middle", 20.0), ("ring", 22.0), ("pinky", 24.0)):
            for seg_i, mult in ((1, 0.85), (2, 1.0), (3, 0.75)):
                fname = f"{finger}_0{seg_i}_{side}"
                fb = rig.pose.bones.get(fname)
                if fb is None:
                    continue
                fdir = (fb.tail - fb.head).normalized()
                axis = fdir.cross(inward_palm)
                if axis.length > 0.05:
                    _rotate_pose_bone_world_axis(rig, fname, axis, base_ang * mult)
        for seg_i, ang in ((2, 14.0), (3, 12.0)):
            tname = f"thumb_0{seg_i}_{side}"
            tb = rig.pose.bones.get(tname)
            if tb is None:
                continue
            tdir = (tb.tail - tb.head).normalized()
            axis = tdir.cross(Vector((-sign_x, 0.25, -0.35)).normalized())
            if axis.length > 0.05:
                _rotate_pose_bone_world_axis(rig, tname, axis, ang)

    bpy.ops.object.mode_set(mode="OBJECT")

    # Flatten shape keys so MASK & ARMATURE apply cleanly
    for m in meshes:
        if m.type != "MESH":
            continue
        bpy.ops.object.select_all(action="DESELECT")
        m.select_set(True)
        bpy.context.view_layer.objects.active = m
        if m.data.shape_keys is not None and len(m.data.shape_keys.key_blocks) > 0:
            depsgraph = bpy.context.evaluated_depsgraph_get()
            saved_arm = [(mod, mod.show_viewport) for mod in m.modifiers if mod.type == "ARMATURE"]
            saved_mask = [(mod, mod.show_viewport) for mod in m.modifiers if mod.type == "MASK"]
            for mod, _ in saved_arm + saved_mask:
                mod.show_viewport = False
            bpy.context.view_layer.update()
            eval_obj = m.evaluated_get(depsgraph)
            eval_mesh = eval_obj.to_mesh()
            if len(eval_mesh.vertices) == len(m.data.vertices):
                coords = [0.0] * (len(eval_mesh.vertices) * 3)
                eval_mesh.vertices.foreach_get("co", coords)
                eval_obj.to_mesh_clear()
                m.shape_key_clear()
                m.data.vertices.foreach_set("co", coords)
                m.data.update()
            else:
                eval_obj.to_mesh_clear()
                m.shape_key_clear()
            for mod, st in saved_arm + saved_mask:
                mod.show_viewport = st
            bpy.context.view_layer.update()

        for mod in list(m.modifiers):
            if mod.type == "MASK":
                try:
                    bpy.ops.object.modifier_apply(modifier=mod.name)
                except Exception as exc:
                    print(f"[WARN] Could not apply mask {mod.name} on {m.name}: {exc}")
        for mod in list(m.modifiers):
            if mod.type == "ARMATURE":
                try:
                    bpy.ops.object.modifier_apply(modifier=mod.name)
                except Exception as exc:
                    print(f"[WARN] Could not apply armature {mod.name} on {m.name}: {exc}")

    bpy.ops.object.select_all(action="DESELECT")
    rig.select_set(True)
    bpy.context.view_layer.objects.active = rig
    bpy.ops.object.mode_set(mode="POSE")
    bpy.ops.pose.armature_apply(selected=False)
    bpy.ops.object.mode_set(mode="OBJECT")

    for m in meshes:
        if m.type != "MESH":
            continue
        mod = m.modifiers.new(name="Armature", type="ARMATURE")
        mod.object = rig
        m.parent = rig


def _ground_rig_to_zero(rig, meshes: list) -> None:
    mn, mx = bc.compute_bounds(meshes)
    rig.location.z += -mn.z
    bpy.ops.object.select_all(action="DESELECT")
    rig.select_set(True)
    bpy.context.view_layer.objects.active = rig
    bpy.ops.object.transform_apply(location=True, rotation=False, scale=False)
    bpy.context.view_layer.update()


def _find_cloth_front_y(objs: list, x: float, z: float, radius: float = 0.05) -> float:
    """Samples world-space vertices of clothing meshes near (x, z) to return
    the front-most Y coordinate (facing -Y in Blender / +Z in Godot).
    """
    bpy.context.view_layer.update()
    best_y = None
    for obj in objs:
        if obj is None or obj.type != "MESH":
            continue
        mw = obj.matrix_world
        for v in obj.data.vertices:
            wc = mw @ v.co
            if abs(wc.x - x) <= radius and abs(wc.z - z) <= radius:
                if best_y is None or wc.y < best_y:
                    best_y = wc.y
    return best_y if best_y is not None else -0.14


def _attach_rigid_accessory_to_bone(acc_obj, rig, bone_name: str, world_loc: tuple, world_rot_deg: tuple = (0.0, 0.0, 0.0)) -> None:
    acc_obj.location = Vector(world_loc)
    acc_obj.rotation_euler = tuple(math.radians(a) for a in world_rot_deg)
    bpy.ops.object.select_all(action="DESELECT")
    acc_obj.select_set(True)
    bpy.context.view_layer.objects.active = acc_obj
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    vg = acc_obj.vertex_groups.new(name=bone_name)
    vg.add([v.index for v in acc_obj.data.vertices], 1.0, "REPLACE")
    mod = acc_obj.modifiers.new(name="Armature", type="ARMATURE")
    mod.object = rig
    acc_obj.parent = rig


def _strip_helper_objects(keep_objs: list) -> list:
    clean = []
    for o in keep_objs:
        if o is None:
            continue
        nl = o.name.lower()
        if "helper" in nl or "jointcube" in nl:
            bpy.data.objects.remove(o, do_unlink=True)
            continue
        clean.append(o)
    return clean


def _find_bone_world_head(rig, bone_name: str) -> Vector:
    b = rig.data.bones.get(bone_name)
    if b is None:
        return Vector((0.0, 0.0, 1.3))
    return rig.matrix_world @ b.head_local


def build_marsh() -> None:
    """Corinne Marsh (#ADM-04): Realistic CC0 skin + micro-pore normal + SSS,
    wet-specular eyes, dark brunette bun, matte navy pinstripe wool suit,
    natural curled hands, and flush vivid crimson lapel badge pin (#C40C14).
    """
    _reset_scene_keep_mpfb()
    AssetService.update_all_asset_lists()

    basemesh = HumanService.create_human()
    basemesh.name = "Marsh_Body"
    HumanObjectProperties.set_value("gender", 0.0, entity_reference=basemesh)
    HumanObjectProperties.set_value("age", 0.58, entity_reference=basemesh)
    HumanObjectProperties.set_value("muscle", 0.38, entity_reference=basemesh)
    HumanObjectProperties.set_value("weight", 0.42, entity_reference=basemesh)
    HumanObjectProperties.set_value("height", 0.50, entity_reference=basemesh)
    HumanObjectProperties.set_value("caucasian", 0.72, entity_reference=basemesh)
    HumanObjectProperties.set_value("african", 0.14, entity_reference=basemesh)
    HumanObjectProperties.set_value("asian", 0.14, entity_reference=basemesh)
    TargetService.reapply_macro_details(basemesh)

    rig = HumanService.add_builtin_rig(basemesh, "game_engine")
    rig.name = "MarshArmature"

    eyes = _safe_add_asset(basemesh, "eyes", "low-poly.mhclo", "Eyes")
    brows = _safe_add_asset(basemesh, "eyebrows", "eyebrow002.mhclo", "Eyebrows")
    lashes = _safe_add_asset(basemesh, "eyelashes", "eyelashes01.mhclo", "Eyelashes")
    suit = _safe_add_asset(basemesh, "clothes", "toigo_female_double-breasted_suit.mhclo", "Clothes")
    shoes = _safe_add_asset(basemesh, "clothes", "toigo_stiletto_booties.mhclo", "Clothes")
    hair = _safe_add_asset(basemesh, "hair", "toigo_curled_under_bob.mhclo", "Hair")
    if hair is None:
        hair = _safe_add_asset(basemesh, "hair", "toigo_blunt_bob.mhclo", "Hair")

    _apply_realistic_skin(basemesh, MARSH_SKIN_DIFF, tag="marsh")
    if eyes:
        _grade_material_keep_alpha(
            eyes, tint_strength=0.0, roughness=0.04, specular=0.85, coat_weight=1.0, coat_roughness=0.02, tag="marsh_eyes"
        )
    if brows:
        _grade_material_keep_alpha(brows, solid_color_hex="#241A15", roughness=0.72, specular=0.22, tag="marsh_brows")
    if lashes:
        _grade_material_keep_alpha(lashes, solid_color_hex="#14100E", roughness=0.68, specular=0.20, tag="marsh_lashes")
    if suit:
        # Unlink DB-suit-spec.png from Roughness so double-breasted suit reads as matte tailored wool, NOT vinyl!
        _grade_material_keep_alpha(
            suit,
            tint_hex="#182636",
            tint_strength=0.58,
            sat_mul=0.52,
            val_mul=0.72,
            roughness=0.78,
            specular=0.22,
            unlink_rough_spec=True,
            tag="marsh_suit",
        )
    if shoes:
        _grade_material_keep_alpha(shoes, solid_color_hex="#10151C", roughness=0.34, specular=0.45, tag="marsh_shoes")
    if hair:
        _grade_material_keep_alpha(
            hair, tint_hex="#181920", tint_strength=0.45, sat_mul=0.55, val_mul=0.52, roughness=0.46, specular=0.40, tag="marsh_hair"
        )

    meshes = _strip_helper_objects([basemesh, eyes, brows, lashes, suit, shoes, hair])
    _relax_a_pose_and_bake(rig, meshes, arm_drop_deg=42.0, elbow_bend_deg=10.0)
    _ground_rig_to_zero(rig, meshes)

    # Sleek 10mm x 3.5mm crimson-enamel lapel pin flush against front-most suit lapel
    chest_pos = _find_bone_world_head(rig, "spine_03")
    pin_x = chest_pos.x - 0.082
    pin_z = chest_pos.z + 0.075
    front_y = _find_cloth_front_y([suit, basemesh], pin_x, pin_z, radius=0.045)
    pin_mat = bc.make_mat("mat_crimson_pin_enamel", "#A80D14", roughness=0.26, metallic=0.35, specular=0.65)
    pin = bc.add_cyl("Marsh_CrimsonLapelPin", 0.0052, 0.0052, 0.0035, (0.0, 0.0, 0.0), rotation_deg=(90.0, 0.0, 0.0), segments=20, mat=pin_mat)
    _attach_rigid_accessory_to_bone(pin, rig, "spine_03", (pin_x, front_y - 0.003, pin_z), (0.0, 0.0, 0.0))
    meshes.append(pin)

    for m in meshes:
        if m.type == "MESH":
            for poly in m.data.polygons:
                poly.use_smooth = True

    _orient_character_front_neg_y(rig)
    bc.save_and_export(
        "char_marsh_1968",
        [rig] + meshes,
        bc.CHAR_GLB_DIR,
        apply_mods=False,
        with_skin=True,
        source_note="mpfb2_cc0:skin_sss+toigo_female_wool_suit+toigo_curled_under_bob",
    )


def build_reyes() -> None:
    """Tomas Reyes (#ARC-17): Realistic CC0 skin + micro-pore normal + SSS,
    wet-specular eyes, dark espresso short hair, optical glasses, matte tailored
    slate-charcoal suit & tie, curled hands, and flush crimson tie clip (#D9141C).
    """
    _reset_scene_keep_mpfb()
    AssetService.update_all_asset_lists()

    basemesh = HumanService.create_human()
    basemesh.name = "Reyes_Body"
    HumanObjectProperties.set_value("gender", 1.0, entity_reference=basemesh)
    HumanObjectProperties.set_value("age", 0.36, entity_reference=basemesh)
    HumanObjectProperties.set_value("muscle", 0.42, entity_reference=basemesh)
    HumanObjectProperties.set_value("weight", 0.38, entity_reference=basemesh)
    HumanObjectProperties.set_value("height", 0.56, entity_reference=basemesh)
    HumanObjectProperties.set_value("caucasian", 0.45, entity_reference=basemesh)
    HumanObjectProperties.set_value("african", 0.25, entity_reference=basemesh)
    HumanObjectProperties.set_value("asian", 0.30, entity_reference=basemesh)
    TargetService.reapply_macro_details(basemesh)

    rig = HumanService.add_builtin_rig(basemesh, "game_engine")
    rig.name = "ReyesArmature"

    eyes = _safe_add_asset(basemesh, "eyes", "low-poly.mhclo", "Eyes")
    brows = _safe_add_asset(basemesh, "eyebrows", "eyebrow003.mhclo", "Eyebrows")
    suit = _safe_add_asset(basemesh, "clothes", "toigo_male_suit_tie_and_jacket.mhclo", "Clothes")
    shoes = _safe_add_asset(basemesh, "clothes", "shoes02.mhclo", "Clothes")
    hair = _safe_add_asset(basemesh, "hair", "short02.mhclo", "Hair")
    glasses = _safe_add_asset(basemesh, "clothes", "kwnet_at_optical_glasses.mhclo", "Clothes")

    _apply_realistic_skin(basemesh, REYES_SKIN_DIFF, tag="reyes")
    if eyes:
        _grade_material_keep_alpha(
            eyes, tint_strength=0.0, roughness=0.04, specular=0.85, coat_weight=1.0, coat_roughness=0.02, tag="reyes_eyes"
        )
    if brows:
        _grade_material_keep_alpha(brows, solid_color_hex="#241A15", roughness=0.72, specular=0.22, tag="reyes_brows")
    if suit:
        _grade_material_keep_alpha(
            suit,
            tint_hex="#1E2F42",
            tint_strength=0.56,
            sat_mul=0.48,
            val_mul=0.74,
            roughness=0.80,
            specular=0.22,
            unlink_rough_spec=True,
            tag="reyes_suit",
        )
    if shoes:
        _grade_material_keep_alpha(shoes, solid_color_hex="#10151C", roughness=0.34, specular=0.45, tag="reyes_shoes")
    if hair:
        _grade_material_keep_alpha(
            hair, tint_hex="#231B17", tint_strength=0.22, sat_mul=0.90, val_mul=0.92, roughness=0.44, specular=0.42, tag="reyes_hair"
        )
    if glasses:
        _grade_material_keep_alpha(glasses, solid_color_hex="#141920", roughness=0.22, metallic=0.25, specular=0.55, tag="reyes_glasses")

    meshes = _strip_helper_objects([basemesh, eyes, brows, suit, shoes, hair, glasses])
    _relax_a_pose_and_bake(rig, meshes, arm_drop_deg=34.0, elbow_bend_deg=14.0)
    _ground_rig_to_zero(rig, meshes)

    # Sleek 38x3.5x4mm metallic crimson-enamel tie bar flush against front-most tie/chest cloth
    chest_pos = _find_bone_world_head(rig, "spine_03")
    clip_x = chest_pos.x
    clip_z = chest_pos.z + 0.045
    front_y = _find_cloth_front_y([suit, basemesh], clip_x, clip_z, radius=0.040)
    clip_mat = bc.make_mat("mat_crimson_clip_enamel", "#A80D14", roughness=0.26, metallic=0.45, specular=0.68)
    clip = bc.add_bevel_box("Reyes_CrimsonTieClip", (0.038, 0.0035, 0.004), (0.0, 0.0, 0.0), mat=clip_mat, bevel=0.0008)
    _attach_rigid_accessory_to_bone(clip, rig, "spine_03", (clip_x, front_y - 0.003, clip_z), (0.0, 0.0, 0.0))
    meshes.append(clip)

    for m in meshes:
        if m.type == "MESH":
            for poly in m.data.polygons:
                poly.use_smooth = True

    _orient_character_front_neg_y(rig)
    bc.save_and_export(
        "char_reyes_1968",
        [rig] + meshes,
        bc.CHAR_GLB_DIR,
        apply_mods=False,
        with_skin=True,
        source_note="mpfb2_cc0:skin_sss+toigo_male_wool_suit+short02+glasses",
    )


def main() -> None:
    bc.ensure_dirs()
    build_marsh()
    build_reyes()
    print("=== BOTH PHOTOREAL SKIN/SSS MPFB2 RIGGED CHARACTERS EXPORTED ===")


if __name__ == "__main__":
    main()
