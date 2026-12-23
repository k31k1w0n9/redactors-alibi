"""Builds 13 upgraded 1968 Office 304 / East Corridor / Closet 302 / Office 305
props using artist-modeled CC0 Poly Haven 1k glTF meshes fused with bespoke
forensic storytelling details, unified under Liminal 3D Slate & Crimson matte
PBR shading (Blender 4.2.23 LTS).
"""
import math
import os
import sys

SCRIPT_DIR = os.path.dirname(os.path.abspath(__file__))
if SCRIPT_DIR not in sys.path:
    sys.path.insert(0, SCRIPT_DIR)

import bpy
from mathutils import Vector
import blender_common as bc


def build_executive_desk() -> None:
    bc.clear_scene()
    p = bc.build_palette()
    # Real Poly Haven metal_office_desk preserving full 1k PBR albedo/normal/ARM
    objs = bc.import_polyhaven_mesh(
        "metal_office_desk",
        target_dims=(2.08, 0.96, 0.74),
        recenter_xy=True,
        ground_z=True,
        max_tris=9000,
    )
    bc.preserve_pbr_grade(objs, tint_hex="#5A7EA0", tint_strength=0.32, sat_mul=0.78, tag="desk")
    inlay_mat = bc.make_pbr_tex_mat(
        "mat_desk_inlay_pbr",
        "blue_metal_plate",
        tint_hex="#52789A",
        tint_strength=0.35,
        sat_mul=0.75,
        uv_scale=(1.0, 1.0),
        specular=0.50,
    )
    inlay = bc.add_bevel_box("DeskBlotInlay", (1.98, 0.88, 0.008), (0.0, 0.0, 0.741), mat=inlay_mat, bevel=0.002)
    bc.apply_box_uv(inlay, 0.9)
    objs.append(inlay)
    objs.append(bc.add_bevel_box("SteelSlotFrame", (0.34, 0.09, 0.012), (-0.68, 0.24, 0.748), mat=p["pewter"], bevel=0.002))
    objs.append(bc.add_bevel_box("SteelSlotRecess", (0.28, 0.03, 0.009), (-0.68, 0.24, 0.751), mat=p["void"], bevel=0.001))
    objs.append(bc.add_bevel_box("SteelSlotAccent", (0.28, 0.008, 0.010), (-0.68, 0.22, 0.752), mat=p["crimson"], bevel=0.001))
    bc.save_and_export("prop_executive_desk_1968", objs, bc.PROP_GLB_DIR, source_note="polyhaven_cc0:metal_office_desk_pbr+bespoke_slot")


def build_banker_lamp_crimson() -> None:
    bc.clear_scene()
    p = bc.build_palette()
    # Real Poly Haven articulated desk_lamp_arm_01 keeping brushed metal PBR + vivid crimson hood glow
    objs = bc.import_polyhaven_mesh(
        "desk_lamp_arm_01",
        target_height=0.46,
        recenter_xy=True,
        ground_z=True,
        max_tris=5000,
    )
    bc.preserve_pbr_grade(
        objs,
        tint_hex="#6884A0",
        tint_strength=0.22,
        slot_overrides={"light": p["crimson_lamp"]},
        tag="lamp_arm",
    )
    objs.append(bc.add_cyl("CrimsonRimGlow", 0.072, 0.072, 0.018, (0.14, 0.0, 0.34), (0.0, 22.0, 0.0), segments=20, mat=p["crimson_lamp"]))
    bc.save_and_export("prop_banker_lamp_crimson", objs, bc.PROP_GLB_DIR, source_note="polyhaven_cc0:desk_lamp_arm_01_pbr")


def build_pendant_fixture() -> None:
    bc.clear_scene()
    p = bc.build_palette()
    # Real Poly Haven hanging_industrial_lamp pivoted at ceiling (z=0 hanging down)
    objs = bc.import_polyhaven_mesh(
        "hanging_industrial_lamp",
        target_height=0.94,
        recenter_xy=True,
        ground_z=False,
        hang_top_z=True,
        max_tris=5500,
    )
    bc.preserve_pbr_grade(
        objs,
        tint_hex="#3A5875",
        tint_strength=0.32,
        slot_overrides={"glass": p["bulb_warm"]},
        tag="pendant",
    )
    bc.save_and_export("prop_pendant_fixture_1968", objs, bc.PROP_GLB_DIR, source_note="polyhaven_cc0:hanging_industrial_lamp_pbr")


