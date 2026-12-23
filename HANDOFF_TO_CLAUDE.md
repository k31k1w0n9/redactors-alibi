# The Redactor's Alibi — Handoff to Claude

> **Updated**: 2026-12-23 · **Project Root**: `/home/antigravity/redactors-alibi/` · **Locked Engine**: **Godot `4.8.stable` (`Forward+`, `AgX`, `SDFGI`, `SSAO`, `SSIL`, `VolumetricFog`, `Glow`, 3D LUT, GDScript 2.0)** + Blender `4.2.23 LTS` (`MPFB v2.0.18`)
> **Locked Decisions**: **Path A — stay in Godot 4.8, 100% CC0 1.0 (or original project-built) assets only.** NO Unreal Engine 5. NO CC-BY, Fab, MetaHuman, body-scan, or AI-made 3D assets.
> **Build Status**: **7/7 headless checks passing (`0` errors, `0` `art_source/` leaks)** · `22` GDScript files · `3` shaders (`8/10/3` uniforms preserved) · `15` embedded-PBR `.glb` assets (`117,349,832 B` = `111.91 MiB`) · `8` Poly Haven `1k` architectural PBR texture sets (`24` JPGs) · `248M` total `assets/` · native `ImageTexture3D` LUT (`fx/blue_red_grade_lut.res`) · Windows zip at `/home/antigravity/redactors-alibi-godot48-windows.zip` (`243M`).
> **Current Visual Milestone**: **Step 1 (Compare & Plan) COMPLETED — awaiting user OK before starting Step 2.** The user locked **3 exact AI concept images** as their visual north star ("they are the best visuals so far and they are my target; the running game is nowhere near them yet"). Matched-angle real Godot 4.8 `Forward+` baseline screenshots were captured cleanly via Mesa Lavapipe without editing any project files.

---

## 1. Locked Goal, Constraints & Current Status

*The Redactor's Alibi* is an indie detective game combining unguided 70/30 forensics (*Return of the Obra Dinn*, *Scene Investigators*, *Death at Fleming Manor*), psychological cross-examinations (*Ace Attorney Investigations 2*, *Danganronpa*, *Raging Loop*), and fourth-wall HUD warfare.

### Locked User Decisions & Strict Limits (Do Not Break or Re-Ask)
1. **Engine**: **Godot 4.8 (`Forward+`) only.** Do NOT propose migrating to Unreal Engine 5.
2. **Licensing**: **100% CC0 1.0 Universal or original project-built Blender/procedural assets ONLY.** Ask before using anything non-CC0, deleting files, adding plugins, or changing the engine.
3. **Visuals-Only Rule**: Change **visuals only** (lighting, materials, textures, models, camera look, UI presentation, effects). **Do NOT change the story, clues, puzzles, dialogue, or controls.**
4. **Real 3D Scene Integrity**: The look must come from the real 3D scene and still hold when the player walks around — **no picture used as a background**, and **no lighting that works from only one angle**.
5. **Strict Screenshot Honesty**: Never show a Blender render or an AI image as a game screenshot. **Label every single image with where it came from.**
6. **Git Rule**: If using git, the user must be the **only author and committer**, with **no AI co-author line**. *(Note: `/home/antigravity/redactors-alibi` is currently NOT a git repository.)*
7. **Target Hardware**: User's Windows laptop with **RTX 4060 (8 GB VRAM)** at `1920×1080`. If you cannot measure real GPU performance, write **`NOT TESTED`**.
8. **Stop Condition**: Work **one image at a time** (Image 1 → Image 3 → Image 2), taking a fresh real Godot screenshot from the same angle after each big change. Stop when all 3 images are done, or if **3 rounds on one image bring no clear improvement** (then explain what is blocking it).
9. **Done When**:
   - Each of the 3 target images has a **side-by-side comparison picture** (target left, real Godot screenshot right, same angle).
   - The **5 biggest differences** for each image are fixed or explained with an honest technical reason.
   - Full headless check suite still passes **7/7 with 0 errors**, keeping all **12 Technical Gotchas** intact.
   - Final report in short, simple English: the 3 side-by-side pictures, what changed, what still looks different and why, and what the user needs to test on their laptop.

---

## 2. The 3 Locked Visual Targets vs. Real Godot 4.8 Baselines (Step 1 Audit)

