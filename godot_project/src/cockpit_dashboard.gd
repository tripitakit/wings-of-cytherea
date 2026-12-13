class_name CockpitDashboard
extends Control
## Cruscotto in ottone (248x492 px) nella parte alta del pannello laterale (InstrumentPanel):
## - sei quadranti grandi in tre file da due: assetto | quota, velocita' all'aria | velocita'
##   verticale, spinta | temperatura;
## - tre righe di testo: vento, acido; angolo d'attacco (STALL lampeggiante), pressione; ali, motore;
## - quattro barre della tuta (energia, ossigeno + pallone, calore, usura acido) e targa del pallone.
## Nessuno sfondo proprio: lo disegna il pannello. La geometria riusa gli helper di FlightInstruments.

const FlightInstrumentsScript := preload("res://src/flight_instruments.gd")

const DASHBOARD_SIZE: Vector2 = Vector2(248.0, 492.0)
const ALT_MIN_KM: float = 40.0
const ALT_MAX_KM: float = 70.0
const ZONE_BANDS: Array = [
	{"name": "LETHAL_HEAT", "min_km": 40.0, "max_km": 44.0, "color": Color(0.92, 0.18, 0.12)},
	{"name": "UNDERCLOUDS", "min_km": 44.0, "max_km": 49.0, "color": Color(0.95, 0.52, 0.16)},
	{"name": "TEMPERATE", "min_km": 49.0, "max_km": 59.0, "color": Color(0.28, 0.82, 0.42)},
	{"name": "HIGH_CHARTER", "min_km": 59.0, "max_km": 63.8, "color": Color(0.45, 0.78, 0.95)},
	{"name": "RAREFACTION", "min_km": 63.8, "max_km": 70.0, "color": Color(0.75, 0.3, 0.85)},
]

const AIRSPEED_MAX_MS: float = 75.0
const TEMP_MIN_C: float = -45.0
const TEMP_MAX_C: float = 145.0
const TEMP_WARN_C: float = 80.0
const TEMP_LETHAL_C: float = 117.0
const WIND_MAX_MS: float = 115.0
const GAUGE_SWEEP_DEG: float = 240.0
const HORIZON_CENTER: Vector2 = Vector2(62.0, 50.0)
const HORIZON_RADIUS_PX: float = 36.0
const PIXELS_PER_DEG: float = 1.2

const PANEL_BG: Color = Color(0.07, 0.045, 0.02, 0.5)
const BRASS: Color = Color(0.85, 0.66, 0.3)
const BRASS_DARK: Color = Color(0.36, 0.25, 0.1)
const TEXT: Color = Color(1.0, 0.93, 0.8)
const SKY: Color = Color(0.86, 0.66, 0.36)
const DEPTHS: Color = Color(0.36, 0.2, 0.09)
const BAND: Color = Color(0.35, 1.0, 0.45, 0.45)
const OK_GREEN: Color = Color(0.4, 1.0, 0.5)
const ALERT_RED: Color = Color(1.0, 0.3, 0.2)
const AMBER: Color = Color(1.0, 0.72, 0.2)
const ENERGY_BLUE: Color = Color(0.35, 0.75, 1.0)
const OXYGEN_GREEN: Color = Color(0.25, 0.9, 0.6)
const BALLOON_GOLD: Color = Color(1.0, 0.68, 0.2)
const ACID_YELLOW: Color = Color(0.82, 0.95, 0.25)
## Sei quadranti grandi: due colonne, tre file.
const BIG_DIAL_RADIUS: float = 36.0
const DIAL_COL_XS: Array = [62.0, 186.0]
const DIAL_ROW_YS: Array = [50.0, 148.0, 246.0]
const DIAL_BEZEL: float = 3.0
## Velocita' verticale: zero a ore 9, +-VARIO_RANGE_MS su +-150 gradi.
const VSI_SWEEP_DEG: float = 150.0
const INFO_LINE_YS: Array = [328.0, 348.0, 368.0]
const DIVIDER_SUIT_Y: float = 380.0
## Corpi dei testi (px): valore e etichetta dei quadranti, righe di testo, barre della tuta, targa.
const VALUE_FONT: int = 16
const VSI_VALUE_FONT: int = 13
const LABEL_FONT: int = 11
const LABEL_WIDTH: float = 120.0
const INFO_FONT: int = 13
const SUIT_LABEL_FONT: int = 11
const SUIT_VALUE_FONT: int = 13
const PLAQUE_FONT: int = 12
## Barre della tuta (solo la barra: etichetta e valore stanno nei 16 px sopra).
const SUIT_BAR_RECTS: Array = [Rect2(14.0, 402.0, 104.0, 10.0), Rect2(130.0, 402.0, 104.0, 10.0),
	Rect2(14.0, 436.0, 104.0, 10.0), Rect2(130.0, 436.0, 104.0, 10.0)]