def build_brass_lamp_spotless() -> None:
    bc.clear_scene()
    p = bc.build_palette()
    objs = []
    base_prof = [(0.10, 0.0), (0.098, 0.016), (0.072, 0.028), (0.036, 0.055), (0.020, 0.085), (0.018, 0.245), (0.034, 0.258)]
    objs.append(bc.add_lathe("BrassBase", base_prof, (0.0, 0.0, 0.0), segments=32, mat=p["brass"]))
    shade_prof = [(0.132, 0.238), (0.086, 0.402), (0.078, 0.402), (0.124, 0.238)]
    objs.append(bc.add_lathe("SlateShade", shade_prof, (0.0, 0.0, 0.0), segments=32, mat=p["icy_slate"], cap_bottom=False, cap_top=False))
    objs.append(bc.add_cyl("Finial", 0.014, 0.005, 0.028, (0.0, 0.0, 0.416), segments=16, mat=p["brass"]))
    bc.save_and_export("prop_brass_lamp_spotless", objs, bc.PROP_GLB_DIR, source_note="original_blender_3d")


def build_vesperin_bottle_p01() -> None:
    bc.clear_scene()
    p = bc.build_palette()
    objs = []
    bottle_prof = [
        (0.034, 0.0), (0.036, 0.006), (0.036, 0.078),
        (0.030, 0.092), (0.025, 0.098), (0.025, 0.110),
    ]
    objs.append(bc.add_lathe("AmberBottle", bottle_prof, (-0.015, 0.0, 0.0), segments=32, mat=p["amber_glass"]))
    objs.append(bc.add_cyl("RxLabel", 0.0368, 0.0368, 0.044, (-0.015, 0.0, 0.044), segments=32, mat=p["paper"]))
    objs.append(bc.add_cyl("RxStripe", 0.0372, 0.0372, 0.006, (-0.015, 0.0, 0.058), segments=32, mat=p["crimson"]))
    objs.append(bc.add_cyl("CapBody", 0.0288, 0.0288, 0.022, (-0.015, 0.0, 0.109), segments=24, mat=p["paper"], smooth=False))
    objs.append(bc.add_cyl("OilSmearRim", 0.0296, 0.0296, 0.005, (-0.015, 0.0, 0.101), segments=24, mat=p["amber_oil"]))
    for i, (tx, ty) in enumerate(((0.038, -0.018), (0.052, -0.004), (0.034, 0.012), (0.050, 0.020))):
        objs.append(bc.add_cyl(f"Tablet_{i}", 0.0065, 0.0065, 0.004, (tx, ty, 0.002), segments=14, mat=p["paper"]))
    bc.save_and_export("prop_vesperin_bottle_p01", objs, bc.PROP_GLB_DIR, source_note="original_blender_3d")


