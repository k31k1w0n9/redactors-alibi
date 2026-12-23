"""Shared Slate & Crimson PBR materials, bmesh geometry helpers, Poly Haven CC0
glTF importer/restyler, glTF exporter, and OIDN-denoised Cycles CPU config
for The Redactor's Alibi (Blender 4.2.23 LTS).
"""
import json
import math
import os
import bmesh
import bpy
from mathutils import Vector

PROJECT_ROOT = "/home/antigravity/redactors-alibi"
BLEND_DIR = os.path.join(PROJECT_ROOT, "art_source", "blend")
RENDER_DIR = os.path.join(PROJECT_ROOT, "art_source", "renders")
STATS_PATH = os.path.join(PROJECT_ROOT, "art_source", "asset_stats.json")
POLYHAVEN_DIR = os.path.join(PROJECT_ROOT, "art_source", "third_party", "polyhaven")
MPFB_ASSETS_DIR = os.path.join(PROJECT_ROOT, "art_source", "third_party", "mpfb_assets")
TEXTURES_DIR = os.path.join(PROJECT_ROOT, "assets", "environment", "textures")
TINTED_TEX_DIR = os.path.join(PROJECT_ROOT, "art_source", "third_party", "tinted_tex")
PROP_GLB_DIR = os.path.join(PROJECT_ROOT, "assets", "environment", "props")
CHAR_GLB_DIR = os.path.join(PROJECT_ROOT, "assets", "characters")


def ensure_dirs() -> None:
    for d in (BLEND_DIR, RENDER_DIR, PROP_GLB_DIR, CHAR_GLB_DIR, TINTED_TEX_DIR):
        os.makedirs(d, exist_ok=True)


def clear_scene() -> None:
    bpy.ops.wm.read_factory_settings(use_empty=True)


def hex_to_rgba(hex_str: str, alpha: float = 1.0) -> tuple:
    h = hex_str.lstrip("#")
    vals = []
    for i in (0, 2, 4):
        c = int(h[i:i + 2], 16) / 255.0
        lin = c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4
        vals.append(lin)
    return (vals[0], vals[1], vals[2], alpha)


def make_mat(
    name: str,
    hex_color: str,
    roughness: float = 0.85,
    metallic: float = 0.0,
    emission_hex: str = "",
    emission_strength: float = 0.0,
    specular: float = 0.35,
    alpha: float = 1.0,
):
    mat = bpy.data.materials.get(name)
    if mat is not None:
        return mat
    mat = bpy.data.materials.new(name=name)
    mat.use_nodes = True
    nodes = mat.node_tree.nodes
    bsdf = nodes.get("Principled BSDF")
    if bsdf is None:
        bsdf = nodes.new(type="ShaderNodeBsdfPrincipled")
    if "Base Color" in bsdf.inputs:
        bsdf.inputs["Base Color"].default_value = hex_to_rgba(hex_color, alpha)
    if "Roughness" in bsdf.inputs:
        bsdf.inputs["Roughness"].default_value = roughness
    if "Metallic" in bsdf.inputs:
        bsdf.inputs["Metallic"].default_value = metallic
    if "Specular IOR Level" in bsdf.inputs:
        bsdf.inputs["Specular IOR Level"].default_value = specular
    if "Alpha" in bsdf.inputs:
        bsdf.inputs["Alpha"].default_value = alpha
    if emission_hex and emission_strength > 0.0:
        if "Emission Color" in bsdf.inputs:
            bsdf.inputs["Emission Color"].default_value = hex_to_rgba(emission_hex, 1.0)
        if "Emission Strength" in bsdf.inputs:
            bsdf.inputs["Emission Strength"].default_value = emission_strength
    if alpha < 1.0 and hasattr(mat, "blend_method"):
        mat.blend_method = "BLEND"
    return mat


