class_name AviatorNpc
extends StaticBody3D

## Aviatore NPC: corpo statico spostato ogni frame da AviatorTraffic (come gli organismi), con il rig di AviatorModel.
## Per il pilota e' un ostacolo duro in moto (get_drift_velocity): l'urto segue le regole
## degli scafi. Non e' attraccabile (niente get_dock_position).

const AviatorModelScript := preload("res://src/aviator_model.gd")
const AviatorTrafficScript := preload("res://src/aviator_traffic.gd")
const PlayerControllerScript := preload("res://src/player_controller.gd")
const PilotAnimatorScript := preload("res://src/pilot_animator.gd")

const BODY_RADIUS: float = 1.2
## Barcollamento: rollio/beccheggio oscillanti proporzionali al tempo residuo.
const STAGGER_WOBBLE_RAD: float = 0.5
const STAGGER_WOBBLE_HZ: float = 2.2
const WING_FLEX_RAD: float = 0.04

var display_name: String = "aviator"
var model_kind: String = ""
var record: Dictionary = {}
var stagger_s: float = 0.0
## Spinta dell'ultimo urto, consumata da AviatorTraffic nello spostamento di schivata.
var pending_kick: Vector3 = Vector3.ZERO

var _vel: Vector3 = Vector3.ZERO
var _body_shape: CollisionShape3D
var _wing_shape: CollisionShape3D
var _rig: Node3D
var _helmet: Node3D
var _wings: Array = []
var _phase: float = 0.0


func setup(rec: Dictionary) -> void:
	record = rec
	var kind := str(rec.get("kind", AviatorModelScript.KIND_STEAMPUNK))
	var visual := Node3D.new()
	visual.name = "Visual"
	add_child(visual)
	_rig = Node3D.new()
	_rig.name = "BodyRig"
	visual.add_child(_rig)
	var model := AviatorModelScript.new(kind, AviatorModelScript.palette_for(kind, int(rec.get("palette_index", 0))))
	model.build(_rig)
	model_kind = kind
	_helmet = model._helmet_root
	_wings = [model.wing_left, model.wing_right]
	# L'NPC non articola gli arti: il rig si fonde in 4 mesh (corpo, casco, due ali),
	# una superficie per materiale. Restano i pivot per la posa in volo e in sosta.
	for wing in _wings:
		_merge_group(wing as Node3D, [])
	_merge_group(_helmet, [])
	_merge_group(_rig, [_helmet] + _wings)
	_phase = float(int(rec.get("index", 0))) * 1.7
	_build_collision()
	set_collision_active(false)


## Fonde tutte le MeshInstance3D sotto root (esclusi i sottoalberi in skip) in un'unica mesh
## "MergedParts" figlia di root, con una superficie per materiale.
func _merge_group(root: Node3D, skip: Array) -> void:
	if root == null:
		return
	var by_mat: Dictionary = {}
	var members: Array = []
	var stack: Array = [[root, Transform3D.IDENTITY]]
	while not stack.is_empty():
		var item: Array = stack.pop_back()
		var node: Node3D = item[0]
		var xf: Transform3D = item[1]
		for child in node.get_children():
			var c3 := child as Node3D
			if c3 == null or child in skip:
				continue
			var cxf := xf * c3.transform
			var mi := child as MeshInstance3D
			if mi != null and mi.mesh != null and mi.material_override != null:
				members.append(mi)
				if not by_mat.has(mi.material_override):
					by_mat[mi.material_override] = []
				(by_mat[mi.material_override] as Array).append([mi, cxf])
			stack.append([c3, cxf])
	if members.is_empty():
		return
	var merged := ArrayMesh.new()
	for mat: Material in by_mat.keys():
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for pair: Array in by_mat[mat]:
			var mi: MeshInstance3D = pair[0]
			for surf in range(mi.mesh.get_surface_count()):
				st.append_from(mi.mesh, surf, pair[1])
		st.commit(merged)
		merged.surface_set_material(merged.get_surface_count() - 1, mat)
	var node_out := MeshInstance3D.new()
	node_out.name = "MergedParts"
	node_out.mesh = merged
	root.add_child(node_out)
	for mi: MeshInstance3D in members:
		mi.get_parent().remove_child(mi)
		mi.free()