def build_blotter_tea_mug_p02() -> None:
    bc.clear_scene()
    p = bc.build_palette()
    # Glazed ivory ceramic teacup extracted from Poly Haven tea_set_01 keeping PBR
    cup_objs = bc.import_polyhaven_mesh(
        "tea_set_01",
        target_height=0.088,
        recenter_xy=True,
        ground_z=True,
        max_tris=2000,
        keep_only_substr="cup_small_01",
    )
    bc.preserve_pbr_grade(cup_objs, tint_hex="#DCE4EE", tint_strength=0.05, sat_mul=0.92, tag="teacup")
    for co in cup_objs:
        co.location += Vector((0.24, -0.02, 0.0))
    bpy.ops.object.select_all(action="DESELECT")
    for co in cup_objs:
        co.select_set(True)
    bpy.context.view_layer.objects.active = cup_objs[0]
    bpy.ops.object.transform_apply(location=True, rotation=False, scale=False)

    objs = list(cup_objs)
    objs.append(bc.add_cyl("ChalkySlurry", 0.034, 0.034, 0.005, (0.24, -0.02, 0.068), segments=22, mat=p["slurry"]))
    tea_spill_mat = bc.make_mat("mat_tea_spill_glossy", "#B57B24", roughness=0.08, metallic=0.02, specular=0.84)
    desk_pad_mat = bc.make_mat("mat_desk_pad_matte", "#9AA8B6", roughness=0.96, specular=0.10)
    blotter_paper_mat = bc.make_mat("mat_blotter_paper_matte", "#B4C2CE", roughness=0.96, specular=0.10)
    objs.append(bc.add_bevel_box("DeskPad", (0.50, 0.34, 0.006), (-0.06, 0.0, 0.003), mat=desk_pad_mat, bevel=0.001))
    objs.append(bc.add_cyl("TeaSpillMain", 0.088, 0.088, 0.004, (-0.18, -0.09, 0.008), segments=24, mat=tea_spill_mat))
    objs.append(bc.add_cyl("TeaSpillLobe", 0.056, 0.056, 0.004, (-0.09, -0.11, 0.008), segments=20, mat=tea_spill_mat))
    blotter_frame_mat = bc.make_pbr_tex_mat("mat_blotter_frame_pbr", "blue_metal_plate", tint_hex="#486884", tint_strength=0.30, uv_scale=(1.0, 1.0))
    bframe = bc.add_bevel_box("BlotterFrame", (0.52, 0.36, 0.012), (-0.06, 0.018, 0.048), (4.5, 5.5, 2.0), mat=blotter_frame_mat, bevel=0.003)
    bc.apply_box_uv(bframe, 0.5)
    objs.append(bframe)
    objs.append(bc.add_bevel_box("BlotterTopSheet", (0.46, 0.30, 0.006), (-0.06, 0.018, 0.057), (4.5, 5.5, 2.0), mat=blotter_paper_mat, bevel=0.001))
    bc.save_and_export("prop_blotter_tea_mug_p02", objs, bc.PROP_GLB_DIR, source_note="polyhaven_cc0:tea_set_01_pbr+bespoke_blotter")


def build_bakelite_phone_p03() -> None:
    bc.clear_scene()
    p = bc.build_palette()
    objs = []
    objs.append(bc.add_bevel_box("PhoneBase", (0.19, 0.21, 0.055), (0.0, 0.0, 0.0275), mat=p["bakelite"], bevel=0.013, segments=3, smooth=True))
    objs.append(bc.add_bevel_box("PhoneDeck", (0.165, 0.16, 0.048), (0.0, 0.01, 0.068), (-18.0, 0.0, 0.0), mat=p["bakelite"], bevel=0.011, segments=3, smooth=True))
    objs.append(bc.add_cyl("RotaryRing", 0.056, 0.056, 0.012, (0.0, -0.028, 0.078), (72.0, 0.0, 0.0), segments=32, mat=p["steel"]))
    objs.append(bc.add_cyl("RotaryCard", 0.030, 0.030, 0.014, (0.0, -0.031, 0.079), (72.0, 0.0, 0.0), segments=24, mat=p["paper"]))
    for i in range(10):
        ang = math.radians(-115.0 + i * 26.0)
        hx = 0.043 * math.cos(ang)
        hz = 0.043 * math.sin(ang)
        objs.append(bc.add_cyl(f"DialHole_{i}", 0.006, 0.006, 0.015, (hx, -0.030 - hz * 0.30, 0.079 + hz * 0.94), (72.0, 0.0, 0.0), segments=10, mat=p["void"]))
    objs.append(bc.add_bevel_box("FingerStop", (0.014, 0.018, 0.018), (0.044, -0.048, 0.062), (72.0, 0.0, 0.0), mat=p["brass"], bevel=0.002))
    objs.append(bc.add_bevel_box("CradleLeftChipped", (0.022, 0.026, 0.024), (-0.056, 0.058, 0.106), mat=p["bakelite"], bevel=0.003))
    objs.append(bc.add_bevel_box("CradleLeftChipEdge", (0.020, 0.012, 0.006), (-0.056, 0.058, 0.119), (15.0, 0.0, 0.0), mat=p["crimson_dark"], bevel=0.001))
    objs.append(bc.add_bevel_box("CradleRight", (0.022, 0.026, 0.040), (0.056, 0.058, 0.114), mat=p["bakelite"], bevel=0.004))
    handset_pts = [
        (-0.105, 0.042, 0.128), (-0.060, 0.058, 0.140), (0.0, 0.062, 0.144),
        (0.062, 0.060, 0.140), (0.108, 0.048, 0.130),
    ]
    objs.append(bc.add_tube_along_points("HandsetBar", handset_pts, 0.016, sides=14, mat=p["bakelite"]))
    objs.append(bc.add_cyl("HandsetEar", 0.028, 0.022, 0.024, (-0.105, 0.040, 0.120), (14.0, 0.0, 0.0), segments=20, mat=p["bakelite"]))
    objs.append(bc.add_cyl("HandsetMic", 0.028, 0.022, 0.024, (0.108, 0.046, 0.122), (14.0, 0.0, 0.0), segments=20, mat=p["bakelite"]))
    objs.append(
        bc.add_coil_tube(
            "CoiledCord",
            start=(-0.088, 0.022, 0.040),
            end=(-0.135, -0.095, 0.105),
            coil_radius=0.011, wire_radius=0.0034, turns=10.5, sag=0.025, samples=110, mat=p["bakelite"],
        )
    )
    bc.save_and_export("prop_bakelite_phone_p03", objs, bc.PROP_GLB_DIR, source_note="original_blender_3d")