def build_palette() -> dict:
    return {
        "void": make_mat("mat_void", "#0A0F14", roughness=0.92, specular=0.20),
        "navy": make_mat("mat_navy", "#0F1B29", roughness=0.84, specular=0.28),
        "navy_deep": make_mat("mat_navy_deep", "#172738", roughness=0.80, specular=0.30),
        "slate_wall": make_mat("mat_slate_wall", "#2A4157", roughness=0.88, specular=0.24),
        "slate_mid": make_mat("mat_slate_mid", "#385570", roughness=0.84, specular=0.26),
        "slate_light": make_mat("mat_slate_light", "#4B708C", roughness=0.74, specular=0.34),
        "icy_slate": make_mat("mat_icy_slate", "#6388A3", roughness=0.58, specular=0.46),
        "icy_bright": make_mat("mat_icy_bright", "#789EB8", roughness=0.50, specular=0.50),
        "paper": make_mat("mat_paper", "#DCE3EA", roughness=0.92, specular=0.18),
        "paper_warm": make_mat("mat_paper_warm", "#C9D0D8", roughness=0.94, specular=0.15),
        "crimson": make_mat("mat_crimson", "#C40C14", roughness=0.44, metallic=0.08, specular=0.48),
        "crimson_dark": make_mat("mat_crimson_dark", "#8A0A10", roughness=0.55, metallic=0.05),
        "crimson_lamp": make_mat(
            "mat_crimson_lamp",
            "#C40C14",
            roughness=0.22,
            emission_hex="#D9141C",
            emission_strength=4.2,
        ),
        "bulb_warm": make_mat(
            "mat_bulb_warm",
            "#E6EEF6",
            roughness=0.15,
            emission_hex="#DCE9F6",
            emission_strength=7.0,
        ),
        "brass": make_mat("mat_brass", "#B89E60", roughness=0.32, metallic=0.80),
        "pewter": make_mat("mat_pewter", "#465A69", roughness=0.40, metallic=0.60),
        "steel": make_mat("mat_steel", "#708496", roughness=0.34, metallic=0.74),
        "bakelite": make_mat("mat_bakelite", "#11151B", roughness=0.26, metallic=0.05, specular=0.68),
        "amber_glass": make_mat("mat_amber_glass", "#7A4618", roughness=0.18, metallic=0.05, specular=0.75),
        "amber_oil": make_mat("mat_amber_oil", "#B57B24", roughness=0.18, metallic=0.04, specular=0.75),
        "canvas": make_mat("mat_canvas", "#56636C", roughness=0.94, specular=0.12),
        "skin_mono": make_mat("mat_skin_mono", "#CDD3DA", roughness=0.62, specular=0.28),
        "skin_shadow": make_mat("mat_skin_shadow", "#A6B0BA", roughness=0.68, specular=0.22),
        "hair_dark": make_mat("mat_hair_dark", "#0E141C", roughness=0.76, specular=0.32),
        "slurry": make_mat("mat_slurry", "#D4DCE4", roughness=0.38, specular=0.50),
        "limestone": make_mat("mat_limestone", "#D5DADF", roughness=0.96, specular=0.10),
        "eye_white": make_mat("mat_eye_white", "#DCE3EA", roughness=0.22, specular=0.60),
        "eye_iris": make_mat("mat_eye_iris", "#172738", roughness=0.12, specular=0.80),
    }


def _finish_mesh(name: str, bm: bmesh.types.BMesh, mat=None, smooth: bool = False):
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    mesh = bpy.data.meshes.new(name)
    bm.to_mesh(mesh)
    bm.free()
    if smooth:
        for p in mesh.polygons:
            p.use_smooth = True
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.collection.objects.link(obj)
    if mat is not None:
        obj.data.materials.append(mat)
    return obj


def add_bevel_box(
    name: str,
    size: tuple,
    location: tuple = (0.0, 0.0, 0.0),
    rotation_deg: tuple = (0.0, 0.0, 0.0),
    mat=None,
    bevel: float = 0.008,
    segments: int = 2,
    smooth: bool = False,
):
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1.0)
    bmesh.ops.scale(bm, vec=Vector(size), verts=bm.verts)
    if bevel > 0.0 and segments > 0:
        max_b = min(size[0], size[1], size[2]) * 0.35
        bmesh.ops.bevel(
            bm,
            geom=list(bm.edges),
            offset=min(bevel, max_b),
            segments=segments,
            affect="EDGES",
            clamp_overlap=True,
        )
    obj = _finish_mesh(name, bm, mat=mat, smooth=smooth)
    obj.location = Vector(location)
    obj.rotation_euler = tuple(math.radians(a) for a in rotation_deg)
    return obj


