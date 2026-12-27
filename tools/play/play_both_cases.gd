extends SceneTree
## Plays the REAL game like a player: real key presses and real mouse clicks at the button's place on screen.
## args: run=<scenario>  shots=1 (pictures)  tag=  size=WxH
var A := {"run": "full", "shots": "0", "tag": "play", "out": "/tmp/shots"}
var main: Node; var cs: Node; var ss: Node; var hud: Node; var ih: Node; var fails := 0; var n := 0
func _initialize() -> void: call_deferred("_go")
func say(s) -> void: print("| ", s)
func bad(s) -> void: fails += 1; print("| !! ", s)
func fr(k := 2) -> void:
	for i in k: await process_frame
func key(k: int, hold := 0.0) -> void:
	for d in [true, false]:
		var e := InputEventKey.new(); e.keycode = k; e.physical_keycode = k; e.pressed = d; Input.parse_input_event(e); Input.flush_buffered_events(); await fr(2)
		if d and hold > 0: await create_timer(hold).timeout
func vis(c: Node) -> Array: return c.find_children("*", "BaseButton", true, false).filter(func(b): return b.is_visible_in_tree())
func btn(t: String) -> BaseButton:
	var l := vis(main).filter(func(b): return t in str(b.get("text")))
	return l[-1] if l.size() else null
func mouse(p: Vector2) -> void:
	var m := InputEventMouseMotion.new(); m.position = p; m.global_position = p; root.push_input(m, true); await fr(1)
	for d in [true, false]:
		var e := InputEventMouseButton.new(); e.button_index = MOUSE_BUTTON_LEFT; e.position = p; e.global_position = p; e.pressed = d; e.button_mask = 1 if d else 0; root.push_input(e, true); await fr(1)
func click(t: String) -> bool:
	await fr(4); var b := btn(t)
	if b == null: bad("no button '%s'. Buttons: %s" % [t, buttons()]); return false
	if b.disabled: bad("button '%s' is greyed out" % t); return false
	var got := [false]; var f := func(): got[0] = true
	b.pressed.connect(f, CONNECT_ONE_SHOT); var c: Vector2 = b.get_global_rect().get_center()
	await mouse(c)
	if not got[0]: bad("click on '%s' at %s did not land (screen %s)" % [t, c, root.get_visible_rect().size])
	await fr(2); return got[0]
func buttons() -> String: return ", ".join(vis(main).map(func(b): return str(b.get("text")).substr(0, 34) + ("(off)" if b.disabled else "")))
func pick(o: OptionButton, meta: String) -> void:
	for i in o.item_count:
		if str(o.get_item_metadata(i)) == meta: o.select(i); o.item_selected.emit(i); return
	bad("option %s not in list" % meta)
func opts(c: Node) -> Array: return c.find_children("*", "OptionButton", true, false).filter(func(b): return b.is_visible_in_tree() and not b.is_queued_for_deletion())
func audit(where: String) -> void:
	var s: Rect2 = Rect2(Vector2.ZERO, root.get_visible_rect().size).grow(2)
	for c in main.find_children("*", "Control", true, false):
		if (c is Label or c is BaseButton) and c.is_visible_in_tree() and c.size.x > 1 and c.global_position.x < 1900 and not s.encloses(c.get_global_rect()):
			var p: Node = c.get_parent(); var scr := false
			while p != null: scr = scr or p is ScrollContainer; p = p.get_parent()
			if not scr: bad("OFF SCREEN in %s: '%s' %s" % [where, str(c.get("text")).substr(0, 40), c.get_global_rect()])
const KEEP := ["board", "case2_board", "notes", "case2_notes", "case2_people"]
func snap(name: String, k := 5) -> void:
	audit(name)
	if A.shots != "1" or not KEEP.any(func(k): return name.begins_with(k)): return
	n += 1; root.disable_3d = false; await create_timer(.5).timeout; await fr(k); await RenderingServer.frame_post_draw
	var f := "%s/%s_%02d_%s.png" % [A.out, A.tag, n, name]; root.get_texture().get_image().save_png(f); print("shot ", f, " draws=", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), " tris=", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME), " vram=", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED) / 1048576, "MB"); root.disable_3d = true
