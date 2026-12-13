class_name AviatorModel
extends RefCounted

## Costruttore del rig visivo di un aviatore (pilota o NPC): tuta, casco, ali e motore.
## Pilota prono, testa verso -Z. Il giocatore usa la variante steampunk con PLAYER_PALETTE.

const MeshLoftScript := preload("res://src/mesh_loft.gd")
const KIND_STEAMPUNK: String = "steampunk"
const KIND_HITECH: String = "hitech"
## Palette del giocatore: identica alle costanti steampunk storiche.
const PLAYER_PALETTE: Dictionary = {"suit": Color(0.62, 0.56, 0.46), "membrane": Color(0.14, 0.12, 0.13), "accent": Color(0.78, 0.58, 0.26), "worn": false}

## Ventaglio delle penne remiganti: angolo (rad) della penna f-esima dall'asse dell'apertura (+X)
## verso il bordo d'uscita (+Z), nel riferimento dell'ala.
const PRIMARY_FAN_BASE: float = 0.38
const PRIMARY_FAN_STEP: float = 0.15
const PRIMARY_COUNT: int = 5
## Penne: radice lungo l'ultimo segmento (frazione dell'apertura, dalla punta verso il corpo),
## lunghezza relativa (la prima e' la piu' lunga) e larghezza relativa alla corda di punta.
const PRIMARY_ROOT_U0: float = 0.64
const PRIMARY_ROOT_STEP_M: float = 0.10
const PRIMARY_ROOT_CHORD: Array = [0.40, 0.48, 0.56, 0.64, 0.72]
const PRIMARY_WIDTH_K: Array = [1.0, 0.96, 0.92, 0.88, 0.84]
## Segmenti dell'ala steampunk: [apertura, corda radice, corda punta, freccia (rad)].
const STEAMPUNK_WING_SEGMENTS: Array = [[1.35, 1.25, 1.0, 0.12], [1.45, 1.0, 0.72, 0.26], [1.25, 0.72, 0.3, 0.42]]
## Bordo d'attacco della membrana (z locale del segmento) e incavo del bordo d'uscita.
const WING_LE_Z: float = -0.16
const WING_TE_SCALLOP: float = 0.06
const STEAMPUNK_PRIMARY_LENGTHS: Array = [0.95, 0.9, 0.84, 0.76, 0.68]
const HITECH_PRIMARY_LENGTHS: Array = [0.88, 0.84, 0.78, 0.72, 0.64]

const BRASS_COLOR: Color = Color(0.78, 0.58, 0.26)
const COPPER_COLOR: Color = Color(0.72, 0.38, 0.2)
const IRON_COLOR: Color = Color(0.22, 0.21, 0.22)
const MEMBRANE_COLOR: Color = Color(0.14, 0.12, 0.13)
const SUIT_COLOR: Color = Color(0.62, 0.56, 0.46)
const VISOR_SILVER: Color = Color(0.86, 0.90, 0.95)
## Modulo motore flatpack: larghezza (X), altezza (Y), lunghezza (Z).
const FLATPACK_SIZE: Vector3 = Vector3(0.78, 0.24, 0.95)
## Guscio del flatpack: scatola arrotondata (superellisse).
const FLATPACK_POWER: float = 4.0
## Gambe: anca -> ginocchio -> caviglia (lungo +Z nel riferimento prono del corpo).
## Proporzioni umane: dall'anca alla suola circa meta' dell'altezza in piedi (3,5 m).
const HIP_Z: float = 0.30
const THIGH_LENGTH: float = 0.82
const SHIN_LENGTH: float = 0.87
## Centro della caviglia sopra la suola piatta. Stivale: punta verso +Z, suola verso +Y locali.
const ANKLE_HEIGHT: float = 0.14
const SHOULDER_Z: float = -0.60
## Motori sulla schiena, tra le scapole e la vita.
const ENGINE_Z: float = -0.05

## Palette NPC d'alta quota: tuta chiara e liscia, un accento vivo (cyan, ambra, magenta, lime, cobalto, oro bianco).
const HITECH_PALETTES: Array = [
	{"suit": Color(0.92, 0.93, 0.95), "membrane": Color(0.10, 0.12, 0.16), "accent": Color(0.20, 0.85, 0.95)},
	{"suit": Color(0.95, 0.94, 0.90), "membrane": Color(0.12, 0.11, 0.10), "accent": Color(1.00, 0.68, 0.15)},
	{"suit": Color(0.90, 0.90, 0.93), "membrane": Color(0.13, 0.10, 0.14), "accent": Color(0.95, 0.25, 0.70)},
	{"suit": Color(0.88, 0.91, 0.88), "membrane": Color(0.10, 0.13, 0.11), "accent": Color(0.60, 0.95, 0.25)},
	{"suit": Color(0.85, 0.88, 0.93), "membrane": Color(0.08, 0.10, 0.18), "accent": Color(0.25, 0.45, 1.00)},
	{"suit": Color(0.97, 0.96, 0.93), "membrane": Color(0.15, 0.13, 0.10), "accent": Color(0.95, 0.82, 0.45)},
]
## Palette NPC di profondita': toni terrosi della famiglia del giocatore (ocra, ruggine, oliva,
## bruno ardesia, verde-acqua sbiadito, grigio fuliggine); l'accento resta l'ottone.
const STEAMPUNK_PALETTES: Array = [
	{"suit": Color(0.68, 0.52, 0.28), "membrane": Color(0.16, 0.12, 0.09)},
	{"suit": Color(0.58, 0.32, 0.20), "membrane": Color(0.15, 0.10, 0.09)},
	{"suit": Color(0.45, 0.47, 0.30), "membrane": Color(0.12, 0.13, 0.10)},
	{"suit": Color(0.42, 0.36, 0.32), "membrane": Color(0.12, 0.11, 0.11)},
	{"suit": Color(0.35, 0.50, 0.50), "membrane": Color(0.10, 0.13, 0.13)},
	{"suit": Color(0.32, 0.31, 0.30), "membrane": Color(0.09, 0.09, 0.09)},
]
## Variazione di luminosita' per NPC (+-) e usura delle tute di profondita'.
const PALETTE_JITTER: float = 0.04
const WORN_DARKEN: float = 0.1
const WORN_SATURATION: float = 0.75
const WORN_ROUGHNESS: float = 0.9
## Ala d'alta quota: [apertura, corda radice, corda punta, freccia], piu' allungata della steampunk.
const HITECH_WING_SEGMENTS: Array = [[1.6, 1.0, 0.8, 0.08], [1.7, 0.8, 0.55, 0.16], [1.5, 0.55, 0.2, 0.28]]
const GRAPHITE_COLOR: Color = Color(0.16, 0.17, 0.19)
## Motore elettrico (pilota e NPC): ugelli e luce azzurri, non un getto rovente.
const ENGINE_GLOW_COLOR: Color = Color(0.45, 0.8, 1.0)
const ENGINE_ALBEDO_COLOR: Color = Color(0.3, 0.6, 0.9)
## Scia del motore: cono additivo azzurro dietro gli ugelli, lungo quanto la spinta.
const PLUME_COLOR: Color = Color(0.45, 0.8, 1.0, 0.55)
const PLUME_LENGTH_M: float = 1.8
const PLUME_RADIUS_M: float = 0.14
const PLUME_THRUST_MIN: float = 0.05
static var _plume_mat: StandardMaterial3D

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