def add_cyl(
    name: str,
    radius_bottom: float,
    radius_top: float,
    height: float,
    location: tuple = (0.0, 0.0, 0.0),
    rotation_deg: tuple = (0.0, 0.0, 0.0),
    segments: int = 24,
    mat=None,
    smooth: bool = True,
):
    bm = bmesh.new()
    bmesh.ops.create_cone(
        bm,
        cap_ends=True,
        cap_tris=False,
        segments=segments,
        radius1=radius_bottom,
        radius2=radius_top,
        depth=height,
    )
    obj = _finish_mesh(name, bm, mat=mat, smooth=smooth)
    obj.location = Vector(location)
    obj.rotation_euler = tuple(math.radians(a) for a in rotation_deg)
    return obj


def add_lathe(
    name: str,
    profile_rz: list,
    location: tuple = (0.0, 0.0, 0.0),
    rotation_deg: tuple = (0.0, 0.0, 0.0),
    segments: int = 28,
    mat=None,
    cap_bottom: bool = True,
    cap_top: bool = True,
    smooth: bool = True,
):
    bm = bmesh.new()
    rings = []
    for r, z in profile_rz:
        ring = []
        rad = max(r, 0.0008)
        for i in range(segments):
            ang = (2.0 * math.pi * i) / segments
            v = bm.verts.new((rad * math.cos(ang), rad * math.sin(ang), z))
            ring.append(v)
        rings.append(ring)
    for j in range(len(rings) - 1):
        r0 = rings[j]
        r1 = rings[j + 1]
        for i in range(segments):
            ni = (i + 1) % segments
            bm.faces.new((r0[i], r0[ni], r1[ni], r1[i]))
    if cap_bottom and len(rings) > 0:
        bm.faces.new(list(reversed(rings[0])))
    if cap_top and len(rings) > 0:
        bm.faces.new(rings[-1])
    obj = _finish_mesh(name, bm, mat=mat, smooth=smooth)
    obj.location = Vector(location)
    obj.rotation_euler = tuple(math.radians(a) for a in rotation_deg)
    return obj


def add_tube_along_points(
    name: str,
    points: list,
    radius: float,
    sides: int = 10,
    mat=None,
    smooth: bool = True,
):
    bm = bmesh.new()
    rings = []
    n = len(points)
    for idx, pt in enumerate(points):
        p = Vector(pt)
        if idx == 0:
            tangent = (Vector(points[1]) - p).normalized()
        elif idx == n - 1:
            tangent = (p - Vector(points[idx - 1])).normalized()
        else:
            tangent = (Vector(points[idx + 1]) - Vector(points[idx - 1])).normalized()
        ref = Vector((0.0, 0.0, 1.0)) if abs(tangent.z) < 0.9 else Vector((1.0, 0.0, 0.0))
        binorm = tangent.cross(ref).normalized()
        norm = binorm.cross(tangent).normalized()
        ring = []
        for s in range(sides):
            ang = (2.0 * math.pi * s) / sides
            offset = (norm * math.cos(ang) + binorm * math.sin(ang)) * radius
            ring.append(bm.verts.new(p + offset))
        rings.append(ring)
    for j in range(n - 1):
        r0 = rings[j]
        r1 = rings[j + 1]
        for s in range(sides):
            ns = (s + 1) % sides
            bm.faces.new((r0[s], r0[ns], r1[ns], r1[s]))
    bm.faces.new(list(reversed(rings[0])))
    bm.faces.new(rings[-1])
    return _finish_mesh(name, bm, mat=mat, smooth=smooth)


def add_coil_tube(
    name: str,
    start: tuple,
    end: tuple,
    coil_radius: float = 0.011,
    wire_radius: float = 0.0032,
    turns: float = 11.0,
    sag: float = 0.02,
    samples: int = 120,
    mat=None,
):
    s = Vector(start)
    e = Vector(end)
    axis = (e - s).normalized()
    ref = Vector((0.0, 0.0, 1.0)) if abs(axis.z) < 0.9 else Vector((1.0, 0.0, 0.0))
    u = axis.cross(ref).normalized()
    v = u.cross(axis).normalized()
    pts = []
    for i in range(samples + 1):
        t = i / samples
        base = s.lerp(e, t)
        base.z -= math.sin(t * math.pi) * sag
        fade = math.sin(t * math.pi) ** 0.35
        ang = t * turns * 2.0 * math.pi
        pts.append(base + (u * math.cos(ang) + v * math.sin(ang)) * (coil_radius * fade))
    return add_tube_along_points(name, pts, wire_radius, sides=8, mat=mat, smooth=True)