def build_steel_credenza_p04() -> None:
    bc.clear_scene()
    p = bc.build_palette()
    # Two paired Poly Haven drawer_cabinet units keeping full steel PBR
    left_objs = bc.import_polyhaven_mesh("drawer_cabinet", target_dims=(0.98, 0.60, 0.98), recenter_xy=True, ground_z=True, max_tris=4000)
    bc.preserve_pbr_grade(left_objs, tint_hex="#3E5F7E", tint_strength=0.38, sat_mul=0.72, tag="cred_l")
    for o in left_objs:
        o.location.x -= 0.51
    right_objs = bc.import_polyhaven_mesh("drawer_cabinet", target_dims=(0.98, 0.60, 0.98), recenter_xy=True, ground_z=True, max_tris=4000)
    bc.preserve_pbr_grade(right_objs, tint_hex="#3E5F7E", tint_strength=0.38, sat_mul=0.72, tag="cred_r")
    for o in right_objs:
        o.location.x += 0.51

    bpy.ops.object.select_all(action="DESELECT")
    objs = left_objs + right_objs
    for o in objs:
        o.select_set(True)
    bpy.context.view_layer.objects.active = objs[0]
    bpy.ops.object.transform_apply(location=True, rotation=False, scale=False)

    top_mat = bc.make_pbr_tex_mat("mat_credenza_top_pbr", "blue_metal_plate", tint_hex="#4A6D8C", tint_strength=0.30, sat_mul=0.75, uv_scale=(1.0, 1.0))
    top_slab = bc.add_bevel_box("CredenzaTopSlab", (2.06, 0.62, 0.026), (0.0, 0.0, 0.967), mat=top_mat, bevel=0.004)
    bc.apply_box_uv(top_slab, 0.85)
    objs.append(top_slab)
    objs.append(bc.add_bevel_box("CornerTraceCue", (0.048, 0.048, 0.012), (1.00, -0.285, 0.978), mat=p["crimson_dark"], bevel=0.002))
    bc.save_and_export("prop_steel_credenza_p04", objs, bc.PROP_GLB_DIR, source_note="polyhaven_cc0:drawer_cabinet_x2_pbr")