static func _weyl(n: int) -> float:
	return fposmod(float(n) * 0.6180339887 + 0.1234, 1.0)


## Palette deterministica dell'NPC index-esimo: base index % 6, luminosita' variata con Weyl.
## Le tute di profondita' sono usurate (piu' scure e spente, opache).
static func palette_for(model_kind: String, index: int) -> Dictionary:
	var list: Array = HITECH_PALETTES if model_kind == KIND_HITECH else STEAMPUNK_PALETTES
	var base: Dictionary = list[posmod(index, list.size())]
	var j := (_weyl(index) - 0.5) * 2.0 * PALETTE_JITTER
	var suit: Color = base["suit"]
	var membrane: Color = base["membrane"]
	suit = Color.from_hsv(suit.h, suit.s, clampf(suit.v + j, 0.0, 1.0))
	membrane = Color.from_hsv(membrane.h, membrane.s, clampf(membrane.v + j * 0.5, 0.0, 1.0))
	var worn := model_kind != KIND_HITECH
	if worn:
		suit = suit.darkened(WORN_DARKEN)
		suit = Color.from_hsv(suit.h, suit.s * WORN_SATURATION, suit.v)
	var accent: Color = base.get("accent", BRASS_COLOR)
	return {"suit": suit, "membrane": membrane, "accent": accent, "worn": worn}


func _pal(key: String, fallback: Color) -> Color:
	var v: Variant = palette.get(key)
	return v if v is Color else fallback


func _suit_roughness(base: float) -> float:
	return WORN_ROUGHNESS if bool(palette.get("worn", false)) else base


## Costruisce il rig sotto body_pivot (il BodyRig animato dal proprietario).
func build(body_pivot: Node3D) -> void:
	_body_pivot = body_pivot
	if kind == KIND_HITECH:
		_build_suit_hitech()
		_build_helmet_hitech()
		wing_left = _build_wing_hitech(-1.0)
		wing_right = _build_wing_hitech(1.0)
		_build_engine_hitech()
		return
	_build_suit()
	_build_helmet()
	wing_left = _build_wing(-1.0)
	wing_right = _build_wing(1.0)
	_build_flatpack_engine()


