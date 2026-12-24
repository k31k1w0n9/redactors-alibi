class_name DialogueRunner
extends RefCounted

signal line_shown(speaker: StringName, line_key: StringName, state_tag: StringName)
signal press_shown(speaker: StringName, line_key: StringName)
signal evidence_prompt_shown(prompt_key: StringName, choices: Array[Dictionary])
signal trap_prompt_shown(prompt_key: StringName, slips: Array[Dictionary], baits: Array[Dictionary], truths: Array[Dictionary])
signal command_dispatched(cmd: StringName, args: Array)
signal dialogue_ended(end_tag: StringName)

var _graph: Dictionary = {}
var _current_node: StringName = &""
var _last_state_tag: StringName = &"COMPOSED"


func start(graph: Dictionary, start_node: StringName) -> void:
	_graph = graph
	_current_node = start_node
	_last_state_tag = &"COMPOSED"
	_enter_node(_current_node)


func get_current_node() -> StringName:
	return _current_node


func get_current_node_dict() -> Dictionary:
	if _graph.has(_current_node):
		return _graph[_current_node]
	return {}


func has_press_statement() -> bool:
	var node: Dictionary = get_current_node_dict()
	return str(node.get("press_line_key", "")) != ""


func press_statement() -> bool:
	var node: Dictionary = get_current_node_dict()
	var pkey: StringName = StringName(str(node.get("press_line_key", "")))
	if pkey == &"":
		return false
	var speaker: StringName = StringName(str(node.get("press_speaker", "SUSPECT")))
	press_shown.emit(speaker, pkey)
	return true


func advance() -> void:
	if not _graph.has(_current_node):
		dialogue_ended.emit(&"INVALID")
		return
	var node: Dictionary = _graph[_current_node]
	var node_type: String = str(node.get("type", ""))
	if node_type == "line":
		var next_id: StringName = StringName(str(node.get("next", "")))
		if next_id == &"":
			dialogue_ended.emit(&"DONE")
		else:
			_enter_node(next_id)


func select_choice(index: int) -> void:
	if not _graph.has(_current_node):
		return
	var node: Dictionary = _graph[_current_node]
	if str(node.get("type", "")) != "present_evidence":
		return
	var raw_choices: Variant = node.get("choices", [])
	if not (raw_choices is Array):
		return
	var choices := raw_choices as Array
	if index < 0 or index >= choices.size():
		return
	var choice: Dictionary = choices[index]
	_execute_choice_transition(choice)


## Evaluates an unguided 2-clue pair selected by the player from discovered evidence.
## Order-independent; matches against node["valid_pairs"] and dispatches choices[0] on hit or choices[1] on miss.
func submit_clue_pair(clue_a: StringName, clue_b: StringName) -> bool:
	if not _graph.has(_current_node):
		return false
	var node: Dictionary = _graph[_current_node]
	if str(node.get("type", "")) != "present_evidence":
		return false
	if clue_a == &"" or clue_b == &"" or clue_a == clue_b:
		return false
	var matched: bool = false
	var raw_pairs: Variant = node.get("valid_pairs", [])
	if raw_pairs is Array:
		for pair_v: Variant in (raw_pairs as Array):
			if pair_v is Array and (pair_v as Array).size() == 2:
				var pa: StringName = StringName(str((pair_v as Array)[0]))
				var pb: StringName = StringName(str((pair_v as Array)[1]))
				if (clue_a == pa and clue_b == pb) or (clue_a == pb and clue_b == pa):
					matched = true
					break
	var raw_choices: Variant = node.get("choices", [])
	if not (raw_choices is Array) or (raw_choices as Array).is_empty():
		return matched
	var choices := raw_choices as Array
	if matched:
		_execute_choice_transition(choices[0] as Dictionary)
	elif choices.size() > 1:
		_execute_choice_transition(choices[1] as Dictionary)
	return matched


