class_name RadarMinimap
extends Control
## Minimappa radar *heading-up* in stile strumento d'ottone: anelli di distanza,
## habitat con indicatore di quota relativa, echi di tempeste/vortici, organismi
## dell'ecosistema (wild floaters e harvesters) e freccia del vento.
##
## Convenzione: heading 0 = muso verso -Z (Nord). In alto sul radar c'e' sempre il muso.

const RADAR_SIZE: Vector2 = Vector2(180.0, 180.0)
const RADAR_RANGE_M: float = 1400.0
const RADAR_RADIUS_PX: float = 78.0
const ALT_DELTA_THRESHOLD_KM: float = 0.3
const WORLD_Y_PER_KM: float = preload("res://src/atmosphere_model.gd").WORLD_Y_PER_KM
const ALTITUDE_MIN_KM: float = 40.0

const BRASS: Color = Color(0.85, 0.66, 0.3)
const BRASS_DARK: Color = Color(0.45, 0.32, 0.14)
const SCREEN_BG: Color = Color(0.06, 0.09, 0.07, 0.88)
const SCREEN_LINE: Color = Color(0.45, 0.85, 0.55, 0.45)
## Tavolozza di leggibilita': in primo piano habitat (chiari, tutti uguali) e tempeste (l'unico
## rosso); correnti e organismi restano uno sfondo tenue.
const HAB_COLOR: Color = Color(0.95, 0.9, 0.77)
const HAB_FILL: Color = Color(0.1, 0.07, 0.03)
const ALT_UP_COLOR: Color = Color(0.5, 0.82, 1.0)
const ALT_DOWN_COLOR: Color = Color(1.0, 0.62, 0.42)
const STORM_FILL: Color = Color(0.75, 0.22, 0.17, 0.28)
const STORM_RING: Color = Color(1.0, 0.35, 0.24)
const BOLT_COLOR: Color = Color(1.0, 0.83, 0.3)
const CURRENT_COLOR: Color = Color(0.54, 0.63, 0.69, 0.5)
const CELL_COLORS: Dictionary = {
	"storm_vortex": STORM_FILL,
	"updraft": CURRENT_COLOR,
	"downdraft": CURRENT_COLOR,
}
## Organismi: puntini spenti (sfondo).
const FLOATER_BLIP_COLOR: Color = Color(0.48, 0.54, 0.35, 0.6)
const HARVESTER_BLIP_COLOR: Color = Color(0.42, 0.55, 0.52, 0.6)
## Habitat in portata con il nome scritto accanto (i piu' vicini).
const LABEL_COUNT: int = 3
## Sotto questa distanza dal centro (px) l'habitat sta sotto l'icona del pilota: niente nome
## (lo dice gia' l'etichetta TARGET dell'HUD).
const LABEL_MIN_CENTER_PX: float = 10.0
const LABEL_FONT_SIZE: int = 9
const ORGANISM_BLIP_MIN_PX: float = 1.8
const ORGANISM_BLIP_MAX_PX: float = 4.0

## Proiezioni dell'ultimo aggiornamento (per HUD e test).
var last_blips: Array = []
var last_cell_blips: Array = []
var last_organism_blips: Array = []
## Bersaglio selezionato con TAB: {"offset", "clamped", "name"} oppure {}.
var last_selected_blip: Dictionary = {}
const TARGET_RETICLE: Color = Color(1.0, 0.84, 0.35)
var wind_offset: Vector2 = Vector2.ZERO
## Moltiplicatore della portata (upgrade maser/radar; 1.0 = baseline).
var range_multiplier: float = 1.0

var _player_pos: Vector3 = Vector3.ZERO
var _heading_deg: float = 0.0
var _wind_speed: float = 0.0


func _ready() -> void:
	custom_minimum_size = RADAR_SIZE
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = false


## Portata effettiva in metri: RADAR_RANGE_M * range_multiplier (non finito o <= 0 -> baseline).
func effective_range_m() -> float:
	if is_nan(range_multiplier) or is_inf(range_multiplier) or range_multiplier <= 0.0:
		return RADAR_RANGE_M
	return RADAR_RANGE_M * range_multiplier