## Corpo umano comune alle due varianti (tuta, braccia, gambe, stivali) come mesh lisce.
## Sezioni Vector4(z, semi_larghezza, semi_altezza, y) nel riferimento prono: testa -Z, schiena +Y.
const TORSO_SECTIONS: Array = [
	Vector4(-0.80, 0.15, 0.14, 0.04), Vector4(-0.70, 0.22, 0.18, 0.04), Vector4(-0.64, 0.35, 0.23, 0.03),
	Vector4(-0.56, 0.45, 0.28, 0.02), Vector4(-0.42, 0.47, 0.32, 0.0), Vector4(-0.22, 0.44, 0.31, -0.01), Vector4(0.02, 0.36, 0.27, 0.0),
	Vector4(0.20, 0.40, 0.28, -0.02), Vector4(0.36, 0.35, 0.25, -0.03), Vector4(0.47, 0.20, 0.17, -0.04),
]
## Braccio dalla spalla (+Z lungo il fianco in volo), con gomito e avambraccio.
const ARM_SECTIONS: Array = [
	Vector4(-0.17, 0.04, 0.04, 0.02), Vector4(-0.12, 0.11, 0.11, 0.01), Vector4(-0.04, 0.15, 0.145, 0.0),
	Vector4(0.06, 0.16, 0.15, 0.0), Vector4(0.30, 0.13, 0.125, 0.0),
	Vector4(0.56, 0.105, 0.10, 0.0), Vector4(0.80, 0.12, 0.11, 0.0), Vector4(1.10, 0.085, 0.075, 0.0),
]
## Guanto: mano piatta con il palmo verso il fianco (sottile su X).
const GLOVE_SECTIONS: Array = [
	Vector4(1.06, 0.085, 0.095, 0.0), Vector4(1.18, 0.06, 0.11, 0.0), Vector4(1.32, 0.04, 0.09, 0.0), Vector4(1.38, 0.025, 0.05, 0.0),
]
const THIGH_SECTIONS: Array = [
	Vector4(-0.06, 0.18, 0.18, 0.0), Vector4(0.08, 0.20, 0.19, 0.0), Vector4(0.45, 0.165, 0.155, 0.0), Vector4(THIGH_LENGTH, 0.13, 0.13, 0.0),
]
## Stinco con polpaccio (dietro la gamba = +Y da prono).
const SHIN_SECTIONS: Array = [
	Vector4(-0.04, 0.13, 0.13, 0.0), Vector4(0.12, 0.135, 0.14, 0.01), Vector4(0.32, 0.13, 0.15, 0.03),
	Vector4(0.62, 0.10, 0.10, 0.0), Vector4(SHIN_LENGTH, 0.085, 0.085, -0.01),
]
## Gambale dello stivale sullo stinco.
const BOOT_CUFF_SECTIONS: Array = [
	Vector4(SHIN_LENGTH - 0.32, 0.115, 0.12, 0.01), Vector4(SHIN_LENGTH - 0.05, 0.11, 0.11, -0.01), Vector4(SHIN_LENGTH + 0.04, 0.10, 0.10, -0.02),
]
## Piede dalla caviglia: tallone verso -Z, punta verso +Z, suola piatta a y = ANKLE_HEIGHT.
## In volo (caviglia dritta) il tallone pieno sporge sul dorso e il collo del piede resta a filo
## dello stinco sul ventre: nessuna gobba ventrale che si legga come un tallone rovesciato.
const BOOT_SECTIONS: Array = [
	Vector4(-0.15, 0.08, 0.06, ANKLE_HEIGHT - 0.06), Vector4(-0.06, 0.11, 0.11, ANKLE_HEIGHT - 0.11),
	Vector4(0.06, 0.115, 0.11, ANKLE_HEIGHT - 0.11), Vector4(0.2, 0.12, 0.09, ANKLE_HEIGHT - 0.09),
	Vector4(0.33, 0.115, 0.06, ANKLE_HEIGHT - 0.06), Vector4(0.45, 0.075, 0.035, ANKLE_HEIGHT - 0.035),
]
## Caviglia spostata verso il dorso dello stinco (verso il tallone), come nel piede vero.
const ANKLE_DORSAL_OFFSET: float = 0.01
## Casco aerodinamico: guscio a uovo allungato all'indietro, costruito per fette orizzontali.
## Vector4(altezza y, semi_larghezza x, semi_lunghezza z, spostamento verso il viso): la mesh e'
## ruotata di -90 gradi su X, quindi l'asse del loft va in alto (+Y) e il suo +Y verso il viso (-Z).
const HELMET_SECTIONS: Array = [
	Vector4(-0.33, 0.04, 0.05, -0.06), Vector4(-0.28, 0.22, 0.30, -0.07), Vector4(-0.16, 0.32, 0.42, -0.08),
	Vector4(-0.02, 0.35, 0.45, -0.08), Vector4(0.12, 0.34, 0.43, -0.06), Vector4(0.24, 0.28, 0.34, -0.03),
	Vector4(0.32, 0.18, 0.21, -0.01), Vector4(0.37, 0.05, 0.06, 0.0),
]
const HELMET_LOFT_ROTATION: Vector3 = Vector3(-PI * 0.5, 0.0, 0.0)
## Visiera: fascia del guscio dal mento alla fronte, da guancia a guancia, appena fuori dal guscio.
const VISOR_OFFSET: float = 0.012
const VISOR_BOTTOM: float = -0.20
const VISOR_TOP: float = 0.10
const VISOR_ROWS: int = 13
const VISOR_HALF_ARC: float = 1.15
## Posizione del nodo visiera nel casco (centro del viso): la visiera "guarda" avanti.
const VISOR_ANCHOR: Vector3 = Vector3(0.0, -0.05, -0.30)
const ARM_SHOULDER_X: float = 0.52
const HIP_X: float = 0.2
const TORSO_POWER: float = 2.4
## Quote delle fasce d'ottone steampunk sul busto (petto, vita, cintura).
const BRASS_BAND_Z: Array = [-0.30, -0.02, 0.20]
## Sezioni intermedie morbide inserite tra quelle scritte a mano (MeshLoft.smooth_sections).
const LOFT_SMOOTH_STEPS: int = 2
const HELMET_SMOOTH_STEPS: int = 3
const BOOT_POWER: float = 3.0


## Tuta, braccia (ArmX), gambe (LegX -> KneeX -> AnkleX) e stivali sotto un nuovo PressureSuit.
func _build_base_body(suit_mat: Material, glove_mat: Material, boot_mat: Material) -> Node3D:
	var suit_root := Node3D.new()
	suit_root.name = "PressureSuit"
	_body_pivot.add_child(suit_root)
	var torso := _add_mesh(suit_root, MeshLoftScript.loft(MeshLoftScript.smooth_sections(TORSO_SECTIONS, LOFT_SMOOTH_STEPS), 24, TORSO_POWER), suit_mat, Vector3.ZERO)
	torso.name = "Torso"
	for side in [-1.0, 1.0]:
		var suffix := "Right" if side > 0.0 else "Left"
		var shoulder := Node3D.new()
		shoulder.name = "Arm" + suffix
		shoulder.position = Vector3(side * ARM_SHOULDER_X, -0.05, SHOULDER_Z)
		suit_root.add_child(shoulder)
		_add_mesh(shoulder, MeshLoftScript.loft(MeshLoftScript.smooth_sections(ARM_SECTIONS, LOFT_SMOOTH_STEPS), 14), suit_mat, Vector3.ZERO).name = "Arm"
		_add_mesh(shoulder, MeshLoftScript.loft(MeshLoftScript.smooth_sections(GLOVE_SECTIONS, LOFT_SMOOTH_STEPS), 12), glove_mat, Vector3.ZERO).name = "Glove"
		_arm_pivots.append(shoulder)
		var hip := Node3D.new()
		hip.name = "Leg" + suffix
		hip.position = Vector3(side * HIP_X, -0.05, HIP_Z)
		suit_root.add_child(hip)
		_add_mesh(hip, MeshLoftScript.loft(MeshLoftScript.smooth_sections(THIGH_SECTIONS, LOFT_SMOOTH_STEPS), 16), suit_mat, Vector3.ZERO).name = "Thigh"
		var knee := Node3D.new()
		knee.name = "Knee" + suffix
		knee.position = Vector3(0.0, 0.0, THIGH_LENGTH)
		hip.add_child(knee)
		_add_mesh(knee, _sphere(0.13), suit_mat, Vector3.ZERO)
		_add_mesh(knee, MeshLoftScript.loft(MeshLoftScript.smooth_sections(SHIN_SECTIONS, LOFT_SMOOTH_STEPS), 16), suit_mat, Vector3.ZERO).name = "Shin"
		_add_mesh(knee, MeshLoftScript.loft(MeshLoftScript.smooth_sections(BOOT_CUFF_SECTIONS, LOFT_SMOOTH_STEPS), 16), boot_mat, Vector3.ZERO).name = "BootCuff"
		var ankle := Node3D.new()
		ankle.name = "Ankle" + suffix
		ankle.position = Vector3(0.0, ANKLE_DORSAL_OFFSET, SHIN_LENGTH)
		knee.add_child(ankle)
		_add_mesh(ankle, MeshLoftScript.loft(MeshLoftScript.smooth_sections(BOOT_SECTIONS, LOFT_SMOOTH_STEPS), 16, BOOT_POWER), boot_mat, Vector3.ZERO).name = "Boot"
		_leg_pivots.append(hip)
		_knee_pivots.append(knee)
		_ankle_pivots.append(ankle)
	return suit_root


