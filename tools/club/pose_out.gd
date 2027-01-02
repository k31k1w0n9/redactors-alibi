extends SceneTree

## Writes down where every bone of the fencer is in a few poses, so that the clothes can be fitted to them.
## godot --headless --path . --script res://tools/club/pose_out.gd -- <file.json> <hale|sterling>

const Bout := preload("res://scenes/fencing/fencing_bout.gd")
const Num := preload("res://scenes/fencing/fencing_numbers.gd")
const Figure := preload("res://scenes/fencing/fencing_figure.gd")
const POSES: Dictionary = {"guard": [0.0, 0.0, 0.0, 0.0], "lunge": [1.0, 1.0, 0.0, 0.0], "half": [0.5, 1.0, 0.0, 0.0], "stand": [0.0, 0.0, 1.0, 0.0], "salute": [0.0, 0.0, 1.0, 1.0]} # how far in the lunge, arm, stand, salute


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var out: Dictionary = {}
	for pose: String in POSES:
		var fig: Node3D = Figure.new()
		fig.wears = StringName(OS.get_cmdline_user_args()[1])
		root.add_child(fig)
		await process_frame
		var b := Bout.new(1)
		b.a.disp = POSES[pose][0] * Num.LUNGE_LENGTH
		b.a.ext = POSES[pose][1]
		b.a.foot = Bout.Foot.RECOVER
		fig.stand = POSES[pose][2]
		fig.salute = POSES[pose][3]
		for i: int in 200:
			fig._time = 0.0
			if POSES[pose][0] > 0.0: # the feet stand where the attack ends: here no time goes by in which they could go there
				fig._front.put(Vector3(b.a.own + Bout.FRONT_FOOT + 0.86 * POSES[pose][0], 0.0, 0.03))
				fig._rear.put(Vector3(b.a.own + Bout.REAR_FOOT - 0.04 + 0.16 * smoothstep(0.4, 1.0, POSES[pose][0]), 0.0, -0.06))
			fig.show_fencer(b.a, 1.0 / 60.0, false, fig.to_global(Vector3(2.4, 1.15, 0.1)), false)
		var bones: Dictionary = {}
		for id: StringName in fig._bone:
			var t: Transform3D = fig._bone[id]
			bones[id] = [t.basis.x.x, t.basis.x.y, t.basis.x.z, t.basis.y.x, t.basis.y.y, t.basis.y.z, t.basis.z.x, t.basis.z.y, t.basis.z.z, t.origin.x, t.origin.y, t.origin.z]
		bones["blade"] = [fig._hand.x, fig._hand.y, fig._hand.z, fig._dir.x, fig._dir.y, fig._dir.z]
		out[pose] = bones
	var file := FileAccess.open(OS.get_cmdline_user_args()[0], FileAccess.WRITE)
	file.store_string(JSON.stringify(out, " "))
	quit()