func update_radar(
	player_pos: Vector3,
	heading_deg: float,
	stations: Array,
	weather_cells: Array = [],
	wind_speed_ms: float = 0.0,
	organisms: Array = [],
	selected_target: Node3D = null
) -> void:
	_player_pos = player_pos
	_heading_deg = 0.0 if is_nan(heading_deg) else heading_deg
	_wind_speed = 0.0 if is_nan(wind_speed_ms) else wind_speed_ms
	var player_xz := Vector2(player_pos.x, player_pos.z)
	var range_m := effective_range_m()
	var player_alt := ALTITUDE_MIN_KM + player_pos.y / WORLD_Y_PER_KM

	last_blips.clear()
	for s in stations:
		if s == null or not is_instance_valid(s):
			continue
		var node := s as Node3D
		if node == null:
			continue
		var p := node.global_position if node.is_inside_tree() else node.position
		var proj := project_to_radar(player_xz, _heading_deg, Vector2(p.x, p.z), range_m)
		var st_alt := float(node.get("alt_km")) if node.get("alt_km") != null else player_alt
		var color: Variant = node.get("beacon_color")
		last_blips.append({
			"name": str(node.get("display_name")) if node.get("display_name") != null else str(node.name),
			"offset": proj["offset"],
			"clamped": proj["clamped"],
			"distance_m": proj["distance_m"],
			"delta_glyph": altitude_glyph(st_alt - player_alt),
			"color": color if color is Color else Color.WHITE,
		})

	var flags := label_flags(last_blips, LABEL_COUNT)
	for i in last_blips.size():
		(last_blips[i] as Dictionary)["label"] = flags[i]

	last_cell_blips.clear()
	for c in weather_cells:
		if not (c is Dictionary):
			continue
		var xz: Variant = c.get("pos_xz", Vector2.ZERO)
		var cxz: Vector2 = xz if xz is Vector2 else Vector2.ZERO
		var proj := project_to_radar(player_xz, _heading_deg, cxz, range_m)
		last_cell_blips.append({
			"kind": str(c.get("kind", "")),
			"offset": proj["offset"],
			"clamped": proj["clamped"],
			"radius_px": float(c.get("radius_m", 100.0)) * RADAR_RADIUS_PX / range_m,
			# Tempesta col centro fuori portata ma il bordo dentro: segnalata sul bordo del radar.
			"edge_in_range": bool(proj["clamped"]) and str(c.get("kind", "")) == "storm_vortex"
				and float(proj["distance_m"]) - float(c.get("radius_m", 100.0)) <= range_m,
		})

	last_organism_blips.clear()
	for o in organisms:
		if o == null or not is_instance_valid(o):
			continue
		var onode := o as Node3D
		if onode == null:
			continue
		var op := onode.global_position if onode.is_inside_tree() else onode.position
		var oproj := project_to_radar(player_xz, _heading_deg, Vector2(op.x, op.z), range_m)
		var kind := str(onode.get("organism_kind")) if onode.get("organism_kind") != null else "wild_floater"
		var o_alt := float(onode.get("alt_km")) if onode.get("alt_km") != null else player_alt
		var o_radius := float(onode.get("radius_m")) if onode.get("radius_m") != null else 10.0
		last_organism_blips.append({
			"kind": kind,
			"offset": oproj["offset"],
			"clamped": oproj["clamped"],
			"radius_m": o_radius,
			"delta_glyph": altitude_glyph(o_alt - player_alt),
			"color": HARVESTER_BLIP_COLOR if kind == "harvester" else FLOATER_BLIP_COLOR,
		})

	last_selected_blip = {}
	if selected_target != null and is_instance_valid(selected_target):
		var tp := selected_target.global_position if selected_target.is_inside_tree() else selected_target.position
		var tproj := project_to_radar(player_xz, _heading_deg, Vector2(tp.x, tp.z), range_m)
		var tname: Variant = selected_target.get("display_name")
		last_selected_blip = {
			"offset": tproj["offset"],
			"clamped": tproj["clamped"],
			"name": str(tname) if tname != null else str(selected_target.name),
		}

	# Il vento di super-rotazione soffia verso +X (Est): direzione nel riferimento del radar.
	wind_offset = rotate_world_dir(Vector2(1.0, 0.0), _heading_deg)
	queue_redraw()


