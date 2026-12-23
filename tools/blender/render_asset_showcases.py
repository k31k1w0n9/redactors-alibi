"""Imports the actual exported .glb files and renders 4 OIDN-denoised Cycles CPU
preview sheets (1280x720, AgX, 56 samples, 6 bounces) in Blender 4.2.23 LTS
with full CC0 Poly Haven architectural PBR textures, refractive fluted glass,
real skin/SSS characters, and luminous Slate-Blue & Vivid Crimson lighting.
"""
import math
import os
import shutil
import sys

SCRIPT_DIR = os.path.dirname(os.path.abspath(__file__))
if SCRIPT_DIR not in sys.path:
    sys.path.insert(0, SCRIPT_DIR)

import bpy
from mathutils import Vector
import blender_common as bc

ARTIFACT_DIR = "/home/antigravity/.gemini/jetski/brain/v1/default/jetski_remote_agents_3p_devbox/7bc0320d-6e3e-4fc6-b417-58851912f0b7"


def _setup_world(strength: float = 0.40, hex_col: str = "#1A3148") -> None:
    world = bpy.data.worlds.new("StudioWorld")
    bpy.context.scene.world = world
    world.use_nodes = True
    bg = world.node_tree.nodes.get("Background")
    if bg is not None:
        bg.inputs["Color"].default_value = bc.hex_to_rgba(hex_col)
        bg.inputs["Strength"].default_value = strength


def _add_camera(location: tuple, target: tuple, lens: float = 42.0):
    cam_data = bpy.data.cameras.new("Cam")
    cam_data.lens = lens
    cam_obj = bpy.data.objects.new("Cam", cam_data)
    bpy.context.collection.objects.link(cam_obj)
    cam_obj.location = Vector(location)
    direction = Vector(target) - cam_obj.location
    cam_obj.rotation_euler = direction.to_track_quat("-Z", "Y").to_euler()
    bpy.context.scene.camera = cam_obj
    return cam_obj


def _add_area_light(name: str, location: tuple, target: tuple, energy: float, size: float, hex_col: str = "#DCE6F2"):
    ld = bpy.data.lights.new(name=name, type="AREA")
    ld.energy = energy
    ld.size = size
    ld.color = bc.hex_to_rgba(hex_col)[:3]
    lo = bpy.data.objects.new(name, ld)
    bpy.context.collection.objects.link(lo)
    lo.location = Vector(location)
    direction = Vector(target) - lo.location
    lo.rotation_euler = direction.to_track_quat("-Z", "Y").to_euler()
    return lo


def _add_spot_light(name: str, location: tuple, target: tuple, energy: float, spot_deg: float, hex_col: str = "#E2EEFA", blend: float = 0.32):
    ld = bpy.data.lights.new(name=name, type="SPOT")
    ld.energy = energy
    ld.spot_size = math.radians(spot_deg)
    ld.spot_blend = blend
    ld.shadow_soft_size = 0.10
    ld.color = bc.hex_to_rgba(hex_col)[:3]
    lo = bpy.data.objects.new(name, ld)
    bpy.context.collection.objects.link(lo)
    lo.location = Vector(location)
    direction = Vector(target) - lo.location
    lo.rotation_euler = direction.to_track_quat("-Z", "Y").to_euler()
    return lo


def _add_point_light(name: str, location: tuple, energy: float, hex_col: str = "#E0141C", radius: float = 0.14):
    ld = bpy.data.lights.new(name=name, type="POINT")
    ld.energy = energy
    ld.color = bc.hex_to_rgba(hex_col)[:3]
    ld.shadow_soft_size = radius
    lo = bpy.data.objects.new(name, ld)
    bpy.context.collection.objects.link(lo)
    lo.location = Vector(location)
    return lo


def _box_uv(name: str, size: tuple, loc: tuple, mat, tile_m: float = 1.4, rot_deg: tuple = (0.0, 0.0, 0.0), bevel: float = 0.0):
    obj = bc.add_bevel_box(name, size, loc, rotation_deg=rot_deg, mat=mat, bevel=bevel)
    bc.apply_box_uv(obj, meters_per_tile=tile_m)
    return obj


