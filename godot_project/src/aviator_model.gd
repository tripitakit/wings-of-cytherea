class_name AviatorModel
extends RefCounted

## Costruttore del rig visivo di un aviatore (pilota o NPC): tuta, casco, ali e motore.
## Pilota prono, testa verso -Z. Il giocatore usa la variante steampunk con PLAYER_PALETTE.

const KIND_STEAMPUNK: String = "steampunk"
const KIND_HITECH: String = "hitech"
## Palette del giocatore: identica alle costanti steampunk storiche.
const PLAYER_PALETTE: Dictionary = {"suit": Color(0.62, 0.56, 0.46), "membrane": Color(0.14, 0.12, 0.13), "accent": Color(0.78, 0.58, 0.26), "worn": false}

## Ventaglio delle penne remiganti: angolo (rad) della penna f-esima rispetto all'apertura alare.
const PRIMARY_FAN_BASE: float = 0.35
const PRIMARY_FAN_STEP: float = 0.16
const PRIMARY_COUNT: int = 5

const BRASS_COLOR: Color = Color(0.78, 0.58, 0.26)
const COPPER_COLOR: Color = Color(0.72, 0.38, 0.2)
const IRON_COLOR: Color = Color(0.22, 0.21, 0.22)
const MEMBRANE_COLOR: Color = Color(0.14, 0.12, 0.13)
const SUIT_COLOR: Color = Color(0.62, 0.56, 0.46)
const VISOR_SILVER: Color = Color(0.86, 0.90, 0.95)
## Modulo motore flatpack: larghezza (X), altezza (Y), lunghezza (Z).
const FLATPACK_SIZE: Vector3 = Vector3(0.78, 0.24, 0.95)
## Gambe: anca -> ginocchio -> caviglia (lungo +Z nel riferimento prono del corpo).
const HIP_Z: float = 0.82
const THIGH_LENGTH: float = 0.56
const SHIN_LENGTH: float = 0.4
const SHOULDER_Z: float = -0.42

var kind: String = KIND_STEAMPUNK
var palette: Dictionary = {}
var _body_pivot: Node3D
var _helmet_root: Node3D
var _arm_pivots: Array = []
var _leg_pivots: Array = []
var _knee_pivots: Array = []
var _ankle_pivots: Array = []
var wing_left: Node3D
var wing_right: Node3D
var _engine_material: StandardMaterial3D
var _engine_light: OmniLight3D
var _visor_material: StandardMaterial3D


func _init(model_kind: String = KIND_STEAMPUNK, model_palette: Dictionary = {}) -> void:
	kind = model_kind
	palette = model_palette


## Costruisce il rig sotto body_pivot (il BodyRig animato dal proprietario).
func build(body_pivot: Node3D) -> void:
	_body_pivot = body_pivot
	_build_suit()
	_build_helmet()
	wing_left = _build_wing(-1.0)
	wing_right = _build_wing(1.0)
	_build_flatpack_engine()


