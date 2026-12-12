class_name AviatorNpc
extends StaticBody3D

## Aviatore NPC: corpo statico spostato ogni frame da AviatorTraffic (come gli organismi), con il rig di AviatorModel.
## Per il pilota e' un ostacolo duro in moto (get_drift_velocity): l'urto segue le regole
## degli scafi. Non e' attraccabile (niente get_dock_position).

const AviatorModelScript := preload("res://src/aviator_model.gd")
const AviatorTrafficScript := preload("res://src/aviator_traffic.gd")
const PlayerControllerScript := preload("res://src/player_controller.gd")
const PilotAnimatorScript := preload("res://src/pilot_animator.gd")
const BalloonModelScript := preload("res://src/balloon_model.gd")

const BODY_RADIUS: float = 1.2
## Barcollamento: rollio/beccheggio oscillanti proporzionali al tempo residuo.
const STAGGER_WOBBLE_RAD: float = 0.5
const STAGGER_WOBBLE_HZ: float = 2.2
const WING_FLEX_RAD: float = 0.04
## Passaggio graduale tra posa di volo (prona) e posa in piedi sul pad, in ~0.6 s.
const POSE_BLEND_RATE: float = 1.0 / 0.6

var display_name: String = "aviator"
## Livello di dettaglio: vicino il rig articolato (Visual), lontano una sola mesh cotta
## (FarModel) con i colori nei vertici, materiali condivisi e senza ombre.
var is_near: bool = true
var far_mesh_flying: ArrayMesh
var far_mesh_standing: ArrayMesh
var _far: MeshInstance3D
var _visual: Node3D
## Materiali condivisi da tutti gli NPC lontani: opaco (colore dai vertici) ed emissivo.
static var _far_opaque: StandardMaterial3D
static var _far_glow: StandardMaterial3D
static var _far_glass: StandardMaterial3D
const FAR_GLOW_MIN_ENERGY: float = 0.5
const NPC_RADIAL_SEGMENTS: int = 12
## Motore: ugelli emissivi e scia leggera (nessuna luce), solo sul modello vicino.
## Flessione delle ali come il pilota: velocita' di riferimento e ritmo dell'onda.
const FLEX_SPEED_REF_MS: float = 30.0
var _engine_mat: StandardMaterial3D
var _plume: MeshInstance3D
var _flex_wave: float = 0.0
const NPC_RINGS: int = 6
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
## Caviglie del modello: in sosta il piede si piega e poggia la pianta sul pad.
var _ankles: Array = []
var _wings: Array = []
var _phase: float = 0.0
## Trasformate di volo (aperte) dei segmenti d'ala, ripristinate dopo la sosta.
var _wing_open: Dictionary = {}
var _wing_fold: Dictionary = {}
## Per ala: rotazioni di riferimento (posa aperta senza flessione) del pilota, costanti.
var _wing_base: Dictionary = {}
## Per ala: giunzione di ogni segmento nel riferimento del precedente (posa aperta).
var _wing_joints: Dictionary = {}
## Per ala: ultima posa flessa (Transform3D per segmento): punto di partenza delle transizioni.
var _wing_live: Dictionary = {}
var _posed_resting: int = -1
## 0 = posa di volo, 1 = in piedi con ali ripiegate.
var _stand_k: float = 0.0
## Pallone (BalloonModel): costruito al primo uso, figlio diretto dell'NPC (resta visibile anche
## col modello lontano, senza rete ne' tubo). Involucro a bassa risoluzione.
const BALLOON_ENVELOPE_SEGMENTS: int = 24
const BALLOON_ENVELOPE_RINGS: int = 12
var _balloon: BalloonModelScript
var _balloon_on: bool = false
var _balloon_k: float = 0.0