def _make_fluted_glass_mat(name: str, tint_hex: str = "#8BB6D8", rough: float = 0.14):
    mat = bpy.data.materials.get(name)
    if mat is not None:
        return mat
    mat = bpy.data.materials.new(name=name)
    mat.use_nodes = True
    bsdf = mat.node_tree.nodes.get("Principled BSDF")
    bsdf.inputs["Base Color"].default_value = bc.hex_to_rgba(tint_hex, 1.0)
    bsdf.inputs["Roughness"].default_value = rough
    if "Transmission Weight" in bsdf.inputs:
        bsdf.inputs["Transmission Weight"].default_value = 0.88
    if "IOR" in bsdf.inputs:
        bsdf.inputs["IOR"].default_value = 1.48
    if "Specular IOR Level" in bsdf.inputs:
        bsdf.inputs["Specular IOR Level"].default_value = 0.62
    return mat


def _arch_materials() -> dict:
    return {
        "wall": bc.make_pbr_tex_mat("arch_wall_blue", "blue_plaster_wall", tint_hex="#3F6B94", tint_strength=0.42, sat_mul=0.55, val_mul=1.18, specular=0.30),
        "floor": bc.make_pbr_tex_mat("arch_floor_blue", "blue_floor_tiles_01", tint_hex="#3A648A", tint_strength=0.45, sat_mul=0.55, val_mul=1.18, specular=0.58),
        "terrazzo": bc.make_pbr_tex_mat("arch_terrazzo", "terrazzo_tiles", tint_hex="#466F96", tint_strength=0.35, sat_mul=0.60, val_mul=1.08, specular=0.45),
        "ceiling": bc.make_pbr_tex_mat("arch_ceiling", "brushed_concrete_04", tint_hex="#2F4E6C", tint_strength=0.40, sat_mul=0.55, val_mul=1.10, specular=0.25),
        "steel": bc.make_pbr_tex_mat("arch_steel", "blue_metal_plate", tint_hex="#315270", tint_strength=0.42, sat_mul=0.60, val_mul=1.08, specular=0.55),
        "runner": bc.make_pbr_tex_mat("arch_crimson_runner", "dirty_carpet", tint_hex="#C4121B", tint_strength=0.80, sat_mul=0.16, val_mul=1.22, specular=0.18),
    }


def _import_glb(glb_path: str, location: tuple = (0.0, 0.0, 0.0), rot_deg: tuple = (0.0, 0.0, 0.0), scale: float = 1.0):
    before = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=glb_path)
    new_objs = [o for o in bpy.data.objects if o not in before]
    parent = bpy.data.objects.new(os.path.splitext(os.path.basename(glb_path))[0], None)
    bpy.context.collection.objects.link(parent)
    parent.location = Vector(location)
    parent.rotation_euler = tuple(math.radians(a) for a in rot_deg)
    parent.scale = (scale, scale, scale)
    for o in new_objs:
        if o.parent is None:
            o.parent = parent
    return parent, new_objs


def _save_render(filename: str) -> None:
    out_path = os.path.join(bc.RENDER_DIR, filename)
    bpy.context.scene.render.filepath = out_path
    bpy.ops.render.render(write_still=True)
    art_copy = os.path.join(ARTIFACT_DIR, filename)
    shutil.copy2(out_path, art_copy)
    print(f"[RENDERED] {out_path} -> {art_copy}")


