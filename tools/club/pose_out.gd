extends SceneTree

## Step 1 of 3 to make the fencer's body: writes down where every part of the simple figure is in one quiet pose.
## godot --headless --path . --script res://tools/club/pose_out.gd -- <file.json> [stand]
## With "stand": the pose for the second suit, upright and with the other hand on the hip.

const Bout := preload("res://scenes/fencing/fencing_bout.gd")
const Figure := preload("res://scenes/fencing/fencing_figure.gd")


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var fig: Node3D = Figure.new()
	fig.rest_only = true
	fig.stand = 1.0 if "stand" in OS.get_cmdline_user_args() else 0.0
	root.add_child(fig)
	await process_frame
	var b := Bout.new(1)
	if fig.stand == 0.0:
		b.a.ext = 0.55
		b.a.disp = 0.17
		b.a.foot = Bout.Foot.RECOVER
	for i: int in 400:
		fig._time = 0.0
		fig.show_fencer(b.a, 1.0 / 60.0, false, fig.to_global(Vector3(2.4, 1.15, 0.1)), false)
	var out: Dictionary = {}
	for id: StringName in fig._parts:
		var t: Transform3D = fig._parts[id].transform
		out[id] = [t.basis.x.x, t.basis.x.y, t.basis.x.z, t.basis.y.x, t.basis.y.y, t.basis.y.z, t.basis.z.x, t.basis.z.y, t.basis.z.z, t.origin.x, t.origin.y, t.origin.z]
	var file := FileAccess.open(OS.get_cmdline_user_args()[0], FileAccess.WRITE)
	file.store_string(JSON.stringify(out, " "))
	print("parts: ", out.keys())
	quit()
