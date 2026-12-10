class_name BalloonModel
extends Node3D
## Pallone di sicurezza condiviso (giocatore e NPC): involucro arancione avvolto da una rete,
## anello d'ottone alla bocca, TIE_LINE_COUNT tiranti fino all'imbragatura e un tubo di
## gonfiaggio dallo zaino alla bocca.
##
## Il nodo vive nel suo riferimento verticale (+Y in alto, origine all'aggancio sopra il pilota):
## chi lo usa ne imposta la trasformazione, il gonfiaggio (0..1) e, a ogni frame, i punti
## d'imbragatura e dello zaino nel riferimento locale del pallone.
## Tre mesh in tutto (limite di oggetti in scena): involucro; rete + anello della bocca (una mesh
## condivisa, due superfici); sartiame (tiranti + tubo) ricostruito a ogni aggiornamento.

const ENVELOPE_RADIUS: float = 2.4
const ENVELOPE_HEIGHT: float = 3.4
## Centro dell'involucro a gonfiaggio pieno, sopra l'aggancio.
const ENVELOPE_CENTER_Y: float = 4.6
## Bocca: anello sotto il fondo dell'involucro, raggio a grandezza piena.
const MOUTH_GAP: float = 0.15
const RING_RADIUS: float = 0.45
## Quota della bocca all'inizio del gonfiaggio (il pallone sale mentre si gonfia).
const MOUTH_LOW_Y: float = 0.9
const MIN_ENVELOPE_SCALE: float = 0.08
## Prima parte del gonfiaggio: il tubo si allunga dallo zaino alla bocca.
const HOSE_PHASE: float = 0.15
const HOSE_SEGMENTS: int = 6
const HOSE_RADIUS: float = 0.06
const HOSE_SAG: float = 0.6
const TIE_LINE_COUNT: int = 6
const TIE_LINE_RADIUS: float = 0.022
## Rete: meridiani e paralleli appena fuori dall'involucro.
const NET_MERIDIANS: int = 12
const NET_PARALLELS_DEG: Array = [-50.0, -20.0, 10.0, 40.0, 65.0]
const NET_TOP_LAT_DEG: float = 82.0
const NET_BOTTOM_LAT_DEG: float = -72.0
const NET_OFFSET: float = 1.015
const NET_ROPE_RADIUS: float = 0.028
const NET_ARC_STEPS: int = 14
const NET_RING_STEPS: int = 36

const ENVELOPE_COLOR: Color = Color(1.0, 0.45, 0.12)
const ROPE_COLOR: Color = Color(0.2, 0.15, 0.1)
const BRASS_COLOR: Color = Color(0.78, 0.58, 0.26)
const HOSE_COLOR: Color = Color(0.72, 0.38, 0.2)

static var _net_mesh: ArrayMesh
static var _materials: Dictionary = {}

var envelope: MeshInstance3D
var net: MeshInstance3D
var rigging: MeshInstance3D
## Ultima geometria del sartiame (riferimento del pallone): [imbragatura, anello] per tirante e punti del tubo.
var tie_line_ends: Array = []
var hose_points: PackedVector3Array = PackedVector3Array()
var _imesh: ImmediateMesh
var inflation: float = 0.0
var _scale: float = MIN_ENVELOPE_SCALE
var _hose_k: float = 0.0
var _near: bool = true


func _init() -> void:
	name = "Balloon"
	visible = false
	var env_mesh := SphereMesh.new()
	env_mesh.radius = ENVELOPE_RADIUS
	env_mesh.height = ENVELOPE_HEIGHT
	envelope = _part("Envelope", env_mesh, _material("envelope"))
	net = _part("Net", _shared_net_mesh(), null)
	net.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_imesh = ImmediateMesh.new()
	rigging = _part("Rigging", _imesh, null)
	rigging.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	set_inflation(0.0)