## Flag paralleli ai blip: true per i `count` piu' vicini tra quelli dentro la portata.
static func label_flags(blips: Array, count: int) -> Array:
	var flags: Array = []
	var inside: Array = []
	for i in blips.size():
		flags.append(false)
		var b: Dictionary = blips[i]
		var off: Variant = b.get("offset", null)
		if bool(b.get("clamped", false)) or (off is Vector2 and (off as Vector2).length() < LABEL_MIN_CENTER_PX):
			continue
		inside.append(i)
	inside.sort_custom(func(a: int, b: int) -> bool: return float(blips[a]["distance_m"]) < float(blips[b]["distance_m"]))
	for k in mini(count, inside.size()):
		flags[inside[k]] = true
	return flags


## Origine del nome (relativa al centro del radar): sotto l'habitat, verso il centro dello
## schermo del radar, cosi' non esce dal bordo destro dello schermo.
static func label_origin(offset: Vector2, text_width: float) -> Vector2:
	if offset.x > 0.0:
		return Vector2(offset.x - 8.0 - text_width, offset.y + 15.0)
	return Vector2(offset.x + 8.0, offset.y + 15.0)


## Rosso "da tempesta": riservato alle celle temporalesche.
static func is_red(c: Color) -> bool:
	return c.r > 0.6 and c.g < 0.4 and c.b < 0.4


## Proietta un punto XZ del mondo sul radar heading-up.
static func project_to_radar(
	player_xz: Vector2,
	heading_deg: float,
	target_xz: Vector2,
	range_m: float = RADAR_RANGE_M,
	radius_px: float = RADAR_RADIUS_PX
) -> Dictionary:
	var d := target_xz - player_xz
	var distance := d.length()
	if is_nan(distance) or range_m <= 0.0 or radius_px <= 0.0:
		return {"offset": Vector2.ZERO, "clamped": false, "distance_m": 0.0 if is_nan(distance) else distance}
	var offset := rotate_world_dir(d, heading_deg) * (radius_px / range_m)
	var clamped := distance > range_m
	if clamped and offset.length_squared() > 0.0:
		offset = offset.normalized() * radius_px
	return {"offset": offset, "clamped": clamped, "distance_m": distance}


## Ruota un vettore XZ del mondo nel riferimento del radar (x = destra, y = giu' sullo schermo).
static func rotate_world_dir(d: Vector2, heading_deg: float) -> Vector2:
	var h := deg_to_rad(0.0 if is_nan(heading_deg) else heading_deg)
	var fwd := Vector2(sin(h), -cos(h))
	var right := Vector2(cos(h), sin(h))
	return Vector2(d.dot(right), -d.dot(fwd))


## Raggio del blip proporzionale alla taglia dell'organismo (4..30 m -> 1.8..4 px).
static func organism_blip_px(radius_m: float) -> float:
	var r := 10.0 if is_nan(radius_m) else radius_m
	var t := clampf((r - 4.0) / 26.0, 0.0, 1.0)
	return lerpf(ORGANISM_BLIP_MIN_PX, ORGANISM_BLIP_MAX_PX, t)


static func altitude_glyph(delta_km: float) -> String:
	if delta_km > ALT_DELTA_THRESHOLD_KM:
		return "^"
	if delta_km < -ALT_DELTA_THRESHOLD_KM:
		return "v"
	return "="