## Tuta pressurizzata: corpetto segmentato, collare d'ottone, spallacci, bombole O2,
## avambracci e stivali rinforzati. Pilota prono, testa verso -Z.
func _build_suit() -> void:
	var suit_root := Node3D.new()
	suit_root.name = "PressureSuit"
	_body_pivot.add_child(suit_root)
	var suit_mat := _mat(SUIT_COLOR, 0.7)
	var plate_mat := _mat(SUIT_COLOR.darkened(0.25), 0.45, 0.35)
	var brass := _brass_mat()
	var copper := _copper_mat()

	# Corpetto a segmenti (busto corazzato).
	for i in range(4):
		var seg := CylinderMesh.new()
		seg.top_radius = 0.42 - i * 0.03
		seg.bottom_radius = 0.44 - i * 0.03
		seg.height = 0.36
		seg.radial_segments = 16
		_add_mesh(suit_root, seg, plate_mat if i % 2 == 0 else suit_mat, Vector3(0.0, 0.0, -0.45 + i * 0.37), Vector3(PI * 0.5, 0.0, 0.0))
		var band := TorusMesh.new()
		band.inner_radius = 0.40 - i * 0.03
		band.outer_radius = 0.46 - i * 0.03
		_add_mesh(suit_root, band, brass, Vector3(0.0, 0.0, -0.27 + i * 0.37), Vector3(PI * 0.5, 0.0, 0.0))
	# Collare d'ottone.
	var collar := TorusMesh.new()
	collar.inner_radius = 0.28
	collar.outer_radius = 0.42
	_add_mesh(suit_root, collar, brass, Vector3(0.0, 0.05, -0.72), Vector3(PI * 0.5, 0.0, 0.0))
	# Spallacci.
	for side in [-1.0, 1.0]:
		_add_mesh(suit_root, _sphere(0.24), plate_mat, Vector3(side * 0.46, 0.1, -0.5), Vector3.ZERO, Vector3(1.0, 0.7, 1.3))
		_add_mesh(suit_root, _box(Vector3(0.06, 0.06, 0.4)), brass, Vector3(side * 0.5, 0.26, -0.5))
		# Bombole O2 in rame sui fianchi.
		var tank := CylinderMesh.new()
		tank.top_radius = 0.1
		tank.bottom_radius = 0.1
		tank.height = 0.62
		_add_mesh(suit_root, tank, copper, Vector3(side * 0.3, 0.3, 0.75), Vector3(PI * 0.5, 0.0, 0.0))
		_add_mesh(suit_root, _sphere(0.1), copper, Vector3(side * 0.3, 0.3, 0.44))
		_add_mesh(suit_root, _cylinder(0.035, 0.08), brass, Vector3(side * 0.3, 0.3, 1.08), Vector3(PI * 0.5, 0.0, 0.0))
	for side in [-1.0, 1.0]:
		_build_arm(suit_root, side, suit_mat, copper, brass)
		_build_leg(suit_root, side, suit_mat, brass)


## Braccio articolato alla spalla: braccio, avambraccio rinforzato in rame e guanto.
func _build_arm(suit_root: Node3D, side: float, suit_mat: Material, copper: Material, brass: Material) -> void:
	var shoulder := Node3D.new()
	shoulder.name = "ArmRight" if side > 0.0 else "ArmLeft"
	shoulder.position = Vector3(side * 0.52, -0.05, SHOULDER_Z)
	suit_root.add_child(shoulder)
	var arm := CapsuleMesh.new()
	arm.radius = 0.11
	arm.height = 0.8
	_add_mesh(shoulder, arm, suit_mat, Vector3(0.0, 0.0, 0.37), Vector3(PI * 0.5, 0.0, 0.0))
	var bracer := CylinderMesh.new()
	bracer.top_radius = 0.13
	bracer.bottom_radius = 0.14
	bracer.height = 0.3
	_add_mesh(shoulder, bracer, copper, Vector3(0.0, 0.0, 0.62), Vector3(PI * 0.5, 0.0, 0.0))
	_add_mesh(shoulder, _sphere(0.12), brass, Vector3(0.0, 0.0, 0.0))
	_add_mesh(shoulder, _sphere(0.1), _iron_mat(), Vector3(0.0, 0.0, 0.8))
	_arm_pivots.append(shoulder)


## Gamba articolata: anca (LegX) -> coscia -> ginocchio (KneeX) -> stinco -> caviglia -> stivale.
func _build_leg(suit_root: Node3D, side: float, suit_mat: Material, brass: Material) -> void:
	var suffix := "Right" if side > 0.0 else "Left"
	var hip := Node3D.new()
	hip.name = "Leg" + suffix
	hip.position = Vector3(side * 0.2, -0.05, HIP_Z)
	suit_root.add_child(hip)
	var thigh := CapsuleMesh.new()
	thigh.radius = 0.16
	thigh.height = 0.66
	_add_mesh(hip, thigh, suit_mat, Vector3(0.0, 0.0, THIGH_LENGTH * 0.5), Vector3(PI * 0.5, 0.0, 0.0))
	var knee := Node3D.new()
	knee.name = "Knee" + suffix
	knee.position = Vector3(0.0, 0.0, THIGH_LENGTH)
	hip.add_child(knee)
	_add_mesh(knee, _sphere(0.15), _copper_mat(), Vector3.ZERO)
	var shin := CapsuleMesh.new()
	shin.radius = 0.14
	shin.height = 0.52
	_add_mesh(knee, shin, suit_mat, Vector3(0.0, 0.0, SHIN_LENGTH * 0.5), Vector3(PI * 0.5, 0.0, 0.0))
	var ankle := Node3D.new()
	ankle.name = "Ankle" + suffix
	ankle.position = Vector3(0.0, -0.03, SHIN_LENGTH)
	knee.add_child(ankle)
	# Stivale rinforzato: suola in fondo (+Z), cinghia d'ottone sul collo del piede.
	_add_mesh(ankle, _box(Vector3(0.24, 0.26, 0.36)), _iron_mat(), Vector3(0.0, -0.02, 0.17))
	_add_mesh(ankle, _box(Vector3(0.26, 0.05, 0.2)), brass, Vector3(0.0, 0.13, 0.02))
	_leg_pivots.append(hip)
	_knee_pivots.append(knee)
	_ankle_pivots.append(ankle)