func setup(rec: Dictionary) -> void:
	record = rec
	var kind := str(rec.get("kind", AviatorModelScript.KIND_STEAMPUNK))
	var visual := Node3D.new()
	visual.name = "Visual"
	add_child(visual)
	_visual = visual
	_rig = Node3D.new()
	_rig.name = "BodyRig"
	visual.add_child(_rig)
	var model := AviatorModelScript.new(kind, AviatorModelScript.palette_for(kind, int(rec.get("palette_index", 0))))
	model.build(_rig)
	model_kind = kind
	# Niente luce motore negli NPC (spenta e inutile, ma costosa per il motore di rendering).
	if model._engine_light != null:
		model._engine_light.get_parent().remove_child(model._engine_light)
		model._engine_light.free()
		model._engine_light = null
	_helmet = model._helmet_root
	_ankles = model._ankle_pivots
	_wings = [model.wing_left, model.wing_right]
	_engine_mat = model._engine_material
	_reduce_segments(_rig)
	# L'NPC non articola gli arti: il rig si fonde in 4 mesh (corpo, casco, due ali),
	# una superficie per materiale. Restano i pivot per la posa in volo e in sosta.
	# Ali fuse per segmento: in sosta si ripiegano con la stessa posa del pilota.
	for wing in _wings:
		var segs: Array = []
		for child in (wing as Node3D).get_children():
			var seg := child as Node3D
			if seg == null:
				continue
			_merge_group(seg, [])
			segs.append([seg, seg.transform])
		_wing_open[wing] = segs
		_fold_wing(wing as Node3D)
		var folded: Array = []
		for pair: Array in segs:
			folded.append((pair[0] as Node3D).transform)
			(pair[0] as Node3D).transform = pair[1]
		_wing_fold[wing] = folded
		var joints: Array = [Vector3.ZERO]
		for n in range(1, segs.size()):
			joints.append(((segs[n - 1] as Array)[1] as Transform3D).affine_inverse() * ((segs[n] as Array)[1] as Transform3D).origin)
		_wing_joints[wing] = joints
		_wing_base[wing] = PlayerControllerScript.compute_wing_segment_rotations((wing as Node3D).get_meta("side", 1.0), 0.0, 0.0)
	_merge_group(_helmet, [])
	_merge_group(_rig, [_helmet] + _wings)
	_phase = float(int(rec.get("index", 0))) * 1.7
	# Modello lontano: due pose cotte (in volo e in piedi) dal rig appena fuso.
	_set_pose_k(0.0)
	far_mesh_flying = _bake_far()
	_set_pose_k(1.0)
	far_mesh_standing = _bake_far()
	_set_pose_k(0.0)
	_build_plume()
	_far = MeshInstance3D.new()
	_far.name = "FarModel"
	_far.mesh = far_mesh_flying
	_far.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_far.visible = false
	add_child(_far)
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


## Vicino (true): rig articolato con ombre. Lontano (false): mesh cotta unica.
func set_lod(near: bool) -> void:
	is_near = near
	if _visual != null:
		_visual.visible = near
	if _far != null:
		_far.visible = not near
	if _balloon != null:
		_balloon.set_detail(near)
	if near:
		_posed_resting = -1


## Modalita' pallone del pilota automatico: il pallone si gonfia (o sgonfia) nei passi successivi.
func set_balloon_active(on: bool) -> void:
	_balloon_on = on
	if on and _balloon == null:
		_balloon = BalloonModelScript.new()
		var env_mesh := _balloon.envelope.mesh as SphereMesh
		env_mesh.radial_segments = BALLOON_ENVELOPE_SEGMENTS
		env_mesh.rings = BALLOON_ENVELOPE_RINGS
		_balloon.set_detail(is_near)
		add_child(_balloon)


## Pallone verticale sopra l'NPC (come per il giocatore); tiranti e tubo ai punti del pilota.
func _pose_balloon(dt: float) -> void:
	if _balloon == null:
		return
	_balloon_k = move_toward(_balloon_k, 1.0 if _balloon_on else 0.0, dt * PlayerControllerScript.BALLOON_INFLATE_RATE)
	_balloon.set_inflation(_balloon_k)
	if not _balloon.visible:
		return
	var up := PlayerControllerScript.upright_balloon_basis(basis)
	var anchor := PlayerControllerScript.BALLOON_ANCHOR_LOCAL
	var inv := basis.inverse()
	_balloon.transform = Transform3D(inv * up, inv * anchor)
	var to_local := up.inverse()
	_balloon.update_rig(to_local * (basis * PlayerControllerScript.BALLOON_HARNESS_LOCAL - anchor),
		to_local * (basis * PlayerControllerScript.BALLOON_BACKPACK_LOCAL - anchor))


## Primitive a bassa risoluzione per gli NPC (le predefinite di Godot arrivano a 64 segmenti):
## lo stesso aspetto a distanza di gioco con una frazione dei vertici.
static func _reduce_segments(root: Node) -> void:
	for node in root.find_children("*", "MeshInstance3D", true, false):
		var mesh: Mesh = (node as MeshInstance3D).mesh
		if mesh is SphereMesh:
			(mesh as SphereMesh).radial_segments = mini((mesh as SphereMesh).radial_segments, NPC_RADIAL_SEGMENTS)
			(mesh as SphereMesh).rings = mini((mesh as SphereMesh).rings, NPC_RINGS)
		elif mesh is CapsuleMesh:
			(mesh as CapsuleMesh).radial_segments = mini((mesh as CapsuleMesh).radial_segments, NPC_RADIAL_SEGMENTS)
			(mesh as CapsuleMesh).rings = mini((mesh as CapsuleMesh).rings, 2)
		elif mesh is CylinderMesh:
			(mesh as CylinderMesh).radial_segments = mini((mesh as CylinderMesh).radial_segments, NPC_RADIAL_SEGMENTS)
			(mesh as CylinderMesh).rings = 0
		elif mesh is TorusMesh:
			(mesh as TorusMesh).rings = mini((mesh as TorusMesh).rings, NPC_RADIAL_SEGMENTS)
			(mesh as TorusMesh).ring_segments = mini((mesh as TorusMesh).ring_segments, 6)