> **What all 3 target images are**: All 3 are **AI concept pictures** generated earlier via Gemini / Nano Banana (NOT Blender renders and NOT real Godot screenshots).
> **How real Godot baselines were captured**: Real Godot `4.8.stable` Vulkan `1.4.318` `Forward+` on CPU software Vulkan (`Mesa Lavapipe` / `llvmpipe`, no physical GPU in this VM, zero OpenGL fallback) via external read-only scratch script `/home/antigravity/.gemini/jetski/brain/v1/default/jetski_remote_agents_3p_devbox/7bc0320d-6e3e-4fc6-b417-58851912f0b7/scratch/step1_capture_baseline.gd`.

| # | Target Image *(AI Concept Picture)* | Game Place | Matched Real Godot 4.8 `Forward+` Baseline *(CPU Lavapipe)* |
|---|---|---|---|
| **1** | `/home/antigravity/upload/219054f8-9a37-4337-b066-f51095e55248/photo-20261224-015234-izg2el.jpg` *(artifact copy: `noir3d_office_304_1798018104231.jpg`)* | **Office 304** — across Lindholm's desk toward rear wall, left fluted-glass corridor partition + silhouette, conical overhead pendant, crimson banker's lamp & phone | `step1_baseline_1_office304.png` (`FOV 58°`, `pos=(0.62, 1.36, 1.56)`, `target=(-0.30, 1.24, -1.10)`) |
| **2** | `/home/antigravity/upload/219054f8-9a37-4337-b066-f51095e55248/photo-20261224-015234-9qip4b.jpg` *(artifact copy: `noir3d_redaction_desk_1798018161301.jpg`)* | **Redaction / Private Ledger Desk** — steep top-down view of Official Bureau Audit Report, dual sliding fluted-glass + crimson refraction lens bars, recessed steel Truth Slip slot, and Plausibility Valve dial | `step1_baseline_2a_desk_topdown.png` (3D desk top-down `FOV 44°`, `pos=(0.20, 1.88, 0.48)`) **and** `step1_baseline_2b_ledger_modal.png` (current flat 2D `[Tab]` modal) |
| **3** | `/home/antigravity/upload/219054f8-9a37-4337-b066-f51095e55248/photo-20261224-015234-nr9t73.jpg` *(artifact copy: `noir3d_marsh_bay_1798018154728.jpg`)* | **Interrogation Glass Bay — Corinne Marsh** — 3/4 view across desk, Marsh seated left-of-center behind steel-framed cracked fluted glass on left, conical pendant, right-side floating dialogue/evidence UI | `step1_baseline_3_marsh_bay.png` (`FOV 42°`, `pos=bay+(0.55, 1.34, 2.02)`, `target=bay+(0.18, 1.20, -0.04)`, `EVASIVE`) |

*(All `step1_baseline_*.png` and `noir3d_*.jpg` files live in `/home/antigravity/.gemini/jetski/brain/v1/default/jetski_remote_agents_3p_devbox/7bc0320d-6e3e-4fc6-b417-58851912f0b7/`.)*

### Locked Palette Tokens (85–90% Slate-Blue / 10–15% Vivid Crimson)
| Token | Hex | Role |
|---|---|---|
| Pitch Shadow | `#0A0F14` | Deep cast shadows, exterior glass voids, stark chiaroscuro edges |
| Midnight Navy | `#0F1B29`–`#172738` | Recessed architectural bays, cabinet interiors, UI panel backdrops |
| Slate-Blue Architecture | `#2A4157`–`#4B708C` | Clean matte painted plaster walls, satin desk surfaces, ambient blue bounce |
| Icy-Slate Fluted Glass | `#6388A3`–`#789EB8` | Luminous frosted ribbed privacy partitions, specular edges, redaction bars |
| Crisp Audit Paper | `#DCE3EA` | Official Bureau Audit Report, dialogue card, crisp typography (`>= 4.5:1`) |
| Vivid Crimson Accent | `#C40C14`–`#D9141C` (`#8A0A10`) | Banker's lamp shade/pool, refraction lens bar, fracture web, speaker tag & active border |

---

## 3. Step 2 Execution Plan — 5 Biggest Differences & Fixes (One Image at a Time)

> **Execution Order**: **1) Image 1 (Office 304)** → **2) Image 3 (Interrogation Bay — Marsh)** → **3) Image 2 (Redaction / Private Ledger Desk)**. Wait for the user's OK on Step 1 before editing any files if they haven't confirmed yet.