def render_office304_diorama() -> None:
    bc.clear_scene()
    bc.configure_cycles_cpu(samples=56, width=1280, height=720)
    _setup_world(0.42, "#1A3148")
    p = bc.build_palette()
    am = _arch_materials()

    # Original Office 304 shell with full CC0 Poly Haven PBR surfaces & trim
    _box_uv("Floor304", (5.2, 4.8, 0.10), (0.0, 0.0, -0.05), am["floor"], tile_m=1.4)
    _box_uv("FloorCorridor", (2.6, 4.8, 0.10), (-3.9, 0.0, -0.05), am["terrazzo"], tile_m=1.2)
    _box_uv("WalkwayRunner", (0.96, 3.6, 0.012), (-1.55, -0.35, 0.006), am["runner"], tile_m=0.85, bevel=0.002)
    _box_uv("Ceiling", (8.0, 4.8, 0.10), (-1.3, 0.0, 3.25), am["ceiling"], tile_m=2.0)
    _box_uv("BeamN", (5.2, 0.18, 0.22), (0.0, 1.55, 3.09), am["steel"], tile_m=1.2, bevel=0.006)
    _box_uv("BeamS", (5.2, 0.18, 0.22), (0.0, -0.95, 3.09), am["steel"], tile_m=1.2, bevel=0.006)

    _box_uv("NorthWall", (5.2, 0.12, 3.2), (0.0, 2.4, 1.6), am["wall"], tile_m=1.8)
    _box_uv("EastWall", (0.12, 4.8, 3.2), (2.6, 0.0, 1.6), am["wall"], tile_m=1.8)
    _box_uv("CorridorWall", (0.12, 4.8, 3.2), (-4.0, 0.0, 1.6), am["wall"], tile_m=1.8)

    # Architectural wainscoting, chair rail, and baseboards
    _box_uv("NorthWainscot", (5.2, 0.04, 0.96), (0.0, 2.33, 0.48), am["steel"], tile_m=1.2, bevel=0.004)
    _box_uv("NorthChairRail", (5.2, 0.07, 0.05), (0.0, 2.32, 0.985), am["steel"], tile_m=1.0, bevel=0.004)
    _box_uv("NorthBaseboard", (5.2, 0.06, 0.14), (0.0, 2.31, 0.07), am["steel"], tile_m=1.0)
    _box_uv("EastWainscot", (0.04, 4.8, 0.96), (2.53, 0.0, 0.48), am["steel"], tile_m=1.2)
    _box_uv("EastChairRail", (0.07, 4.8, 0.05), (2.52, 0.0, 0.985), am["steel"], tile_m=1.0)

    # West fluted glass partition with true refractive glass ribs
    _box_uv("WestBase", (0.12, 4.8, 1.04), (-2.6, 0.0, 0.52), am["steel"], tile_m=1.1, bevel=0.004)
    _box_uv("WestHeader", (0.14, 4.8, 0.22), (-2.6, 0.0, 3.10), am["steel"], tile_m=1.2)
    _box_uv("WestMullion", (0.14, 0.10, 2.16), (-2.6, -0.4, 2.12), am["steel"], tile_m=1.0)
    glass_mat = _make_fluted_glass_mat("mat_fluted_refractive", "#8BB6D8", rough=0.14)
    for i in range(28):
        gy = -2.1 + i * 0.155
        bc.add_cyl(f"GlassRib_{i}", 0.042, 0.042, 2.04, (-2.60, gy, 2.06), segments=14, mat=glass_mat)

    _, sil_objs = _import_glb(os.path.join(bc.CHAR_GLB_DIR, "char_marsh_1968.glb"), (-3.25, 0.35, 0.0), (0.0, 0.0, -90.0))
    for so in sil_objs:
        if so.type == "MESH":
            so.data.materials.clear()
            so.data.materials.append(p["void"])

    # Exported PBR Poly Haven + bespoke .glb models
    _import_glb(os.path.join(bc.PROP_GLB_DIR, "prop_executive_desk_1968.glb"), (0.20, 0.35, 0.0))
    _import_glb(os.path.join(bc.PROP_GLB_DIR, "prop_banker_lamp_crimson.glb"), (-0.52, 0.58, 0.745), (0.0, 0.0, -18.0))
    _import_glb(os.path.join(bc.PROP_GLB_DIR, "prop_blotter_tea_mug_p02.glb"), (0.10, 0.16, 0.745))
    _import_glb(os.path.join(bc.PROP_GLB_DIR, "prop_bakelite_phone_p03.glb"), (-0.18, 0.56, 0.745), (0.0, 0.0, -18.0))
    _import_glb(os.path.join(bc.PROP_GLB_DIR, "prop_vesperin_bottle_p01.glb"), (0.76, 0.42, 0.745))
    _import_glb(os.path.join(bc.PROP_GLB_DIR, "prop_steel_credenza_p04.glb"), (0.20, 2.02, 0.0))
    _import_glb(os.path.join(bc.PROP_GLB_DIR, "prop_grounds_plan_p08.glb"), (0.20, 2.31, 1.72))
    _import_glb(os.path.join(bc.PROP_GLB_DIR, "prop_visitor_chair_runner_p05.glb"), (0.25, -0.88, 0.0), (0.0, 0.0, 180.0))
    _import_glb(os.path.join(bc.PROP_GLB_DIR, "prop_pendant_fixture_1968.glb"), (0.20, 0.25, 3.20))
    _import_glb(os.path.join(bc.PROP_GLB_DIR, "prop_brass_lamp_spotless.glb"), (2.18, 0.85, 0.98))
    _box_uv("EastShelf", (0.42, 1.25, 0.06), (2.32, 0.85, 0.95), am["steel"], tile_m=0.8, bevel=0.005)
    _import_glb(os.path.join(bc.PROP_GLB_DIR, "prop_office304_dressing.glb"), (0.0, 0.0, 0.0))

    # Luminous Slate-Blue & Vivid Crimson lighting (soft indirect GI, zero crushed black mud)
    _add_spot_light("PendantCone", (0.20, 0.25, 2.22), (0.20, 0.25, 0.0), energy=560.0, spot_deg=76.0, hex_col="#E2EEFA")
    _add_point_light("CrimsonLamp", (-0.42, 0.48, 1.06), energy=110.0, hex_col="#E0141C", radius=0.14)
    _add_area_light("CorridorBack", (-3.8, 0.35, 2.35), (-2.6, 0.35, 1.55), energy=320.0, size=2.6, hex_col="#6DA6D4")
    _add_area_light("CorridorCrimsonSconce", (-3.2, -1.6, 1.9), (-2.6, -0.3, 1.7), energy=95.0, size=0.8, hex_col="#E0141C")
    _add_area_light("RoomBlueBounce", (1.6, -1.9, 2.45), (-0.1, 0.5, 0.95), energy=185.0, size=3.2, hex_col="#5286B2")
    _add_area_light("ClockWallGraze", (-0.8, 1.0, 2.4), (-0.3, 2.3, 1.8), energy=65.0, size=1.8, hex_col="#8CBCE4")

    _add_camera((1.65, -2.05, 1.68), (-0.30, 0.65, 0.96), lens=26.0)
    _save_render("blender_office304_diorama_render.png")