func line() -> String: return "%s %s" % [ih._speaker_label.text, ih._line_label.text]
func st() -> String: return "phase=%s mistakes=%d clues=%d/%d title=%s" % [cs.case_phase, cs.integrity, cs.count_case1_discovered(), cs.get_discovered_clues_for_case(2).size(), "bay" if main._in_interrogation else ("desk" if main._in_redaction else "office")]
func toast() -> String: return hud._toast_label.text if hud._toast_panel.visible else "-"
func talk(maxn := 12) -> void: ## press Continue until something else is asked
	for i in maxn:
		if not ih._next_btn.visible: return
		say("   " + line()); if not await click("Continue"): return
func clue(id: String) -> bool:
	var pl: Node3D = main._player; var t: Node3D = null
	for c in main._office.find_children("*", "", true, false): if c is ClueInteractable3D and str(c.get_clue_id()) == id: t = c
	if t == null: bad("clue %s has no object" % id); return false
	var home := pl.global_transform; var y := pl.global_position.y; var cs3 := t.find_children("*", "CollisionShape3D", true, false); var aim: Vector3 = cs3[0].global_position if cs3.size() else t.global_position
	for d in [1.1, 1.5, .8, 2.0, 2.5]:
		for a in 16:
			var p := Vector3(aim.x + cos(a * TAU / 16) * d, y, aim.z + sin(a * TAU / 16) * d); pl.global_position = p
			var v: Vector3 = aim - (p + Vector3(0, 1.58, 0)); pl.rotation.y = atan2(-v.x, -v.z); pl._pitch = atan2(v.y, Vector2(v.x, v.z).length()); pl.camera.rotation.x = pl._pitch
			if pl.test_move(pl.global_transform, Vector3(.001, 0, 0)): continue
			await physics_frame; pl._update_aim_target()
			if str(pl._last_clue_id) == id:
				await key(KEY_E)
				if id == "club_map": return true # you are on your way
				var ok: bool = ss.top_screen() == main._inspect_modal and cs.has_clue(StringName(id)); await fr(1)
				if not ok: bad("E on %s did not open it" % id)
				audit("clue " + id); if id == "P-02": await snap("clue_card")
				await key(KEY_ESCAPE); if ss.is_modal_open(): bad("Esc did not close clue card")
				pl.global_transform = home; return ok
	bad("could not aim at %s" % id); pl.global_transform = home; return false
func photo_click(id: String) -> void: var c = ih.tray_cards()[StringName(id)]; await mouse(c.get_global_transform() * (c.size * .5)); await fr(2)
func paper(row: int, id: String) -> void: var c = ih.trap_papers()[row][StringName(id)]; if ih.trap_picked()[row] != StringName(id): await mouse(c.get_global_rect().get_center()); await fr(2)
func pair(a: String, b: String) -> void:
	if ih.tray_cards().is_empty(): bad("no photos on the table"); return
	for old in ih.picked().duplicate():
		if not String(old) in [a, b]: await photo_click(String(old))
	for id in [a, b]:
		if not ih.picked().has(StringName(id)): await photo_click(id)
	if ih.picked().size() != 2: bad("picked %s, not %s %s" % [ih.picked(), a, b])
	await click("Show these clues"); say("   pair %s+%s -> %s | %s" % [a, b, line(), st()])
func batch(ids: Array) -> void:
	for id in ids:
		for o in opts(main._ledger_modal):
			for i in o.item_count: if str(o.get_item_metadata(i)) == id: o.select(i); o.item_selected.emit(i)
func story() -> void: ## read every story card like a player
	var m = main._overnight_modal; var g := 0
	while ss.top_screen() == m and g < 8:
		g += 1; say("  [card] %s | %s | %s" % [m._stamp_label.text, m._headline_label.text, m._body_label.text.replace("\n", " / ")]); await snap("story_" + m._headline_label.text.to_lower().replace(" ", "_").replace(".", "").replace(",", "").replace("?", "").left(24), 2)
		await fr(3); var b: Button = m._next_btn; await mouse(b.get_global_rect().get_center()); await fr(3)