## Casco a goccia (Helmet) con visiera a filo: la visiera usa visor_mat, che diventa _visor_material.
func _build_base_helmet(shell_mat: Material, visor_mat: StandardMaterial3D, visor_name: String) -> Node3D:
	var helmet_root := Node3D.new()
	helmet_root.name = "Helmet"
	helmet_root.position = Vector3(0.0, 0.1, -1.05)
	_body_pivot.add_child(helmet_root)
	_helmet_root = helmet_root
	_add_mesh(helmet_root, MeshLoftScript.loft(_helmet_shell_sections(), 28), shell_mat, Vector3.ZERO, HELMET_LOFT_ROTATION).name = "HelmetShell"
	# Fette della visiera interpolate sul guscio, spostate nel riferimento di VISOR_ANCHOR.
	var visor_sections: Array = []
	for r in range(VISOR_ROWS):
		var h := lerpf(VISOR_BOTTOM, VISOR_TOP, float(r) / float(VISOR_ROWS - 1))
		var sec := _helmet_section_at(h)
		visor_sections.append(Vector4(h - VISOR_ANCHOR.y, sec.y + VISOR_OFFSET, sec.z + VISOR_OFFSET, sec.w + VISOR_ANCHOR.z))
	_visor_material = visor_mat
	var visor_mesh := MeshLoftScript.loft_patch(visor_sections, 18, 2.0, PI * 0.5 - VISOR_HALF_ARC, PI * 0.5 + VISOR_HALF_ARC)
	var visor := _add_mesh(helmet_root, visor_mesh, visor_mat, VISOR_ANCHOR, HELMET_LOFT_ROTATION)
	visor.name = visor_name
	return helmet_root


## Sezione del busto (ammorbidito) alla quota z.
static var _smooth_torso: Array = []
static var _smooth_helmet: Array = []


static func _torso_section_at(z: float) -> Vector4:
	if _smooth_torso.is_empty():
		_smooth_torso = MeshLoftScript.smooth_sections(TORSO_SECTIONS, LOFT_SMOOTH_STEPS)
	var secs := _smooth_torso
	for i in range(secs.size() - 1):
		var a: Vector4 = secs[i]
		var b: Vector4 = secs[i + 1]
		if z <= b.x:
			return a.lerp(b, clampf((z - a.x) / (b.x - a.x), 0.0, 1.0))
	return secs[secs.size() - 1]


## Fascia chiusa attorno al busto alla quota z: larga width, sollevata di lift dalla superficie.
static func _torso_band(z: float, width: float, lift: float) -> ArrayMesh:
	var secs: Array = []
	for k in range(3):
		var zz := z + (float(k) - 1.0) * width * 0.5
		var t := _torso_section_at(zz)
		secs.append(Vector4(zz, t.y + lift, t.z + lift, t.w))
	return MeshLoftScript.loft(secs, 24, TORSO_POWER)


## Guscio sul braccio tra z0 e z1 (riferimento della spalla), staccato di lift, sull'arco dato.
static func _arm_shell(z0: float, z1: float, lift: float, arc_from: float, arc_to: float) -> ArrayMesh:
	var secs: Array = []
	for sec: Vector4 in MeshLoftScript.smooth_sections(ARM_SECTIONS, LOFT_SMOOTH_STEPS):
		if sec.x >= z0 and sec.x <= z1:
			secs.append(Vector4(sec.x, sec.y + lift, sec.z + lift, sec.w))
	if arc_to - arc_from >= TAU - 0.001:
		return MeshLoftScript.loft(secs, 16)
	return MeshLoftScript.loft_patch(secs, 16, 2.0, arc_from, arc_to)


## Striscia sulla superficie del busto tra z0 e z1, centrata sull'angolo angle (0 = +X, PI/2 = +Y).
static func _torso_stripe(z0: float, z1: float, angle: float, half_arc: float, lift: float) -> ArrayMesh:
	var secs: Array = []
	for sec: Vector4 in MeshLoftScript.smooth_sections(TORSO_SECTIONS, LOFT_SMOOTH_STEPS):
		if sec.x >= z0 and sec.x <= z1:
			secs.append(Vector4(sec.x, sec.y + lift, sec.z + lift, sec.w))
	return MeshLoftScript.loft_patch(secs, 6, TORSO_POWER, angle - half_arc, angle + half_arc)