static func _shared_far_materials() -> void:
	if _far_opaque == null:
		_far_opaque = StandardMaterial3D.new()
		_far_opaque.vertex_color_use_as_albedo = true
		_far_opaque.roughness = 0.6
		_far_opaque.metallic = 0.2
	if _far_glow == null:
		_far_glow = StandardMaterial3D.new()
		_far_glow.vertex_color_use_as_albedo = true
		_far_glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	if _far_glass == null:
		_far_glass = StandardMaterial3D.new()
		_far_glass.vertex_color_use_as_albedo = true
		_far_glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_far_glass.roughness = 0.2


## Cuoce tutto il rig visibile (in coordinate di Visual) in una mesh a <= 3 superfici:
## colore del materiale nei vertici; le parti luminose in una superficie non ombreggiata,
## quelle trasparenti (alfa nei vertici) in una superficie trasparente. La scia resta fuori.
func _bake_far() -> ArrayMesh:
	_shared_far_materials()
	var parts := {"opaque": [PackedVector3Array(), PackedVector3Array(), PackedColorArray(), PackedInt32Array()],
		"glow": [PackedVector3Array(), PackedVector3Array(), PackedColorArray(), PackedInt32Array()],
		"glass": [PackedVector3Array(), PackedVector3Array(), PackedColorArray(), PackedInt32Array()]}
	var stack: Array = [[_visual, Transform3D.IDENTITY]]
	while not stack.is_empty():
		var item: Array = stack.pop_back()
		var node: Node3D = item[0]
		for child in node.get_children():
			var c3 := child as Node3D
			if c3 == null or c3 == _plume:
				continue
			var xf: Transform3D = (item[1] as Transform3D) * c3.transform
			stack.append([c3, xf])
			var mi := child as MeshInstance3D
			if mi == null or mi.mesh == null:
				continue
			for surf in range(mi.mesh.get_surface_count()):
				var mat := mi.mesh.surface_get_material(surf) as StandardMaterial3D
				if mat == null:
					mat = mi.material_override as StandardMaterial3D
				var glow := mat != null and mat.emission_enabled and mat.emission_energy_multiplier >= FAR_GLOW_MIN_ENERGY
				var glass := mat != null and (mat.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED or mat.albedo_color.a < 0.999)
				var col: Color = Color(0.5, 0.5, 0.5) if mat == null else (mat.emission if glow else mat.albedo_color)
				if glass:
					col.a = mat.albedo_color.a
				else:
					col.a = 1.0
				var key := "glass" if glass else ("glow" if glow else "opaque")
				_append_surface(parts[key], mi.mesh.surface_get_arrays(surf), xf, col)
	var out := ArrayMesh.new()
	for key in ["opaque", "glow", "glass"]:
		var p: Array = parts[key]
		if (p[0] as PackedVector3Array).is_empty():
			continue
		var arrays: Array = []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = p[0]
		arrays[Mesh.ARRAY_NORMAL] = p[1]
		arrays[Mesh.ARRAY_COLOR] = p[2]
		arrays[Mesh.ARRAY_INDEX] = p[3]
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		var far_mat: StandardMaterial3D = _far_opaque
		if key == "glow":
			far_mat = _far_glow
		elif key == "glass":
			far_mat = _far_glass
		out.surface_set_material(out.get_surface_count() - 1, far_mat)
	return out