### Target 1 (First) — Office 304 (`izg2el` vs `step1_baseline_1_office304.png`)
1. **Crushed near-black walls/shadows + heavy speckled grain**:
   - **Cause**: Dark wall tint (`Color(0.26, 0.40, 0.54)` on `plaster_grey_04`), weak `RoomBlueFillOmni` (`1.6`), downward-only `PendantSpot304`, and aggressive `film_grain.gdshader` (`grain_strength = 0.045`, `vignette_strength = 0.28`).
   - **Files**: `scenes/world/office_304_builder.gd`, `scenes/main.tscn`, `fx/film_grain.gdshader`.
   - **Fix**: Lift wall tint (`Color(0.46, 0.62, 0.76)`), raise `Environment_noir` ambient (`0.72`) + `SDFGI` energy (`1.35`), add soft omni/upward bounce lighting that works from all walk angles, cut `grain_strength` (`0.012`) and `vignette_strength` (`0.14`).
2. **Fluted glass looks like dark vertical bars with a red square behind it instead of a luminous frosted window with a silhouette**:
   - **Cause**: Dim corridor behind `FlutedPane304_A`, `CorridorCrimsonSconceBox` sitting in the glass sightline, `CorridorSilhouette` spawning in the open doorway (`z = 1.3`) instead of behind the glass (`z = -2.33..0.53`), and dark groove attenuation in `fluted_glass_3d.gdshader`.
   - **Files**: `fx/fluted_glass_3d.gdshader`, `scenes/world/office_304_builder.gd`.
   - **Fix**: Backlight the corridor behind `FlutedPane304_A` with cool icy-blue light, move crimson sconce out of that sightline, patrol `CorridorSilhouette` behind `FlutedPane304_A` (`z = -1.7..-0.1`), and brighten frosted translucency in `fluted_glass_3d.gdshader` (keep all 8 uniforms!).
3. **Hero props mismatch silhouette & material finish**:
   - **Cause**: Glossy streaky `blue_metal_plate` desk top with white border trim; articulated drafting-arm banker's lamp with floating orange disc instead of a classic brass-stem **crimson glass banker's shade**; caged industrial pendant mounted too high (`y = 3.20`) instead of a sleek wide black conical enamel shade with visible white bulb; flat bright blotter; missing dark slatted rear desk chair & wall light switch.
   - **Files**: `tools/blender/build_office304_props.py`, `scenes/world/office_304_builder.gd`.
   - **Fix**: Build 100% original Blender / CC0 models for the classic crimson-hood banker's lamp (downward warm-red `SpotLight3D`), wide black conical enamel pendant hung at `y = 2.48`, smooth matte dark-slate desk top/trim, off-white curled-corner blotter with tea stain, dark slatted rear desk chair, and wall light switch — preserving all 8 Case 1 clue props (`P-01`–`P-08`) and colliders untouched.
4. **Heavy full-width HUD bars cover pendant & lower desk**:
   - **Cause**: `scenes/ui/hud_controller.gd` draws a 68 px top bar and 62 px bottom bar.
   - **Files**: `scenes/ui/hud_controller.gd`, `ui/bureau_theme.tres`.
   - **Fix**: Slim into a minimal top hairline bar with a crisp crimson-underlined `304` badge top-right and compact bottom shortcut chips while preserving all controls and 3-resolution `test_ui_layout.gd` checks.
5. **Missing soft hazy pendant light cone & area-light penumbra**:
   - **Cause**: Low `volumetric_fog_density` (`0.012`) and hard point-source spotlight radius.
   - **Files**: `scenes/main.tscn`, `scenes/world/office_304_builder.gd`.
   - **Fix**: Set `light_size = 0.18`, `light_volumetric_fog_energy = 2.6`, `volumetric_fog_anisotropy = 0.45`.
   - **Honest Godot real-time limit**: AI multi-bounce area-light softness cannot be matched pixel-for-pixel in real time; `SDFGI` + `SSAO` + `SSIL` + `light_size` soft shadows + `VolumetricFog` is the closest angle-independent option.

