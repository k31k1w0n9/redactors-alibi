extends SceneTree

## Writes down where every bone of Mr. Varga is when he sits and when he stands, so that his clothes can be fitted.
## godot --headless --path . --script res://tools/club/teacher_pose_out.gd -- <file.json>

const Rest := preload("res://scenes/club/teacher_rest.gd")


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var out: Dictionary = {}
	for pose: String in ["sit", "stand"]:
		var r: Node3D = (load("res://scenes/club/club_referee.gd") as GDScript).new()
		r.life = 0.0
		root.add_child(r)
		r.sit(pose == "sit")
		for i: int in 90:
			r._process(1.0 / 60.0)
		var bones: Dictionary = {}
		for id: StringName in r._bone:
			var t: Transform3D = r._bone[id]
			bones[id] = [t.basis.x.x, t.basis.x.y, t.basis.x.z, t.basis.y.x, t.basis.y.y, t.basis.y.z, t.basis.z.x, t.basis.z.y, t.basis.z.z, t.origin.x, t.origin.y, t.origin.z]
		out[pose] = bones
	var file := FileAccess.open(OS.get_cmdline_user_args()[0], FileAccess.WRITE)
	file.store_string(JSON.stringify(out, " "))
	quit()