def compute_bounds(objects: list) -> tuple:
    bpy.context.view_layer.update()
    min_v = Vector((1e9, 1e9, 1e9))
    max_v = Vector((-1e9, -1e9, -1e9))
    found = False
    for obj in objects:
        if obj.type != "MESH":
            continue
        found = True
        for corner in obj.bound_box:
            wc = obj.matrix_world @ Vector(corner)
            min_v.x = min(min_v.x, wc.x)
            min_v.y = min(min_v.y, wc.y)
            min_v.z = min(min_v.z, wc.z)
            max_v.x = max(max_v.x, wc.x)
            max_v.y = max(max_v.y, wc.y)
            max_v.z = max(max_v.z, wc.z)
    if not found:
        return Vector((0.0, 0.0, 0.0)), Vector((0.0, 0.0, 0.0))
    return min_v, max_v


def count_tris(objects: list) -> int:
    total = 0
    for obj in objects:
        if obj.type != "MESH":
            continue
        mesh = obj.data
        mesh.calc_loop_triangles()
        total += len(mesh.loop_triangles)
    return total


def _apply_decimate(obj, target_tris: int) -> None:
    obj.data.calc_loop_triangles()
    cur = len(obj.data.loop_triangles)
    if cur <= target_tris or cur <= 0:
        return
    ratio = max(0.08, min(1.0, float(target_tris) / float(cur)))
    bpy.ops.object.select_all(action="DESELECT")
    obj.select_set(True)
    bpy.context.view_layer.objects.active = obj
    mod = obj.modifiers.new(name="Decimate", type="DECIMATE")
    mod.ratio = ratio
    bpy.ops.object.modifier_apply(modifier=mod.name)


def import_polyhaven_mesh(
    asset_id: str,
    target_dims: tuple = None,
    target_height: float = None,
    recenter_xy: bool = True,
    ground_z: bool = True,
    hang_top_z: bool = False,
    rot_deg: tuple = (0.0, 0.0, 0.0),
    max_tris: int = 8000,
    keep_only_substr: str = "",
    exclude_substr: str = "",
) -> list:
    """Imports a CC0 Poly Haven 1k glTF model, cleans parents/transforms,
    optionally filters sub-objects by name, decimates safely, scales to real
    metric dimensions, and grounds bottom (or ceiling top) to z=0.0.
    """
    gltf_path = os.path.join(POLYHAVEN_DIR, asset_id, f"{asset_id}_1k.gltf")
    if not os.path.exists(gltf_path):
        raise FileNotFoundError(f"Missing Poly Haven glTF: {gltf_path}")
    before = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=gltf_path)
    added = [o for o in bpy.data.objects if o not in before]
    meshes = []
    for o in added:
        if o.type == "MESH":
            nm = o.name.lower()
            if keep_only_substr and keep_only_substr.lower() not in nm:
                bpy.data.objects.remove(o, do_unlink=True)
                continue
            if exclude_substr and exclude_substr.lower() in nm:
                bpy.data.objects.remove(o, do_unlink=True)
                continue
            # Clear parent while keeping world transform so scaling/grounding is exact
            mw = o.matrix_world.copy()
            o.parent = None
            o.matrix_world = mw
            meshes.append(o)
        else:
            bpy.data.objects.remove(o, do_unlink=True)
    if not meshes:
        raise RuntimeError(f"No meshes kept from Poly Haven asset '{asset_id}'")

    # Apply transforms cleanly to mesh data
    bpy.ops.object.select_all(action="DESELECT")
    for m in meshes:
        m.select_set(True)
    bpy.context.view_layer.objects.active = meshes[0]
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)

    # Optional rotation around origin before measuring dimensions
    if any(abs(a) > 0.001 for a in rot_deg):
        from mathutils import Euler
        rot_m = Euler(tuple(math.radians(a) for a in rot_deg)).to_matrix().to_4x4()
        for m in meshes:
            m.matrix_world = rot_m @ m.matrix_world
        bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)

    # Proportional decimation if total tris exceed budget
    total = count_tris(meshes)
    if max_tris > 0 and total > max_tris:
        share = float(max_tris) / float(total)
        for m in meshes:
            m.data.calc_loop_triangles()
            t_cur = len(m.data.loop_triangles)
            _apply_decimate(m, max(120, int(t_cur * share)))

    # Normalize scale
    mn, mx = compute_bounds(meshes)
    sz = mx - mn
    scale_vec = Vector((1.0, 1.0, 1.0))
    if target_height is not None and sz.z > 1e-4:
        s = target_height / sz.z
        scale_vec = Vector((s, s, s))
    elif target_dims is not None:
        tx, ty, tz = target_dims
        scale_vec = Vector((
            (tx / sz.x) if (tx is not None and sz.x > 1e-4) else 1.0,
            (ty / sz.y) if (ty is not None and sz.y > 1e-4) else 1.0,
            (tz / sz.z) if (tz is not None and sz.z > 1e-4) else 1.0,
        ))
    for m in meshes:
        m.location = Vector((m.location.x * scale_vec.x, m.location.y * scale_vec.y, m.location.z * scale_vec.z))
        m.scale = Vector((m.scale.x * scale_vec.x, m.scale.y * scale_vec.y, m.scale.z * scale_vec.z))
    bpy.ops.object.select_all(action="DESELECT")
    for m in meshes:
        m.select_set(True)
    bpy.context.view_layer.objects.active = meshes[0]
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)

    # Recenter XY and ground Z (or hang top Z=0)
    mn, mx = compute_bounds(meshes)
    shift = Vector((0.0, 0.0, 0.0))
    if recenter_xy:
        shift.x = -0.5 * (mn.x + mx.x)
        shift.y = -0.5 * (mn.y + mx.y)
    if hang_top_z:
        shift.z = -mx.z
    elif ground_z:
        shift.z = -mn.z
    for m in meshes:
        m.location += shift
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    for m in meshes:
        for poly in m.data.polygons:
            poly.use_smooth = True
    return meshes