func title() -> void: ## click Start game with the mouse
	var t = main._title; if t == null: bad("no title page"); return
	Engine.time_scale = 3.0; var end := Time.get_ticks_msec() + 30000
	while not t.is_waiting() and Time.get_ticks_msec() < end: await process_frame
	say("title page: %s" % " | ".join(t.words())); await mouse(t.line_rect(&"start").get_center())
	while main._first_minute == null and Time.get_ticks_msec() < end: await process_frame
	Engine.time_scale = 1.0; if main._first_minute == null: bad("Start game does not start")
func minute() -> void: ## the page, the pen and the door, with the mouse
	var fm = main._first_minute; Engine.time_scale = 4.0
	for i in 2:
		var w := "LINE_%d" % (i + 1); var until := Time.get_ticks_msec() + 30000
		while is_instance_valid(fm) and fm.step != StringName(w) and Time.get_ticks_msec() < until: await process_frame
		if not is_instance_valid(fm) or fm.step != StringName(w): bad("never came to " + w); return
		var e: PackedVector2Array = fm.line_on_screen()
		for k in 60:
			var q := e[0].lerp(e[1], minf(k / 30.0, 1.0) * 1.03 - .015); var m := InputEventMouseMotion.new(); m.position = q; m.global_position = q; m.button_mask = 1; root.push_input(m, true)
			if k == 0: var b := InputEventMouseButton.new(); b.button_index = MOUSE_BUTTON_LEFT; b.position = q; b.global_position = q; b.pressed = true; root.push_input(b, true)
			await process_frame
			if fm.step != StringName(w): break
		var b2 := InputEventMouseButton.new(); b2.button_index = MOUSE_BUTTON_LEFT; b2.position = e[1]; b2.global_position = e[1]; b2.pressed = false; root.push_input(b2, true)
		say("line %d black, first line at %s" % [i + 1, cs.first_line_at != ""])
	var until2 := Time.get_ticks_msec() + 30000
	while main._first_minute != null and Time.get_ticks_msec() < until2: await process_frame
	Engine.time_scale = 1.0; say("after the first minute: %s" % ("your desk" if main._morning != null else "!! something else"))
	if main._morning == null: bad("no desk after the first minute")
var _faces := 0
func person() -> void: ## somebody new on the board
	var p = main._people; var e := Time.get_ticks_msec() + 20000
	while not p.is_waiting() and Time.get_ticks_msec() < e: await process_frame
	_faces += 1; say("  (BOARD: %s | strings: %s)" % [" / ".join(p.note_words()).replace("\n", " "), ", ".join(p.web().ties().map(func(t): return "%s-%s" % [t[0], t[1]]))]); await key(KEY_E); await fr(3)
	if ss.top_screen() == p: bad("the board did not close")
func morning() -> void: ## the phone, the badge, Leah: every line like a player
	Engine.time_scale = 3.0; var until := Time.get_ticks_msec() + 90000
	while main._morning != null and Time.get_ticks_msec() < until:
		var d = main._morning
		if ss.top_screen() == main._people: await person()
		elif d.is_waiting() and d.step == &"REPORT":
			say("  [REPORT] %s" % d.slip_text()); await key(KEY_1); say("  after True: %s" % d.slip_text()); await mouse(d.answer_rect(false).get_center()); await fr(3)
			var e2 := Time.get_ticks_msec() + 20000
			while d.world.stamp_text() == "" and Time.get_ticks_msec() < e2: await process_frame
			say("  stamp: %s" % d.world.stamp_text()); if d.world.stamp_text() != "FALSE": bad("no stamp")
		elif d.is_waiting(): say("  [%s] clock %s | %s%s | asks: %s" % [d.step, d.world.clock_text(), d.line_text(), ("(thought) " + d.thought.text) if d.thought.text != "" else "", d._ask.text]); await key(KEY_E)
		await process_frame
	Engine.time_scale = 1.0; if main._morning != null: bad("the morning never ended")
	say("after the morning: %s walk=%s" % [st(), main._player.is_active]); if _faces != 4: bad("the board stopped %d times, not 4" % _faces)
var _tip_was := ""
func watch_tips() -> void:
	var t := String(main._key_tips.shown_tip())
	if t != _tip_was: _tip_was = t; if t != "": say("  (key line: %s)" % main._key_tips._slip.text)
