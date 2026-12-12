extends SceneTree
## Strumento di sviluppo: immagini del modello AviatorModel (steampunk e hitech) in varie pose.
##   godot --path godot_project --script res://tools/render_aviator.gd -- <cartella_uscita>
## Serve un display (non --headless). Scrive <kind>_<posa>_<vista>.png.

const AviatorModelScript := preload("res://src/aviator_model.gd")
const PilotAnimatorScript := preload("res://src/pilot_animator.gd")
const PlayerControllerScript := preload("res://src/player_controller.gd")
const IMAGE_SIZE: Vector2i = Vector2i(960, 720)

## [nome posa, stato PilotAnimator, piega ali, chiusura in picchiata]
const POSES: Array = [
	["standing", PilotAnimatorScript.Pose.STANDING, 1.0, 0.0],
	["glide", PilotAnimatorScript.Pose.FLYING, 0.0, 0.0],
	["folded", PilotAnimatorScript.Pose.FLYING, 1.0, 0.0],
	["dive", PilotAnimatorScript.Pose.FLYING, 0.0, 1.0],
]
## [nome vista, direzione da cui guarda la camera (verso il bersaglio), distanza, rialzo del bersaglio]
const VIEWS: Array = [
	["threequarter", Vector3(-0.8, -0.55, 0.9), 9.0, 0.0],
	["side", Vector3(-1.0, 0.0, 0.0), 8.0, 0.0],
	["top", Vector3(0.0, -1.0, 0.001), 11.0, 0.0],
	["front", Vector3(0.0, -0.15, 1.0), 8.0, 0.0],
	["close", Vector3(-0.55, -0.2, 0.8), 3.6, 0.0],
	["closeback", Vector3(0.6, -0.35, -0.75), 3.6, 0.0],
]


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var out_dir := args[0] if args.size() > 0 else "user://aviator_renders"
	DirAccess.make_dir_recursive_absolute(out_dir)
	root.size = IMAGE_SIZE
	DisplayServer.window_set_size(IMAGE_SIZE)
	_setup_world()
	var cam := Camera3D.new()
	cam.fov = 40.0
	root.add_child(cam)
	cam.make_current()
	for kind in [AviatorModelScript.KIND_STEAMPUNK, AviatorModelScript.KIND_HITECH]:
		var palette: Dictionary = AviatorModelScript.PLAYER_PALETTE if kind == AviatorModelScript.KIND_STEAMPUNK \
			else AviatorModelScript.palette_for(kind, 0)
		for pose_def: Array in POSES:
			var holder := Node3D.new()
			root.add_child(holder)
			var rig := Node3D.new()
			rig.name = "BodyRig"
			holder.add_child(rig)
			var model = AviatorModelScript.new(kind, palette)
			model.build(rig)
			_pose(model, rig, pose_def)
			var target := Vector3(0.0, 0.4 if pose_def[1] == PilotAnimatorScript.Pose.STANDING else 0.0, 0.3)
			for view: Array in VIEWS:
				var dir := (view[1] as Vector3).normalized()
				var aim := target + Vector3(0.0, float(view[3]), 0.0)
				if str(view[0]).begins_with("close"):
					aim = Vector3(0.0, 1.3, 0.0) if pose_def[1] == PilotAnimatorScript.Pose.STANDING else Vector3(0.0, 0.0, -0.3)
				cam.look_at_from_position(aim - dir * float(view[2]), aim, Vector3.UP if absf(dir.y) < 0.99 else Vector3.FORWARD)
				await process_frame
				await process_frame
				var path := "%s/%s_%s_%s.png" % [out_dir, kind, pose_def[0], view[0]]
				root.get_texture().get_image().save_png(path)
				print("scritto ", path)
			holder.queue_free()
			await process_frame
	quit()


func _setup_world() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.86, 0.78, 0.6)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.75, 0.7, 0.62)
	env.ambient_light_energy = 0.6
	var we := WorldEnvironment.new()
	we.environment = env
	root.add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(-0.9, 0.6, 0.0)
	sun.light_energy = 1.2
	root.add_child(sun)
	var ground := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(3.0, 3.0)
	ground.mesh = plane
	ground.position = Vector3(0.0, -1.4, 0.0)
	root.add_child(ground)


## Copia semplificata di PlayerController._apply_pose / _apply_wing_pose.
func _pose(model, rig: Node3D, pose_def: Array) -> void:
	var standing: bool = pose_def[1] == PilotAnimatorScript.Pose.STANDING
	var pose: Dictionary = PilotAnimatorScript.evaluate_pose(pose_def[1], 1.0, 0.0)
	var body_pitch := float(pose["body_pitch"])
	rig.rotation = Vector3(body_pitch, 0.0, 0.0)
	rig.position = Vector3(0.0, float(pose["body_y_offset"]), 0.0)
	(model._helmet_root as Node3D).rotation = Vector3(float(pose["helmet_pitch"]), 0.0, 0.0)
	var leg_bend := float(pose["leg_bend"])
	var foot_flex := float(pose.get("foot_flex", 0.0))
	for i in range(model._leg_pivots.size()):
		var hip := model._leg_pivots[i] as Node3D
		var side := signf(hip.position.x)
		hip.rotation = Vector3(leg_bend, side * float(pose["leg_spread"]), 0.0)
		(model._knee_pivots[i] as Node3D).rotation = Vector3(-2.0 * leg_bend, 0.0, 0.0)
		(model._ankle_pivots[i] as Node3D).rotation = Vector3(leg_bend + foot_flex, 0.0, 0.0)
	var fold: float = pose_def[2]
	var closure: float = pose_def[3]
	for wing: Node3D in [model.wing_left, model.wing_right]:
		var side: float = wing.get_meta("side", 1.0)
		var spans: Array = wing.get_meta("spans", [])
		var rots: Array = PlayerControllerScript.compute_wing_segment_rotations(side, fold, closure)
		var pos := Vector3.ZERO
		for i in range(mini(spans.size(), rots.size())):
			var seg := wing.get_node_or_null("WingSegment_%d" % i) as Node3D
			seg.position = pos
			seg.rotation = rots[i]
			pos += seg.basis * Vector3(side * float(spans[i]) * 0.95, 0.0, 0.0)
		var tip := wing.get_node_or_null("Primaries") as Node3D
		if tip != null:
			var last := rots.size() - 1
			var P := PlayerControllerScript
			var sy_delta := lerpf(lerpf(0.0, float(P.WING_DIVE_SWEEPS[last]) - float(P.WING_OPEN_SWEEPS[last]), closure),
				float(P.WING_FOLD_SWEEPS[last]) - float(P.WING_OPEN_SWEEPS[last]), fold)
			var last_rot: Vector3 = rots[last]
			tip.position = pos
			tip.rotation = Vector3(last_rot.x * 0.7, -side * sy_delta, last_rot.z * 0.7)