## Evaluates Case 2's 3-way trap (Live Slip-Up + Public Bait + Locked Private Truth) simultaneously.
func submit_three_way_trap(slip_id: StringName, bait_id: StringName, truth_id: StringName) -> Dictionary:
	if not _graph.has(_current_node):
		return {"matched": false, "wrong_count": 3}
	var node: Dictionary = _graph[_current_node]
	if str(node.get("type", "")) != "trap_three_way":
		return {"matched": false, "wrong_count": 3}
	var wrong: int = 0
	if slip_id != StringName(str(node.get("expected_slip", ""))):
		wrong += 1
	if bait_id != StringName(str(node.get("expected_bait", ""))):
		wrong += 1
	if truth_id != StringName(str(node.get("expected_truth", ""))):
		wrong += 1
	if wrong == 0:
		var cs := _get_case_state()
		if cs != null:
			cs.call("complete_case2_trap")
		var succ: StringName = StringName(str(node.get("success_next", "")))
		if succ != &"":
			_enter_node(succ)
		return {"matched": true, "wrong_count": 0}

	var penalty: int = int(node.get("penalty", 1))
	var cs_pen := _get_case_state()
	if penalty > 0 and cs_pen != null:
		cs_pen.call("apply_penalty", penalty)
		var cur_integrity: int = int(cs_pen.get("integrity"))
		var adjourn_node: StringName = StringName(str(node.get("adjourn_next", "")))
		if cur_integrity <= 0 and adjourn_node != &"":
			_enter_node(adjourn_node)
			return {"matched": false, "wrong_count": wrong}
	var wrong_next: StringName = StringName(str(node.get("wrong_next", "")))
	if wrong_next != &"":
		_enter_node(wrong_next)
	return {"matched": false, "wrong_count": wrong}


func _execute_choice_transition(choice: Dictionary) -> void:
	# Apply costs and mutations strictly on transition (never inside revisitable line nodes)
	var penalty: int = int(choice.get("penalty", 0))
	var cs := _get_case_state()
	if penalty > 0 and cs != null:
		cs.call("apply_penalty", penalty)
		var cur_integrity: int = int(cs.get("integrity"))
		var adjourn_node: StringName = StringName(str(choice.get("adjourn_next", "")))
		if cur_integrity <= 0 and adjourn_node != &"":
			_enter_node(adjourn_node)
			return

	var set_flags: Variant = choice.get("set_flags", {})
	if set_flags is Dictionary and cs != null:
		var flag_dict := set_flags as Dictionary
		for key: Variant in flag_dict.keys():
			cs.call("set_flag", StringName(str(key)), flag_dict[key])

	var unlock_clue: StringName = StringName(str(choice.get("unlock_clue", "")))
	if unlock_clue != &"" and cs != null:
		cs.call("discover_clue", unlock_clue)

	var next_id: StringName = StringName(str(choice.get("next", "")))
	if next_id != &"":
		_enter_node(next_id)


func _get_case_state() -> Node:
	if Engine.get_main_loop() is SceneTree:
		var tree := Engine.get_main_loop() as SceneTree
		return tree.root.get_node_or_null("CaseState")
	return null


func _enter_node(node_id: StringName) -> void:
	if not _graph.has(node_id):
		push_error("DialogueRunner: missing node '%s'" % String(node_id))
		dialogue_ended.emit(&"MISSING_NODE")
		return
	_current_node = node_id
	var node: Dictionary = _graph[node_id]
	var node_type: String = str(node.get("type", ""))
	match node_type:
		"command":
			var cmd: StringName = StringName(str(node.get("cmd", "")))
			var args: Array = node.get("args", []) as Array
			var cs := _get_case_state()
			if cmd == &"glass_state" and args.size() >= 2:
				_last_state_tag = StringName(str(args[1]).to_upper())
				if cs != null:
					cs.call("set_glass_state", StringName(str(args[0])), _last_state_tag)
			elif cmd == &"reset_integrity" and cs != null:
				cs.call("reset_beat_integrity")
			elif cmd == &"set_flag" and args.size() >= 2 and cs != null:
				cs.call("set_flag", StringName(str(args[0])), args[1])
			command_dispatched.emit(cmd, args)
			var next_cmd: StringName = StringName(str(node.get("next", "")))
			if next_cmd != &"":
				_enter_node(next_cmd)
		"line":
			var speaker: StringName = StringName(str(node.get("speaker", "")))
			var line_key: StringName = StringName(str(node.get("line_key", "")))
			var state_override: StringName = StringName(str(node.get("state_tag", String(_last_state_tag))))
			line_shown.emit(speaker, line_key, state_override)
		"present_evidence":
			var prompt_key: StringName = StringName(str(node.get("prompt_key", "")))
			var raw_list: Array = node.get("choices", []) as Array
			var typed_choices: Array[Dictionary] = []
			for item: Variant in raw_list:
				if item is Dictionary:
					typed_choices.append(item as Dictionary)
			evidence_prompt_shown.emit(prompt_key, typed_choices)
		"trap_three_way":
			var prompt_key: StringName = StringName(str(node.get("prompt_key", "")))
			var slips: Array[Dictionary] = _typed_dict_array(node.get("slips", []))
			var baits: Array[Dictionary] = _typed_dict_array(node.get("baits", []))
			var truths: Array[Dictionary] = _typed_dict_array(node.get("truths", []))
			trap_prompt_shown.emit(prompt_key, slips, baits, truths)
		"jump":
			var target: StringName = StringName(str(node.get("target", "")))
			_enter_node(target)
		"end":
			var end_tag: StringName = StringName(str(node.get("end_tag", "COMPLETE")))
			dialogue_ended.emit(end_tag)
		_:
			push_error("DialogueRunner: unknown node type '%s' at '%s'" % [node_type, String(node_id)])
			dialogue_ended.emit(&"UNKNOWN_TYPE")