const BALLOON_PLAQUE_RECT: Rect2 = Rect2(14.0, 458.0, 220.0, 22.0)
const STALL_BLINK_HZ: float = 2.0
const INFO_SEP: String = "  ·  "
## Lunetta aperta nella bocca inferiore dell'arco (rad oltre la scala): valore ed etichetta restano liberi.
const BEZEL_MOUTH_MARGIN: float = 0.12
const BALLOON_MIN_O2_PCT: float = 16.0
## Prestazioni: ridisegno al massimo a 30 Hz e solo se cambia qualcosa di visibile (visual_key).
const REDRAW_INTERVAL_S: float = 1.0 / 30.0

## Emesso a ogni ridisegno chiesto: il pannello aggiorna una volta la texture del cruscotto.
signal redraw_requested

var last_data: Dictionary = {}
var alt_km: float = 52.0
var pitch_deg: float = 0.0
var roll_deg: float = 0.0
var vertical_speed: float = 0.0
var aoa_deg: float = 0.0
var is_stalled_aoa: bool = false
var is_flying: bool = false
var airspeed: float = 0.0
var thrust: float = 0.0
var temp_c: float = 20.0
var wind_speed_ms: float = 65.0
var acid_intensity: float = 0.0
var pressure_bar: float = 1.0
var energy: float = 100.0
var oxygen: float = 100.0
var balloon_stored_o2: float = 0.0
var balloon_active: bool = false
var suit_heat: float = 0.0
var acid_wear: float = 0.0
var wing_integrity: float = 100.0
var engine_integrity: float = 100.0
var redraws_requested: int = 0
var _next_redraw_us: int = 0
var _drawn_key: PackedInt32Array = PackedInt32Array()


func _ready() -> void:
	custom_minimum_size = DASHBOARD_SIZE
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func update_from_telemetry(data: Dictionary) -> void:
	last_data = data
	var atmo: Dictionary = data.get("atmo", {}) if data.get("atmo", {}) is Dictionary else {}
	alt_km = _num(data.get("alt_km", alt_km), alt_km)
	pitch_deg = _num(data.get("pitch_deg", 0.0), 0.0)
	roll_deg = _num(data.get("roll_deg", 0.0), 0.0)
	vertical_speed = _num(data.get("vertical_speed", 0.0), 0.0)
	aoa_deg = _num(data.get("aoa_deg", 0.0), 0.0)
	is_stalled_aoa = bool(data.get("is_stalled_aoa", false))
	is_flying = int(_num(data.get("state", 1), 1.0)) == 1
	airspeed = _num(data.get("airspeed", 0.0), 0.0)
	thrust = clampf(_num(data.get("thrust", 0.0), 0.0), 0.0, 1.0)
	temp_c = _num(atmo.get("temp_c", temp_c), temp_c)
	wind_speed_ms = _num(atmo.get("wind_speed_ms", wind_speed_ms), wind_speed_ms)
	acid_intensity = clampf(_num(atmo.get("acid_intensity", 0.0), 0.0), 0.0, 1.0)
	pressure_bar = _num(atmo.get("pressure_bar", pressure_bar), pressure_bar)
	energy = clampf(_num(data.get("energy", energy), energy), 0.0, 100.0)
	oxygen = clampf(_num(data.get("oxygen", oxygen), oxygen), 0.0, 100.0)
	balloon_stored_o2 = clampf(_num(data.get("balloon_stored_o2", 0.0), 0.0), 0.0, 100.0)
	balloon_active = bool(data.get("balloon_active", false))
	suit_heat = clampf(_num(data.get("suit_heat", 0.0), 0.0), 0.0, 100.0)
	acid_wear = clampf(_num(data.get("acid_wear", 0.0), 0.0), 0.0, 100.0)
	wing_integrity = clampf(_num(data.get("wing_integrity", 100.0), 100.0), 0.0, 100.0)
	engine_integrity = clampf(_num(data.get("engine_integrity", 100.0), 100.0), 0.0, 100.0)
	_request_redraw()