## Casco pressurizzato con anello d'ottone e visiera argentata altamente riflettente.
func _build_helmet() -> void:
	var helmet_root := Node3D.new()
	helmet_root.name = "Helmet"
	helmet_root.position = Vector3(0.0, 0.1, -1.05)
	_body_pivot.add_child(helmet_root)
	_helmet_root = helmet_root
	_add_mesh(helmet_root, _sphere(0.36), _mat(SUIT_COLOR.lightened(0.1), 0.5, 0.2), Vector3.ZERO)
	var ring := TorusMesh.new()
	ring.inner_radius = 0.3
	ring.outer_radius = 0.37
	_add_mesh(helmet_root, ring, _brass_mat(), Vector3(0.0, -0.02, -0.15), Vector3(PI * 0.5, 0.0, 0.0))
	for side in [-1.0, 1.0]:
		_add_mesh(helmet_root, _cylinder(0.05, 0.08), _brass_mat(), Vector3(side * 0.34, 0.0, 0.0), Vector3(0.0, 0.0, PI * 0.5))
	_visor_material = StandardMaterial3D.new()
	_visor_material.albedo_color = VISOR_SILVER
	_visor_material.metallic = 0.95
	_visor_material.roughness = 0.08
	_visor_material.metallic_specular = 1.0
	_visor_material.emission_enabled = true
	_visor_material.emission = Color(1.0, 0.15, 0.08)
	_visor_material.emission_energy_multiplier = 0.0
	var visor_mesh := SphereMesh.new()
	visor_mesh.radius = 0.27
	visor_mesh.height = 0.34
	var visor := _add_mesh(helmet_root, visor_mesh, _visor_material, Vector3(0.0, -0.02, -0.24))
	visor.name = "SilverVisor"


## Ala steampunk a falco: braccio (spalla), ala media e punta con primarie appuntite.
## Centine e puntoni in ottone, membrana scura rivettata.
## Rotazione Euler della penna f-esima: apice del PrismMesh (+Y locale) in fuori (side * X)
## e all'indietro (+Z, bordo d'uscita), come le remiganti di un falco.
static func primary_feather_rotation(side: float, f: int) -> Vector3:
	var fa := side * (PRIMARY_FAN_BASE + float(f) * PRIMARY_FAN_STEP)
	return Vector3(PI * 0.5, 0.0, fa - side * PI * 0.5)