def build_visitor_chair_runner_p05() -> None:
    bc.clear_scene()
    p = bc.build_palette()
    chair_objs = bc.import_polyhaven_mesh("modern_arm_chair_01", target_height=0.84, recenter_xy=True, ground_z=True, max_tris=5500)
    bc.preserve_pbr_grade(
        chair_objs,
        tint_hex="#466B8C",
        tint_strength=0.30,
        sat_mul=0.78,
        slot_grades={
            "legs": (None, 0.0, 0.92, 0.92),
            "pillow": ("#466B8C", 0.30, 0.78, 1.0),
        },
        tag="chair",
    )
    for o in chair_objs:
        o.location += Vector((0.0, 0.14, 0.016))
    bpy.ops.object.select_all(action="DESELECT")
    for o in chair_objs:
        o.select_set(True)
    bpy.context.view_layer.objects.active = chair_objs[0]
    bpy.ops.object.transform_apply(location=True, rotation=False, scale=False)

    objs = list(chair_objs)
    runner_mat = bc.make_pbr_tex_mat(
        "mat_crimson_runner",
        "dirty_carpet",
        tint_hex="#B80E16",
        tint_strength=0.78,
        sat_mul=0.18,
        val_mul=1.15,
        uv_scale=(2.0, 2.0),
        specular=0.18,
    )
    runner_trim_mat = bc.make_pbr_tex_mat(
        "mat_crimson_runner_trim",
        "dirty_carpet",
        tint_hex="#6E090E",
        tint_strength=0.82,
        sat_mul=0.15,
        val_mul=0.88,
        uv_scale=(2.0, 2.0),
        specular=0.15,
    )
    rbase = bc.add_bevel_box("RunnerBase", (1.20, 1.00, 0.012), (0.0, 0.0, 0.006), mat=runner_trim_mat, bevel=0.003)
    bc.apply_box_uv(rbase, 1.0)
    rweave = bc.add_bevel_box("RunnerWeave", (1.08, 0.88, 0.008), (0.0, 0.0, 0.012), mat=runner_mat, bevel=0.002)
    bc.apply_box_uv(rweave, 1.0)
    objs.extend([rbase, rweave])
    objs.append(bc.add_cyl("HeelPrintA", 0.025, 0.025, 0.005, (-0.28, -0.28, 0.017), segments=16, mat=p["limestone"]))
    objs.append(bc.add_cyl("HeelPrintB", 0.025, 0.025, 0.005, (-0.08, -0.36, 0.017), segments=16, mat=p["limestone"]))
    bc.save_and_export("prop_visitor_chair_runner_p05", objs, bc.PROP_GLB_DIR, source_note="polyhaven_cc0:modern_arm_chair_01_pbr+crimson_runner")


def build_series68_door_p06() -> None:
    bc.clear_scene()
    p = bc.build_palette()
    objs = []
    objs.append(bc.add_bevel_box("JambL", (0.07, 0.16, 2.12), (-0.445, 0.0, 1.06), mat=p["pewter"], bevel=0.004))
    objs.append(bc.add_bevel_box("JambR", (0.07, 0.16, 2.12), (0.445, 0.0, 1.06), mat=p["pewter"], bevel=0.004))
    objs.append(bc.add_bevel_box("Header", (0.96, 0.16, 0.08), (0.0, 0.0, 2.08), mat=p["pewter"], bevel=0.004))
    objs.append(bc.add_bevel_box("DoorSlab", (0.82, 0.06, 2.04), (0.0, 0.0, 1.02), mat=p["slate_wall"], bevel=0.005))
    objs.append(bc.add_bevel_box("LowerRecess", (0.58, 0.068, 0.62), (0.0, 0.0, 0.62), mat=p["navy_deep"], bevel=0.006))
    objs.append(bc.add_bevel_box("Kickplate", (0.78, 0.070, 0.22), (0.0, 0.0, 0.12), mat=p["steel"], bevel=0.003))
    objs.append(bc.add_bevel_box("VisionFrame", (0.38, 0.078, 0.54), (0.0, 0.0, 1.50), mat=p["navy"], bevel=0.006))
    objs.append(bc.add_bevel_box("VisionGlass", (0.30, 0.04, 0.46), (0.0, 0.0, 1.50), mat=p["icy_bright"], bevel=0.002))
    objs.append(bc.add_bevel_box("Escutcheon", (0.075, 0.082, 0.24), (0.31, -0.004, 1.02), mat=p["brass"], bevel=0.004))
    objs.append(bc.add_cyl("KeyCylinder", 0.014, 0.014, 0.094, (0.31, -0.004, 1.09), (90.0, 0.0, 0.0), segments=18, mat=p["brass"]))
    objs.append(bc.add_bevel_box("Lever", (0.125, 0.022, 0.022), (0.26, -0.066, 0.99), mat=p["brass"], bevel=0.004))
    objs.append(bc.add_bevel_box("OilSmudge", (0.05, 0.088, 0.03), (0.31, -0.006, 1.115), mat=p["amber_oil"], bevel=0.003))
    bc.save_and_export("prop_series68_door_p06", objs, bc.PROP_GLB_DIR, source_note="original_blender_3d")