func boot() -> void:
	main = load("res://scenes/main.tscn").instantiate(); root.add_child(main); current_scene = main
	cs = root.get_node("CaseState"); ss = root.get_node("ScreenStack"); hud = main._hud; ih = main._interrogation_hud; root.disable_3d = A.shots == "1"; await fr(4); if A.get("minute", "0") == "1": await title(); await minute()
	else: main.start_new_game(); await fr(3); main._first_minute.skip()
	process_frame.connect(watch_tips); await fr(4)
	if A.get("minute", "0") == "1": await morning()
	elif main._morning != null: main._morning.skip()
	await fr(4); for i in 4: await physics_frame
func _go() -> void:
	for s in OS.get_cmdline_user_args(): var p := s.split("=", true, 1); if p.size() == 2: A[p[0]] = p[1]
	var z: PackedStringArray = A.get("size", "1920x1080").split("x"); root.size = Vector2i(int(z[0]), int(z[1])); DisplayServer.window_set_size(root.size)
	await boot(); say("screen %s" % root.get_visible_rect().size)
	for r in A.run.split(","): print("\n=== ", r); await call("run_" + r)
	print("\nPLAY DONE problems=", fails); quit()
const CL := ["P-01", "P-02", "P-03", "P-04", "P-05", "P-06", "P-07", "P-08"]
func photo(id: String) -> Vector2: var c = main._board_modal._card_buttons[StringName(id)]; return c.get_global_transform() * (c.size * .5)
func links(l: Array) -> void: ## drag strings with the mouse
	for p in l:
		var a := photo(p[0]); var b := photo(p[1]); var had: int = cs.board_links.size(); var m := InputEventMouseMotion.new(); m.position = a; m.global_position = a; root.push_input(m, true); await fr(1)
		var e := InputEventMouseButton.new(); e.button_index = MOUSE_BUTTON_LEFT; e.position = a; e.global_position = a; e.pressed = true; e.button_mask = 1; root.push_input(e, true); await fr(1)
		for i in 6: var q := a.lerp(b, (i + 1) / 6.0); m = InputEventMouseMotion.new(); m.position = q; m.global_position = q; m.button_mask = 1; root.push_input(m, true); await fr(1)
		if A.shots == "1" and p == l[-1]: if not "hint" in str(A.run): await snap("board_drag", 2)
		e = InputEventMouseButton.new(); e.button_index = MOUSE_BUTTON_LEFT; e.position = b; e.global_position = b; e.pressed = false; root.push_input(e, true); await fr(2)
		if cs.board_links.size() != had + 1: bad("string %s did not stick" % str(p))
	say("strings %d, hints %s | %s" % [cs.board_links.size(), cs.found_hints, main._board_modal._status_label.text])
	m_away()
func slip() -> String:
	var out := []
	for l in main._board_modal._slip.find_children("*", "Label", true, false): if l.visible: out.append(l.text)
	return " / ".join(out)
func wants(part: String) -> void:
	say("slip: " + slip())
	if not part in slip(): bad("slip should say '%s'" % part)
func over_string(a: String, b: String) -> Vector2: ## the mouse goes over a string
	var q: Vector2 = main._board_modal.get_string_point(StringName(a), StringName(b))
	var m := InputEventMouseMotion.new(); m.position = q; m.global_position = q; root.push_input(m, true); await fr(2); return q
func cut(a: String, b: String) -> void: ## a click on a string
	var q := await over_string(a, b); var had: int = cs.board_links.size()
	for down in [true, false]: var e := InputEventMouseButton.new(); e.button_index = MOUSE_BUTTON_LEFT; e.position = q; e.global_position = q; e.pressed = down; root.push_input(e, true); await fr(2)
	if cs.board_links.size() != had - 1: bad("string %s %s was not cut" % [a, b])
	m_away(); await fr(1)