def apply_box_uv(obj, meters_per_tile: float = 1.0) -> None:
    """Assigns clean metric triplanar/box UVs to a mesh so PBR textures never
    stretch or collapse to a solid pixel on procedural bevel boxes.
    """
    if obj is None or obj.type != "MESH":
        return
    mesh = obj.data
    uv_layer = mesh.uv_layers.active
    if uv_layer is None:
        uv_layer = mesh.uv_layers.new(name="UVMap")
    inv_tile = 1.0 / max(meters_per_tile, 0.05)
    for poly in mesh.polygons:
        nx, ny, nz = abs(poly.normal.x), abs(poly.normal.y), abs(poly.normal.z)
        for loop_idx in poly.loop_indices:
            v = mesh.vertices[mesh.loops[loop_idx].vertex_index].co
            if nz >= nx and nz >= ny:
                u, w = v.x * inv_tile, v.y * inv_tile
            elif nx >= ny and nx >= nz:
                u, w = v.y * inv_tile, v.z * inv_tile
            else:
                u, w = v.x * inv_tile, v.z * inv_tile
            uv_layer.data[loop_idx].uv = (u, w)
    mesh.update()


def grade_image_pixels(
    src_img,
    out_name: str,
    tint_hex: str = None,
    tint_strength: float = 0.30,
    sat_mul: float = 0.85,
    val_mul: float = 1.0,
):
    """Gently color-grades an image via built-in numpy while preserving fine
    surface detail and alpha channel (saves a clean glTF-exportable PNG).
    """
    os.makedirs(TINTED_TEX_DIR, exist_ok=True)
    out_path = os.path.join(TINTED_TEX_DIR, out_name)
    try:
        import numpy as np
        w, h = src_img.size[0], src_img.size[1]
        if w <= 0 or h <= 0:
            return None
        px = np.empty(w * h * 4, dtype=np.float32)
        src_img.pixels.foreach_get(px)
        arr = px.reshape((h, w, 4))
        rgb = arr[..., :3]
        alpha = arr[..., 3:4]
        lum = 0.299 * rgb[..., 0:1] + 0.587 * rgb[..., 1:2] + 0.114 * rgb[..., 2:3]
        rgb_sat = np.clip(lum + (rgb - lum) * sat_mul, 0.0, 1.0)
        if tint_hex and tint_strength > 0.0:
            hx = tint_hex.lstrip("#")
            tint = np.array(
                [int(hx[0:2], 16), int(hx[2:4], 16), int(hx[4:6], 16)],
                dtype=np.float32,
            ) / 255.0
            tint_target = np.clip((rgb_sat * 0.65 + lum * 0.35) * (tint * 1.55 + 0.12), 0.0, 1.0)
            rgb_graded = rgb_sat * (1.0 - tint_strength) + tint_target * tint_strength
        else:
            rgb_graded = rgb_sat
        out_rgb = np.clip(rgb_graded * val_mul, 0.0, 1.0)
        out_arr = np.concatenate([out_rgb, alpha], axis=-1).astype(np.float32).ravel()
        existing = bpy.data.images.get(out_name)
        if existing is not None:
            bpy.data.images.remove(existing)
        new_img = bpy.data.images.new(out_name, width=w, height=h, alpha=True)
        new_img.pixels.foreach_set(out_arr)
        new_img.filepath_raw = out_path
        new_img.file_format = "PNG"
        new_img.save()
        new_img.colorspace_settings.name = "sRGB"
        return new_img
    except Exception as exc:
        print(f"[WARN] grade_image_pixels fallback for {src_img.name}: {exc}")
        return None