func _request_redraw() -> void:
	var now := Time.get_ticks_usec()
	if now < _next_redraw_us:
		return
	var key := visual_key(float(now) / 1e6)
	if key == _drawn_key:
		return
	_drawn_key = key
	_next_redraw_us = now + int(REDRAW_INTERVAL_S * 1e6)
	redraws_requested += 1
	queue_redraw()
	redraw_requested.emit()


## Tutto cio' che il disegno mostra, arrotondato sotto la precisione visibile (assetto a 0.1°,
## il resto a 0.01) piu' la fase del lampeggio STALL: chiave uguale = stessa immagine.
func visual_key(time_s: float) -> PackedInt32Array:
	var tenths := [pitch_deg, roll_deg, aoa_deg]
	var hundredths := [alt_km, vertical_speed, airspeed, thrust * 100.0, temp_c, wind_speed_ms, acid_intensity * 100.0,
		pressure_bar * 100.0, energy, oxygen, balloon_stored_o2, suit_heat, acid_wear, wing_integrity, engine_integrity]
	var key := PackedInt32Array()
	for v: float in tenths:
		key.append(roundi(v * 10.0))
	for v: float in hundredths:
		key.append(roundi(v * 100.0))
	key.append(int(is_stalled_aoa) | int(is_flying) << 1 | int(balloon_active) << 2
		| int(stall_alarm() and stall_text_visible(time_s)) << 3)
	return key


## Posizione della quota sulla scala dell'altimetro: 0 = 40 km (basso), 1 = 70 km (alto).
static func altitude_to_ratio(alt_km_val: float) -> float:
	if is_nan(alt_km_val):
		return 0.0
	return clampf((alt_km_val - ALT_MIN_KM) / (ALT_MAX_KM - ALT_MIN_KM), 0.0, 1.0)


## Nome della fascia di quota (fuori scala: fascia estrema piu' vicina; NaN: la piu' bassa).
static func zone_name_for_altitude(alt_km_val: float) -> String:
	return str(_band_for(alt_km_val)["name"])


static func zone_color_for_altitude(alt_km_val: float) -> Color:
	return _band_for(alt_km_val)["color"]


static func _band_for(alt_km_val: float) -> Dictionary:
	var a := ALT_MIN_KM if is_nan(alt_km_val) else alt_km_val
	for band: Dictionary in ZONE_BANDS:
		if a < float(band["max_km"]):
			return band
	return ZONE_BANDS[ZONE_BANDS.size() - 1]


## Frazione [0, 1] di un valore su una scala; NaN o scala nulla -> 0.
static func gauge_ratio(value: float, min_val: float, max_val: float) -> float:
	if is_nan(value) or is_nan(min_val) or is_nan(max_val) or is_equal_approx(max_val, min_val):
		return 0.0
	return clampf((value - min_val) / (max_val - min_val), 0.0, 1.0)


# --- Letture (pure, testate) -----------------------------------------------------------

## Angolo dell'ago della velocita' verticale (radianti, coordinate schermo con y in basso):
## PI = ore 9 (zero), salita verso l'alto, discesa verso il basso, limitato a +-VSI_SWEEP_DEG.
static func vsi_needle_angle(vs_ms: float) -> float:
	return PI + FlightInstrumentsScript.normalized_vario(vs_ms) * deg_to_rad(VSI_SWEEP_DEG)


## Lampeggio della scritta STALL (STALL_BLINK_HZ, acceso meta' periodo); tempo non valido: acceso.
static func stall_text_visible(time_s: float) -> bool:
	if is_nan(time_s) or is_inf(time_s):
		return true
	return fposmod(time_s * STALL_BLINK_HZ, 1.0) < 0.5


func stall_alarm() -> bool:
	if balloon_active:
		return false
	return is_stalled_aoa or absf(aoa_deg) >= FlightInstrumentsScript.STALL_AOA_DEG


## Testo dell'angolo d'attacco: in stallo la parola STALL lampeggia, il valore resta sempre.
func aoa_segment_text(time_s: float) -> String:
	var t := "AoA %.0f°" % aoa_deg
	if stall_alarm() and stall_text_visible(time_s):
		t += " STALL"
	return t