func m_away() -> void: var m := InputEventMouseMotion.new(); m.position = Vector2(5, 5); m.global_position = m.position; root.push_input(m, true)
func answer(metas: Array, real_click := false) -> void: ## one page of the book
	var pg := int(str(metas[0]).split("_B")[1].left(1)); await fr(2); var L = main._ledger_modal; var tab: Button = L._tab_buttons[pg + 1]; await mouse(tab.get_global_rect().get_center()); await create_timer(.45).timeout
	if L._page != pg + 1: bad("page %d did not open" % pg)
	for m in metas:
		for o in opts(L):
			for i in o.item_count: if str(o.get_item_metadata(i)) == m: o.select(i)
	if real_click:
		var o = opts(L)[0]; await mouse(o.get_global_rect().get_center()); await fr(3); if not o.get_popup().visible: bad("the blank did not open its list")
		if A.shots == "1": await snap("notes_list", 2)
		o.get_popup().hide(); await fr(2)
	await click("Check"); await create_timer(.3).timeout; say("page %d: %s" % [pg, labels()])
func labels() -> String: return ", ".join(main._ledger_modal._status_labels.values().map(func(l): return l.text)) + " | " + main._ledger_modal._filing_status_label.text + (" | send OFF" if main._ledger_modal._action_btn.disabled else " | send ON")
func run_open() -> void:
	await story(); say(st() + " walk=%s goal: %s" % [main._player.is_active, hud._goal_label.text]); say("top bar: " + buttons()); await snap("office_start")
func run_talks() -> void:
	await key(KEY_I); await fr(3)
	if ss.top_screen() == main._people: await person()
	else: bad("Reyes is not introduced")
	await snap("reyes_line"); say("[I] " + line() + " | " + buttons()); await talk(1); await snap("reyes_pick"); await click("Ask more"); say("   more: " + line())
	await pair("D-01", "D-06"); await talk(1); await pair("D-02", "D-04"); await talk(); say("end: " + line() + " | " + buttons()); await snap("reyes_end"); await key(KEY_ESCAPE); say("goal: " + hud._goal_label.text)
func run_clues() -> void:
	for c in CL: await clue(c)
	say("all clues: " + st()); await key(KEY_T); var dl = main._ledger_modal.clue_cards()[&"D-02"]; await mouse(dl.get_global_transform() * (dl.size * .5)); say("clue page: %s" % " / ".join(main._ledger_modal.clue_note()).replace("\n", " | ")); await snap("clue_list", 2); await key(KEY_ESCAPE); await key(KEY_B); wants("Join 3 pairs"); await links([["P-01", "D-01"], ["P-06", "P-07"]]); wants("1 more"); await links([["P-03", "D-05"]]); wants("1 of 3 is wrong"); await cut("P-03", "D-05"); wants("1 more"); await links([["P-05", "P-08"]]); wants("All 3 are right"); await links([["D-02", "D-04"], ["D-05", "P-07"], ["D-06", "P-05"]]); wants("All 3 are right"); await links([["T-01", "P-08"]]); wants("2 more"); await snap("board", 2); await key(KEY_ESCAPE)
func club_walk(at: Vector3, to: Vector3) -> void: ## stand there and look at it, in the measure of the club
	var pl: Variant = main._player; pl.global_position = main._club.world.to_global(at); pl.velocity = Vector3.ZERO
	var w: Vector3 = main._club.world.to_global(to) - (pl.global_position + Vector3(0, 1.58, 0)); pl.look(atan2(-w.x, -w.z), atan2(w.y, Vector2(w.x, w.z).length())); for i in 4: await physics_frame
func club_listen() -> void: ## read every line and press E, until you can walk or fence
	var last := ""; var end := Time.get_ticks_msec() + 60000
	while Time.get_ticks_msec() < end:
		await process_frame
		if main._club == null or not ss.is_modal_open() or main._club.step == &"BOUT": return
		if ss.top_screen() == main._people:
			if main._people.is_waiting(): say("   [board] " + " / ".join(main._people.note_words()).replace("\n", " ")); await key(KEY_E)
		elif main._club.is_waiting():
			var now: String = "%s %s" % [main._club.talk.speaker(), main._club.talk.line_text()]; if now != last: say("   " + now); last = now
			await key(KEY_E)
	bad("the talk in the club never ends, step %s" % main._club.step)