def make_pbr_tex_mat(
    name: str,
    tex_id: str,
    tint_hex: str = None,
    tint_strength: float = 0.0,
    sat_mul: float = 1.0,
    val_mul: float = 1.0,
    uv_scale: tuple = (1.0, 1.0),
    rough_override: float = None,
    metal_override: float = None,
    normal_strength: float = 1.0,
    specular: float = 0.45,
):
    """Builds a full Principled BSDF PBR material from Poly Haven diff/arm/nor_gl JPGs."""
    mat = bpy.data.materials.get(name)
    if mat is not None:
        return mat
    tex_dir = os.path.join(TEXTURES_DIR, tex_id)
    diff_path = os.path.join(tex_dir, "diff_1k.jpg")
    arm_path = os.path.join(tex_dir, "arm_1k.jpg")
    nor_path = os.path.join(tex_dir, "nor_gl_1k.jpg")

    mat = bpy.data.materials.new(name=name)
    mat.use_nodes = True
    nt = mat.node_tree
    nt.nodes.clear()

    out = nt.nodes.new("ShaderNodeOutputMaterial")
    out.location = (550, 0)
    bsdf = nt.nodes.new("ShaderNodeBsdfPrincipled")
    bsdf.location = (220, 0)
    nt.links.new(bsdf.outputs["BSDF"], out.inputs["Surface"])

    tex_coord = nt.nodes.new("ShaderNodeTexCoord")
    tex_coord.location = (-860, 0)
    mapping = nt.nodes.new("ShaderNodeMapping")
    mapping.location = (-660, 0)
    mapping.inputs["Scale"].default_value = (uv_scale[0], uv_scale[1], 1.0)
    nt.links.new(tex_coord.outputs["UV"], mapping.inputs["Vector"])

    diff_img = bpy.data.images.load(diff_path, check_existing=True)
    diff_img.colorspace_settings.name = "sRGB"
    if (tint_hex and tint_strength > 0.0) or abs(sat_mul - 1.0) > 0.01 or abs(val_mul - 1.0) > 0.01:
        graded = grade_image_pixels(
            diff_img,
            f"pbr_{name}_diff.png",
            tint_hex=tint_hex,
            tint_strength=tint_strength,
            sat_mul=sat_mul,
            val_mul=val_mul,
        )
        if graded is not None:
            diff_img = graded

    diff_node = nt.nodes.new("ShaderNodeTexImage")
    diff_node.location = (-360, 260)
    diff_node.image = diff_img
    nt.links.new(mapping.outputs["Vector"], diff_node.inputs["Vector"])
    nt.links.new(diff_node.outputs["Color"], bsdf.inputs["Base Color"])

    if os.path.exists(arm_path):
        arm_img = bpy.data.images.load(arm_path, check_existing=True)
        arm_img.colorspace_settings.name = "Non-Color"
        arm_node = nt.nodes.new("ShaderNodeTexImage")
        arm_node.location = (-360, -20)
        arm_node.image = arm_img
        sep = nt.nodes.new("ShaderNodeSeparateColor")
        sep.location = (-60, -20)
        nt.links.new(mapping.outputs["Vector"], arm_node.inputs["Vector"])
        nt.links.new(arm_node.outputs["Color"], sep.inputs["Color"])
        if rough_override is not None:
            bsdf.inputs["Roughness"].default_value = rough_override
        else:
            nt.links.new(sep.outputs["Green"], bsdf.inputs["Roughness"])
        if metal_override is not None:
            bsdf.inputs["Metallic"].default_value = metal_override
        else:
            nt.links.new(sep.outputs["Blue"], bsdf.inputs["Metallic"])
    else:
        if rough_override is not None:
            bsdf.inputs["Roughness"].default_value = rough_override
        if metal_override is not None:
            bsdf.inputs["Metallic"].default_value = metal_override

    if os.path.exists(nor_path):
        nor_img = bpy.data.images.load(nor_path, check_existing=True)
        nor_img.colorspace_settings.name = "Non-Color"
        nor_node = nt.nodes.new("ShaderNodeTexImage")
        nor_node.location = (-360, -300)
        nor_node.image = nor_img
        nrm = nt.nodes.new("ShaderNodeNormalMap")
        nrm.location = (-60, -300)
        nrm.inputs["Strength"].default_value = normal_strength
        nt.links.new(mapping.outputs["Vector"], nor_node.inputs["Vector"])
        nt.links.new(nor_node.outputs["Color"], nrm.inputs["Color"])
        nt.links.new(nrm.outputs["Normal"], bsdf.inputs["Normal"])

    if "Specular IOR Level" in bsdf.inputs:
        bsdf.inputs["Specular IOR Level"].default_value = specular
    return mat