## Descrizione deterministica dei 6 quadranti grandi (layout, rapporti, zone e colori).
func flight_gauge_specs() -> Array:
	var r := BIG_DIAL_RADIUS
	var temp_col := ALERT_RED if temp_c >= TEMP_LETHAL_C else (AMBER if temp_c >= TEMP_WARN_C else TEXT)
	var warn := gauge_ratio(TEMP_WARN_C, TEMP_MIN_C, TEMP_MAX_C)
	var lethal := gauge_ratio(TEMP_LETHAL_C, TEMP_MIN_C, TEMP_MAX_C)
	var alt_zones: Array = []
	for band: Dictionary in ZONE_BANDS:
		alt_zones.append([altitude_to_ratio(float(band["min_km"])), altitude_to_ratio(float(band["max_km"])), band["color"]])
	var vs_col := OK_GREEN if vertical_speed >= 0.0 else ALERT_RED
	return [
		{"id": "attitude", "label": "ATTITUDE", "kind": "horizon", "center": _dial_center(0, 0), "radius": r,
			"value_text": "%+.0f° / %+.0f°" % [pitch_deg, roll_deg], "ratio": 0.0, "color": TEXT, "zones": []},
		{"id": "altitude", "label": "ALT km", "kind": "arc", "center": _dial_center(1, 0), "radius": r,
			"value_text": "%.1f" % alt_km, "ratio": altitude_to_ratio(alt_km),
			"color": zone_color_for_altitude(alt_km).lightened(0.45), "zones": alt_zones},
		{"id": "airspeed", "label": "AIR m/s", "kind": "arc", "center": _dial_center(0, 1), "radius": r,
			"value_text": "%.0f" % airspeed, "ratio": gauge_ratio(airspeed, 0.0, AIRSPEED_MAX_MS), "color": TEXT, "zones": []},
		# Variometro di tendenza: solo sali / scendi, nessun valore in m/s.
		{"id": "vertical", "label": "TREND", "kind": "vsi", "center": _dial_center(1, 1), "radius": r,
			"value_text": "", "ratio": FlightInstrumentsScript.normalized_vario(vertical_speed),
			"color": vs_col, "zones": []},
		{"id": "thrust", "label": "THRUST %", "kind": "arc", "center": _dial_center(0, 2), "radius": r,
			"value_text": "%.0f%%" % (thrust * 100.0), "ratio": clampf(thrust, 0.0, 1.0), "color": AMBER,
			"zones": [[0.0, 0.7, AMBER.darkened(0.45)], [0.7, 1.0, AMBER]]},
		{"id": "temp", "label": "TEMP °C", "kind": "arc", "center": _dial_center(1, 2), "radius": r,
			"value_text": "%.0f°" % temp_c, "ratio": gauge_ratio(temp_c, TEMP_MIN_C, TEMP_MAX_C), "color": temp_col,
			"zones": [[0.0, warn, OK_GREEN], [warn, lethal, AMBER], [lethal, 1.0, ALERT_RED]]},
	]


static func _dial_center(col: int, row: int) -> Vector2:
	return Vector2(float(DIAL_COL_XS[col]), float(DIAL_ROW_YS[row]))


## Tre righe di testo come segmenti [testo, colore]: vento/acido, AoA/pressione, ali/motore.
func info_line_segments() -> Array:
	var acid_col := ALERT_RED if acid_intensity > 0.7 else (ACID_YELLOW if acid_intensity > 0.25 else TEXT)
	return [
		[["WIND %.0f m/s" % wind_speed_ms, TEXT], ["ACID %.0f%%" % (acid_intensity * 100.0), acid_col]],
		[[aoa_segment_text(Time.get_ticks_msec() / 1000.0), ALERT_RED if stall_alarm() else TEXT], ["P %.2f bar" % pressure_bar, TEXT]],
		[["WINGS %.0f%%" % wing_integrity, wing_status_color(wing_integrity)],
			["ENGINE %.0f%%" % engine_integrity, wing_status_color(engine_integrity)]],
	]


## Colore della lettura WINGS: verde >= 75%, ambra >= 40%, rosso sotto (e a rottura).
static func wing_status_color(integrity_pct: float) -> Color:
	var w := _num(integrity_pct, 0.0)
	if w >= 75.0:
		return OK_GREEN
	if w >= 40.0:
		return AMBER
	return ALERT_RED


static func balloon_status_text(oxygen_pct: float, stored_o2_pct: float) -> String:
	if not is_nan(stored_o2_pct) and stored_o2_pct > 0.0:
		return "BALLOON: ACTIVE +%.0f%% O2" % stored_o2_pct
	if not is_nan(oxygen_pct) and oxygen_pct >= BALLOON_MIN_O2_PCT:
		return "BALLOON: READY"
	return "BALLOON: LOW O2"