### Target 3 (Second) — Interrogation Glass Bay: Corinne Marsh (`nr9t73` vs `step1_baseline_3_marsh_bay.png`)
1. **Glass partition is on the wrong side (right instead of left), backdrop is crushed pitch-black with grain, and architectural depth is missing**:
   - **Cause**: `BayGlassPane` is at `+X`, `BayBackWall` is too dark with fill off to the right, missing rear dark door & filing cabinet behind glass, heavy film grain.
   - **Files**: `scenes/world/interrogation_bay_3d.gd`, `fx/fluted_glass_3d.gdshader`, `fx/film_grain.gdshader`.
   - **Fix**: Move steel-framed sliding fluted glass to the **left** (`x < 0`), sharpen `corner_crack_mask()` into a radiating crimson spiderweb crack at the top-right corner of the pane (keep all 8 uniforms), add a dark recessed rear door behind Marsh, a CC0 filing cabinet behind the left glass, baseboards/right-wall pilaster, and brighten matte slate-blue walls (`Color(0.44, 0.59, 0.72)`) + overhead pendant bounce.
2. **Bottom dialogue box blocks Marsh's hands & counter dossier instead of floating on the right**:
   - **Cause**: `interrogation_hud.gd` uses `PRESET_BOTTOM_WIDE`, and `hud_controller.gd` keeps its exploration bottom bar visible.
   - **Files**: `scenes/ui/interrogation_hud.gd`, `scenes/ui/hud_controller.gd`, `ui/bureau_theme.tres`.
   - **Fix**: Redesign `InterrogationHUD` as a crisp **right-side floating stack** (crimson `MARSH:` name tag, high-contrast `#DCE3EA` audit-paper dialogue card with dark text, dark slate-navy evidence buttons with crimson focus border), show integrity bar + `EVASIVE` pill cleanly in the slim top bar, and hide the exploration bottom bar during interrogation (keep bay switchers & all `test_ui_layout.gd` checks passing).
3. **Marsh's pose, hair, clothing finish & neon-red cheek spill feel stiff/plastic**:
   - **Cause**: `BayCrimsonRim` shines strong red onto Marsh's cheek; arms hang straight down at her sides; `toigo_curled_under_bob` hangs flat/shiny; blocky chair rectangle sits behind her.
   - **Files**: `tools/blender/build_characters_1968.py`, `scenes/world/interrogation_bay_3d.gd`.
   - **Fix**: Replace harsh neon-red cheek light with clean sculptural cool-white overhead + angled key + soft fill; pose seated shoulders/elbows/wrists forward naturally so hands rest beside the open manila dossier; test CC0 `hair01_cc0.zip` bobs (`bob01`/`bob02`/`toigo_inverted_bob`) with softer matte shading (`roughness = 0.62`) + matte skin (`roughness = 0.56`); replace flat rectangle backrest with a dark slatted backrest (keep 53 bones + `head`/`neck_01` rest-pose math!).
   - **Honest Godot/CC0 limit**: Target 3 is a stylized painted 2D AI portrait (bespoke belted trench-blazer, hand-painted facial planes & stylized hair waves). 100% CC0 MakeHuman in real-time Godot 4.8 matches framing, dark bob silhouette, tailored navy jacket, seated hands-on-dossier pose, matte skin/clear eyes, and lighting mood, with realistic CC0 anatomy rather than stylized 2D painting.
4. **Camera angle & overhead pendant framing mismatch**:
   - **Cause**: `BayCamera` is straight-on (`(0.06, 1.32, 2.08)`, `FOV 38°`) and pendant sits out of frame (`y = 3.12`).
   - **Files**: `scenes/world/interrogation_bay_3d.gd`.
   - **Fix**: Set `BayCamera` to the 3/4 view (`(0.72, 1.34, 1.92)` looking at `(0.18, 1.16, -0.02)`, `FOV = 42°`) with Marsh left-of-center, matte angled desk + dossier in foreground, framed fluted glass on left, and conical black pendant visible at top-center (`y = 2.42`).
5. **Pendant fixture & room trim mismatch**:
   - **Files**: `tools/blender/build_office304_props.py`, `scenes/world/interrogation_bay_3d.gd`.
   - **Fix**: Reuse the upgraded sleek conical enamel pendant + add rear door frame, baseboards, pilaster, and CC0 filing cabinet behind glass.