## Sezioni del guscio del casco dopo l'ammorbidimento (quelle usate davvero dalla mesh).
static func _helmet_shell_sections() -> Array:
	if _smooth_helmet.is_empty():
		_smooth_helmet = MeshLoftScript.smooth_sections(HELMET_SECTIONS, HELMET_SMOOTH_STEPS)
	return _smooth_helmet


## Fetta del guscio del casco all'altezza h (interpolazione lineare, come la superficie del loft).
static func _helmet_section_at(h: float) -> Vector4:
	var secs := _helmet_shell_sections()
	for i in range(secs.size() - 1):
		var a: Vector4 = secs[i]
		var b: Vector4 = secs[i + 1]
		if h <= b.x:
			return a.lerp(b, clampf((h - a.x) / (b.x - a.x), 0.0, 1.0))
	return secs[secs.size() - 1]


## Tuta pressurizzata steampunk: corpo comune, collare d'ottone, fasce, spallacci, bombole O2.
func _build_suit() -> void:
	var suit_color := _pal("suit", SUIT_COLOR)
	var suit_mat := _mat(suit_color, _suit_roughness(0.7))
	var plate_mat := _mat(suit_color.darkened(0.25), _suit_roughness(0.45), 0.35)
	var brass := _brass_mat()
	var copper := _copper_mat()
	var suit_root := _build_base_body(suit_mat, _iron_mat(), _iron_mat())
	# Fasce d'ottone che seguono il busto (petto, vita, cintura).
	for z: float in BRASS_BAND_Z:
		_add_mesh(suit_root, _torso_band(z, 0.05, 0.015), brass, Vector3.ZERO)
	# Collare d'ottone attorno al collo.
	var collar := TorusMesh.new()
	collar.inner_radius = 0.19
	collar.outer_radius = 0.30
	_add_mesh(suit_root, collar, brass, Vector3(0.0, 0.05, -0.70), Vector3(PI * 0.5, 0.0, 0.0), Vector3(1.05, 1.0, 0.85))
	# Bombole O2 in rame sulla parte bassa della schiena, sotto il motore.
	for side in [-1.0, 1.0]:
		var tank := CapsuleMesh.new()
		tank.radius = 0.09
		tank.height = 0.46
		_add_mesh(suit_root, tank, copper, Vector3(side * 0.17, 0.24, 0.24), Vector3(PI * 0.5, 0.0, 0.0))
		_add_mesh(suit_root, _cylinder(0.03, 0.06), brass, Vector3(side * 0.17, 0.24, 0.49), Vector3(PI * 0.5, 0.0, 0.0))
	# Spallacci a piastra e bracciali di rame sulle braccia.
	for arm: Node3D in _arm_pivots:
		var side := signf(arm.position.x)
		var outer := 0.0 if side > 0.0 else PI
		_add_mesh(arm, _arm_shell(-0.2, 0.14, 0.03, outer - 1.7, outer + 1.7), plate_mat, Vector3.ZERO).name = "Pauldron"
		_add_mesh(arm, _arm_shell(0.70, 0.98, 0.02, 0.0, TAU), copper, Vector3.ZERO).name = "Bracer"


## Casco steampunk: guscio color tela, visiera argentata altamente riflettente, bulloni d'ottone.
func _build_helmet() -> void:
	var visor_mat := StandardMaterial3D.new()
	visor_mat.albedo_color = VISOR_SILVER
	visor_mat.metallic = 0.95
	visor_mat.roughness = 0.08
	visor_mat.metallic_specular = 1.0
	visor_mat.emission_enabled = true
	visor_mat.emission = Color(1.0, 0.15, 0.08)
	visor_mat.emission_energy_multiplier = 0.0
	var shell_mat := _mat(_pal("suit", SUIT_COLOR).lightened(0.1), _suit_roughness(0.5), 0.2)
	var helmet := _build_base_helmet(shell_mat, visor_mat, "SilverVisor")
	for side in [-1.0, 1.0]:
		var hw := _helmet_section_at(0.0).y
		_add_mesh(helmet, _cylinder(0.05, 0.05), _brass_mat(), Vector3(side * (hw - 0.005), 0.0, 0.02), Vector3(0.0, 0.0, PI * 0.5))


## Ala steampunk a falco: braccio (spalla), ala media e punta con primarie appuntite.
## Centine e puntoni in ottone, membrana scura rivettata.
## Rotazione Euler della penna f-esima: apice del PrismMesh (+Y locale) in fuori (side * X)
## e all'indietro (+Z, bordo d'uscita), come le remiganti di un falco.
## Posa delle remiganti solidale con l'ultimo segmento: Primaries all'estremita' della catena,
## ruotato come il segmento rispetto alla sua freccia a riposo (meta "sweeps" del modello).
static func pose_primaries(wing: Node3D, chain_end: Vector3) -> void:
	var tip := wing.get_node_or_null("Primaries") as Node3D
	var sweeps: Array = wing.get_meta("sweeps", [])
	if tip == null or sweeps.is_empty():
		return
	var seg := wing.get_node_or_null("WingSegment_%d" % (sweeps.size() - 1)) as Node3D
	if seg == null:
		return
	var side: float = wing.get_meta("side", 1.0)
	tip.transform = Transform3D(seg.basis * Basis(Vector3.UP, -side * float(sweeps[sweeps.size() - 1])).inverse(), chain_end)


## La mesh della penna e' disegnata lungo il proprio +X: la rotazione su Y la porta in fuori
## (side * X) e all'indietro (+Z) con l'angolo del ventaglio.
static func primary_feather_rotation(side: float, f: int) -> Vector3:
	var a := PRIMARY_FAN_BASE + float(f) * PRIMARY_FAN_STEP
	return Vector3(0.0, -a if side > 0.0 else PI + a, 0.0)