## Descrizione deterministica delle 4 barre della tuta (rettangolo, rapporti, soglie e colori).
func suit_gauge_specs() -> Array:
	var energy_col := ALERT_RED if energy <= 10.0 else (AMBER if energy < 25.0 else ENERGY_BLUE)
	var oxy_col := ALERT_RED if oxygen < 20.0 else OXYGEN_GREEN
	var heat_col := ALERT_RED if suit_heat > 75.0 else (AMBER if suit_heat > 50.0 else OK_GREEN)
	var acid_col := ALERT_RED if acid_wear > 75.0 else ACID_YELLOW
	var oxy_ratio := gauge_ratio(oxygen, 0.0, 100.0)
	var oxy_extra := clampf((oxygen + balloon_stored_o2) / 100.0, oxy_ratio, 1.0) if balloon_stored_o2 > 0.0 else 0.0
	return [
		{"id": "energy", "label": "ENERGY", "rect": SUIT_BAR_RECTS[0],
			"value": energy, "ratio": gauge_ratio(energy, 0.0, 100.0), "extra_ratio": 0.0, "tick_ratio": 0.0, "color": energy_col,
			"zones": [[0.0, 0.10, ALERT_RED], [0.10, 0.25, AMBER], [0.25, 1.0, ENERGY_BLUE.darkened(0.45)]]},
		{"id": "oxygen", "label": "OXYGEN", "rect": SUIT_BAR_RECTS[1],
			"value": oxygen, "ratio": oxy_ratio, "extra_ratio": oxy_extra, "tick_ratio": 0.16, "color": oxy_col,
			"zones": [[0.0, 0.20, ALERT_RED], [0.20, 1.0, OXYGEN_GREEN.darkened(0.45)]]},
		{"id": "suit_heat", "label": "SUIT HEAT", "rect": SUIT_BAR_RECTS[2],
			"value": suit_heat, "ratio": gauge_ratio(suit_heat, 0.0, 100.0), "extra_ratio": 0.0, "tick_ratio": 0.50, "color": heat_col,
			"zones": [[0.0, 0.50, OK_GREEN.darkened(0.45)], [0.50, 0.75, AMBER], [0.75, 1.0, ALERT_RED]]},
		{"id": "acid_wear", "label": "ACID WEAR", "rect": SUIT_BAR_RECTS[3],
			"value": acid_wear, "ratio": gauge_ratio(acid_wear, 0.0, 100.0), "extra_ratio": 0.0, "tick_ratio": 0.0, "color": acid_col,
			"zones": [[0.0, 0.75, ACID_YELLOW.darkened(0.5)], [0.75, 1.0, ALERT_RED]]},
	]


# --- Disegno ------------------------------------------------------------------------

func _draw() -> void:
	var font := ThemeDB.fallback_font
	_draw_horizon(font)
	_draw_flight_dials(font)
	_draw_info_lines(font)
	draw_line(Vector2(12.0, DIVIDER_SUIT_Y), Vector2(DASHBOARD_SIZE.x - 12.0, DIVIDER_SUIT_Y), BRASS_DARK, 1.0)
	_draw_suit_gauges(font)