def build_closet302_bench_p07() -> None:
    bc.clear_scene()
    p = bc.build_palette()
    shelves = bc.import_polyhaven_mesh("steel_frame_shelves_01", target_dims=(0.68, 1.38, 1.55), recenter_xy=True, ground_z=True, max_tris=4500)
    bc.preserve_pbr_grade(shelves, tint_hex="#4A6884", tint_strength=0.28, sat_mul=0.80, tag="shelves")

    power = bc.import_polyhaven_mesh("power_box_01", target_height=0.46, recenter_xy=True, ground_z=False, max_tris=2500, rot_deg=(0.0, 0.0, 90.0))
    bc.preserve_pbr_grade(power, tint_hex="#4A6884", tint_strength=0.24, sat_mul=0.82, tag="powerbox")
    for o in power:
        o.location += Vector((-0.24, 0.24, 1.24))

    gloves = bc.import_polyhaven_mesh("garden_gloves_01", target_height=0.075, recenter_xy=True, ground_z=True, max_tris=2200)
    bc.preserve_pbr_grade(gloves, tint_hex="#687C8E", tint_strength=0.18, sat_mul=0.85, tag="gloves")
    for o in gloves:
        o.location += Vector((0.06, 0.28, 0.78))

    bpy.ops.object.select_all(action="DESELECT")
    objs = shelves + power + gloves
    for o in objs:
        o.select_set(True)
    bpy.context.view_layer.objects.active = objs[0]
    bpy.ops.object.transform_apply(location=True, rotation=False, scale=False)

    objs.append(bc.add_bevel_box("WorkShelfPlate", (0.64, 1.30, 0.025), (0.0, 0.0, 0.768), mat=p["slate_light"], bevel=0.003))
    objs.append(bc.add_bevel_box("Ballast3E4", (0.20, 0.36, 0.09), (0.04, -0.24, 0.825), (0.0, 0.0, 12.0), mat=p["navy"], bevel=0.005))
    objs.append(bc.add_cyl("BallastOilPool", 0.16, 0.16, 0.006, (0.08, -0.02, 0.784), segments=20, mat=p["amber_oil"]))
    objs.append(bc.add_bevel_box("BreakerToggle", (0.04, 0.05, 0.08), (-0.12, 0.24, 1.26), mat=p["crimson"], bevel=0.003))
    objs.append(bc.add_bevel_box("MK3Pegboard", (0.04, 0.42, 0.38), (-0.28, -0.34, 1.24), mat=p["navy_deep"], bevel=0.004))
    objs.append(bc.add_cyl("MK3KeyBow", 0.024, 0.024, 0.008, (-0.245, -0.34, 1.27), (0.0, 90.0, 0.0), segments=16, mat=p["brass"]))
    objs.append(bc.add_bevel_box("MK3KeyBlade", (0.008, 0.014, 0.075), (-0.245, -0.34, 1.22), mat=p["brass"], bevel=0.001))
    bc.save_and_export("prop_closet302_bench_p07", objs, bc.PROP_GLB_DIR, source_note="polyhaven_cc0:shelves+power_box+gloves_pbr")