## Gonfiaggio 0..1: prima il tubo raggiunge la bocca, poi l'involucro cresce dentro la rete
## partendo dalla bocca mentre il pallone sale fino alla quota piena.
func set_inflation(k: float) -> void:
	inflation = clampf(k, 0.0, 1.0) if is_finite(k) else 0.0
	visible = inflation > 0.001
	_hose_k = clampf(inflation / HOSE_PHASE, 0.0, 1.0)
	var g := smoothstep(HOSE_PHASE, 1.0, inflation)
	_scale = lerpf(MIN_ENVELOPE_SCALE, 1.0, g)
	var full_mouth := ENVELOPE_CENTER_Y - (ENVELOPE_HEIGHT * 0.5 + MOUTH_GAP)
	var mouth_y := lerpf(MOUTH_LOW_Y, full_mouth, g)
	var center := Vector3(0.0, mouth_y + (ENVELOPE_HEIGHT * 0.5 + MOUTH_GAP) * _scale, 0.0)
	var s := Basis.from_scale(Vector3.ONE * _scale)
	envelope.transform = Transform3D(s, center)
	net.transform = Transform3D(s, center)


## Centro della bocca (anello) nel riferimento del pallone.
func mouth_center() -> Vector3:
	return envelope.position + Vector3(0.0, -(ENVELOPE_HEIGHT * 0.5 + MOUTH_GAP) * _scale, 0.0)


## Punto d'aggancio dell'i-esimo tirante sull'anello della bocca.
func ring_point(i: int) -> Vector3:
	var a := TAU * float(i) / float(TIE_LINE_COUNT)
	return mouth_center() + Vector3(cos(a), 0.0, sin(a)) * RING_RADIUS * _scale


## Vicino: tutto. Lontano: solo involucro e tiranti (il tubo sparisce al prossimo update_rig).
func set_detail(near: bool) -> void:
	_near = near
	net.visible = near


## Tiranti dall'imbragatura all'anello, tubo dallo zaino alla bocca (punti nel riferimento locale).
func update_rig(harness_local: Vector3, backpack_local: Vector3) -> void:
	var harness := harness_local if harness_local.is_finite() else Vector3.ZERO
	var pack := backpack_local if backpack_local.is_finite() else harness
	tie_line_ends.clear()
	for i in range(TIE_LINE_COUNT):
		tie_line_ends.append([harness, ring_point(i)])
	var mouth := mouth_center()
	var tip := pack.lerp(mouth, _hose_k)
	var ctrl := (pack + tip) * 0.5 + Vector3(0.0, -HOSE_SAG * _hose_k, 0.0)
	hose_points = PackedVector3Array([pack])
	for i in range(HOSE_SEGMENTS):
		var t := float(i + 1) / float(HOSE_SEGMENTS)
		hose_points.append(pack.lerp(ctrl, t).lerp(ctrl.lerp(tip, t), t))
	_imesh.clear_surfaces()
	_imesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES, _material("rope"))
	for seg: Array in tie_line_ends:
		_imm_tube(_imesh, [seg[0], seg[1]], TIE_LINE_RADIUS, 4)
	_imesh.surface_end()
	# Tubo a lunghezza zero (pallone chiuso): nessuna superficie, ImmediateMesh non le accetta vuote.
	if _near and pack.distance_to(tip) > 1e-3:
		_imesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES, _material("hose"))
		_imm_tube(_imesh, hose_points, HOSE_RADIUS, 6)
		_imesh.surface_end()


## Tubo a sezione poligonale lungo una polilinea, con normali, dentro una superficie aperta.
static func _imm_tube(im: ImmediateMesh, pts: Array, radius: float, sides: int) -> void:
	for i in range(pts.size() - 1):
		var a: Vector3 = pts[i]
		var b: Vector3 = pts[i + 1]
		var d := b - a
		if d.length_squared() < 1e-8:
			continue
		d = d.normalized()
		var u := d.cross(Vector3.UP if absf(d.dot(Vector3.UP)) < 0.9 else Vector3.RIGHT).normalized()
		var v := d.cross(u).normalized()
		for k in range(sides):
			var a0 := TAU * float(k) / float(sides)
			var a1 := TAU * float(k + 1) / float(sides)
			var n0 := u * cos(a0) + v * sin(a0)
			var n1 := u * cos(a1) + v * sin(a1)
			for q: Array in [[a, n0], [b, n0], [b, n1], [a, n0], [b, n1], [a, n1]]:
				im.surface_set_normal(q[1])
				im.surface_add_vertex((q[0] as Vector3) + (q[1] as Vector3) * radius)