func _draw_horizon(font: Font) -> void:
	var c := HORIZON_CENTER
	var r := HORIZON_RADIUS_PX
	var phi := deg_to_rad(-roll_deg)
	var n := Vector2(-sin(phi), cos(phi))
	var along := Vector2(cos(phi), sin(phi))
	var p := clampf(pitch_deg, -60.0, 60.0)
	draw_circle(c, r, SKY)
	var ground := FlightInstrumentsScript.clip_circle_halfplane(c, r, n, p * PIXELS_PER_DEG)
	if ground.size() >= 3:
		draw_colored_polygon(ground, DEPTHS)
	var lo := (p - FlightInstrumentsScript.OPTIMAL_CLIMB_MAX_DEG) * PIXELS_PER_DEG
	var hi := (p - FlightInstrumentsScript.OPTIMAL_CLIMB_MIN_DEG) * PIXELS_PER_DEG
	var band := PackedVector2Array([c + n * lo - along * 24.0, c + n * lo + along * 24.0,
		c + n * hi + along * 24.0, c + n * hi - along * 24.0])
	var inside := true
	for q in band:
		inside = inside and q.distance_to(c) < r
	if inside:
		draw_colored_polygon(band, BAND)
	for k: float in [-15.0, -10.0, -5.0, 5.0, 10.0, 15.0]:
		var off := (p - k) * PIXELS_PER_DEG
		var tw := 13.0 if absf(k) == 10.0 else 7.0
		var a := c + n * off - along * tw
		var b := c + n * off + along * tw
		if a.distance_to(c) < r and b.distance_to(c) < r:
			draw_line(a, b, Color(1.0, 0.95, 0.85, 0.8), 1.0)
	draw_arc(c, r + 1.0, 0.0, TAU, 64, BRASS, 3.0, true)
	var optimal := is_flying and FlightInstrumentsScript.is_in_optimal_climb(pitch_deg, aoa_deg)
	var sym := OK_GREEN if optimal else BRASS.lightened(0.2)
	draw_polyline(PackedVector2Array([c + Vector2(-22, 0), c + Vector2(-8, 0), c + Vector2(-4, 5), c + Vector2(0, 0),
		c + Vector2(4, 5), c + Vector2(8, 0), c + Vector2(22, 0)]), sym, 2.5, true)
	if font != null:
		draw_string(font, Vector2(c.x - LABEL_WIDTH * 0.5, c.y + r + 18.0), "ATTITUDE %+.0f° / %+.0f°" % [pitch_deg, roll_deg], HORIZONTAL_ALIGNMENT_CENTER, LABEL_WIDTH, LABEL_FONT, BRASS.lightened(0.3))


func _draw_flight_dials(font: Font) -> void:
	for spec: Dictionary in flight_gauge_specs():
		var kind := str(spec["kind"])
		if kind == "arc":
			_draw_arc_gauge(font, spec["center"], float(spec["radius"]), float(spec["ratio"]), str(spec["value_text"]),
				str(spec["label"]), spec["zones"], spec["color"])
		elif kind == "vsi":
			_draw_vsi(font, spec["center"], float(spec["radius"]), str(spec["value_text"]), str(spec["label"]), spec["color"])


## Quadrante ad arco di 240 gradi (apertura in basso) senza disco di fondo: lunetta d'ottone,
## pista, zone colorate opzionali, tacche, ago, valore grande nella bocca e etichetta sotto.
func _draw_arc_gauge(font: Font, c: Vector2, radius: float, ratio: float, value_text: String, label: String,
		zones: Array, value_color: Color = TEXT) -> void:
	var start := deg_to_rad(90.0 + (360.0 - GAUGE_SWEEP_DEG) * 0.5)
	var sweep := deg_to_rad(GAUGE_SWEEP_DEG)
	draw_arc(c, radius + DIAL_BEZEL, start - BEZEL_MOUTH_MARGIN, start + sweep + BEZEL_MOUTH_MARGIN, 56, BRASS, 2.5, true)
	draw_arc(c, radius - 3.0, start, start + sweep, 56, BRASS_DARK, 5.0, true)
	for z: Array in zones:
		draw_arc(c, radius - 3.0, start + sweep * float(z[0]), start + sweep * float(z[1]), 24, z[2], 5.0, true)
	for i in range(11):
		var a := start + sweep * float(i) / 10.0
		var d := Vector2(cos(a), sin(a))
		var inner := radius - (14.0 if i % 5 == 0 else 10.0)
		draw_line(c + d * inner, c + d * (radius - 6.0), BRASS.lightened(0.3), 2.0 if i % 5 == 0 else 1.0)
	var na := start + sweep * clampf(ratio, 0.0, 1.0)
	draw_line(c, c + Vector2(cos(na), sin(na)) * (radius - 10.0), Color(1.0, 0.45, 0.25), 3.0, true)
	draw_circle(c, 4.5, BRASS)
	if font != null:
		draw_string(font, Vector2(c.x - radius, c.y + radius * 0.66), value_text, HORIZONTAL_ALIGNMENT_CENTER, radius * 2.0, VALUE_FONT, value_color)
		draw_string(font, Vector2(c.x - LABEL_WIDTH * 0.5, c.y + radius + 18.0), label, HORIZONTAL_ALIGNMENT_CENTER, LABEL_WIDTH, LABEL_FONT, BRASS.lightened(0.3))