func _build_wing(side: float) -> Node3D:
	var pivot := Node3D.new()
	pivot.name = "WingRight" if side > 0.0 else "WingLeft"
	pivot.position = Vector3(side * 0.42, 0.2, -0.4)
	_body_pivot.add_child(pivot)
	var spans: Array = []
	var sweeps: Array = []
	var membrane := _mat(MEMBRANE_COLOR, 0.65, 0.1)
	var brass := _brass_mat()
	var rivet := _mat(BRASS_COLOR.lightened(0.25), 0.3, 0.9)

	# [lunghezza in apertura, corda alla radice, corda all'estremita', freccia (rad)]
	var segments := [
		[1.35, 1.25, 1.0, 0.12],
		[1.45, 1.0, 0.72, 0.26],
		[1.25, 0.72, 0.3, 0.42],
	]
	var root_x := 0.0
	var root_z := 0.0
	for i in range(segments.size()):
		var def: Array = segments[i]
		var span: float = def[0]
		var chord_root: float = def[1]
		var chord_tip: float = def[2]
		var sweep: float = def[3]
		var seg := Node3D.new()
		seg.name = "WingSegment_%d" % i
		seg.position = Vector3(side * root_x, 0.0, root_z)
		seg.rotation = Vector3(0.0, -side * sweep, 0.0)
		pivot.add_child(seg)
		spans.append(span)
		sweeps.append(sweep)
		# Membrana rastremata (prisma trapezoidale tramite PrismMesh + pannello).
		var chord := (chord_root + chord_tip) * 0.5
		_add_mesh(seg, _box(Vector3(span, 0.035, chord)), membrane, Vector3(side * span * 0.5, 0.0, chord * 0.35))
		var taper := PrismMesh.new()
		taper.size = Vector3(chord_root - chord_tip + 0.01, span, 0.035)
		taper.left_to_right = 0.0 if side > 0.0 else 1.0
		_add_mesh(seg, taper, membrane, Vector3(side * span * 0.5, 0.0, chord * 0.35 + chord * 0.5 + (chord_root - chord_tip) * 0.25),
			Vector3(PI * 0.5, 0.0, side * PI * 0.5))
		# Longherone di bordo d'attacco e centine in ottone.
		_add_mesh(seg, _box(Vector3(span, 0.06, 0.07)), brass, Vector3(side * span * 0.5, 0.025, -0.12))
		for k in range(3):
			var x := side * span * (0.2 + 0.3 * k)
			_add_mesh(seg, _box(Vector3(0.035, 0.045, chord * 0.95)), brass, Vector3(x, 0.03, chord * 0.35))
			_add_mesh(seg, _sphere(0.025), rivet, Vector3(x, 0.06, -0.1))
		# Puntone diagonale.
		var strut := _box(Vector3(span * 0.9, 0.03, 0.03))
		_add_mesh(seg, strut, brass, Vector3(side * span * 0.45, -0.05, chord * 0.3), Vector3(0.0, side * atan2(chord * 0.6, span), 0.0))
		root_x += span * cos(sweep) * 0.95
		root_z += span * sin(sweep) * 0.95

	# Penne remiganti appuntite all'estremita' (nessuno spoiler verticale).
	var tip := Node3D.new()
	tip.name = "Primaries"
	tip.position = Vector3(side * root_x, 0.0, root_z)
	pivot.add_child(tip)
	for f in range(PRIMARY_COUNT):
		var feather := PrismMesh.new()
		feather.size = Vector3(0.14, 0.75 - f * 0.08, 0.025)
		var fmesh := _add_mesh(tip, feather, membrane, Vector3(side * 0.2, 0.0, 0.1 + f * 0.13), primary_feather_rotation(side, f))
		fmesh.name = "Feather_%d" % f
	# Marker della punta d'ala: origine delle scie (wingtip trails).
	var tip_marker := Node3D.new()
	tip_marker.name = "WingTipRight" if side > 0.0 else "WingTipLeft"
	tip_marker.position = Vector3(side * 0.55, 0.0, 0.45)
	tip.add_child(tip_marker)
	pivot.set_meta("side", side)
	pivot.set_meta("spans", spans)
	pivot.set_meta("sweeps", sweeps)
	return pivot