def preserve_pbr_grade(
    objects: list,
    tint_hex: str = None,
    tint_strength: float = 0.25,
    sat_mul: float = 0.88,
    val_mul: float = 1.0,
    slot_overrides: dict = None,
    obj_overrides: dict = None,
    slot_grades: dict = None,
    tag: str = "prop",
) -> None:
    """Preserves full Poly Haven PBR maps (Base Color, ARM Roughness/Metallic,
    Normal Map) while gently pixel-grading Base Color toward our Slate & Crimson
    palette and applying explicit overrides only where specified.
    """
    graded_cache = {}
    for obj in objects:
        if obj.type != "MESH":
            continue
        oname = obj.name.lower()
        forced = None
        if obj_overrides:
            for key, mat in obj_overrides.items():
                if key.lower() in oname:
                    forced = mat
                    break
        if forced is not None:
            obj.data.materials.clear()
            obj.data.materials.append(forced)
            continue
        for idx, mat in enumerate(obj.data.materials):
            if mat is None:
                continue
            mname = mat.name.lower()
            if slot_overrides:
                replaced = False
                for key, omat in slot_overrides.items():
                    if key.lower() in mname:
                        obj.data.materials[idx] = omat
                        replaced = True
                        break
                if replaced:
                    continue
            if not mat.use_nodes:
                continue
            t_hex, t_str, s_mul, v_mul = tint_hex, tint_strength, sat_mul, val_mul
            if slot_grades:
                for key, params in slot_grades.items():
                    if key.lower() in mname:
                        t_hex, t_str, s_mul, v_mul = params
                        break
            need_grade = (t_hex and t_str > 0.0) or abs(s_mul - 1.0) > 0.01 or abs(v_mul - 1.0) > 0.01
            if not need_grade:
                continue
            bsdf = next((n for n in mat.node_tree.nodes if n.type == "BSDF_PRINCIPLED"), None)
            if bsdf is None or "Base Color" not in bsdf.inputs:
                continue
            bc_in = bsdf.inputs["Base Color"]
            if not bc_in.is_linked:
                continue
            src_node = bc_in.links[0].from_node
            if src_node.type != "TEX_IMAGE" or src_node.image is None:
                continue
            cache_key = (mat.name, src_node.image.name, t_hex, round(t_str, 3), round(s_mul, 3), round(v_mul, 3))
            if cache_key in graded_cache:
                src_node.image = graded_cache[cache_key]
                continue
            # Also avoid double-grading if a previous slot already replaced image with the graded copy
            if src_node.image.name.startswith(f"grade_{tag}_"):
                continue
            out_name = f"grade_{tag}_{idx}_{src_node.image.name}".replace(" ", "_").replace(".jpg", ".png")
            if not out_name.endswith(".png"):
                out_name += ".png"
            graded = grade_image_pixels(
                src_node.image,
                out_name,
                tint_hex=t_hex,
                tint_strength=t_str,
                sat_mul=s_mul,
                val_mul=v_mul,
            )
            if graded is not None:
                graded_cache[cache_key] = graded
                src_node.image = graded