### Target 2 (Third) — Redaction / Private Ledger Desk (`9qip4b` vs `step1_baseline_2a` & `2b`)
1. **No 3D Redaction Desk apparatus exists — `[Tab]` opens a flat 2D dropdown modal**:
   - **Cause**: `private_ledger_modal.gd` hides the 3D scene behind a full-screen opaque modal, and no 3D Audit Report, sliding lens rails, recessed Truth Slip slot, or Plausibility Valve dial exists.
   - **Files**: `tools/blender/build_office304_props.py`, `scenes/world/office_304_builder.gd`, `scenes/main.gd`, `scenes/ui/private_ledger_modal.gd`.
   - **Fix**: Build a real 3D **Audit Redaction Desk** assembly (100% original Blender CC0 meshes + crisp `1024×1400` procedural Official Bureau Audit Report PNG + procedural Plausibility Valve dial face + Truth Slip card in recessed bolted steel slot + bolted dual brushed-steel rails with upper fluted glass bar & lower crimson lens bar). Place it physically in Office 304 (e.g., east-wall Audit Filing Desk so players can walk up to it without touching `P-01`–`P-03`) and frame it with a dedicated steep top-down camera when `[Tab]` opens alongside a clean non-blocking ledger control panel (preserving all 3×3 batch logic & controls!).
2. **Desk surface is streaky glossy metal instead of clean satin-matte slate-blue**:
   - **Files**: `tools/blender/build_office304_props.py`.
   - **Fix**: Smooth satin-matte slate-blue surface (`#24384B`, `roughness = 0.62`, dark drawer fronts).
3. **No live optical refraction through sliding fluted & glossy crimson bars**:
   - **Files**: `fx/fluted_glass_3d.gdshader`, crimson glass `StandardMaterial3D`.
   - **Fix**: Apply `fluted_glass_3d.gdshader` to the upper sliding bar and a glossy refractive crimson `StandardMaterial3D` (`refraction_enabled`, `clearcoat = 1.0`, `roughness = 0.05`) to the lower red bar.
   - **Honest Godot real-time limit**: True path-traced caustics/dispersion through thick red glass aren't real-time in Godot 4.8; screen-space refraction + clearcoat highlight + subtle red tint is the closest real-time equivalent.
4. **Harsh red lamp glare instead of centered overhead pendant pool**:
   - **Files**: `scenes/world/office_304_builder.gd`.
   - **Fix**: Dedicated centered conical pendant `SpotLight3D` (`light_size = 0.16`, soft cool-white pool) casting clean soft shadows under the Plausibility Valve and rails.
5. **Missing pendant shade rim & minimal top chrome**:
   - **Files**: `scenes/world/office_304_builder.gd`, `scenes/ui/hud_controller.gd`.
   - **Fix**: Hang conical black pendant so its bottom rim peeks into top-center under the slim top HUD hairline.

---

## 4. Locked Design Pillars & Case 1 Ground Truth (Do Not Modify)

| Pillar | Locked Specification |
|---|---|
| **Protagonist** | Internal Affairs Auditor **M. Hale (`#IA-09`)**, Internal Affairs Audit Division |
| **Setting** | Municipal Civic Compliance & Records Bureau — District 4 Annex (1968 wing) |
| **Exploration** | First-person `WASD` + mouse look + unguided `3.2 m` reticle clue inspection (`E` / Left Click, zero glowing clues) |
| **Deduction Model** | Wire hypotheses on Glass Partition Deduction Board → lock **Private Ledger** strictly in **batches of 3** |
| **Interrogation Pacing** | **Untimed** puzzle with **4-segment Glass Integrity Bar** |
| **4 Glass Bay States** | `○` **Composed** · `◐` **Evasive** · `▲` **Deception** · `✕` **Trap Sprung** |
| **Accessibility** | Colorblind-safe geometric tokens (`○ ◐ ▲ ✕ ✓ ⊘`) + **Optical Clarity** slider |
| **Case 1 Ground Truth** | Victim: **Victor Lindholm** (`#ARC-03`) · Killer: **Corinne Marsh** (`#ADM-04`) · Red Herring/Witness: **Tomas Reyes** (`#ARC-17`) · Alibi Key: **Bram Novak** (`#FAC-02`) · `15` clues (`P-01`–`P-08`, `D-01`–`D-06`, `T-01`), `6` inferences (`I-01`–`I-06`). Full details in `data/case1_database.gd` and `case1_office_304_blueprint.md`. |

---

## 5. Workspace Inventory, Tools, Verification & 12 Technical Gotchas

