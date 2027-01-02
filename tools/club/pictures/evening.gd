extends SceneTree
## Plays the whole club evening in the real game, from the card to the way back, and takes about 30 pictures. evening.sh starts it.
var out := "user://evening"; var main: Node; var cs: Node; var ss: Node; var n := 0; var only: PackedStringArray = []
func _initialize() -> void: _go.call_deferred()
func club() -> Variant: return main._club
func key(k: int) -> void:
	for d in [true, false]:
		var e := InputEventKey.new(); e.keycode = k; e.physical_keycode = k; e.pressed = d; Input.parse_input_event(e); Input.flush_buffered_events(); await process_frame
func snap(name: String) -> void:
	n += 1
	if not only.is_empty() and not only.has(str(n)) and not only.has(name): return
	root.disable_3d = false
	var was := Engine.time_scale; Engine.time_scale = 0.02
	for i in 3: await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("%s/%02d_%s.png" % [out, n, name]); print("shot %02d %s" % [n, name])
	Engine.time_scale = was; root.disable_3d = true
func stand(at: Vector3, to: Vector3) -> void:
	var p: Variant = main._player; p.global_position = club().world.to_global(at); p.velocity = Vector3.ZERO
	var w: Vector3 = club().world.to_global(to) - (p.global_position + Vector3(0, 1.58, 0)); p.look(atan2(-w.x, -w.z), atan2(w.y, Vector2(w.x, w.z).length()))
	for i in 4: await physics_frame
func listen(tag: String) -> void:
	var last := ""
	for i in 20000:
		await process_frame
		if not ss.is_modal_open() or club().step == &"BOUT": return
		if ss.top_screen() == main._people:
			if main._people.is_waiting(): await snap(tag + "_board"); await key(KEY_E)
		elif club().is_waiting():
			await snap(tag); await key(KEY_E)
func _go() -> void:
	var a := OS.get_cmdline_user_args(); if a.size() > 0: out = a[0]
	if a.size() > 1: only = a[1].split(",")
	cs = root.get_node("CaseState"); ss = root.get_node("ScreenStack"); cs.progress_path = "user://pics.cfg"; cs.save_path = "user://pics.json"
	main = load("res://scenes/main.tscn").instantiate(); root.add_child(main); current_scene = main; root.disable_3d = true
	await process_frame; ss.clear_all(); cs.meet_everybody_from_the_desk(); cs.meet(&"reyes"); cs.discover_clue(&"T-01"); cs.discover_clue(&"P-08")
	Engine.time_scale = 5.0
	for i in 4: await physics_frame
	main._go_to_club(); await process_frame; await process_frame; await snap("card"); await key(KEY_ESCAPE)
	while not (club().is_inside() and club().talk.darkness() <= 0.0): await process_frame
	await snap("come_in")
	await stand(Vector3(4.0, 0, 3.0), Vector3(-1.5, 1.1, 0.4)); await snap("hall")
	await stand(Vector3(0.9, 0, 1.9), Vector3(-0.6, 1.2, 3.0)); for i in 5: await process_frame
	await listen("meet")
	await snap("after_meet")
	await stand(Vector3(4.95, 0, 4.95), club().lockers.locker_place()); await snap("locker_front"); await key(KEY_E); await listen("locker")
	await stand(Vector3(3.6, 0, 2.6), Vector3(3.2, 1.1, -0.6)); await snap("two_white")
	await stand(Vector3(4.0, 0, -0.9), Vector3(4.9, 1.2, -1.8)); await key(KEY_E); await listen("member")
	await stand(Vector3(2.0, 0, 1.45), Vector3(2.0, 1.2, 0)); await key(KEY_E); await listen("fence")
	for i in 40: await process_frame
	await snap("bout"); main._club.bout.referee.show_sign(&"halte")
	while club().step == &"BOUT": await process_frame
	await listen("after")
	while club().talk.darkness() > 0.0: await process_frame
	await snap("empty_hall")
	await stand(Vector3(4.95, 0, 4.55), Vector3(8.7, 1.45, 5.0)); await snap("back_door"); await stand(Vector3(7.6, 0, 5.02), Vector3(8.7, 1.2, 5.02)); await key(KEY_E)
	while club() != null: await process_frame
	Engine.time_scale = 1.0; for i in 6: await process_frame
	await snap("city_hall"); print("DONE"); quit()