def build_grounds_plan_p08() -> None:
    bc.clear_scene()
    p = bc.build_palette()
    frame_objs = bc.import_polyhaven_mesh(
        "hanging_picture_frame_01",
        target_dims=(1.12, None, 0.84),
        recenter_xy=True,
        ground_z=False,
        max_tris=2000,
    )
    mn, mx = bc.compute_bounds(frame_objs)
    cz = 0.5 * (mn.z + mx.z)
    for o in frame_objs:
        o.location.z -= cz
    bc.preserve_pbr_grade(
        frame_objs,
        tint_hex="#48647E",
        tint_strength=0.28,
        slot_overrides={"artwork": p["paper"], "glass": p["icy_slate"]},
        tag="frame",
    )
    bpy.ops.object.select_all(action="DESELECT")
    for o in frame_objs:
        o.select_set(True)
    bpy.context.view_layer.objects.active = frame_objs[0]
    bpy.ops.object.transform_apply(location=True, rotation=False, scale=False)

    objs = list(frame_objs)
    # Apply crisp procedural 1024x768 architectural blueprint PNG onto planar front-facing plate (-Y Blender / +Z Godot)
    bp_path = os.path.join(bc.TINTED_TEX_DIR, "p08_grounds_plan_blueprint.png")
    bp_mat = bpy.data.materials.new(name="mat_p08_blueprint")
    bp_mat.use_nodes = True
    nt = bp_mat.node_tree
    bsdf = nt.nodes.get("Principled BSDF")
    tex_node = nt.nodes.new("ShaderNodeTexImage")
    img = bpy.data.images.load(bp_path, check_existing=True)
    tex_node.image = img
    nt.links.new(tex_node.outputs["Color"], bsdf.inputs["Base Color"])
    if "Roughness" in bsdf.inputs:
        bsdf.inputs["Roughness"].default_value = 0.85
    if "Specular IOR Level" in bsdf.inputs:
        bsdf.inputs["Specular IOR Level"].default_value = 0.15

    import bmesh
    bm = bmesh.new()
    uv_layer = bm.loops.layers.uv.new("UVMap")
    w_half, h_half, y_front = 0.49, 0.35, -0.028
    v0 = bm.verts.new((-w_half, y_front, -h_half))
    v1 = bm.verts.new((w_half, y_front, -h_half))
    v2 = bm.verts.new((w_half, y_front, h_half))
    v3 = bm.verts.new((-w_half, y_front, h_half))
    face = bm.faces.new((v0, v1, v2, v3))
    uvs = [(0.0, 0.0), (1.0, 0.0), (1.0, 1.0), (0.0, 1.0)]
    for loop, uv in zip(face.loops, uvs):
        loop[uv_layer].uv = uv
    mesh = bpy.data.meshes.new("PlanBlueprintPlate")
    bm.to_mesh(mesh)
    bm.free()
    plate = bpy.data.objects.new("PlanBlueprintPlate", mesh)
    bpy.context.collection.objects.link(plate)
    plate.data.materials.append(bp_mat)
    objs.append(plate)
    objs.append(bc.add_bevel_box("PlanBackplate", (0.98, 0.014, 0.70), (0.0, -0.020, 0.0), mat=p["navy_deep"], bevel=0.002))
    # Two sleek small crimson push-pins matching the Dock and Civic Club rear-door waypoints
    objs.append(bc.add_cyl("DockPin", 0.011, 0.011, 0.012, (-0.24, -0.034, -0.21), (90.0, 0.0, 0.0), segments=16, mat=p["crimson"]))
    objs.append(bc.add_cyl("ClubPin", 0.011, 0.011, 0.012, (0.17, -0.034, -0.21), (90.0, 0.0, 0.0), segments=16, mat=p["crimson"]))
    bc.save_and_export("prop_grounds_plan_p08", objs, bc.PROP_GLB_DIR, source_note="polyhaven_cc0:hanging_picture_frame_01_pbr+procedural_blueprint_png")