def render_interrogation_bay() -> None:
    bc.clear_scene()
    bc.configure_cycles_cpu(samples=56, width=1280, height=720)
    _setup_world(0.14, "#0C1826")
    am = _arch_materials()

    _box_uv("BayFloor", (5.0, 4.4, 0.10), (0.0, 0.0, -0.05), am["floor"], tile_m=1.3)
    _box_uv("BayBackWall", (5.0, 0.18, 3.2), (0.0, 1.65, 1.6), am["wall"], tile_m=1.7)
    _box_uv("BayBackWainscot", (5.0, 0.05, 0.96), (0.0, 1.54, 0.48), am["steel"], tile_m=1.1)
    _box_uv("BayLeftWall", (0.18, 4.4, 3.2), (-2.4, -0.2, 1.6), am["wall"], tile_m=1.7)
    _box_uv("BayRightWall", (0.18, 4.4, 3.2), (2.4, -0.2, 1.6), am["wall"], tile_m=1.7)
    _box_uv("Counter", (4.6, 0.48, 0.94), (0.0, -0.72, 0.47), am["steel"], tile_m=1.0, bevel=0.008)
    _box_uv("GlassTrackBot", (4.6, 0.08, 0.06), (0.0, -0.66, 0.97), am["steel"], tile_m=0.8, bevel=0.004)
    _box_uv("GlassTrackTop", (4.6, 0.09, 0.08), (0.0, -0.66, 2.74), am["steel"], tile_m=0.8, bevel=0.004)

    glass_mat = _make_fluted_glass_mat("mat_bay_fluted_refr", "#6D9EC4", rough=0.12)
    for i in range(14):
        gx = -1.12 + i * 0.075
        bc.add_cyl(f"BayRib_{i}", 0.024, 0.024, 1.72, (gx, -0.66, 1.85), segments=14, mat=glass_mat)
    _box_uv("GlassMullionEdge", (0.036, 0.07, 1.76), (-0.11, -0.66, 1.85), am["steel"], tile_m=0.8, bevel=0.003)

    _import_glb(os.path.join(bc.CHAR_GLB_DIR, "char_marsh_1968.glb"), (0.0, 0.0, 0.0), (0.0, 0.0, -6.0))

    # Moody cinematic Blue & Crimson chiaroscuro portrait lighting (matching Office 304 diorama)
    _add_area_light("BayFaceKey", (0.55, -1.65, 2.00), (0.0, 0.0, 1.50), energy=65.0, size=1.15, hex_col="#DCEAF8")
    _add_spot_light("BayTopSpot", (0.0, -0.55, 2.95), (0.0, 0.0, 1.48), energy=130.0, spot_deg=48.0, hex_col="#CFE3F6")
    _add_area_light("BayBlueWallFill", (1.85, -0.65, 1.75), (-0.1, 1.5, 1.55), energy=52.0, size=2.2, hex_col="#35628B")
    _add_spot_light("BayCrimsonRim", (-1.55, 0.55, 2.05), (0.05, -0.15, 1.48), energy=220.0, spot_deg=26.0, hex_col="#E81016")

    _add_camera((0.0, -2.02, 1.54), (0.0, 0.0, 1.47), lens=50.0)
    _save_render("blender_interrogation_bay_render.png")