func run_club() -> void: ## Sterling is not in her office: the map, the club, your locker, the bout, the book, and back
	await key(KEY_I); await fr(3); say("[I] before the club: " + toast() + " | goal: " + hud._goal_label.text); if main._in_interrogation: bad("Sterling is in her office before the club")
	if not await clue("club_map"): return
	await fr(3); var c: Variant = main._club; if c == null: bad("the map does not take you to the club"); return
	await story(); Engine.time_scale = 4.0; var end := Time.get_ticks_msec() + 30000
	while not (c.is_inside() and c.talk.darkness() <= 0.0) and Time.get_ticks_msec() < end: await process_frame
	say("inside: %s | goal: %s" % [c.place_name(), hud._goal_label.text]); await key(KEY_I); if ss.is_modal_open() or main._in_interrogation: bad("[I] opens something in the club")
	await club_walk(Vector3(0.9, 0, 1.9), Vector3(-0.6, 1.2, 3.0)); await club_listen(); say("goal: " + hud._goal_label.text)
	await club_walk(Vector3(4.95, 0, 4.95), c.lockers.locker_place()); await key(KEY_E); await club_listen(); say("goal: " + hud._goal_label.text)
	await club_walk(Vector3(2.0, 0, 1.45), Vector3(2.0, 1.2, 0)); await key(KEY_E); await club_listen()
	if c.step != &"BOUT": bad("the bout does not start, step %s" % c.step)
	end = Time.get_ticks_msec() + 120000; var k := 0
	while c.step == &"BOUT" and Time.get_ticks_msec() < end: k += 1; await key([KEY_2, KEY_1, KEY_4][k % 3]); await fr(6)
	say("the bout: %s" % [c.bout.result()]); await club_listen(); while c.talk.darkness() > 0.0: await process_frame
	say("goal: %s | toast: %s" % [hud._goal_label.text, toast()]); await club_walk(Vector3(7.6, 0, 5.02), Vector3(8.7, 1.2, 5.02)); await key(KEY_E)
	end = Time.get_ticks_msec() + 30000
	while main._club != null and Time.get_ticks_msec() < end: await process_frame
	Engine.time_scale = 1.0; await fr(6); say("back: %s | evening %s | goal: %s" % [st(), cs.is_evening(), hud._goal_label.text]); if main._club != null or not main._player.is_active: bad("you can't walk in City Hall after the club")
func run_marsh() -> void:
	await key(KEY_I); say("[I] " + line() + " | " + buttons()); await talk(2); await click("Ask more"); await snap("marsh_pick")
	await pair("D-01", "D-04"); await talk(1); await pair("P-02", "P-07"); await talk(2); await pair("D-02", "P-05"); await talk(2); await pair("D-05", "T-01"); await talk(); say("end: " + line() + " | " + buttons()); await snap("marsh_end"); await click("Open your case book")
	await run_book()
func run_book() -> void:
	await create_timer(.4).timeout; await snap("notes_people", 2); say("the book opened at tab %d" % main._ledger_modal.open_page()); await mouse(main._ledger_modal._tab_buttons[2].get_global_rect().get_center()); await create_timer(.45).timeout; await click("Check"); say("nothing chosen: " + labels()); await snap("notes_empty", 2)
	await answer(["OPT_B1_C1_A", "OPT_B1_C2_A", "OPT_B1_C3_A"], true); await snap("notes_wrong", 2); await answer(["OPT_B1_C1_C", "OPT_B1_C2_A", "OPT_B1_C3_B"]); await snap("notes_right", 2)
	await answer(["OPT_B2_C1_C", "OPT_B2_C2_A", "OPT_B2_C3_B"]); await answer(["OPT_B3_C1_C", "OPT_B3_C2_B", "OPT_B3_C3_A"]); await snap("notes_last", 2); await mouse(main._ledger_modal._tab_buttons[1].get_global_rect().get_center()); await create_timer(.45).timeout; await snap("notes_solved", 2); await click("Send your report")
func ready_pages() -> void:
	await key(KEY_ESCAPE)
	for c in Case1Database.build_clues(): cs.discover_clue(c.clue_id)
	cs.set_phase(&"C1_LEDGER_READY"); await create_timer(.1).timeout; await key(KEY_B); await fr(4)