### Environment & Verified Disk State
- **Project**: `/home/antigravity/redactors-alibi/` (`assets/` `248M`, `art_source/` `960M`, `.godot/` `175M`)
- **Windows Zip** *(excludes `art_source/` and `.godot/`)*: `/home/antigravity/redactors-alibi-godot48-windows.zip` (`243M`)
- **Godot 4.8 (`Forward+`)**: `/home/antigravity/.local/bin/godot` (`4.8.stable.official.6b1d9928d`)
- **Blender 4.2.23 LTS**: `/home/antigravity/.local/blender42/blender` (`MPFB v2.0.18`)
- **`watch` Skill**: `/home/antigravity/.gemini/skills/watch` (`bradautomates/claude-video`, `ffmpeg 6.1.1`, `yt-dlp 2026.12.12`; YouTube video streams return HTTP 403 inside this cloud sandbox, though captions and local `.mp4` files work)
- **Screenshot Capture in VM**: No physical GPU (`/dev/dri` absent); `mesa-vulkan-drivers` (`lvp_icd.json`) enables genuine Godot 4.8 Vulkan 1.4 `Forward+` 1920×1080 rendering via CPU Lavapipe (`llvmpipe`) under `xvfb-run` (~65 s for 4 shots):
  ```bash
  xvfb-run -a -s "-screen 0 1920x1080x24" /home/antigravity/.local/bin/godot \
    --path /home/antigravity/redactors-alibi \
    --rendering-driver vulkan --rendering-method forward_plus \
    --audio-driver Dummy --resolution 1920x1080 \
    --script /path/to/external_capture_script.gd
  ```

### Shipped Assets (`15` `.glb`s = `117,349,832 B` / `111.91 MiB`)
- **Characters**: `char_marsh_1968.glb` (`47,159,132 B`, `toigo_curled_under_bob`, `53` bones — note: candidate for safe hair decimation/swap during Target 3 polish), `char_reyes_1968.glb` (`12,287,360 B`, `short02` + glasses, `53` bones).
- **Props (`13` files)**: `prop_executive_desk_1968` (`4.48 MB`), `prop_banker_lamp_crimson` (`3.43 MB`), `prop_pendant_fixture_1968` (`3.73 MB`), `prop_brass_lamp_spotless` (`16 KB`), `prop_vesperin_bottle_p01` (`27 KB`), `prop_blotter_tea_mug_p02` (`4.46 MB`), `prop_bakelite_phone_p03` (`76 KB`), `prop_steel_credenza_p04` (`4.92 MB`), `prop_visitor_chair_runner_p05` (`8.66 MB`), `prop_series68_door_p06` (`37 KB`), `prop_closet302_bench_p07` (`9.37 MB`), `prop_grounds_plan_p08` (`1.03 MB`, procedural blueprint), `prop_office304_dressing` (`17.65 MB`, `wall_clock` fixed).
- **Textures (`assets/environment/textures/`, `8` sets / `24` JPGs)**: Active `plaster_grey_04`, `large_floor_tiles_02`, `terrazzo_tiles`, `brushed_concrete_04`, `blue_metal_plate`, `dirty_carpet`; retained legacy `blue_plaster_wall`, `blue_floor_tiles_01`.
- **3D LUT**: `fx/blue_red_grade_lut.res` (`20 KB` native `16×16×16` RGBA8 `ImageTexture3D`).

### Headless Verification Suite (Must Stay `7/7` Passing, `0` Errors, `0` `art_source/` Leaks)
```bash
GODOT=/home/antigravity/.local/bin/godot
PROJ=/home/antigravity/redactors-alibi
"$GODOT" --headless --path "$PROJ" --import
"$GODOT" --headless --path "$PROJ" --script res://tests/check_scripts_compile.gd   # 22/22 OK
"$GODOT" --headless --path "$PROJ" --script res://tests/compile_shaders.gd         # 3/3 OK (8/10/3 uniforms)
"$GODOT" --headless --path "$PROJ" --script res://tests/test_glb_assets.gd         # 13 props + 2x53-bone rigs OK
"$GODOT" --headless --path "$PROJ" --script res://tests/test_case1_logic.gd        # PASS
"$GODOT" --headless --path "$PROJ" --script res://tests/test_ui_layout.gd          # 3 resolutions + focus trap PASS
"$GODOT" --headless --path "$PROJ" --fixed-fps 60 --quit-after 30                  # exit 0
```