## Aggiunge una superficie (vertici condivisi, indici conservati), trasformata e colorata.
static func _append_surface(dst: Array, arrays: Array, xf: Transform3D, col: Color) -> void:
	var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: Variant = arrays[Mesh.ARRAY_NORMAL]
	var has_n := normals is PackedVector3Array and (normals as PackedVector3Array).size() == verts.size()
	var idx: Variant = arrays[Mesh.ARRAY_INDEX]
	var out_v: PackedVector3Array = dst[0]
	var out_n: PackedVector3Array = dst[1]
	var out_c: PackedColorArray = dst[2]
	var out_i: PackedInt32Array = dst[3]
	var base := out_v.size()
	var nb := xf.basis.inverse().transposed()
	for k in range(verts.size()):
		out_v.append(xf * verts[k])
		out_n.append((nb * (normals as PackedVector3Array)[k]).normalized() if has_n else Vector3.UP)
		out_c.append(col)
	if idx is PackedInt32Array and (idx as PackedInt32Array).size() > 0:
		for k in (idx as PackedInt32Array):
			out_i.append(base + k)
	else:
		for k in range(verts.size()):
			out_i.append(base + k)
	dst[0] = out_v
	dst[1] = out_n
	dst[2] = out_c
	dst[3] = out_i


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
## Scia del motore (la stessa del pilota), creata dopo la cottura del modello lontano.
func _build_plume() -> void:
	_plume = AviatorModelScript.build_plume(_rig.find_child("PlumeOrigin", true, false) as Node3D)


func _update_engine(thrust: float) -> void:
	AviatorModelScript.apply_engine_thrust(thrust, _engine_mat, _plume)


## Flessione segmento per segmento: alla posa aperta del modello si somma la variazione
## che velocita' e onda producono nella formula del pilota (freccia del modello conservata).
func _flex_wings(speed: float, dt: float) -> void:
	var sk := clampf(speed / FLEX_SPEED_REF_MS, 0.0, 1.0)
	_flex_wave = fmod(_flex_wave + dt * (2.5 + 4.0 * sk), TAU * 64.0)
	for wing in _wings:
		if wing == null:
			continue
		var side: float = (wing as Node3D).get_meta("side", 1.0)
		var base: Array = _wing_base.get(wing, [])
		var joints: Array = _wing_joints.get(wing, [])
		var open: Array = _wing_open.get(wing, [])
		if base.is_empty() or joints.size() != open.size():
			continue
		var live := PlayerControllerScript.compute_wing_segment_rotations(side, 0.0, 0.0, sk, _flex_wave)
		# Catena come il pilota: ogni segmento parte dalla giunzione del precedente (niente fessure).
		var out: Array = []
		var prev := Transform3D.IDENTITY
		for n in range(open.size()):
			var seg := (open[n] as Array)[0] as Node3D
			var xo: Transform3D = (open[n] as Array)[1]
			var m := mini(n, base.size() - 1)
			var origin: Vector3 = xo.origin if n == 0 else prev * (joints[n] as Vector3)
			var xf := Transform3D(Basis.from_euler(xo.basis.get_euler() + (live[m] - (base[m] as Vector3))), origin)
			seg.transform = xf
			out.append(xf)
			prev = xf
		_wing_live[wing] = out


func apply_state(pos: Vector3, vel: Vector3, bank: float, dt: float, resting: bool, face: Vector3, thrust: float = 0.0) -> void:
	var dir := vel if vel.is_finite() else Vector3.ZERO
	if resting or dir.length() < 0.5:
		dir = Vector3(face.x, 0.0, face.z)
	if not dir.is_finite() or dir.length_squared() < 0.0001:
		dir = Vector3.FORWARD
	dir = dir.normalized()
	var up := Vector3.UP if absf(dir.y) < 0.98 else Vector3.BACK
	var roll := 0.0 if resting else clampf(bank if not is_nan(bank) else 0.0, -1.2, 1.2)
	apply_flight(pos, vel, Basis.looking_at(dir, up) * Basis(Vector3.FORWARD, roll), dt, resting, face, thrust)


## Stato simulato dal pilota NPC: assetto reale (attitude) e spinta reale. In sosta l'NPC sta
## in piedi rivolto verso face; il barcollamento dopo un urto si somma all'assetto.
func apply_flight(pos: Vector3, vel: Vector3, attitude: Basis, dt: float, resting: bool, face: Vector3, thrust: float) -> void:
	_vel = vel if vel.is_finite() else Vector3.ZERO
	var step := dt if (not is_nan(dt) and not is_inf(dt)) else 0.0
	stagger_s = maxf(stagger_s - step, 0.0)
	_phase += step
	if pos.is_finite():
		position = pos
	var b := attitude
	if resting or not (b.x.is_finite() and b.y.is_finite() and b.z.is_finite()) or absf(b.determinant()) < 0.0001:
		var f := Vector3(face.x, 0.0, face.z)
		if not f.is_finite() or f.length_squared() < 0.0001:
			f = Vector3.FORWARD
		b = Basis.looking_at(f.normalized(), Vector3.UP)
	b = b.orthonormalized()
	var roll := 0.0
	var pitch_wobble := 0.0
	if stagger_s > 0.0:
		var k := stagger_s / AviatorTrafficScript.STAGGER_S
		roll = sin(_phase * TAU * STAGGER_WOBBLE_HZ) * STAGGER_WOBBLE_RAD * k
		pitch_wobble = cos(_phase * TAU * STAGGER_WOBBLE_HZ * 0.7) * STAGGER_WOBBLE_RAD * 0.6 * k
	basis = b * Basis(Vector3.FORWARD, roll) * Basis(Vector3.RIGHT, pitch_wobble)
	_pose_rig(resting, step)
	_pose_balloon(step)
	if is_near:
		_update_engine(0.0 if resting else (thrust if is_finite(thrust) else 0.0))
		if not resting and _stand_k <= 0.0:
			_flex_wings(_vel.length(), step)


