extends SceneTree
## Reproducible Godot 4.8 (Forward+) Step 1 Baseline Screenshot Capture Script
##
## Captures the 4 matched-angle 1920x1080 real Godot Forward+ screenshots into
## res://docs/ without editing any project scenes:
##   1. step1_baseline_1_office304.png     (Office 304 desk view, FOV 58)
##   2. step1_baseline_2a_desk_topdown.png (Executive desk top-down, FOV 44)
##   3. step1_baseline_2b_ledger_modal.png (Current [Tab] Private Ledger modal)
##   4. step1_baseline_3_marsh_bay.png     (Interrogation Bay — Marsh EVASIVE, FOV 42)
##
## Run on GPU workstation:
##   godot --path . --rendering-driver vulkan --rendering-method forward_plus \
##         --resolution 1920x1080 --script res://docs/capture_step1_baselines.gd
##
## Run on headless Linux VM with Mesa Lavapipe (CPU software Vulkan):
##   xvfb-run -a -s "-screen 0 1920x1080x24" godot --path . \
##         --rendering-driver vulkan --rendering-method forward_plus \
##         --audio-driver Dummy --resolution 1920x1080 \
##         --script res://docs/capture_step1_baselines.gd

const OUT_DIR: String = "res://docs/"


func _initialize() -> void:
	call_deferred("_run")


func _wait_frames(n: int, label: String) -> void:
	var t0: int = Time.get_ticks_msec()
	for i: int in range(n):
		await process_frame
		print("  [%s] frame %d/%d (%d ms)" % [label, i + 1, n, Time.get_ticks_msec() - t0])


func _capture(filename: String) -> void:
	await RenderingServer.frame_post_draw
	var img: Image = root.get_texture().get_image()
	if img == null or img.is_empty():
		printerr("CAPTURE_FAIL: empty image for %s" % filename)
		quit(2)
		return
	var abs_path: String = ProjectSettings.globalize_path(OUT_DIR + filename)
	var err: Error = img.save_png(abs_path)
	if err != OK:
		printerr("CAPTURE_FAIL: save_png err=%d for %s" % [err, abs_path])
		quit(3)
		return
	print("CAPTURED: %s (%dx%d)" % [abs_path, img.get_width(), img.get_height()])


func _run() -> void:
	print("RENDER_DRIVER=%s" % RenderingServer.get_current_rendering_driver_name())
	print("RENDER_METHOD=%s" % RenderingServer.get_current_rendering_method())
	print("VIDEO_ADAPTER=%s" % RenderingServer.get_video_adapter_name())
	root.size = Vector2i(1920, 1080)
	DisplayServer.window_set_size(Vector2i(1920, 1080))

	var packed := load("res://scenes/main.tscn") as PackedScene
	if packed == null:
		printerr("CAPTURE_FAIL: cannot load main.tscn")
		quit(1)
		return
	var main := packed.instantiate()
	root.add_child(main)

	var world3d: Node3D = main.get_node("World3D")
	var cam := Camera3D.new()
	cam.name = "Step1BaselineCam"
	world3d.add_child(cam)

	# 1. Office 304 — desk eye-level view matching Target Image 1
	cam.fov = 58.0
	cam.look_at_from_position(Vector3(0.62, 1.36, 1.56), Vector3(-0.30, 1.24, -1.10), Vector3.UP)
	cam.current = true
	await _wait_frames(6, "shot1_office304")
	await _capture("step1_baseline_1_office304.png")

	# 2a. Executive desk top-down view matching Target Image 2
	cam.fov = 44.0
	cam.look_at_from_position(Vector3(0.20, 1.88, 0.48), Vector3(0.20, 0.74, -0.35), Vector3.UP)
	cam.current = true
	await _wait_frames(4, "shot2a_desk_topdown")
	await _capture("step1_baseline_2a_desk_topdown.png")

	# 2b. Actual [Tab] Private Ledger modal
	var ledger: Control = main.get_node("HUDLayer/PrivateLedgerModal")
	main.call("_toggle_modal", ledger)
	await _wait_frames(2, "shot2b_ledger_modal")
	await _capture("step1_baseline_2b_ledger_modal.png")
	main.call("_toggle_modal", ledger)

	# 3. Interrogation Bay (Corinne Marsh) — 3/4 view matching Target Image 3 (offset by bay.global_position x=40)
	main.call("_enter_interrogation", &"marsh")
	var bay: Node3D = main.get_node("World3D/InterrogationBay3D")
	bay.call("set_glass_state", &"EVASIVE", true)
	main.get_node("HUDLayer/InterrogationHUD").call("_apply_state_badge", &"EVASIVE")
	var bay_cam := Camera3D.new()
	bay_cam.name = "Step1BayMatchedCam"
	world3d.add_child(bay_cam)
	bay_cam.fov = 42.0
	bay_cam.look_at_from_position(
		bay.global_position + Vector3(0.55, 1.34, 2.02),
		bay.global_position + Vector3(0.18, 1.20, -0.04),
		Vector3.UP
	)
	bay_cam.current = true
	await _wait_frames(4, "shot3_marsh_bay")
	await _capture("step1_baseline_3_marsh_bay.png")

	print("STEP1_CAPTURE_ALL_OK")
	quit(0)