def restyle_slate_crimson(objects: list, default_mat, slot_map: dict = None, obj_map: dict = None) -> None:
    """Legacy solid-color restyler retained for backwards compatibility."""
    for obj in objects:
        if obj.type != "MESH":
            continue
        oname = obj.name.lower()
        forced = None
        if obj_map:
            for key, mat in obj_map.items():
                if key.lower() in oname:
                    forced = mat
                    break
        if forced is not None:
            obj.data.materials.clear()
            obj.data.materials.append(forced)
            continue
        if len(obj.data.materials) == 0:
            obj.data.materials.append(default_mat)
            continue
        for idx, orig in enumerate(obj.data.materials):
            mname = (orig.name if orig else "").lower()
            chosen = default_mat
            if slot_map:
                for key, mat in slot_map.items():
                    if key.lower() in mname:
                        chosen = mat
                        break
            obj.data.materials[idx] = chosen


def record_stat(asset_id: str, glb_path: str, blend_path: str, objects: list, source_note: str = "original") -> None:
    ensure_dirs()
    stats = {}
    if os.path.exists(STATS_PATH):
        try:
            with open(STATS_PATH, "r", encoding="utf-8") as f:
                stats = json.load(f)
        except Exception:
            stats = {}
    mn, mx = compute_bounds(objects)
    size = mx - mn
    stats[asset_id] = {
        "glb": glb_path,
        "blend": blend_path,
        "glb_bytes": os.path.getsize(glb_path) if os.path.exists(glb_path) else 0,
        "tris": count_tris(objects),
        "dims_m": [round(size.x, 3), round(size.y, 3), round(size.z, 3)],
        "bbox_min_z": round(mn.z, 4),
        "source": source_note,
    }
    with open(STATS_PATH, "w", encoding="utf-8") as f:
        json.dump(stats, f, indent=2, sort_keys=True)


def save_and_export(
    asset_id: str,
    objects: list,
    out_dir: str,
    apply_mods: bool = True,
    with_skin: bool = False,
    source_note: str = "original_blender_3d",
) -> None:
    ensure_dirs()
    blend_path = os.path.join(BLEND_DIR, f"{asset_id}.blend")
    glb_path = os.path.join(out_dir, f"{asset_id}.glb")
    bpy.ops.wm.save_as_mainfile(filepath=blend_path)
    bpy.ops.object.select_all(action="DESELECT")
    for obj in objects:
        obj.select_set(True)
    bpy.context.view_layer.objects.active = objects[0]
    bpy.ops.export_scene.gltf(
        filepath=glb_path,
        export_format="GLB",
        use_selection=True,
        export_yup=True,
        export_apply=apply_mods,
        export_skins=with_skin,
        export_def_bones=with_skin,
        export_materials="EXPORT",
        export_normals=True,
        export_texcoords=True,
    )
    record_stat(asset_id, glb_path, blend_path, objects, source_note=source_note)
    print(f"[EXPORTED] {asset_id}: tris={count_tris(objects)} bytes={os.path.getsize(glb_path)}")


def configure_cycles_cpu(samples: int = 56, width: int = 1280, height: int = 720) -> None:
    scene = bpy.context.scene
    scene.render.engine = "CYCLES"
    scene.cycles.device = "CPU"
    scene.cycles.samples = samples
    scene.cycles.use_adaptive_sampling = True
    scene.cycles.max_bounces = 6
    scene.cycles.diffuse_bounces = 4
    scene.cycles.glossy_bounces = 3
    scene.cycles.transmission_bounces = 4
    scene.cycles.transparent_max_bounces = 4
    try:
        scene.cycles.use_denoising = True
        scene.cycles.denoiser = "OPENIMAGEDENOISE"
    except Exception:
        pass
    scene.render.resolution_x = width
    scene.render.resolution_y = height
    scene.render.resolution_percentage = 100
    scene.render.image_settings.file_format = "PNG"
    scene.view_settings.view_transform = "AgX"
    try:
        scene.view_settings.look = "AgX - Medium High Contrast"
    except Exception:
        try:
            scene.view_settings.view_transform = "Filmic"
            scene.view_settings.look = "Medium High Contrast"
        except Exception:
            pass