func run_pages() -> void:
	await ready_pages(); await links([["P-01", "D-01"], ["P-06", "P-07"], ["P-05", "P-08"], ["D-02", "D-04"], ["D-05", "P-07"], ["D-06", "P-05"], ["T-01", "P-08"]]); await snap("board", 2); await key(KEY_ESCAPE); await key(KEY_TAB); await run_book()
func run_night() -> void:
	await story(); say("-> " + st() + " " + buttons()); await talk(); say("end: " + line() + " | " + buttons()); await snap("case1_end"); await click("Go on to Case 2")
func run_case2() -> void:
	await story(); say("-> " + st() + " goal: " + hud._goal_label.text + " | " + buttons()); await snap("desk_before_notes"); await key(KEY_T); await snap("case2_clues", 2); await key(KEY_ESCAPE); await key(KEY_B); wants("Join 3 pairs"); await links([["C2-04", "C2-05"], ["C2-02", "C2-08"], ["C2-01", "C2-07"]]); wants("1 of 3 is wrong"); await cut("C2-01", "C2-07"); await links([["C2-03", "C2-07"]]); wants("All 3 are right"); await snap("case2_board", 2); await key(KEY_ESCAPE); await key(KEY_TAB); say("[Tab] at the desk -> " + str(ss.top_screen() == main._ledger_modal))
	await create_timer(.4).timeout; await snap("case2_people", 2); await answer(["C2_OPT_B1_C1_B", "C2_OPT_B1_C2_C", "C2_OPT_B1_C3_A"]); await answer(["C2_OPT_B2_C1_B", "C2_OPT_B2_C2_A", "C2_OPT_B2_C3_C"]); say(labels()); await snap("case2_notes", 2); await click("Go to the desk")
func dsk() -> String: var h = main._redaction_hud; return "%s | %s | lenses %s | send %s" % [h._valve_label.text, h._warning_label.text, main._redaction_desk.get_line_lenses(), "OFF" if h._seal_btn.disabled else "ON"]
func mode(row: int, t: String) -> void:
	await fr(2); var l := vis(main._redaction_hud).filter(func(b): return b.text == t); await mouse(l[row].get_global_rect().get_center()); await fr(3)
func run_desk() -> void:
	say(dsk()); await snap("desk_truth"); await mode(0, "Lie"); say(dsk()); await create_timer(.6).timeout; await snap("desk_1"); await mode(1, "Lie"); await mode(2, "Hide"); say(dsk()); await create_timer(.6).timeout; await snap("desk_3")
	await mode(1, "Wild lie"); say(dsk()); await create_timer(.6).timeout; await snap("desk_wild"); await mode(1, "Hide"); say(dsk()); await click("Send the report")
func run_trap() -> void:
	await story(); say("-> " + st() + " " + buttons()); await talk(); await snap("trap"); for o in ih.trap_papers(): say("  papers: " + ", ".join(o.values().map(func(b): return b.text)))
	await paper(0, "SLIP_IMMUNITY"); await paper(1, "BAIT_KEY"); await paper(2, "TRUTH_UV_KEY"); await click("Catch her"); say("wrong: " + line() + " / " + toast()); await talk(1); await paper(0, "SLIP_KEY_UNRECOVERED"); await click("Catch her"); say("right: " + line()); await talk(2); await create_timer(1.2).timeout; await snap("observer"); await talk(); say("end: " + line() + " | " + buttons()); await snap("case2_end"); await click("Continue"); await story(); say("-> " + st() + " goal: " + hud._goal_label.text); await key(KEY_ESCAPE); await click("Restart Case 1"); await snap("menu", 2)
func run_all() -> void:
	for r in ["open", "talks", "clues", "club", "marsh", "night", "case2", "desk", "trap"]: print("\n=== ", r); await call("run_" + r)
func jump2() -> void: await key(KEY_ESCAPE); main._start_case2_flow(); await fr(3)
func run_p1() -> void: await run_open(); await run_talks()
func run_p2() -> void: cs.discover_clue(&"T-01"); await clue("P-02"); await run_clues(); await run_club(); await run_marsh()
func run_p3() -> void: await jump2(); await run_case2(); await run_desk()
func run_p4() -> void:
	await jump2(); await key(KEY_ESCAPE); for b in ["C2_BATCH_1", "C2_BATCH_2"]: cs.lock_batch(StringName(b))
	await mode(0, "Lie"); await mode(1, "Hide"); await mode(2, "Hide"); await click("Send the report"); await run_trap()