func _typed_dict_array(raw: Variant) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if raw is Array:
		for item: Variant in (raw as Array):
			if item is Dictionary:
				out.append(item as Dictionary)
	return out


## Reachability, missing-target, and dead-end validator (per dialogue-systems skill).
static func validate_graph(graph: Dictionary, start_node: StringName) -> PackedStringArray:
	var errors: PackedStringArray = PackedStringArray()
	if not graph.has(start_node):
		errors.append("Missing start node: %s" % String(start_node))
		return errors

	var visited: Dictionary[StringName, bool] = {}
	var queue: Array[StringName] = [start_node]
	while not queue.is_empty():
		var cur: StringName = queue.pop_front()
		if visited.has(cur):
			continue
		if not graph.has(cur):
			errors.append("Missing target node: %s" % String(cur))
			continue
		visited[cur] = true
		var node: Dictionary = graph[cur]
		var ntype: String = str(node.get("type", ""))
		match ntype:
			"line", "command":
				var nxt: StringName = StringName(str(node.get("next", "")))
				if nxt == &"":
					errors.append("Dead-end %s node without next: %s" % [ntype, String(cur)])
				elif not graph.has(nxt):
					errors.append("Broken next target from %s -> %s" % [String(cur), String(nxt)])
				else:
					queue.append(nxt)
			"jump":
				var tgt: StringName = StringName(str(node.get("target", "")))
				if tgt == &"" or not graph.has(tgt):
					errors.append("Broken jump target from %s -> %s" % [String(cur), String(tgt)])
				else:
					queue.append(tgt)
			"present_evidence":
				var choices: Variant = node.get("choices", [])
				if not (choices is Array) or (choices as Array).is_empty():
					errors.append("present_evidence node has no choices: %s" % String(cur))
				else:
					for ch: Variant in (choices as Array):
						if not (ch is Dictionary):
							errors.append("Invalid choice entry at %s" % String(cur))
							continue
						var cd := ch as Dictionary
						var cnxt: StringName = StringName(str(cd.get("next", "")))
						if cnxt == &"" or not graph.has(cnxt):
							errors.append("Broken choice target at %s -> %s" % [String(cur), String(cnxt)])
						else:
							queue.append(cnxt)
						var cadj: StringName = StringName(str(cd.get("adjourn_next", "")))
						if cadj != &"":
							if not graph.has(cadj):
								errors.append("Broken adjourn target at %s -> %s" % [String(cur), String(cadj)])
							else:
								queue.append(cadj)
			"trap_three_way":
				for field_name: String in ["success_next", "wrong_next", "adjourn_next"]:
					var tnode: StringName = StringName(str(node.get(field_name, "")))
					if tnode == &"" or not graph.has(tnode):
						errors.append("Broken %s target at %s -> %s" % [field_name, String(cur), String(tnode)])
					else:
						queue.append(tnode)
			"end":
				pass
			_:
				errors.append("Unknown node type '%s' at %s" % [ntype, String(cur)])

	for key: Variant in graph.keys():
		var kn: StringName = StringName(str(key))
		if not visited.has(kn):
			errors.append("Unreachable node: %s" % String(kn))
	return errors