## Membrana di un segmento: bordo d'attacco dritto, bordo d'uscita con un leggero incavo.
## Sborda di 0.03 m alle estremita' per coprire le giunzioni.
static func _segment_membrane(side: float, span: float, chord_root: float, chord_tip: float, thickness: float) -> ArrayMesh:
	var pts := PackedVector2Array()
	pts.append(Vector2(-0.03 * side, WING_LE_Z))
	pts.append(Vector2((span + 0.03) * side, WING_LE_Z))
	var n := 8
	for k in range(n + 1):
		var u := 1.0 - float(k) / float(n)
		var chord := lerpf(chord_root, chord_tip, u)
		var x := u * span
		if k == 0:
			x = span + 0.03
		elif k == n:
			x = -0.03
		pts.append(Vector2(x * side, WING_LE_Z + chord - WING_TE_SCALLOP * chord * sin(PI * u)))
	return MeshLoftScript.membrane(pts, thickness)


## Contorno di una penna lungo +X: radice larga, massimo a un terzo, punta arrotondata.
static func _feather_mesh(length: float, width: float, thickness: float) -> ArrayMesh:
	var right := PackedVector2Array()
	var k := 10
	for i in range(k + 1):
		var t := float(i) / float(k)
		var h: float
		if t <= 0.3:
			h = lerpf(0.8, 1.0, t / 0.3)
		else:
			h = sqrt(maxf(1.0 - pow((t - 0.3) / 0.7, 2.0), 0.0))
		right.append(Vector2(t * length, h * width * 0.5))
	var pts := PackedVector2Array()
	for p in right:
		pts.append(p)
	for i in range(right.size() - 2, -1, -1):
		pts.append(Vector2(right[i].x, -right[i].y))
	return MeshLoftScript.membrane(pts, thickness)


## Penne remiganti sotto Primaries (all'estremita' della catena): radici lungo l'ultimo segmento,
## sovrapposte, larghe quanto la corda di punta. Ritorna il nodo Primaries.
func _build_primaries(pivot: Node3D, side: float, chain_end: Vector3, last: Array, lengths: Array,
		membrane_mat: Material, shaft_mat: Material, thickness: float) -> Node3D:
	var tip := Node3D.new()
	tip.name = "Primaries"
	tip.position = chain_end
	pivot.add_child(tip)
	var span: float = last[0]
	var chord_root: float = last[1]
	var chord_tip: float = last[2]
	var seg_basis := Basis(Vector3.UP, -side * float(last[3]))
	# Radice del segmento nel riferimento di Primaries: la catena finisce a 0.95 dell'apertura.
	var seg_root := -(seg_basis * Vector3(side * span * 0.95, 0.0, 0.0))
	var marker_pos := Vector3.ZERO
	for f in range(PRIMARY_COUNT):
		var u := PRIMARY_ROOT_U0 - float(f) * PRIMARY_ROOT_STEP_M / span
		var chord := lerpf(chord_root, chord_tip, u)
		var root := seg_root + seg_basis * Vector3(side * span * u, 0.0, WING_LE_Z + chord * float(PRIMARY_ROOT_CHORD[f]))
		var length: float = lengths[f]
		var width := chord_tip * float(PRIMARY_WIDTH_K[f])
		var feather := _add_mesh(tip, _feather_mesh(length, width, thickness), membrane_mat, root, primary_feather_rotation(side, f))
		feather.name = "Feather_%d" % f
		if shaft_mat != null:
			# Stelo accanto alla penna (non figlio: le mesh non si annidano, vedi AviatorNpc._merge_group).
			var shaft := _add_mesh(tip, _cylinder(0.012, length * 0.85), shaft_mat, root, Vector3.ZERO)
			shaft.name = "Shaft_%d" % f
			shaft.transform = Transform3D(feather.basis, root) * Transform3D(Basis.from_euler(Vector3(0.0, 0.0, PI * 0.5)), Vector3(length * 0.43, thickness * 0.5, 0.0))
		if f == 0:
			marker_pos = root + feather.basis * Vector3(length, 0.0, 0.0)
	var tip_marker := Node3D.new()
	tip_marker.name = "WingTipRight" if side > 0.0 else "WingTipLeft"
	tip_marker.position = marker_pos
	tip.add_child(tip_marker)
	return tip


func _build_wing(side: float) -> Node3D:
	var pivot := Node3D.new()
	pivot.name = "WingRight" if side > 0.0 else "WingLeft"
	pivot.position = Vector3(side * 0.42, 0.2, -0.4)
	_body_pivot.add_child(pivot)
	var spans: Array = []
	var sweeps: Array = []
	var membrane := _mat(_pal("membrane", MEMBRANE_COLOR), 0.65, 0.1)
	var brass := _brass_mat()
	var rivet := _mat(BRASS_COLOR.lightened(0.25), 0.3, 0.9)

	var segments := STEAMPUNK_WING_SEGMENTS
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
		_add_mesh(seg, _segment_membrane(side, span, chord_root, chord_tip, 0.035), membrane, Vector3.ZERO).name = "Membrane"
		# Longherone di bordo d'attacco e centine in ottone lungo la corda locale.
		_add_mesh(seg, _box(Vector3(span, 0.06, 0.07)), brass, Vector3(side * span * 0.5, 0.025, WING_LE_Z + 0.04))
		for k in range(3):
			var u := 0.2 + 0.3 * k
			var x := side * span * u
			var c := lerpf(chord_root, chord_tip, u)
			_add_mesh(seg, _box(Vector3(0.035, 0.045, c * 0.9)), brass, Vector3(x, 0.03, WING_LE_Z + c * 0.47))
			_add_mesh(seg, _sphere(0.025), rivet, Vector3(x, 0.06, WING_LE_Z + 0.06))
		# Puntone diagonale.
		var chord := (chord_root + chord_tip) * 0.5
		var strut := _box(Vector3(span * 0.9, 0.03, 0.03))
		_add_mesh(seg, strut, brass, Vector3(side * span * 0.45, -0.05, chord * 0.3), Vector3(0.0, side * atan2(chord * 0.6, span), 0.0))
		root_x += span * cos(sweep) * 0.95
		root_z += span * sin(sweep) * 0.95
	# Penne remiganti: continuano il bordo d'uscita, con lo stelo d'ottone come le centine.
	_build_primaries(pivot, side, Vector3(side * root_x, 0.0, root_z), segments[segments.size() - 1],
		STEAMPUNK_PRIMARY_LENGTHS, membrane, brass, 0.025)
	pivot.set_meta("side", side)
	pivot.set_meta("spans", spans)
	pivot.set_meta("sweeps", sweeps)
	return pivot