### 12 Technical Gotchas (Do Not Regress)
1. **MPFB2 `game_engine` bones**: Lowercase **`"head"`** (idx `44`), **`"neck_01"`** (idx `43`), **`"upperarm_l/r"`**, **`"lowerarm_l/r"`**. Always multiply onto `skel.get_bone_rest(idx).basis.get_rotation_quaternion()`.
2. **MPFB2 shape keys**: Bake evaluated vertex coords and call `m.shape_key_clear()` before applying `MASK` / `ARMATURE` modifiers in Blender 4.2.
3. **glTF material exports**: Blender glTF drops `HueSaturation`/`Mix` shader nodes. Tint via `numpy` pixel PNGs or Godot shaders/LUT.
4. **Thin prop scaling**: Use explicit `target_dims=(0.21, 0.297, 0.014)` for flat paper stacks (`office_notepads`).
5. **Godot 4.8 `--script` autoload timing**: Dynamically load UI scripts referencing autoloads inside `tests/*.gd`.
6. **Keep `art_source/.gdignore`**: Prevents Godot from importing raw downloads/blends.
7. **License discipline (LOCKED)**: 100% CC0 1.0 or original project-built assets ONLY. Ask before non-CC0, deleting files, adding plugins, or changing engine.
8. **Blender version**: Always invoke `/home/antigravity/.local/blender42/blender` (`4.2.23 LTS`), not apt `4.0.2`.
9. **`wall_clock` orientation**: Faces `-Y` Blender (`+Z` Godot) at `rot=(0.0, 0.0, 0.0)`.
10. **`BayCrimsonRim` plum prevention**: Never use a wide omnidirectional red light near blue plaster walls; keep crimson rims tight/directional or reserve crimson for cracked glass & UI accents so walls stay clean slate-blue.
11. **Native `ImageTexture3D` `.res` LUT**: Store `fx/blue_red_grade_lut.res` as native `ImageTexture3D` saved under a real Vulkan driver (Lavapipe or RTX 4060).
12. **Uniform count lock**: `tests/compile_shaders.gd` checks `fluted_glass_3d.gdshader` keeps `8` uniforms, `fluted_glass_ui.gdshader` keeps `10`, `film_grain.gdshader` keeps `3`.

---

## 6. Ready-to-Paste Kickoff Prompt for Claude

```text
Read /home/antigravity/redactors-alibi/HANDOFF_TO_CLAUDE.md completely and check the real files before editing anything.

Locked decisions & limits:
- Engine: Godot 4.8 (Forward+) only. NO Unreal Engine 5.
- Assets: 100% CC0 1.0 or original project-built assets only. Ask me before deleting files, adding plugins, using non-CC0 assets, or changing the engine.
- Visuals only: change lighting, materials, textures, models, camera look, UI presentation, and effects. Do NOT change story, clues, puzzles, dialogue, or controls.
- Real 3D scene integrity: the look must come from the real 3D scene and still hold when walking around (no picture backgrounds, no one-angle lighting).
- Keep all 12 Technical Gotchas and keep the full headless suite passing 7/7 with 0 errors.
- Label every picture with its source (never show Blender renders or AI pictures as game screenshots).
- If you use git, I must be the only author and committer with no AI co-author line.

Context:
- Step 1 (compare & plan) is already done in Sections 2 and 3 of HANDOFF_TO_CLAUDE.md, using my 3 target AI concept images (noir3d_office_304, noir3d_redaction_desk, noir3d_marsh_bay) and matched-angle real Godot 4.8 Forward+ baseline screenshots.

Your task (Step 2 — one image at a time):
- Confirm any open question briefly (or start straight on Target 1 once I say OK):
  1. Target 1 — Office 304 (fix the 5 biggest differences in Section 3 first; take a fresh real Godot Forward+ screenshot from the same angle after each big change).
  2. Target 3 — Interrogation Glass Bay (Corinne Marsh).
  3. Target 2 — Redaction / Private Ledger Desk (real 3D station inside Office 304 + top-down camera).
- Stop after 3 rounds on any single image if there is no clear improvement and tell me what is blocking it.
- Finish with 3 side-by-side comparison images (target on the left, real Godot screenshot on the right, same angle), 7/7 headless verification, RTX 4060 status (or NOT TESTED if unmeasurable), and a short simple-English report.
```