## Velocita' verticale: zero a ore 9, salita (verde) verso l'alto, discesa (rossa) verso il basso.
func _draw_vsi(font: Font, c: Vector2, radius: float, value_text: String, label: String, value_color: Color) -> void:
	var sweep := deg_to_rad(VSI_SWEEP_DEG)
	draw_arc(c, radius + DIAL_BEZEL, 0.0, TAU, 64, BRASS, 2.5, true)
	draw_arc(c, radius - 3.0, PI, PI + sweep, 32, Color(OK_GREEN.r, OK_GREEN.g, OK_GREEN.b, 0.55), 5.0, true)
	draw_arc(c, radius - 3.0, PI - sweep, PI, 32, Color(ALERT_RED.r, ALERT_RED.g, ALERT_RED.b, 0.55), 5.0, true)
	# Tacche a sesti di fondo scala, senza numeri.
	var step := FlightInstrumentsScript.VARIO_RANGE_MS / 6.0
	for i in range(-6, 7):
		var a := vsi_needle_angle(float(i) * step)
		var d := Vector2(cos(a), sin(a))
		var major := i % 2 == 0
		draw_line(c + d * (radius - (14.0 if major else 10.0)), c + d * (radius - 6.0), BRASS.lightened(0.3), 2.0 if major else 1.0)
	var na := vsi_needle_angle(vertical_speed)
	draw_line(c, c + Vector2(cos(na), sin(na)) * (radius - 10.0), Color(1.0, 0.45, 0.25), 3.0, true)
	draw_circle(c, 4.5, BRASS)
	if font != null:
		# Al posto del valore, i segni + (sali) e - (scendi) a destra del perno, dove l'ago non arriva mai.
		draw_string(font, Vector2(c.x + 5.0, c.y - 3.0), "+", HORIZONTAL_ALIGNMENT_RIGHT, radius - 9.0, VSI_VALUE_FONT, OK_GREEN)
		draw_string(font, Vector2(c.x + 5.0, c.y + 13.0), "-", HORIZONTAL_ALIGNMENT_RIGHT, radius - 9.0, VSI_VALUE_FONT, ALERT_RED)
		if value_text != "":
			draw_string(font, Vector2(c.x + 5.0, c.y + 5.0), value_text, HORIZONTAL_ALIGNMENT_RIGHT, radius - 7.0, VSI_VALUE_FONT, value_color)
		draw_string(font, Vector2(c.x - LABEL_WIDTH * 0.5, c.y + radius + 18.0), label, HORIZONTAL_ALIGNMENT_CENTER, LABEL_WIDTH, LABEL_FONT, BRASS.lightened(0.3))


## Righe di testo centrate, segmenti separati da un punto medio.
func _draw_info_lines(font: Font) -> void:
	if font == null:
		return
	var lines := info_line_segments()
	for li in range(lines.size()):
		var segs: Array = lines[li]
		var x := (DASHBOARD_SIZE.x - info_line_width(segs)) * 0.5
		var y := float(INFO_LINE_YS[li])
		for i in range(segs.size()):
			var txt := str(segs[i][0])
			draw_string(font, Vector2(x, y), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, INFO_FONT, segs[i][1])
			x += font.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, INFO_FONT).x
			if i < segs.size() - 1:
				draw_string(font, Vector2(x, y), INFO_SEP, HORIZONTAL_ALIGNMENT_LEFT, -1, INFO_FONT, BRASS)
				x += font.get_string_size(INFO_SEP, HORIZONTAL_ALIGNMENT_LEFT, -1, INFO_FONT).x


## Larghezza in px di una riga di testo (segmenti [testo, colore] separati da INFO_SEP).
static func info_line_width(segs: Array) -> float:
	var font := ThemeDB.fallback_font
	if font == null:
		return 0.0
	var total := 0.0
	for i in range(segs.size()):
		total += font.get_string_size(str(segs[i][0]), HORIZONTAL_ALIGNMENT_LEFT, -1, INFO_FONT).x
		if i < segs.size() - 1:
			total += font.get_string_size(INFO_SEP, HORIZONTAL_ALIGNMENT_LEFT, -1, INFO_FONT).x
	return total


