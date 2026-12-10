class_name BalloonModel
extends Node3D
## Pallone di sicurezza condiviso (giocatore e NPC): involucro arancione avvolto da una rete,
## anello d'ottone alla bocca, TIE_LINE_COUNT tiranti fino all'imbragatura e un tubo di
## gonfiaggio dallo zaino alla bocca.
##
## Il nodo vive nel suo riferimento verticale (+Y in alto, origine all'aggancio sopra il pilota):
## chi lo usa ne imposta la trasformazione, il gonfiaggio (0..1) e, a ogni frame, i punti
## d'imbragatura e dello zaino nel riferimento locale del pallone. Tiranti e tubo sono cilindri
## d'altezza 1 orientati e allungati tra i loro estremi (asse Y locale).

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
const HOSE_RADIUS: float = 0.045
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
const HOSE_COLOR: Color = Color(0.32, 0.2, 0.13)

static var _net_mesh: ArrayMesh
static var _materials: Dictionary = {}

var envelope: MeshInstance3D
var net: MeshInstance3D
var ring: MeshInstance3D
var tie_lines: Array = []
var hose_segments: Array = []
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
	net = _part("Net", _shared_net_mesh(), _material("rope"))
	net.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var torus := TorusMesh.new()
	torus.inner_radius = RING_RADIUS - 0.05
	torus.outer_radius = RING_RADIUS + 0.05
	ring = _part("MouthRing", torus, _material("brass"))
	var line_mesh := _unit_cylinder(TIE_LINE_RADIUS, 4)
	for i in range(TIE_LINE_COUNT):
		var l := _part("TieLine%d" % i, line_mesh, _material("rope"))
		l.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		tie_lines.append(l)
	var hose_mesh := _unit_cylinder(HOSE_RADIUS, 6)
	for i in range(HOSE_SEGMENTS):
		var h := _part("Hose%d" % i, hose_mesh, _material("hose"))
		h.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		hose_segments.append(h)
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
	ring.transform = Transform3D(s, mouth_center())


## Centro della bocca (anello) nel riferimento del pallone.
func mouth_center() -> Vector3:
	return envelope.position + Vector3(0.0, -(ENVELOPE_HEIGHT * 0.5 + MOUTH_GAP) * _scale, 0.0)


## Punto d'aggancio dell'i-esimo tirante sull'anello della bocca.
func ring_point(i: int) -> Vector3:
	var a := TAU * float(i) / float(TIE_LINE_COUNT)
	return mouth_center() + Vector3(cos(a), 0.0, sin(a)) * RING_RADIUS * _scale


## Vicino: tutto. Lontano: solo involucro, anello e tiranti.
func set_detail(near: bool) -> void:
	_near = near
	net.visible = near
	for h: Node3D in hose_segments:
		h.visible = near


## Tiranti dall'imbragatura all'anello, tubo dallo zaino alla bocca (punti nel riferimento locale).
func update_rig(harness_local: Vector3, backpack_local: Vector3) -> void:
	var harness := harness_local if harness_local.is_finite() else Vector3.ZERO
	var pack := backpack_local if backpack_local.is_finite() else harness
	for i in range(tie_lines.size()):
		_stretch(tie_lines[i], harness, ring_point(i))
	var mouth := mouth_center()
	var tip := pack.lerp(mouth, _hose_k)
	var ctrl := (pack + tip) * 0.5 + Vector3(0.0, -HOSE_SAG * _hose_k, 0.0)
	var prev := pack
	for i in range(hose_segments.size()):
		var t := float(i + 1) / float(hose_segments.size())
		var p := pack.lerp(ctrl, t).lerp(ctrl.lerp(tip, t), t)
		_stretch(hose_segments[i], prev, p)
		prev = p


## Cilindro d'altezza 1 da a a b: asse Y lungo il segmento, X e Z unitari.
static func _stretch(n: Node3D, a: Vector3, b: Vector3) -> void:
	var d := b - a
	var length := d.length()
	if length < 0.0001:
		n.transform = Transform3D(Basis.from_scale(Vector3(1.0, 0.0001, 1.0)), a)
		return
	var y := d / length
	var x := y.cross(Vector3.FORWARD if absf(y.dot(Vector3.FORWARD)) < 0.9 else Vector3.RIGHT).normalized()
	var z := x.cross(y).normalized()
	n.transform = Transform3D(Basis(x, y * length, z), (a + b) * 0.5)


func _part(part_name: String, mesh: Mesh, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = part_name
	mi.mesh = mesh
	mi.material_override = mat
	add_child(mi)
	return mi


static func _unit_cylinder(radius: float, sides: int) -> CylinderMesh:
	var c := CylinderMesh.new()
	c.top_radius = radius
	c.bottom_radius = radius
	c.height = 1.0
	c.radial_segments = sides
	c.rings = 1
	c.cap_top = false
	c.cap_bottom = false
	return c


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
			m.roughness = 0.7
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