## Motore flatpack ribassato aderente alla schiena: doppi ugelli piatti emissivi,
## alette di raffreddamento e tubi in rame, manometro d'ottone.
func _build_flatpack_engine() -> void:
	var engine := Node3D.new()
	engine.name = "FlatpackEngine"
	engine.position = Vector3(0.0, 0.42 + FLATPACK_SIZE.y * 0.5 - 0.1, 0.35)
	_body_pivot.add_child(engine)
	var body := _add_mesh(engine, _box(FLATPACK_SIZE), _iron_mat(), Vector3.ZERO)
	body.name = "FlatpackBody"
	# Piastra superiore e bordi d'ottone.
	_add_mesh(engine, _box(Vector3(FLATPACK_SIZE.x * 0.9, 0.02, FLATPACK_SIZE.z * 0.85)), _brass_mat(), Vector3(0.0, FLATPACK_SIZE.y * 0.5 + 0.01, 0.0))
	# Alette di raffreddamento in rame.
	for i in range(6):
		_add_mesh(engine, _box(Vector3(FLATPACK_SIZE.x * 0.8, 0.05, 0.02)), _copper_mat(), Vector3(0.0, FLATPACK_SIZE.y * 0.5 + 0.04, -0.3 + i * 0.12))
	# Doppi ugelli rettangolari emissivi.
	_engine_material = _mat(Color(1.0, 0.5, 0.15), 0.3)
	_engine_material.emission_enabled = true
	_engine_material.emission = Color(1.0, 0.55, 0.2)
	_engine_material.emission_energy_multiplier = 0.2
	for side in [-1.0, 1.0]:
		var nozzle_x: float = side * FLATPACK_SIZE.x * 0.25
		_add_mesh(engine, _box(Vector3(0.26, 0.13, 0.1)), _copper_mat(), Vector3(nozzle_x, -0.01, FLATPACK_SIZE.z * 0.5 + 0.04))
		var glow := _add_mesh(engine, _box(Vector3(0.2, 0.08, 0.02)), _engine_material, Vector3(nozzle_x, -0.01, FLATPACK_SIZE.z * 0.5 + 0.1))
		glow.name = "Nozzle_%s" % ("R" if side > 0.0 else "L")
		# Tubi di rame laterali.
		var pipe := _cylinder(0.035, FLATPACK_SIZE.z * 0.9)
		_add_mesh(engine, pipe, _copper_mat(), Vector3(side * (FLATPACK_SIZE.x * 0.5 + 0.03), 0.0, 0.0), Vector3(PI * 0.5, 0.0, 0.0))
	# Origine della scia calda tra i due ugelli (dietro il motore, +Z locale).
	var plume_origin := Node3D.new()
	plume_origin.name = "PlumeOrigin"
	plume_origin.position = Vector3(0.0, -0.01, FLATPACK_SIZE.z * 0.5 + 0.15)
	engine.add_child(plume_origin)
	# Manometro con valvola d'ottone.
	_add_mesh(engine, _cylinder(0.08, 0.04), _brass_mat(), Vector3(0.22, FLATPACK_SIZE.y * 0.5 + 0.05, -0.35))
	var dial := _add_mesh(engine, _cylinder(0.06, 0.01), _mat(Color(0.95, 0.92, 0.8), 0.4), Vector3(0.22, FLATPACK_SIZE.y * 0.5 + 0.075, -0.35))
	dial.name = "PressureGauge"
	_add_mesh(engine, _cylinder(0.03, 0.12), _brass_mat(), Vector3(-0.22, FLATPACK_SIZE.y * 0.5 + 0.08, -0.35))
	_engine_light = OmniLight3D.new()
	_engine_light.light_color = Color(1.0, 0.55, 0.2)
	_engine_light.omni_range = 6.0
	_engine_light.light_energy = 0.0
	_engine_light.position = Vector3(0.0, 0.0, FLATPACK_SIZE.z * 0.5 + 0.6)
	engine.add_child(_engine_light)


static func _add_mesh(parent: Node3D, mesh: Mesh, material: Material, pos: Vector3,
		rot: Vector3 = Vector3.ZERO, scl: Vector3 = Vector3.ONE) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = material
	mi.position = pos
	mi.rotation = rot
	mi.scale = scl
	parent.add_child(mi)
	return mi


static func _box(box_size: Vector3) -> BoxMesh:
	var m := BoxMesh.new()
	m.size = box_size
	return m


static func _sphere(radius: float) -> SphereMesh:
	var m := SphereMesh.new()
	m.radius = radius
	m.height = radius * 2.0
	m.radial_segments = 16
	m.rings = 8
	return m


static func _cylinder(radius: float, height: float) -> CylinderMesh:
	var m := CylinderMesh.new()
	m.top_radius = radius
	m.bottom_radius = radius
	m.height = height
	m.radial_segments = 12
	return m


static func _mat(color: Color, roughness: float, metallic: float = 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = roughness
	m.metallic = metallic
	return m


static func _brass_mat() -> StandardMaterial3D:
	return _mat(BRASS_COLOR, 0.32, 0.85)


static func _copper_mat() -> StandardMaterial3D:
	return _mat(COPPER_COLOR, 0.38, 0.8)


static func _iron_mat() -> StandardMaterial3D:
	return _mat(IRON_COLOR, 0.55, 0.65)