func _pose_rig(resting: bool, dt: float) -> void:
	if _rig == null:
		return
	if not is_near:
		# Lontano: solo la scelta della posa cotta.
		if _far != null:
			_far.mesh = far_mesh_standing if resting else far_mesh_flying
		_posed_resting = -1
		return
	var target := 1.0 if resting else 0.0
	var prev_k := _stand_k
	if _posed_resting < 0:
		_stand_k = target
	else:
		_stand_k = move_toward(_stand_k, target, dt * POSE_BLEND_RATE)
	var changed := _posed_resting < 0 or not is_equal_approx(prev_k, _stand_k)
	_posed_resting = 1 if resting else 0
	if changed:
		_set_pose_k(_stand_k)
	for wing in _wings:
		if wing == null:
			continue
		var w := wing as Node3D
		var side: float = w.get_meta("side", 1.0)
		w.rotation = Vector3(0.0, 0.0, side * (0.06 + sin(_phase * 1.3) * WING_FLEX_RAD) * (1.0 - _stand_k))


## Posa intermedia tra volo (k=0, prono, ali aperte) e sosta (k=1, in piedi, ali ripiegate).
func _set_pose_k(k: float) -> void:
	# In piedi sul pad come il pilota attraccato: busto verticale, casco contro-ruotato.
	_rig.rotation = Vector3(PI * 0.5 * k, 0.0, 0.0)
	_rig.position = Vector3(0.0, PilotAnimatorScript.STANDING_BODY_Y * k, 0.0)
	if _helmet != null:
		_helmet.rotation = Vector3(-PI * 0.5 * k, 0.0, 0.0)
	for ankle in _ankles:
		(ankle as Node3D).rotation = Vector3(PilotAnimatorScript.STANDING_FOOT_FLEX * k, 0.0, 0.0)
	for wing in _wings:
		if wing == null:
			continue
		var open: Array = _wing_open.get(wing, [])
		var fold: Array = _wing_fold.get(wing, [])
		var live: Array = _wing_live.get(wing, [])
		for n in range(mini(open.size(), fold.size())):
			var seg := (open[n] as Array)[0] as Node3D
			# Dalla posa flessa corrente (se c'e'), cosi' l'inizio dell'atterraggio non scatta.
			var xo: Transform3D = live[n] if n < live.size() else (open[n] as Array)[1]
			var xf: Transform3D = fold[n]
			seg.transform = xo if k <= 0.0 else (xf if k >= 1.0 else xo.interpolate_with(xf, k))
		if k >= 1.0:
			(wing as Node3D).rotation = Vector3.ZERO


## Piega anatomica delle ali (come il pilota col pallone o sul pad).
func _fold_wing(wing: Node3D) -> void:
	var side: float = wing.get_meta("side", 1.0)
	var spans: Array = wing.get_meta("spans", [])
	var rots := PlayerControllerScript.compute_wing_segment_rotations(side, 1.0, 0.0)
	var pos := Vector3.ZERO
	for i in range(mini(spans.size(), rots.size())):
		var seg := wing.get_node_or_null("WingSegment_%d" % i) as Node3D
		if seg == null:
			continue
		seg.position = pos
		seg.rotation = rots[i]
		pos += seg.basis * Vector3(side * float(spans[i]) * 0.95, 0.0, 0.0)
	var tip := wing.get_node_or_null("Primaries") as Node3D
	if tip != null and not rots.is_empty():
		var last := rots.size() - 1
		var last_rot: Vector3 = rots[last]
		var sweep_delta := float(PlayerControllerScript.WING_FOLD_SWEEPS[last]) - float(PlayerControllerScript.WING_OPEN_SWEEPS[last])
		tip.position = pos
		tip.rotation = Vector3(last_rot.x * 0.7, -side * sweep_delta, last_rot.z * 0.7)
