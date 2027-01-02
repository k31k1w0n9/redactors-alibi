# Third-Party 3D Asset Provenance & CC0 Licenses

All shipped `.glb` assets under `res://assets/` for *The Redactor's Alibi* derive exclusively from **CC0 1.0 Universal (Public Domain)** sources or original project Blender scripts. Zero CC-BY, NC, or proprietary meshes are included, and zero AI-generated 3D meshes ship in the build.

Raw source downloads and editable `.blend` files are isolated inside `art_source/` (excluded from Godot imports via `art_source/.gdignore`).

## 1. Characters — MPFB v2.0.18 + MakeHuman CC0 Asset Packs
- **Tool** *(GPLv3 offline baker only; does not ship with game)*: [MPFB v2.0.18](https://extensions.blender.org/add-ons/mpfb/) (`makehumancommunity/mpfb2`). Per MakeHuman's license (`LICENSE.md`), output meshes generated from CC0 packs carry no restrictions or attribution requirement.
- **CC0 Asset Packs Used (`01`-series / CC0-only)**:
  - `makehuman_system_assets_cc0.zip` — base meshes, low-poly eyes, eyelashes, macros, CC0 skins (`middleage_caucasian_female`, `young_caucasian_male`)
  - `suits01_cc0.zip` — `toigo_female_double-breasted_suit`, `toigo_male_suit_tie_and_jacket`
  - `shirts01_cc0.zip` — base shirt wardrobe pack
  - `pants01_cc0.zip` — base trouser wardrobe pack
  - `shoes01_cc0.zip` — `toigo_stiletto_booties`, `shoes02`
  - `hair01_cc0.zip` — `toigo_curled_under_bob`, `short02` *(previously `rehmanpolanski_hair_bun_brown`)*
  - `glasses01_cc0.zip` — `kwnet_at_optical_glasses`
  - `eyebrows01_cc0.zip` — `eyebrow002`, `eyebrow003`
- **License**: CC0 1.0 Universal — `https://static.makehumancommunity.org/assets/assetpacks/index.html`

## 2. Environment & Props — Poly Haven (CC0 1.0)
All `1k` glTF models keep their full PBR albedo, normal (`nor_gl`), and ORM/ARM (`ao`/`roughness`/`metallic`) maps, gently color-graded toward our **Slate-Blue & Vivid Crimson** palette (`source` manifest: `art_source/third_party/polyhaven/manifest.json`):
- `metal_office_desk` → `prop_executive_desk_1968.glb` *(+ bespoke Steel Desk Slot)*
- `desk_lamp_arm_01` → `prop_banker_lamp_crimson.glb` *(emissive crimson hood)*
- `hanging_industrial_lamp` → `prop_pendant_fixture_1968.glb`
- `drawer_cabinet` *(×2)* → `prop_steel_credenza_p04.glb` *(exact 98 cm height)*
- `modern_arm_chair_01` → `prop_visitor_chair_runner_p05.glb` *(+ crimson woven runner & limestone heels)*
- `tea_set_01` (`cup_small_01`) → `prop_blotter_tea_mug_p02.glb` *(+ bespoke lifted matte blotter & tea spill)*
- `steel_frame_shelves_01`, `power_box_01`, `garden_gloves_01` → `prop_closet302_bench_p07.glb` *(+ bespoke ballast `#3E-4` & `MK-3` key)*
- `hanging_picture_frame_01` → `prop_grounds_plan_p08.glb` *(+ bespoke procedural 1024×768 blueprint plan)*
- `binder_notebook`, `clipboard`, `office_notepads`, `stationery_supplies`, `vintage_stapler`, `wall_clock`, `metal_trash_can` → `prop_office304_dressing.glb`
- **License**: CC0 1.0 Universal — `https://polyhaven.com/models`

## 3. Architectural PBR Textures — Poly Haven (CC0 1.0)
Downloaded as standardized `1k` `diff_1k.jpg` / `nor_gl_1k.jpg` / `arm_1k.jpg` under `assets/environment/textures/<id>/` (`manifest`: `art_source/third_party/polyhaven/textures_manifest.json`):
- `plaster_grey_04` — Smooth painted civic plaster walls for Office 304, East Corridor & Interrogation Bay (replaces cracked `blue_plaster_wall`)
- `large_floor_tiles_02` — Honed large square stone floor tiles for Office 304 & Interrogation Bay (replaces brick-like `blue_floor_tiles_01`)
- `blue_plaster_wall` — Retained cached texture set (legacy fallback)
- `blue_floor_tiles_01` — Retained cached texture set (legacy fallback)
- `terrazzo_tiles` — East Corridor & Utility Closet 302 stone terrazzo floor
- `brushed_concrete_04` — Concrete ceiling slabs & structural beams
- `blue_metal_plate` — Brushed slate-blue steel trim, wainscoting rails, mullions, glass tracks, desk inlay
- `dirty_carpet` — Woven corridor & visitor-chair runners (graded vivid crimson `#B80E16`)
- **License**: CC0 1.0 Universal — `https://polyhaven.com/textures`

## 4. Original Project-Built Blender 4.2 Assets (`original_blender_3d`)
- `prop_brass_lamp_spotless.glb` (`P-04` contrast lamp)
- `prop_pill_bottle_p01.glb` (`P-01` orange pill bottle, oil on the cap, 14 pills in it and 4 beside it; made by `tools/blender/pill_bottle.py`)
- `prop_bakelite_phone_p03.glb` (`P-03` rotary phone, chipped cradle & helical coiled cord)
- `prop_series68_door_p06.glb` (`P-06` Series-68 door & brass mortise escutcheon)
- Custom character accessories: `Marsh_CrimsonLapelPin`, `Reyes_CrimsonTieClip`
- Procedural seamless micro-pore skin normal map: `art_source/third_party/tinted_tex/skin_micro_normal.png`
- Procedural 16×16×16 Slate-Blue & Vivid Crimson 3D colour-grading LUT: `fx/blue_red_grade_lut.res` (original project-built CC0 `ImageTexture3D`)

## Original models and textures for the target pictures (v2 set)

Made from scratch for this project in Blender with the scripts in `tools/blender/v2/`. No outside models, photos or AI-made 3D assets. Released with the project as CC0 1.0.

- Models in `assets/environment/props/`: `prop_banker_lamp_red_v2`, `prop_pendant_cone_v2`, `prop_desk_slate_v2`, `prop_chair_slatted_v2`, `prop_light_switch_v2`, `prop_filing_cabinet_v2`, `prop_partition_v2`, `prop_glass_cupboard_v2`, `prop_steel_credenza_p04_v2`, `prop_blotter_tea_mug_p02_v2`, `prop_bakelite_phone_p03_v2`, `prop_paper_stack_v2`, `prop_fedora_v2`, `prop_cassette_recorder_v2`, `prop_notebook_pen_v2`, `prop_manila_folder_v2`, `prop_ashtray_v2`, `prop_interview_desk_v2`, `prop_filing_cabinet_closed_v2`, `prop_bay_door_v2`, `prop_bay_glass_v2`, `prop_case_folder_v2`
- America in October 2005, made by `tools/blender/v2/american/american.py`: `prop_wall_outlet`, `prop_phone_jack`, `prop_card_reader`, `prop_key_on_hook`, `prop_coat_stand_bag`, `prop_tape_boxes`, `prop_police_tape_rest`, `prop_small_screen`. The knobs, plates and locks of the doors: `tools/blender/v2/door_parts.py`. The clue photos of papers, the window and the scale: `tools/pictures/papers/photos.py`
- `assets/characters/char_marsh_1968_v2.glb`: head, neck and hands start from the MakeHuman hm08 base mesh and its shape targets (CC0 1.0; read from the `data/mpfb2` folder of the `anny` 0.6.2 Python package, whose `LICENSE.md` is CC0 1.0), reshaped by `tools/blender/v2/marsh_second/`. The skeleton comes from this project's own character (section 1). Hair, coat, shirt, cuffs, buttons, pin, case folder and all paint are original, drawn by those scripts. No picture is pasted on the model.
- `assets/characters/char_reyes_1968_v2.glb`: head, hands, suit shape and skeleton come from this project's own CC0 Reyes model (`char_reyes_1968.glb`, section 1, kept in the project), restyled by `tools/blender/v2/reyes/`. Hair, glasses, shirt cuffs and all paint are original.
- `assets/environment/case2/prop_redaction_desk_case2.glb` (Case 2 only, not used in Case 1): desk, report paper, rails, two lens frames, ledger plate, Truth Slip, lamp and Plausibility Valve, all original, built by `tools/blender/v2/redaction_desk/redesk.py`. The lettering in the paint uses the font Inter Bold (SIL Open Font License 1.1); the font file itself is not in the game. The glass is an original shader, `fx/case2_lens.gdshader`.
- `assets/environment/textures/bay_glass/crack_map.png`: original drawing made by `tools/blender/v2/crack.py`
- Wall texture in `assets/environment/textures/plaster_office304/`: computed noise, no photo

## Original assets for the first minute

Made from scratch for this project. Released with the project as CC0 1.0.

- `assets/environment/props/prop_door_303.glb` (door, frame, handle and frosted glass) and `prop_black_pen.glb`, built in Blender by `tools/blender/v2/first_minute/minute.py`. All paint is computed noise, no photo.
- The typed letters and the handwriting on the page are line drawings in `scenes/ui/stroke_letters.gd`. No font file is used for them.
- The ink and paper looks are the shaders `fx/first_minute_ink.gdshader` and `fx/first_minute_page.gdshader`.
- Pen, lock, door, lamp and room sounds are computed when the game starts, in `autoload/audio_manager.gd`. No recordings.
- The room behind the door uses models and textures that are already in this list.

## Original assets for your desk and the key lines

Made for this project. Released with the project as CC0 1.0.

- `assets/characters/char_leah_1968.glb` (Leah): head, hands and body shape start from the MakeHuman hm08 base mesh and its shape targets (CC0 1.0; read from the `data/mpfb2` folder of the `anny` 0.6.2 Python package, whose `LICENSE.md` is CC0 1.0), reshaped and posed by `tools/blender/v2/leah/`. Hair, pencil, cardigan, blouse, skirt, eyes and all paint are original, made by those scripts. No picture is pasted on the model.
- `assets/environment/props/prop_case_book.glb` (the case book in Leah's arms), built by the same scripts.
- `assets/environment/props/prop_desk_phone.glb`: this project's own phone model (`prop_bakelite_phone_p03_v2`) without the damage and with a receiver that can be lifted, made by `tools/blender/v2/leah/desk_phone.py`.
- `assets/ui/photos/report_window.png` (the photo on the first report): a wall, an open window, curtains and bread, built from simple shapes in code and photographed in the engine for this project. No outside photo, no AI picture. The photo on Victor's report is the game's own clue photo `P-01.png`.
- `assets/ui/photos/face_victor.png` and `face_novak.png` are photos of two painted 3D heads, taken in this game's own interview room. The heads start from this project's own CC0 Reyes head (MakeHuman hm08 base mesh, CC0 1.0), bent into other people. Hair, beard, moustache, glasses, cap, clothes and all paint are original, made by `tools/blender/v2/victor_novak/`. No outside photo, no AI picture.
- `assets/ui/photos/face_leah.png` is a photo of Leah, taken inside this game. `face_hale.png` (your own photo) is a shape drawn by a script for this project, like the one on the badge. No outside photo, no AI picture.
- Clock, badge, reports, stamp, mug, window and blinds are built in code (`scenes/world/morning_desk_3d.gd`, `scenes/ui/desk_paper.gd`). The title page is the same desk at night (`scenes/world/title_desk_3d.gd`). The steam is the shader `fx/tea_steam.gdshader`. The rest of the room uses models and textures that are already in this list.
- All typed letters and the pencil note are line drawings in `scenes/ui/stroke_letters.gd`. No font file is added.
- The phone, the mug and the clock are heard through computed sounds in `autoload/audio_manager.gd`. No recordings.

## The quiet Office 304

- `assets/environment/props/`: `prop_globe_lamp`, `prop_dome_lamp_red`, `prop_low_cabinet_p04`, `prop_round_back_chair`, `prop_flat_recorder`, `prop_desk_round_corners`, `prop_paper_bundle` (all `.glb`): original models, built by `tools/blender/v2/quiet304/quiet304.py`. All paint is computed noise, no photo. `fx/opal_glass.gdshader` is an original shader. CC0 1.0.
- `assets/environment/props/`: `prop_deep_shade_lamp`, `prop_arm_chair_jacket`, `prop_coat_stand`, `prop_round_glasses`, `prop_pencil_red`, `prop_office_clock`, `prop_paper_balls`, `prop_old_computer`, `prop_fax_machine`, `prop_letter_tray`, `prop_notice_board`, `prop_door_304`, `prop_taped_bundles`, `prop_taped_bundle_thin`, `prop_office_books`, `prop_phone_cable` (all `.glb`) and `assets/environment/textures/glass_letters/glass_letters_304.png`: original, built by `tools/blender/v2/lived304/lived304.py`. All paint is computed noise, and every letter is drawn with strokes in that script, so there is no photo and no font. `fx/light_cone.gdshader` is an original shader. CC0 1.0.
- `assets/environment/props/`: `prop_office_pc_90s`, `prop_desk_l_shape`, `prop_reel_recorder_black`, `prop_pad_tea_mug_p02_v3`, `prop_certificate`, `prop_bookcase_glass`, `prop_wire_bin` (all `.glb`): original, built by `tools/blender/v2/office90s/office90s.py`. All paint is computed noise. The writing on the certificate and the sticker is scribble, so no real text, no brand and no font is in them. CC0 1.0.
- `assets/environment/props/`: `prop_hall_camera`, `prop_post_boxes`, `prop_work_table`, `prop_day_tapes`, `prop_closet_recorder`, `prop_key_board`, `prop_breaker_box`, `prop_broom`, `prop_novak_table_p07` (all `.glb`): original, built by `tools/blender/v2/novak_closet/novak_closet.py`. All paint is computed noise, and no brand, word or number is on a model. One part of `prop_novak_table_p07` is not ours: the shape of the gloves is Poly Haven `garden_gloves_01` (CC0), taken from `prop_closet302_bench_p07`. CC0 1.0.
- `assets/environment/props/prop_door_hall.glb`: original, the door of Office 304 without the clue marks, built by `tools/blender/v2/lived304/lived304.py` (`doorhall`). CC0 1.0.
- `assets/environment/textures/shoe_mark.png`: original, drawn by `tools/pictures/shoe_marks.py`. CC0 1.0.
- The names on the post boxes, the labels on the key board, the numbers on the tapes and Novak's note: drawn by the game with the strokes in `scenes/ui/stroke_letters.gd`. No font and no picture file.

## Hale's desk, late 1990s

- `prop_office_phone_90s`, `prop_arm_lamp_black`, `prop_led_clock`, `prop_wood_stamp`, `prop_ink_pad`, `prop_badge_case`: original models, built by `tools/blender/v2/hale_desk/hale_desk.py`. The red digits of the clock are drawn by `scenes/world/led_clock_3d.gd`. The shield has no real badge as its model. Keiki's picture 4 of 26 December gave the mood, no part of it is in the game.

## The warm room behind door 303

- `prop_club_chair_tan`, `prop_old_wood_desk`, `prop_old_desk_things`, `prop_banker_lamp_green`, `prop_curtain_shut`, `prop_door_plate`: original models, built by `tools/blender/v2/room_303/room_303.py`. The bookcases, the desk chair, the hanging lamp and the door belong to the City Hall set. Keiki's picture 5 of 26 December gave the mood, no part of it is in the game.

## The office of Corinne Sterling

- The City Hall set: `prop_window_grey_blinds`, `prop_bookcase_glass_tall`, `prop_arm_chair_leather` are original models, built by `tools/blender/v2/city_hall/city_hall.py`. Walls, floor and lamp in Sterling's office are the ones of Office 304. Not used any more since 26 December, but still in the project: `prop_boss_chair`, `prop_tall_bookcase`, `prop_tall_bookcase_b`, `prop_window_blinds`, `prop_wall_panel`, `prop_ceiling_moulding`, `prop_boss_desk_set`, `prop_table_lamp_off`, `prop_woven_rug`, `marsh_parquet`.
- `assets/environment/props/`: `prop_club_sofa_red`, `prop_boss_chair`, `prop_tall_bookcase`, `prop_tall_bookcase_b`, `prop_window_blinds`, `prop_wall_panel`, `prop_ceiling_moulding`, `prop_boss_desk`, `prop_boss_desk_set`, `prop_tea_table`, `prop_table_lamp_off`, `prop_framed_honour`, `prop_woven_rug` (all `.glb`), `assets/environment/textures/marsh_parquet/` `assets/environment/textures/marsh_frame/crack_map.png` and `assets/environment/textures/marsh_powder/powder.png`: original, built by `tools/blender/v2/marsh_office/marsh_office.py`. All paint is computed noise, no photo. The houses outside the windows are drawn shapes. The writing on the papers is only dashes, so no real text, no brand and no font is in them. `fx/cracked_glass_3d.gdshader` is an original shader. CC0 1.0.
- `assets/characters/char_marsh_office.glb` is Sterling with her hair up and a grey jacket. Face, hands and pose are the same as in `char_marsh_1968_v2.glb`. The new hair and jacket are original, made by `tools/blender/v2/marsh_third/`. `assets/ui/photos/face_marsh.png` is a photo of her, taken inside this game. No outside photo, no AI picture.

## The quiet signs in the rooms (test-14)

- `prop_scissors`, `prop_photo_frame`, `prop_small_safe`, `prop_new_lock`, `prop_copy_sheet` (all `.glb`): original models, built by `tools/blender/v2/signs/signs.py`. CC0. No brand, no word and no number is on them.
- `prop_phone_line.glb`: original, the black line of Hale's phone, built by `tools/blender/v2/hale_desk/hale_desk.py`. CC0.
- `prop_leah_legs.glb`: original, built by `tools/blender/v2/leah/legs.py`. CC0. Leah walks through the door now, so she needs legs.
- `assets/ui/photos/photo_of_six.png`: a picture taken inside this game's engine with the game's own characters, by `tools/pictures/photo_of_six.gd` and `tools/pictures/photo_of_six.py`. No outside photo, no AI picture.
- The calendar in Office 304 is drawn by `scenes/ui/desk_paper.gd`. No year is on it.