## Motore flatpack ribassato aderente alla schiena: doppi ugelli piatti emissivi,
## alette di raffreddamento e tubi in rame, manometro d'ottone.
func _build_flatpack_engine() -> void:
	var engine := Node3D.new()
	engine.name = "FlatpackEngine"
	engine.position = Vector3(0.0, 0.42 + FLATPACK_SIZE.y * 0.5 - 0.1, ENGINE_Z)
	_body_pivot.add_child(engine)
	var hx := FLATPACK_SIZE.x * 0.5
	var hy := FLATPACK_SIZE.y * 0.5
	var hz := FLATPACK_SIZE.z * 0.5
	var shell := [Vector4(-hz, hx * 0.8, hy * 0.7, 0.0), Vector4(-hz + 0.07, hx, hy, 0.0),
		Vector4(hz - 0.07, hx, hy, 0.0), Vector4(hz, hx * 0.85, hy * 0.75, 0.0)]
	var body := _add_mesh(engine, MeshLoftScript.loft(shell, 24, FLATPACK_POWER), _iron_mat(), Vector3.ZERO)
	body.name = "FlatpackBody"
	# Piastra superiore e bordi d'ottone.
	_add_mesh(engine, _box(Vector3(FLATPACK_SIZE.x * 0.9, 0.02, FLATPACK_SIZE.z * 0.85)), _brass_mat(), Vector3(0.0, FLATPACK_SIZE.y * 0.5 + 0.01, 0.0))
	# Alette di raffreddamento in rame.
	for i in range(6):
		_add_mesh(engine, _box(Vector3(FLATPACK_SIZE.x * 0.8, 0.05, 0.02)), _copper_mat(), Vector3(0.0, FLATPACK_SIZE.y * 0.5 + 0.04, -0.3 + i * 0.12))
	# Doppi ugelli rettangolari emissivi.
	_engine_material = _mat(ENGINE_ALBEDO_COLOR, 0.3)
	_engine_material.emission_enabled = true
	_engine_material.emission = ENGINE_GLOW_COLOR
	_engine_material.emission_energy_multiplier = 0.2
	for side in [-1.0, 1.0]:
		var nozzle_x: float = side * FLATPACK_SIZE.x * 0.25
		_add_mesh(engine, _cylinder(0.09, 0.12), _copper_mat(), Vector3(nozzle_x, -0.01, FLATPACK_SIZE.z * 0.5 + 0.03), Vector3(PI * 0.5, 0.0, 0.0), Vector3(1.3, 1.0, 0.8))
		var glow := _add_mesh(engine, _cylinder(0.07, 0.02), _engine_material, Vector3(nozzle_x, -0.01, FLATPACK_SIZE.z * 0.5 + 0.09), Vector3(PI * 0.5, 0.0, 0.0), Vector3(1.3, 1.0, 0.8))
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
	_engine_light.light_color = ENGINE_GLOW_COLOR
	_engine_light.omni_range = 6.0
	_engine_light.light_energy = 0.0
	_engine_light.position = Vector3(0.0, 0.0, FLATPACK_SIZE.z * 0.5 + 0.6)
	engine.add_child(_engine_light)

# --- Variante d'alta quota (hi-tech): superfici lisce, niente ottone ---------------

func _accent_glow_mat(energy: float) -> StandardMaterial3D:
	var m := _mat(_pal("accent", Color.WHITE), 0.25, 0.1)
	m.emission_enabled = true
	m.emission = _pal("accent", Color.WHITE)
	m.emission_energy_multiplier = energy
	return m


## Tuta liscia e chiara: corpo comune, strisce d'accento, collare in grafite, zaino integrato.
func _build_suit_hitech() -> void:
	var suit_mat := _mat(_pal("suit", Color.WHITE), 0.35, 0.1)
	var graphite := _mat(GRAPHITE_COLOR, 0.3, 0.4)
	var accent := _mat(_pal("accent", Color.WHITE), 0.3, 0.2)
	var suit_root := _build_base_body(suit_mat, graphite, graphite)
	# Strisce d'accento sui fianchi, dall'ascella all'anca, a filo della tuta.
	for angle: float in [0.0, PI]:
		_add_mesh(suit_root, _torso_stripe(-0.52, 0.34, angle, 0.09, 0.006), accent, Vector3.ZERO).name = "AccentStripe"
	var collar := TorusMesh.new()
	collar.inner_radius = 0.19
	collar.outer_radius = 0.28
	_add_mesh(suit_root, collar, graphite, Vector3(0.0, 0.04, -0.70), Vector3(PI * 0.5, 0.0, 0.0), Vector3(1.05, 1.0, 0.85))
	# Zaino di supporto vitale integrato: placca dorsale che segue la schiena.
	_add_mesh(suit_root, _torso_stripe(-0.50, 0.30, PI * 0.5, 0.75, 0.03), suit_mat, Vector3.ZERO).name = "LifePack"


## Casco liscio con visiera scura a specchio.
func _build_helmet_hitech() -> void:
	var visor_mat := StandardMaterial3D.new()
	visor_mat.albedo_color = Color(0.05, 0.06, 0.08)
	visor_mat.metallic = 0.9
	visor_mat.roughness = 0.05
	visor_mat.metallic_specular = 1.0
	visor_mat.emission_enabled = true
	visor_mat.emission = Color(1.0, 0.15, 0.08)
	visor_mat.emission_energy_multiplier = 0.0
	_build_base_helmet(_mat(_pal("suit", Color.WHITE), 0.3, 0.1), visor_mat, "DarkVisor")