func _draw() -> void:
	var center := size * 0.5
	var r := RADAR_RADIUS_PX
	var font := ThemeDB.fallback_font

	# Cornice d'ottone con rivetti.
	draw_circle(center, r + 10.0, BRASS_DARK)
	draw_arc(center, r + 9.0, 0.0, TAU, 64, BRASS, 3.0, true)
	draw_arc(center, r + 3.0, 0.0, TAU, 64, BRASS.darkened(0.2), 2.0, true)
	for i in range(12):
		var a := TAU * float(i) / 12.0
		draw_circle(center + Vector2(cos(a), sin(a)) * (r + 6.0), 1.6, BRASS.lightened(0.3))
	draw_circle(center, r, SCREEN_BG)

	# Anelli di distanza e croce.
	for k in [0.33, 0.66, 1.0]:
		draw_arc(center, r * k, 0.0, TAU, 48, SCREEN_LINE, 1.0, true)
	draw_line(center + Vector2(-r, 0.0), center + Vector2(r, 0.0), SCREEN_LINE, 1.0)
	draw_line(center + Vector2(0.0, -r), center + Vector2(0.0, r), SCREEN_LINE, 1.0)

	# Correnti (sfondo tenue) prima, poi le tempeste in rosso sopra.
	for c in last_cell_blips:
		if bool(c["clamped"]) or str(c["kind"]) == "storm_vortex":
			continue
		var cpos: Vector2 = center + c["offset"]
		var crad := clampf(float(c["radius_px"]), 3.0, r)
		_draw_dashed_ring(cpos, crad, CURRENT_COLOR, 1.0, 14)
		_draw_current_arrow(cpos, str(c["kind"]) == "updraft")
	for c in last_cell_blips:
		if bool(c.get("edge_in_range", false)):
			var a := (c["offset"] as Vector2).angle()
			draw_arc(center, r - 2.0, a - 0.22, a + 0.22, 8, STORM_RING, 4.0, true)
			continue
		if bool(c["clamped"]) or str(c["kind"]) != "storm_vortex":
			continue
		var spos: Vector2 = center + c["offset"]
		var srad := clampf(float(c["radius_px"]), 3.0, r)
		draw_circle(spos, srad, STORM_FILL)
		_draw_dashed_ring(spos, srad, STORM_RING, 2.0, 16)
		_draw_bolt(spos, minf(srad, 10.0))

	# Nord (ruota con il muso).
	var north := rotate_world_dir(Vector2(0.0, -1.0), _heading_deg) * (r - 8.0)
	if font != null:
		draw_string(font, center + north + Vector2(-4.0, 5.0), "N", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, BRASS.lightened(0.3))

	# Freccia del vento di super-rotazione (sottile, in secondo piano).
	if _wind_speed > 0.0:
		var dir := wind_offset.normalized() if wind_offset.length_squared() > 0.0 else Vector2.RIGHT
		var base := center - dir * (r * 0.75)
		var tip := base + dir * clampf(_wind_speed / 108.0, 0.2, 1.0) * r * 0.5
		var wc := Color(0.9, 0.95, 1.0, 0.5)
		draw_line(base, tip, wc, 1.5)
		draw_line(tip, tip - dir.rotated(0.5) * 6.0, wc, 1.5)
		draw_line(tip, tip - dir.rotated(-0.5) * 6.0, wc, 1.5)

	# Organismi: puntini spenti (sotto gli habitat).
	for o in last_organism_blips:
		if bool(o["clamped"]):
			continue
		draw_circle(center + o["offset"], organism_blip_px(float(o["radius_m"])) * 0.6, o["color"])

	# Habitat: esagoni chiari tutti uguali, freccia di quota, nome dei piu' vicini.
	for b in last_blips:
		var pos: Vector2 = center + b["offset"]
		if bool(b["clamped"]):
			var out := (b["offset"] as Vector2).normalized() if (b["offset"] as Vector2).length_squared() > 0.0 else Vector2.UP
			_draw_triangle(center + out * (r - 4.0), out, 4.0, Color(HAB_COLOR, 0.6))
			continue
		_draw_hexagon(pos, 5.0)
		var glyph := str(b["delta_glyph"])
		if glyph == "^":
			_draw_triangle(pos + Vector2(9.0, 0.0), Vector2.UP, 3.5, ALT_UP_COLOR)
		elif glyph == "v":
			_draw_triangle(pos + Vector2(9.0, 0.0), Vector2.DOWN, 3.5, ALT_DOWN_COLOR)

	# Mirino dorato a 4 tacche sul bersaglio selezionato (anche se clampato sul bordo).
	if not last_selected_blip.is_empty():
		var tpos: Vector2 = center + last_selected_blip["offset"]
		draw_arc(tpos, 8.0, 0.0, TAU, 20, TARGET_RETICLE, 1.5, true)
		for k in range(4):
			var d := Vector2.RIGHT.rotated(PI * 0.5 * float(k))
			draw_line(tpos + d * 5.0, tpos + d * 11.0, TARGET_RETICLE, 1.5)

	# Pilota al centro, muso in alto.
	draw_colored_polygon(PackedVector2Array([
		center + Vector2(0.0, -7.0), center + Vector2(5.0, 5.0), center + Vector2(-5.0, 5.0)
	]), Color(1.0, 0.85, 0.5))

	# Nomi dei piu' vicini per ultimi: sopra pilota, mirino e tempeste, con contorno scuro.
	if font != null:
		for b in last_blips:
			if not bool(b.get("label", false)):
				continue
			var label := str(b["name"])
			if label.length() > 14:
				label = label.substr(0, 13) + "."
			var w := font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, LABEL_FONT_SIZE).x
			var at := center + label_origin(b["offset"], w)
			draw_string_outline(font, at, label, HORIZONTAL_ALIGNMENT_LEFT, -1, LABEL_FONT_SIZE, 3, Color(0.0, 0.0, 0.0, 0.85))
			draw_string(font, at, label, HORIZONTAL_ALIGNMENT_LEFT, -1, LABEL_FONT_SIZE, HAB_COLOR)