def render_characters_sheet() -> None:
    bc.clear_scene()
    bc.configure_cycles_cpu(samples=56, width=1280, height=720)
    _setup_world(0.16, "#0E1C2B")
    am = _arch_materials()

    _box_uv("Floor", (10.0, 10.0, 0.06), (0.0, 0.0, -0.03), am["floor"], tile_m=1.4)
    _box_uv("BackWall", (10.0, 0.08, 5.0), (0.0, 1.5, 2.5), am["wall"], tile_m=1.8)
    _box_uv("FrameDivider", (0.05, 0.08, 3.0), (0.0, 1.44, 1.5), am["steel"], tile_m=0.8, bevel=0.004)

    _import_glb(os.path.join(bc.CHAR_GLB_DIR, "char_marsh_1968.glb"), (-0.52, 0.0, 0.0), (0.0, 0.0, 14.0))
    _import_glb(os.path.join(bc.CHAR_GLB_DIR, "char_reyes_1968.glb"), (0.52, 0.0, 0.0), (0.0, 0.0, -14.0))

    _add_area_light("PortraitKey", (0.15, -2.80, 1.95), (0.0, 0.0, 1.38), energy=72.0, size=1.75, hex_col="#E0ECF8")
    _add_spot_light("OverheadAccent", (0.0, -1.55, 3.10), (0.0, 0.0, 1.30), energy=140.0, spot_deg=54.0, hex_col="#CFE3F6")
    _add_area_light("BlueFill", (2.30, -1.90, 1.75), (0.0, 0.4, 1.25), energy=45.0, size=2.4, hex_col="#40729E")
    _add_area_light("CrimsonRimL", (-1.85, 1.05, 1.90), (-0.45, 0.0, 1.42), energy=185.0, size=1.0, hex_col="#E0141C")
    _add_area_light("CrimsonRimR", (1.85, 1.05, 1.90), (0.45, 0.0, 1.42), energy=165.0, size=1.0, hex_col="#E0141C")

    _add_camera((0.0, -2.88, 1.34), (0.0, 0.0, 1.15), lens=42.0)
    _save_render("blender_characters_sheet.png")