func run_book2() -> void: ## only the last pictures of the book
	await ready_pages(); await key(KEY_ESCAPE); await key(KEY_TAB); await create_timer(.4).timeout
	await answer(["OPT_B1_C1_A", "OPT_B1_C2_A", "OPT_B1_C3_B"]); await snap("notes_guess", 1); cs.lock_batch(&"BATCH_1"); cs.lock_batch(&"BATCH_2"); await fr(4); await answer(["OPT_B3_C1_C", "OPT_B3_C2_B", "OPT_B3_C3_A"]); await snap("notes_right", 1)
	main._ledger_modal.show_page(1); await snap("notes_solved", 1)

func run_board1() -> void:
	await ready_pages(); for l in [["P-01", "D-01"], ["P-06", "P-07"], ["P-05", "P-08"], ["D-02", "D-04"], ["D-05", "P-07"], ["D-06", "P-05"], ["T-01", "P-08"]]: cs.toggle_board_link(StringName(l[0]), StringName(l[1]))
	await fr(3); await snap("board", 1)
func run_board2() -> void:
	await jump2(); await story(); await key(KEY_B); await fr(3); cs.toggle_board_link(&"C2-04", &"C2-05"); cs.toggle_board_link(&"C2-02", &"C2-08"); await snap("case2_board", 1)

func run_lock() -> void: ## the door lock photo on the board and page 2 of the book
	await ready_pages(); main._board_modal._show_detail(&"P-06"); await snap("board_lock", 1); await key(KEY_ESCAPE); await key(KEY_TAB); await create_timer(.4).timeout; main._ledger_modal.show_page(2); await snap("notes_door", 1)

func joined(l: Array) -> void:
	for p in l: cs.toggle_board_link(StringName(p[0]), StringName(p[1]))
	await create_timer(.7).timeout
func run_old1() -> void: ## the board of test-4 with the same strings as "wrong1"
	await ready_pages(); await joined([["P-06", "P-07"], ["P-01", "D-01"], ["P-05", "P-08"], ["D-02", "D-04"], ["P-02", "P-04"], ["P-03", "D-05"]]); await snap("board", 1)
func run_wrong1() -> void: ## 3 tied strings, 3 loose ones, 1 of them wrong, the mouse on one of them
	await ready_pages(); await joined([["P-06", "P-07"], ["P-01", "D-01"], ["P-05", "P-08"]]); await joined([["D-02", "D-04"], ["P-02", "P-04"]]); await links([["P-03", "D-05"]]); await snap("board", 1)
	await over_string("P-03", "D-05"); await snap("board_cut", 1)
func run_tied1() -> void:
	await ready_pages(); await snap("board_empty", 1); await joined([["P-06", "P-07"], ["P-01", "D-01"]]); await links([["P-05", "P-08"]]); await create_timer(.6).timeout; await snap("board", 1)
func run_hint2() -> void:
	await ready_pages(); await key(KEY_ESCAPE)
	for h in BoardHints.for_case(1): cs.toggle_board_link(h.pairs[0][0], h.pairs[0][1])
	await key(KEY_TAB); await create_timer(.4).timeout; main._ledger_modal.show_page(3); await snap("notes_all", 1); main._ledger_modal.show_page(1); await snap("notes_p1", 1)

func run_hint3() -> void: ## Case 2: board
	await jump2(); await story(); await key(KEY_B); await fr(3); await joined([["C2-01", "C2-04"], ["C2-02", "C2-08"], ["C2-05", "C2-06"]]); await joined([["C2-03", "C2-07"], ["C2-04", "C2-05"]]); await links([["C2-01", "C2-07"]]); await snap("case2_board", 1)
func run_all27() -> void: ## every right pair of Case 1, three at a time, until nothing is left
	await ready_pages(); await snap("board_empty", 1); var done := 0
	for h in BoardHints.for_case(1):
		for p in h.pairs:
			cs.toggle_board_link(p[0], p[1]); done += 1
			if done % 3 == 0: await fr(1)
	await create_timer(.7).timeout; wants("Every link is found"); await snap("board_full", 1)