func _build_collision() -> void:
	_body_shape = CollisionShape3D.new()
	var sphere := SphereShape3D.new()
	sphere.radius = BODY_RADIUS
	_body_shape.shape = sphere
	add_child(_body_shape)
	_wing_shape = CollisionShape3D.new()
	_wing_shape.name = "WingCollider"
	var capsule := CapsuleShape3D.new()
	capsule.radius = PlayerControllerScript.WING_COLLIDER_RADIUS
	capsule.height = PlayerControllerScript.WING_COLLIDER_HEIGHT
	_wing_shape.shape = capsule
	_wing_shape.position = PlayerControllerScript.WING_COLLIDER_POS
	_wing_shape.rotation = Vector3(0.0, 0.0, PI * 0.5)
	add_child(_wing_shape)


func is_aviator() -> bool:
	return true


func get_drift_velocity() -> Vector3:
	return _vel


func notify_struck(player_vel: Vector3) -> void:
	stagger_s = AviatorTrafficScript.STAGGER_S
	pending_kick = AviatorTrafficScript.stagger_kick(player_vel, _vel)


## Fuori dal PhysicsServer (layer 0, shape disattivate) quando inattivo.
func set_collision_active(on: bool) -> void:
	collision_layer = 1 if on else 0
	for sh in [_body_shape, _wing_shape]:
		if sh != null:
			(sh as CollisionShape3D).disabled = not on


## Posa dell'NPC: in volo prono lungo vel con rollio bank (+ barcollamento); in sosta in
## piedi sul pad, rivolto verso face.
func apply_state(pos: Vector3, vel: Vector3, bank: float, dt: float, resting: bool, face: Vector3) -> void:
	_vel = vel if vel.is_finite() else Vector3.ZERO
	var step := dt if (not is_nan(dt) and not is_inf(dt)) else 0.0
	stagger_s = maxf(stagger_s - step, 0.0)
	_phase += step
	if pos.is_finite():
		position = pos
	var dir := _vel
	if resting or dir.length() < 0.5:
		dir = Vector3(face.x, 0.0, face.z)
	if not dir.is_finite() or dir.length_squared() < 0.0001:
		dir = Vector3.FORWARD
	dir = dir.normalized()
	var up := Vector3.UP if absf(dir.y) < 0.98 else Vector3.BACK
	var b := Basis.looking_at(dir, up)
	var roll := 0.0 if resting else clampf(bank if not is_nan(bank) else 0.0, -1.2, 1.2)
	var pitch_wobble := 0.0
	if stagger_s > 0.0:
		var k := stagger_s / AviatorTrafficScript.STAGGER_S
		roll += sin(_phase * TAU * STAGGER_WOBBLE_HZ) * STAGGER_WOBBLE_RAD * k
		pitch_wobble = cos(_phase * TAU * STAGGER_WOBBLE_HZ * 0.7) * STAGGER_WOBBLE_RAD * 0.6 * k
	basis = b * Basis(Vector3.FORWARD, roll) * Basis(Vector3.RIGHT, pitch_wobble)
	_pose_rig(resting)


func _pose_rig(resting: bool) -> void:
	if _rig == null:
		return
	if resting:
		# In piedi sul pad come il pilota attraccato: busto verticale, casco contro-ruotato, ali raccolte.
		_rig.rotation = Vector3(PI * 0.5, 0.0, 0.0)
		_rig.position = Vector3(0.0, PilotAnimatorScript.STANDING_BODY_Y, 0.0)
		if _helmet != null:
			_helmet.rotation = Vector3(-PI * 0.5, 0.0, 0.0)
	else:
		_rig.rotation = Vector3.ZERO
		_rig.position = Vector3.ZERO
		if _helmet != null:
			_helmet.rotation = Vector3.ZERO
	for wing in _wings:
		if wing == null:
			continue
		var w := wing as Node3D
		var side: float = w.get_meta("side", 1.0)
		if resting:
			w.rotation = Vector3(0.0, -side * 1.2, side * 1.1)
		else:
			w.rotation = Vector3(0.0, 0.0, side * (0.06 + sin(_phase * 1.3) * WING_FLEX_RAD))