## Testi piu' lunghi possibili contro lo spazio che hanno: [{id, width, room}] (font di riserva).
static func text_fit_report() -> Array:
	var font := ThemeDB.fallback_font
	var out: Array = []
	if font == null:
		return out
	var r := BIG_DIAL_RADIUS
	var w := func(t: String, size: int) -> float: return font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	for v: String in ["70.0", "75", "100%", "-45°", "145°"]:
		out.append({"id": "valore " + v, "width": w.call(v, VALUE_FONT), "room": r * 2.0})
	for l: String in ["ALT km", "AIR m/s", "TREND", "THRUST %", "TEMP °C", "ATTITUDE -60° / -180°"]:
		out.append({"id": "etichetta " + l, "width": w.call(l, LABEL_FONT), "room": LABEL_WIDTH})
	var bar: Rect2 = SUIT_BAR_RECTS[0]
	for l: String in ["ENERGY", "OXYGEN", "SUIT HEAT", "ACID WEAR"]:
		out.append({"id": "barra " + l, "width": w.call(l, SUIT_LABEL_FONT) + 6.0 + w.call("100%", SUIT_VALUE_FONT), "room": bar.size.x})
	for t: String in ["BALLOON: ACTIVE +100% O2", "BALLOON: READY", "BALLOON: LOW O2"]:
		out.append({"id": "targa " + t, "width": w.call(t, PLAQUE_FONT), "room": BALLOON_PLAQUE_RECT.size.x - 30.0})
	return out


## Fascia della tuta: 4 barre con numero grande e targa del pallone.
func _draw_suit_gauges(font: Font) -> void:
	for spec: Dictionary in suit_gauge_specs():
		_draw_suit_bar(font, spec)
	var plaque := BALLOON_PLAQUE_RECT
	var status := balloon_status_text(oxygen, balloon_stored_o2)
	var lamp := BALLOON_GOLD if balloon_stored_o2 > 0.0 else (OK_GREEN if oxygen >= BALLOON_MIN_O2_PCT else ALERT_RED)
	draw_rect(plaque, Color(BRASS_DARK.r, BRASS_DARK.g, BRASS_DARK.b, 0.45))
	draw_rect(plaque, BRASS, false, 1.0)
	var lamp_c := Vector2(plaque.position.x + 12.0, plaque.position.y + plaque.size.y * 0.5)
	draw_circle(lamp_c, 5.5, BRASS_DARK)
	draw_circle(lamp_c, 4.0, lamp)
	if font != null:
		draw_string(font, Vector2(plaque.position.x + 24.0, plaque.position.y + 16.0), status,
			HORIZONTAL_ALIGNMENT_CENTER, plaque.size.x - 30.0, PLAQUE_FONT, lamp.lightened(0.3))


## Barra della tuta: etichetta a sinistra e valore grande a destra sopra la barra; riempimento,
## tratto dorato opzionale (O2 nel pallone), tacca di soglia bianca e striscia delle zone sotto.
func _draw_suit_bar(font: Font, spec: Dictionary) -> void:
	var r: Rect2 = spec["rect"]
	var col: Color = spec["color"]
	var ratio := clampf(float(spec["ratio"]), 0.0, 1.0)
	var extra := clampf(float(spec["extra_ratio"]), 0.0, 1.0)
	var tick := float(spec["tick_ratio"])
	draw_rect(r, Color(BRASS_DARK.r, BRASS_DARK.g, BRASS_DARK.b, 0.6))
	if ratio > 0.002:
		draw_rect(Rect2(r.position, Vector2(r.size.x * ratio, r.size.y)), col)
	if extra > ratio + 0.002:
		draw_rect(Rect2(r.position + Vector2(r.size.x * ratio, 0.0), Vector2(r.size.x * (extra - ratio), r.size.y)), BALLOON_GOLD)
	for z: Array in spec["zones"]:
		draw_rect(Rect2(r.position.x + r.size.x * float(z[0]), r.end.y + 1.0, r.size.x * (float(z[1]) - float(z[0])), 2.0), z[2])
	if tick > 0.0:
		var tx := r.position.x + r.size.x * tick
		draw_line(Vector2(tx, r.position.y - 2.0), Vector2(tx, r.end.y + 2.0), Color.WHITE, 2.0)
	draw_rect(r, BRASS, false, 1.0)
	if font != null:
		draw_string(font, Vector2(r.position.x, r.position.y - 4.0), str(spec["label"]), HORIZONTAL_ALIGNMENT_LEFT, -1, SUIT_LABEL_FONT, BRASS.lightened(0.35))
		draw_string(font, Vector2(r.position.x, r.position.y - 3.0), "%.0f%%" % clampf(float(spec["value"]), 0.0, 100.0),
			HORIZONTAL_ALIGNMENT_RIGHT, r.size.x, SUIT_VALUE_FONT, col.lightened(0.3))


static func _num(v: Variant, fallback: float) -> float:
	if not (v is float or v is int):
		return fallback
	var f := float(v)
	return fallback if (is_nan(f) or is_inf(f)) else f