def render_props_showcase() -> None:
    bc.clear_scene()
    bc.configure_cycles_cpu(samples=48, width=1280, height=720)
    _setup_world(0.42, "#1A3148")
    am = _arch_materials()

    _box_uv("Floor", (14.0, 12.0, 0.06), (0.0, 0.0, -0.03), am["floor"], tile_m=1.4)
    _box_uv("Backdrop", (14.0, 0.08, 6.0), (0.0, 2.2, 3.0), am["wall"], tile_m=1.9)
    _box_uv("BackdropWainscot", (14.0, 0.05, 0.96), (0.0, 2.13, 0.48), am["steel"], tile_m=1.2)

    # Back row: Credenza + Framed Plan + Spotless Lamp + Series-68 Door + Closet 302
    _import_glb(os.path.join(bc.PROP_GLB_DIR, "prop_steel_credenza_p04.glb"), (-1.65, 1.25, 0.0))
    _import_glb(os.path.join(bc.PROP_GLB_DIR, "prop_grounds_plan_p08.glb"), (-1.65, 2.12, 1.72))
    _import_glb(os.path.join(bc.PROP_GLB_DIR, "prop_brass_lamp_spotless.glb"), (-2.30, 1.25, 0.98))
    _import_glb(os.path.join(bc.PROP_GLB_DIR, "prop_series68_door_p06.glb"), (0.28, 1.40, 0.0), (0.0, 0.0, -10.0))
    _import_glb(os.path.join(bc.PROP_GLB_DIR, "prop_closet302_bench_p07.glb"), (1.95, 0.85, 0.0), (0.0, 0.0, -90.0))
    _import_glb(os.path.join(bc.PROP_GLB_DIR, "prop_pendant_fixture_1968.glb"), (-0.18, 0.25, 2.95))

    # Front hero desk & chair with desk clues clearly visible
    _import_glb(os.path.join(bc.PROP_GLB_DIR, "prop_executive_desk_1968.glb"), (-0.95, -0.75, 0.0), (0.0, 0.0, 10.0))
    _import_glb(os.path.join(bc.PROP_GLB_DIR, "prop_banker_lamp_crimson.glb"), (-1.58, -0.60, 0.745), (0.0, 0.0, -20.0))
    _import_glb(os.path.join(bc.PROP_GLB_DIR, "prop_blotter_tea_mug_p02.glb"), (-0.92, -0.92, 0.745), (0.0, 0.0, 10.0))
    _import_glb(os.path.join(bc.PROP_GLB_DIR, "prop_bakelite_phone_p03.glb"), (-1.22, -0.58, 0.745), (0.0, 0.0, -16.0))
    _import_glb(os.path.join(bc.PROP_GLB_DIR, "prop_vesperin_bottle_p01.glb"), (-0.28, -0.72, 0.745))
    _import_glb(os.path.join(bc.PROP_GLB_DIR, "prop_visitor_chair_runner_p05.glb"), (0.98, -0.80, 0.0), (0.0, 0.0, -145.0))

    _add_spot_light("MainKey", (1.2, -3.5, 4.4), (0.0, 0.3, 0.8), energy=820.0, spot_deg=78.0, hex_col="#E4EEF8")
    _add_area_light("CoolBlueFill", (-3.8, -2.5, 2.6), (0.0, 0.4, 0.8), energy=240.0, size=3.4, hex_col="#5C8FB8")
    _add_area_light("CrimsonAccent", (2.6, 1.5, 2.0), (1.0, 0.6, 0.9), energy=145.0, size=1.4, hex_col="#E0141C")

    _add_camera((0.15, -4.75, 2.28), (0.0, 0.25, 0.92), lens=32.0)
    _save_render("blender_props_showcase_sheet.png")


def main() -> None:
    bc.ensure_dirs()
    render_office304_diorama()
    render_interrogation_bay()
    render_characters_sheet()
    render_props_showcase()
    print("=== ALL 4 PBR BLUE/CRIMSON OIDN-DENOISED CYCLES RENDERS COMPLETE ===")


if __name__ == "__main__":
    main()