def build_office304_dressing() -> None:
    """Bundled 1968 bureau set dressing placed relative to Office 304 origin (0,0,0)."""
    bc.clear_scene()
    p = bc.build_palette()
    all_objs = []

    def place(asset_id: str, loc: tuple, rot: tuple = (0.0, 0.0, 0.0), target_h: float = None, tint_hex: str = None, tint_strength: float = 0.0, sat_mul: float = 0.90, max_tris: int = 1600, exclude: str = "", keep: str = ""):
        objs = bc.import_polyhaven_mesh(
            asset_id, target_height=target_h, recenter_xy=True, ground_z=True, rot_deg=rot, max_tris=max_tris, exclude_substr=exclude, keep_only_substr=keep
        )
        bc.preserve_pbr_grade(objs, tint_hex=tint_hex, tint_strength=tint_strength, sat_mul=sat_mul, tag=asset_id)
        for o in objs:
            o.location += Vector(loc)
        all_objs.extend(objs)

    # Desk-top props (desk centered at (0.20, 0.35) in Blender -> Godot (0.20, -0.35), top z=0.749)
    place("binder_notebook", (-0.54, 0.14, 0.749), rot=(0.0, 0.0, -14.0), target_h=0.055, tint_hex="#2E4A66", tint_strength=0.35, keep="closed")
    place("clipboard", (0.50, 0.56, 0.749), rot=(0.0, 0.0, 18.0), target_h=0.020, tint_strength=0.0, sat_mul=0.95)
    # Explicit A4 metric footprint so thin paper stack never blows up horizontally
    a4_objs = bc.import_polyhaven_mesh(
        "office_notepads", target_dims=(0.21, 0.297, 0.014), recenter_xy=True, ground_z=True, rot_deg=(0.0, 0.0, -8.0), max_tris=600, keep_only_substr="a4_stack"
    )
    bc.preserve_pbr_grade(a4_objs, tint_strength=0.0, sat_mul=0.96, tag="a4_stack")
    for o in a4_objs:
        o.location += Vector((0.92, 0.14, 0.749))
    all_objs.extend(a4_objs)
    place("stationery_supplies", (0.48, 0.18, 0.749), rot=(0.0, 0.0, 12.0), target_h=0.11, tint_strength=0.0, sat_mul=0.95, exclude="eraser")
    place("vintage_stapler", (-0.28, 0.10, 0.749), rot=(0.0, 0.0, 26.0), target_h=0.058, tint_hex="#A8141C", tint_strength=0.50, sat_mul=0.55)

    # Wall clock mounted above rear credenza facing south (-Y in Blender -> +Z in Godot) — KEEP REAL NUMBERED DIAL, HANDS & GLASS!
    place("wall_clock", (-1.15, 2.36, 1.92), rot=(0.0, 0.0, 0.0), target_h=0.34, tint_strength=0.0, sat_mul=1.0)

    # Vintage metal trash can beside right leg of desk
    place("metal_trash_can", (1.56, 0.32, 0.0), rot=(0.0, 0.0, 0.0), target_h=0.46, tint_hex="#344F68", tint_strength=0.30, sat_mul=0.80, exclude="rust")

    bpy.ops.object.select_all(action="DESELECT")
    for o in all_objs:
        o.select_set(True)
    bpy.context.view_layer.objects.active = all_objs[0]
    bpy.ops.object.transform_apply(location=True, rotation=False, scale=False)
    bc.save_and_export("prop_office304_dressing", all_objs, bc.PROP_GLB_DIR, source_note="polyhaven_cc0:office_dressing_bundle_pbr")


def main() -> None:
    bc.ensure_dirs()
    build_executive_desk()
    build_banker_lamp_crimson()
    build_pendant_fixture()
    build_brass_lamp_spotless()
    build_vesperin_bottle_p01()
    build_blotter_tea_mug_p02()
    build_bakelite_phone_p03()
    build_steel_credenza_p04()
    build_visitor_chair_runner_p05()
    build_series68_door_p06()
    build_closet302_bench_p07()
    build_grounds_plan_p08()
    build_office304_dressing()
    print("=== ALL 13 UPGRADED POLY HAVEN + BESPOKE PROPS EXPORTED ===")


if __name__ == "__main__":
    main()