## Ala d'alta quota: alto allungamento, membrana sottile scura, longherone in grafite e
## bordo d'attacco luminoso nel colore d'accento. Stessa struttura di nodi della steampunk.
func _build_wing_hitech(side: float) -> Node3D:
	var pivot := Node3D.new()
	pivot.name = "WingRight" if side > 0.0 else "WingLeft"
	pivot.position = Vector3(side * 0.42, 0.2, -0.4)
	_body_pivot.add_child(pivot)
	var spans: Array = []
	var sweeps: Array = []
	var membrane := _mat(_pal("membrane", GRAPHITE_COLOR), 0.3, 0.3)
	var spar := _mat(GRAPHITE_COLOR, 0.25, 0.6)
	var edge := _accent_glow_mat(1.2)
	var root_x := 0.0
	var root_z := 0.0
	for i in range(HITECH_WING_SEGMENTS.size()):
		var def: Array = HITECH_WING_SEGMENTS[i]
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
		_add_mesh(seg, _segment_membrane(side, span, chord_root, chord_tip, 0.02), membrane, Vector3.ZERO).name = "Membrane"
		_add_mesh(seg, _box(Vector3(span, 0.045, 0.06)), spar, Vector3(side * span * 0.5, 0.015, WING_LE_Z + 0.06))
		_add_mesh(seg, _box(Vector3(span, 0.02, 0.025)), edge, Vector3(side * span * 0.5, 0.0, WING_LE_Z + 0.02))
		root_x += span * cos(sweep) * 0.95
		root_z += span * sin(sweep) * 0.95
	# Punta: lamelle lunghe e sottili (stessi nomi delle remiganti per le pose e i danni).
	_build_primaries(pivot, side, Vector3(side * root_x, 0.0, root_z), HITECH_WING_SEGMENTS[HITECH_WING_SEGMENTS.size() - 1],
		HITECH_PRIMARY_LENGTHS, membrane, null, 0.015)
	pivot.set_meta("side", side)
	pivot.set_meta("spans", spans)
	pivot.set_meta("sweeps", sweeps)
	return pivot


## Gondola motore affusolata in grafite con ugelli luminosi nel colore d'accento.
func _build_engine_hitech() -> void:
	var engine := Node3D.new()
	engine.name = "FlatpackEngine"
	engine.position = Vector3(0.0, 0.42, ENGINE_Z)
	_body_pivot.add_child(engine)
	var pod := CapsuleMesh.new()
	pod.radius = 0.2
	pod.height = 0.95
	var body := _add_mesh(engine, pod, _mat(GRAPHITE_COLOR, 0.25, 0.5), Vector3.ZERO, Vector3(PI * 0.5, 0.0, 0.0), Vector3(1.6, 0.7, 1.0))
	body.name = "FlatpackBody"
	_engine_material = _mat(ENGINE_ALBEDO_COLOR, 0.3)
	_engine_material.emission_enabled = true
	_engine_material.emission = ENGINE_GLOW_COLOR
	_engine_material.emission_energy_multiplier = 0.2
	for side in [-1.0, 1.0]:
		var glow := _add_mesh(engine, _cylinder(0.07, 0.03), _engine_material, Vector3(side * 0.16, 0.0, 0.5), Vector3(PI * 0.5, 0.0, 0.0))
		glow.name = "Nozzle_%s" % ("R" if side > 0.0 else "L")
	var plume_origin := Node3D.new()
	plume_origin.name = "PlumeOrigin"
	plume_origin.position = Vector3(0.0, 0.0, 0.58)
	engine.add_child(plume_origin)
	_engine_light = OmniLight3D.new()
	_engine_light.light_color = ENGINE_GLOW_COLOR
	_engine_light.omni_range = 6.0
	_engine_light.light_energy = 0.0
	_engine_light.position = Vector3(0.0, 0.0, 1.1)
	engine.add_child(_engine_light)


## Scia del motore sotto origin (PlumeOrigin): cono additivo condiviso, spento all'inizio.
## Ruotato di +90 gradi su X: la base (-Y) va sull'ugello, la punta (+Y) indietro (+Z).
static func build_plume(origin: Node3D) -> MeshInstance3D:
	if origin == null:
		return null
	if _plume_mat == null:
		_plume_mat = StandardMaterial3D.new()
		_plume_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_plume_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_plume_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		_plume_mat.albedo_color = PLUME_COLOR
		_plume_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var cone := CylinderMesh.new()
	cone.top_radius = 0.0
	cone.bottom_radius = PLUME_RADIUS_M
	cone.height = PLUME_LENGTH_M
	cone.radial_segments = 8
	cone.rings = 0
	var plume := MeshInstance3D.new()
	plume.name = "Plume"
	plume.mesh = cone
	plume.material_override = _plume_mat
	plume.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	plume.rotation = Vector3(PI * 0.5, 0.0, 0.0)
	plume.position = Vector3(0.0, 0.0, PLUME_LENGTH_M * 0.5)
	plume.visible = false
	origin.add_child(plume)
	return plume


## Risposta del motore alla spinta [0, 1], identica per pilota e NPC: ugelli da brace (0.2) a
## pieni (4.2) e scia visibile sopra PLUME_THRUST_MIN, lunga in proporzione alla spinta.
static func apply_engine_thrust(thrust: float, engine_mat: StandardMaterial3D, plume: MeshInstance3D) -> void:
	var t := clampf(thrust if not is_nan(thrust) else 0.0, 0.0, 1.0)
	if engine_mat != null:
		engine_mat.emission_energy_multiplier = 0.2 + t * 4.0
	if plume != null:
		plume.visible = t > PLUME_THRUST_MIN
		var len_k := maxf(t, 0.05)
		plume.scale = Vector3(1.0, len_k, 1.0)
		plume.position = Vector3(0.0, 0.0, PLUME_LENGTH_M * 0.5 * len_k)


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