# --- Primitive di disegno ---------------------------------------------------------------

func _draw_hexagon(pos: Vector2, rad: float) -> void:
	var pts := PackedVector2Array()
	for k in 6:
		var a := PI / 6.0 + TAU * float(k) / 6.0
		pts.append(pos + Vector2(cos(a), sin(a)) * rad)
	draw_colored_polygon(pts, HAB_FILL)
	pts.append(pts[0])
	draw_polyline(pts, HAB_COLOR, 1.5, true)


## Triangolo pieno con la punta verso `dir`.
func _draw_triangle(pos: Vector2, dir: Vector2, rad: float, col: Color) -> void:
	var side := Vector2(-dir.y, dir.x)
	draw_colored_polygon(PackedVector2Array([pos + dir * rad, pos - dir * rad * 0.6 + side * rad, pos - dir * rad * 0.6 - side * rad]), col)


func _draw_dashed_ring(pos: Vector2, rad: float, col: Color, width: float, dashes: int) -> void:
	var step := TAU / float(dashes)
	for k in dashes:
		var a0 := step * float(k)
		draw_arc(pos, rad, a0, a0 + step * 0.6, 4, col, width, true)


func _draw_bolt(pos: Vector2, size_px: float) -> void:
	var s := size_px / 10.0
	draw_polyline(PackedVector2Array([pos + Vector2(-3.0, -9.0) * s, pos + Vector2(2.0, -1.5) * s,
		pos + Vector2(-2.0, 0.5) * s, pos + Vector2(3.0, 9.0) * s]), BOLT_COLOR, 2.0, true)


## Freccia tenue: su per le correnti ascendenti, giu' per le discendenti.
func _draw_current_arrow(pos: Vector2, up: bool) -> void:
	var d := Vector2.UP if up else Vector2.DOWN
	draw_line(pos - d * 5.0, pos + d * 5.0, CURRENT_COLOR, 1.5)
	draw_line(pos + d * 5.0, pos + d * 1.5 + Vector2(3.0, 0.0), CURRENT_COLOR, 1.5)
	draw_line(pos + d * 5.0, pos + d * 1.5 - Vector2(3.0, 0.0), CURRENT_COLOR, 1.5)