func _part(part_name: String, mesh: Mesh, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = part_name
	mi.mesh = mesh
	mi.material_override = mat
	add_child(mi)
	return mi


static func _material(kind: String) -> StandardMaterial3D:
	if _materials.has(kind):
		return _materials[kind]
	var m := StandardMaterial3D.new()
	match kind:
		"envelope":
			m.albedo_color = ENVELOPE_COLOR
			m.roughness = 0.45
			m.rim_enabled = true
			m.rim = 0.5
		"brass":
			m.albedo_color = BRASS_COLOR
			m.roughness = 0.35
			m.metallic = 0.8
		"hose":
			m.albedo_color = HOSE_COLOR
			m.roughness = 0.5
			m.metallic = 0.5
			m.cull_mode = BaseMaterial3D.CULL_DISABLED
		_:
			m.albedo_color = ROPE_COLOR
			m.roughness = 0.9
			m.cull_mode = BaseMaterial3D.CULL_DISABLED
	_materials[kind] = m
	return m


## Punto della rete sull'ellissoide (appena fuori dall'involucro), latitudine e longitudine in radianti.
static func _net_point(lat: float, lon: float) -> Vector3:
	return Vector3(ENVELOPE_RADIUS * cos(lat) * cos(lon), ENVELOPE_HEIGHT * 0.5 * sin(lat),
		ENVELOPE_RADIUS * cos(lat) * sin(lon)) * NET_OFFSET


## Rete condivisa: meridiani dalla calotta alla bocca (dove si chiudono sull'anello) e paralleli.
static func _shared_net_mesh() -> ArrayMesh:
	if _net_mesh != null:
		return _net_mesh
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var top := deg_to_rad(NET_TOP_LAT_DEG)
	var bottom := deg_to_rad(NET_BOTTOM_LAT_DEG)
	var mouth_y := -(ENVELOPE_HEIGHT * 0.5 + MOUTH_GAP)
	for m in range(NET_MERIDIANS):
		var lon := TAU * float(m) / float(NET_MERIDIANS)
		var pts: Array[Vector3] = []
		for s in range(NET_ARC_STEPS + 1):
			pts.append(_net_point(lerpf(top, bottom, float(s) / float(NET_ARC_STEPS)), lon))
		pts.append(Vector3(cos(lon) * RING_RADIUS, mouth_y, sin(lon) * RING_RADIUS))
		_add_rope(st, pts)
	for deg: float in NET_PARALLELS_DEG + [NET_TOP_LAT_DEG]:
		var pts: Array[Vector3] = []
		for s in range(NET_RING_STEPS + 1):
			pts.append(_net_point(deg_to_rad(deg), TAU * float(s) / float(NET_RING_STEPS)))
		_add_rope(st, pts)
	st.generate_normals()
	_net_mesh = st.commit()
	_net_mesh.surface_set_material(0, _material("rope"))
	# Anello d'ottone della bocca: seconda superficie, nello stesso riferimento della rete.
	var torus := TorusMesh.new()
	torus.inner_radius = RING_RADIUS - 0.05
	torus.outer_radius = RING_RADIUS + 0.05
	torus.rings = 24
	torus.ring_segments = 8
	var arrays := torus.get_mesh_arrays()
	var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	for i in range(verts.size()):
		verts[i] += Vector3(0.0, mouth_y, 0.0)
	arrays[Mesh.ARRAY_VERTEX] = verts
	_net_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	_net_mesh.surface_set_material(1, _material("brass"))
	return _net_mesh


## Corda a sezione quadrata lungo una polilinea.
static func _add_rope(st: SurfaceTool, pts: Array[Vector3]) -> void:
	for i in range(pts.size() - 1):
		var a := pts[i]
		var b := pts[i + 1]
		var d := (b - a).normalized()
		var u := d.cross(Vector3.UP if absf(d.dot(Vector3.UP)) < 0.9 else Vector3.RIGHT).normalized() * NET_ROPE_RADIUS
		var v := d.cross(u).normalized() * NET_ROPE_RADIUS
		var ring_a: Array[Vector3] = [a + u, a + v, a - u, a - v]
		var ring_b: Array[Vector3] = [b + u, b + v, b - u, b - v]
		for k in range(4):
			var k2 := (k + 1) % 4
			st.add_vertex(ring_a[k])
			st.add_vertex(ring_b[k])
			st.add_vertex(ring_b[k2])
			st.add_vertex(ring_a[k])
			st.add_vertex(ring_b[k2])
			st.add_vertex(ring_a[k2])
