class_name HudController
extends CanvasLayer
## HUD del skyrunner: cruscotto grafico unico (CockpitDashboard), allarmi contestuali,
## bussola, radar, marker 3D->2D discreti verso gli habitat e schermata di Game Over.

const FlightPhysicsScript := preload("res://src/flight_physics.gd")
const SuitSystemsScript := preload("res://src/suit_systems.gd")
const RadarMinimapScript := preload("res://src/radar_minimap.gd")
const AtmosphereModelScript := preload("res://src/atmosphere_model.gd")
const AtmosphereVisualsScript := preload("res://src/atmosphere_visuals.gd")
const VisorOverlayScript := preload("res://src/visor_overlay.gd")
const CockpitDashboardScript := preload("res://src/cockpit_dashboard.gd")
const InstrumentPanelScript := preload("res://src/instrument_panel.gd")
const PauseMenuScript := preload("res://src/pause_menu.gd")
const HelpScreenScript := preload("res://src/help_screen.gd")
const StationTerminalScript := preload("res://src/station_terminal.gd")
const NavTerminalScript := preload("res://src/nav_terminal.gd")
const MissionSystemScript := preload("res://src/mission_system.gd")
const TARGET_COLOR: Color = Color(1.0, 0.2, 0.18)
## Sotto questa distanza orizzontale il dislivello col bersaglio passa da km a metri.
const NEAR_TARGET_M: float = 1000.0
const TARGET_PREFIX: String = "▶ "
## Wild floaters "di rilievo" navigabili con TAB (oltre ai solitari).
const NAV_FLOATER_MIN_RADIUS_M: float = 15.0

const STATE_DOCKED: int = 0
const STATE_FLYING: int = 1
const STATE_DEAD: int = 2
const MARKER_SIZE: Vector2 = Vector2(180.0, 30.0)
const MARKER_FONT_SIZE: int = 11
## Testi dei marker (distanza, quota) rifatti a 10 Hz; la posizione segue ogni frame. Ogni testo
## o override di tema cambiato rifa' l'impaginazione della Label: 20 marker a frame costavano
## piu' di tutto il resto dell'HUD.
const MARKER_TEXT_INTERVAL_S: float = 0.1
## Radar aggiornato e ridisegnato a 20 Hz dalla telemetria (ricalcolo dei blip e _draw costavano
## ~10 ms a frame); TAB e cambi di bersaglio lo aggiornano subito.
const RADAR_INTERVAL_S: float = 0.05
const MARKER_SELECTED_FONT_SIZE: int = 12
const MARKER_OUTLINE_SIZE: int = 2
const MARKER_OUTLINE_COLOR: Color = Color(0.0, 0.0, 0.0, 0.55)
const MARKER_LINE_SPACING: int = -4

const ZONE_LABELS: Dictionary = {
	"LETHAL_HEAT": "LETHAL HEAT",
	"UNDERCLOUDS": "THE UNDERCLOUDS",
	"TEMPERATE": "TEMPERATE BAND",
	"HIGH_CHARTER": "THE CHARTER (HIGH ALTITUDE)",
	"RAREFACTION": "RAREFACTION",
}

## Avviso d'usura da acido (in volo) da questa soglia.
const ACID_WEAR_WARN_PCT: float = 75.0

const DEATH_TEXT: Dictionary = {
	"OVERHEAT": "OVERHEATING\nThe suit can no longer shed the heat of the underclouds.",
	"HYPOXIA": "HYPOXIA\nSuit oxygen depleted.",
	"IMPACT": "STRUCTURAL IMPACT\nViolent collision: pressure suit failure.",
	"ACID_BURNS": "ACID BURNS\nThe acid ate through the worn suit: deep burns.",
}

var player: Node3D
var camera: Camera3D
var stations: Array = []

var _root: Control
var instrument_panel: InstrumentPanelScript
## Alias dei due strumenti dentro il pannello laterale.
var cockpit_dashboard: CockpitDashboardScript
var radar_minimap: RadarMinimapScript
var weather_cells: Array = []
## Organismi dell'ecosistema: solo sul radar (nessun marker testuale 3D).
var organisms: Array = []
## Bersagli navigabili con TAB: habitat, un leader per mandria di harvesters, floaters di rilievo.
var nav_targets: Array = []
var selected_target_index: int = -1
var visor_overlay: VisorOverlayScript
var pause_menu: PauseMenuScript
## Schermata iniziale e aiuto [H]: mette in pausa mentre e' aperta.
var help_screen: HelpScreenScript
## Terminale di stazione ([M] da attraccati a un habitat) e sistema missioni collegato da Main.
var station_terminal: StationTerminalScript
## Terminale di navigazione [T]: lista delle destinazioni, mette in pausa mentre e' aperto.
var nav_terminal: NavTerminalScript
var mission_system: MissionSystemScript = null
var _target_label: Label
var _target_marker: Label
var _marker_colors: Array = []
var _compass_label: Label
var _alarm_label: Label
var _message_label: Label
var _hint_label: Label
const HELP_HINT_TEXT: String = "[H] help"
var _markers: Array[Label] = []
var _marker_text_accum: float = 0.0
## Prossimo aggiornamento del radar dalla telemetria (Time.get_ticks_usec()).
var _radar_next_us: int = 0
var _game_over: ColorRect
var _game_over_label: Label
var _message_time: float = 0.0
var _blink_time: float = 0.0
var _last_data: Dictionary = {}


func _ready() -> void:
	layer = 10
	# Attivo anche in pausa: ESC deve poter riaprire il gioco.
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build()


func setup(player_node: Node3D, camera_node: Camera3D, station_nodes: Array, cells: Array = [], organism_nodes: Array = []) -> void:
	weather_cells = cells
	organisms = organism_nodes
	player = player_node
	camera = camera_node
	stations = station_nodes
	# La camera notifica il cambio di vista: il visore del casco segue la prima persona.
	if camera != null and camera.has_signal("mode_changed"):
		if not camera.is_connected("mode_changed", _on_camera_mode_changed):
			camera.connect("mode_changed", _on_camera_mode_changed)
		var m: Variant = camera.get("camera_mode")
		_on_camera_mode_changed(int(m) if m != null else 0)
	for m in _markers:
		m.queue_free()
	_markers.clear()
	_marker_colors.clear()
	for s in stations:
		var marker := _make_marker_label(Color(1.0, 1.0, 1.0))
		var c: Variant = s.get("beacon_color")
		if c is Color:
			marker.add_theme_color_override("font_color", c)
		_marker_colors.append(c if c is Color else Color.WHITE)
		_root.add_child(marker)
		_markers.append(marker)
	# Aiuto, terminali e menu pausa restano sopra i marker appena creati (pausa per ultimo).
	if help_screen != null:
		_root.move_child(help_screen, _root.get_child_count() - 1)
	if station_terminal != null:
		_root.move_child(station_terminal, _root.get_child_count() - 1)
	if nav_terminal != null:
		_root.move_child(nav_terminal, _root.get_child_count() - 1)
	if pause_menu != null:
		_root.move_child(pause_menu, _root.get_child_count() - 1)
	_build_nav_targets()


func _on_camera_mode_changed(mode: int) -> void:
	if visor_overlay != null:
		visor_overlay.set_first_person_mode(mode == 1)


func setup_audio(audio_node: Node) -> void:
	if pause_menu != null:
		pause_menu.setup_audio(audio_node)


## Habitat, poi un leader per mandria di harvesters, poi wild floaters solitari o colossali.
func _build_nav_targets() -> void:
	nav_targets.clear()
	selected_target_index = -1
	for s in stations:
		if s != null and is_instance_valid(s):
			nav_targets.append(s)
	var herds := {}
	for o in organisms:
		if o == null or not is_instance_valid(o) or str(o.get("organism_kind")) != "harvester":
			continue
		var gid := str(o.get("group_id"))
		if not herds.has(gid):
			herds[gid] = true
			nav_targets.append(o)
	for o in organisms:
		if o == null or not is_instance_valid(o) or str(o.get("organism_kind")) != "wild_floater":
			continue
		if str(o.get("group_id")).is_empty() or float(o.get("radius_m")) >= NAV_FLOATER_MIN_RADIUS_M:
			nav_targets.append(o)


func get_selected_target() -> Node3D:
	if selected_target_index < 0 or selected_target_index >= nav_targets.size():
		return null
	var t: Variant = nav_targets[selected_target_index]
	if t == null or not is_instance_valid(t):
		return null
	return t as Node3D


## TAB: -1 -> 0 -> ... -> ultimo -> -1 (nessun bersaglio), saltando i nodi non validi.
func cycle_target() -> Node3D:
	var n := nav_targets.size()
	if n == 0:
		selected_target_index = -1
	else:
		for _i in range(n + 1):
			selected_target_index += 1
			if selected_target_index >= n:
				selected_target_index = -1
				break
			var t: Variant = nav_targets[selected_target_index]
			if t != null and is_instance_valid(t):
				break
	_update_target_label(_last_data)
	_update_radar(_last_data)
	_update_markers()
	return get_selected_target()


## [T]: apre la lista delle destinazioni (in volo o attraccati) o la richiude.
## Non si apre col menu pausa, col terminale di stazione aperto o da morti.
func toggle_nav() -> void:
	if nav_terminal == null:
		return
	if nav_terminal.is_open():
		nav_terminal.close_nav()
		return
	if get_tree().paused or (station_terminal != null and station_terminal.is_open()):
		return
	# Da morti niente pannello: la schermata YOU DIED resta pulita e R (respawn) funziona.
	if player != null and int(player.get("state")) == STATE_DEAD:
		return
	var pos := player.global_position if player != null and player.is_inside_tree() else Vector3.ZERO
	var objective := mission_system.get_objective_station_id() if mission_system != null else ""
	nav_terminal.open_with(nav_targets, pos, float(_last_data.get("alt_km", 0.0)), objective, get_selected_target())


## Imposta il bersaglio (radar, marker 3D, etichetta); TAB riparte da qui. Nodo assente -> nessuno.
func select_target(node: Node3D) -> void:
	selected_target_index = nav_targets.find(node)
	_update_target_label(_last_data)
	_update_radar(_last_data)
	_update_markers()


func clear_target() -> void:
	selected_target_index = -1
	_update_target_label(_last_data)
	_update_radar(_last_data)
	_update_markers()


## Collega il sistema missioni: pannello crediti/contratto e terminale di stazione.
func setup_missions(mission_sys: MissionSystemScript) -> void:
	mission_system = mission_sys
	update_mission_panel()


## Punta radar e marker 3D verso l'habitat con questo id (null se assente). TAB riparte da li'.
func select_target_station_by_id(habitat_id: String) -> Node3D:
	for i in range(nav_targets.size()):
		var t: Variant = nav_targets[i]
		if t == null or not is_instance_valid(t) or not stations.has(t):
			continue
		if str(t.get("habitat_id")) == habitat_id:
			selected_target_index = i
			_update_target_label(_last_data)
			_update_radar(_last_data)
			_update_markers()
			return t as Node3D
	return null


## Crediti + contratto attivo (obiettivo e distanza) nella targa del pannello strumenti,
## badge degli upgrade installati sopra.
func update_mission_panel() -> void:
	if instrument_panel == null:
		return
	if mission_system == null:
		instrument_panel.set_mission_info(0, "")
		instrument_panel.set_upgrade_badges([])
		return
	var badges: Array = []
	for id: Variant in mission_system.purchased_upgrade_ids:
		var u := mission_system.get_upgrade(str(id))
		if not u.is_empty():
			badges.append({"category": str(u.get("category", "")), "illegal": str(u.get("market", "")) == "illegal"})
	instrument_panel.set_upgrade_badges(badges)
	var lines := PackedStringArray()
	var m := mission_system.get_active_mission()
	if m.is_empty():
		lines.append("No contract · [M] at a habitat")
	else:
		# Ricompensa in testa: se il titolo e' lungo si tronca il titolo, non i crediti.
		lines.append("T%d  +%d CR  %s" % [int(m["tier"]), int(m["reward_credits"]), str(m["title"])])
		var objective_id := mission_system.get_objective_station_id()
		var verb := "PICK UP" if mission_system.active_stage == MissionSystemScript.Stage.PICKUP else "DELIVER"
		var parts := PackedStringArray(["%s %s" % [verb, _habitat_name(objective_id)]])
		var tgt := _station_by_id(objective_id)
		if tgt != null and player != null:
			var tp := tgt.global_position if tgt.is_inside_tree() else tgt.position
			parts.append(distance_text(player.global_position.distance_to(tp)))
		lines.append(" · ".join(parts))
	instrument_panel.set_mission_info(mission_system.credits, "\n".join(lines))


## Distanza leggibile: metri sotto 1 km, poi km con un decimale.
static func distance_text(dist_m: float) -> String:
	return "%.0f m" % dist_m if dist_m < 1000.0 else "%.1f km" % (dist_m / 1000.0)


func _station_by_id(habitat_id: String) -> Node3D:
	for s in stations:
		if s != null and is_instance_valid(s) and str(s.get("habitat_id")) == habitat_id:
			return s as Node3D
	return null


func _habitat_name(habitat_id: String) -> String:
	var s := _station_by_id(habitat_id)
	return _target_name(s) if s != null else habitat_id


## Apre il terminale solo da attraccati a un habitat (mai su floater o harvester).
func toggle_terminal() -> void:
	if station_terminal == null:
		return
	if station_terminal.is_open():
		station_terminal.close_terminal()
		return
	if player == null or mission_system == null:
		return
	if int(player.get("state")) != STATE_DOCKED:
		return
	var st: Variant = player.get("current_station")
	if st == null or not is_instance_valid(st) or str(player.call("station_kind", st)) != "habitat":
		return
	station_terminal.open_for_station(st as Node3D, mission_system)


## Schermata iniziale: titolo, introduzione e comandi. Il gioco resta in pausa fino a ENTER.
func show_title() -> void:
	if help_screen != null:
		help_screen.open_title()


## [H]: apre l'aiuto comandi (in pausa) o lo richiude. Non si apre sopra altri pannelli.
func toggle_help() -> void:
	if help_screen == null:
		return
	if help_screen.is_open():
		if help_screen.mode == HelpScreenScript.MODE_HELP:
			help_screen.close_screen()
		return
	if get_tree().paused:
		return
	help_screen.open_help()


func _unhandled_input(event: InputEvent) -> void:
	# Schermata iniziale o aiuto aperti: contano solo H ed ESC (per chiudere l'aiuto).
	if help_screen != null and help_screen.is_open():
		if event.is_action_type() or event is InputEventKey:
			var closing := (InputMap.has_action("help") and event.is_action_pressed("help")) \
				or (InputMap.has_action("pause") and event.is_action_pressed("pause"))
			if closing and help_screen.mode == HelpScreenScript.MODE_HELP:
				help_screen.close_screen()
			if event.is_pressed():
				get_viewport().set_input_as_handled()
		return
	if InputMap.has_action("help") and event.is_action_pressed("help"):
		toggle_help()
		get_viewport().set_input_as_handled()
	elif InputMap.has_action("pause") and event.is_action_pressed("pause"):
		# ESC chiude prima i terminali; poi apre/chiude la pausa.
		if nav_terminal != null and nav_terminal.is_open():
			nav_terminal.close_nav()
		elif station_terminal != null and station_terminal.is_open():
			station_terminal.close_terminal()
		elif pause_menu != null:
			pause_menu.toggle_paused()
		get_viewport().set_input_as_handled()
	elif InputMap.has_action("toggle_nav") and event.is_action_pressed("toggle_nav"):
		# Anche in pausa: serve a richiudere il pannello (toggle_nav rifiuta l'apertura in pausa).
		toggle_nav()
		get_viewport().set_input_as_handled()
	elif InputMap.has_action("toggle_terminal") and event.is_action_pressed("toggle_terminal") and not get_tree().paused:
		toggle_terminal()
		get_viewport().set_input_as_handled()
	elif InputMap.has_action("cycle_target") and event.is_action_pressed("cycle_target") and not get_tree().paused:
		cycle_target()
		get_viewport().set_input_as_handled()


func on_telemetry(data: Dictionary) -> void:
	_last_data = data
	var dt := get_physics_process_delta_time()
	_update_compass(data)
	if cockpit_dashboard != null:
		cockpit_dashboard.update_from_telemetry(data)
	_update_alarms(data)
	var now_us := Time.get_ticks_usec()
	# Un potenziamento che cambia la portata aggiorna il radar subito.
	if radar_minimap != null and not is_equal_approx(_radar_range_mult(), radar_minimap.range_multiplier):
		_radar_next_us = 0
	if now_us >= _radar_next_us:
		_radar_next_us = now_us + int(RADAR_INTERVAL_S * 1e6)
		_update_radar(data)
	_update_target_label(data)
	# Il terminale si chiude da solo appena il pilota decolla o muore.
	if station_terminal != null and station_terminal.is_open() and int(data.get("state", STATE_FLYING)) != STATE_DOCKED:
		station_terminal.close_terminal()
	update_mission_panel()
	if visor_overlay != null:
		visor_overlay.update_from_telemetry(data, dt)
	if pause_menu != null:
		pause_menu.record_telemetry(data, dt)


## Riga sotto la bussola: TARGET: nome | distanza | dislivello | direzione a ore.
func _update_target_label(data: Dictionary) -> void:
	if _target_label == null:
		return
	var target := get_selected_target()
	if target == null:
		_target_label.text = ""
		return
	var pos: Variant = data.get("position", player.global_position if player != null else Vector3.ZERO)
	var p: Vector3 = pos if pos is Vector3 else Vector3.ZERO
	var tp := target.global_position if target.is_inside_tree() else target.position
	var alt_now := float(data.get("alt_km", 0.0))
	var t_alt := float(target.get("alt_km")) if target.get("alt_km") != null else alt_now
	var delta_km := t_alt - alt_now
	var arrow := RadarMinimapScript.altitude_glyph(delta_km)
	var heading := float(data.get("heading_deg", 0.0))
	var horizontal_m := Vector2(tp.x - p.x, tp.z - p.z).length()
	_target_label.text = "TARGET: %s | %.0f m | %s %s | %d o'clock" % [
		_target_name(target), p.distance_to(tp), altitude_delta_text(delta_km, horizontal_m), arrow, clock_direction(heading, p, tp)]


## Dislivello col bersaglio: in km di quota da lontano; entro NEAR_TARGET_M in orizzontale in
## metri del mondo 3D (scala verticale compressa, WORLD_Y_PER_KM m per km), come la distanza.
static func altitude_delta_text(delta_km: float, horizontal_m: float) -> String:
	if horizontal_m < NEAR_TARGET_M:
		return "%+.0f m" % (delta_km * AtmosphereModelScript.WORLD_Y_PER_KM)
	return "%+.1f km" % delta_km


## Direzione del bersaglio "a ore" rispetto al muso (12 = davanti, 3 = destra, 6 = dietro).
static func clock_direction(heading_deg: float, from: Vector3, to: Vector3) -> int:
	var d := Vector2(to.x - from.x, to.z - from.z)
	if d.length_squared() < 0.0001 or is_nan(heading_deg):
		return 12
	var bearing := rad_to_deg(atan2(d.x, -d.y))
	var rel := fposmod(bearing - heading_deg, 360.0)
	var hour := int(round(rel / 30.0)) % 12
	return 12 if hour == 0 else hour


func _target_name(node: Node3D) -> String:
	var n: Variant = node.get("display_name")
	return str(n) if n != null else str(node.name)


func show_message(text: String, color: Color = Color.WHITE) -> void:
	_message_label.text = text
	_message_label.add_theme_color_override("font_color", color)
	_message_label.modulate.a = 1.0
	_message_time = 3.0


func show_game_over(cause: String, station_name: String) -> void:
	var text: String = DEATH_TEXT.get(cause, "DEATH: %s" % cause)
	var where := station_name if not station_name.is_empty() else "last habitat"
	_game_over_label.text = "YOU DIED: %s\n\nPress [R] to respawn at %s with full resources" % [text, where]
	_game_over.visible = true


func hide_game_over() -> void:
	_game_over.visible = false


func _process(delta: float) -> void:
	_blink_time += delta
	if _message_time > 0.0:
		_message_time -= delta
		_message_label.modulate.a = clampf(_message_time / 0.8, 0.0, 1.0)
	_alarm_label.modulate.a = 0.55 + 0.45 * absf(sin(_blink_time * 5.0))
	_marker_text_accum += delta
	_update_markers(_marker_text_accum >= MARKER_TEXT_INTERVAL_S)


# --- Aggiornamenti ------------------------------------------------------------------

func _update_compass(data: Dictionary) -> void:
	var heading := float(data.get("heading_deg", 0.0))
	_compass_label.text = "%s  %03d°  %s" % [_compass_strip(heading), int(round(heading)) % 360, _cardinal(heading)]


func _update_alarms(data: Dictionary) -> void:
	var atmo: Dictionary = data.get("atmo", {})
	var alarms := PackedStringArray()
	var state := int(data.get("state", STATE_FLYING))
	if state == STATE_DOCKED:
		var station_name := str(data.get("station_name", ""))
		match str(data.get("docked_kind", "")):
			"wild_floater":
				alarms.append("PERCHED ON %s (O2 + gas | no energy) [SPACE/F to jump]" % station_name)
				alarms.append("[T] nav")
			"harvester":
				alarms.append("DOCKED ON HARVESTER %s (resupply) [SPACE/F to jump]" % station_name)
				alarms.append("[T] nav")
			_:
				alarms.append("DOCKED - %s (resupply) [SPACE/F to take off]" % station_name)
				alarms.append("[M] terminal  ·  [T] nav")
		# Ali e motore si riparano solo sugli habitat.
		var docked_kind := str(data.get("docked_kind", ""))
		if docked_kind in ["wild_floater", "harvester"] and float(data.get("wing_integrity", 100.0)) < 99.5:
			alarms.append("WINGS %.0f%% - repair only at a habitat" % float(data.get("wing_integrity", 100.0)))
		if docked_kind in ["wild_floater", "harvester"] and float(data.get("engine_integrity", 100.0)) < 99.5:
			alarms.append("ENGINE %.0f%% - repair only at a habitat" % float(data.get("engine_integrity", 100.0)))
	if bool(data.get("wings_broken", false)) and state != STATE_DOCKED:
		alarms.append("WINGS BROKEN - deploy balloon [B] & dock at habitat")
	elif state == STATE_FLYING and float(data.get("wing_integrity", 100.0)) < 60.0:
		alarms.append("WING DAMAGE (%.0f%%) - repair at habitat" % float(data.get("wing_integrity", 100.0)))
	# Motore colpito dai fulmini: morto > spegnimento in corso > danneggiato.
	if state == STATE_FLYING:
		var engine := float(data.get("engine_integrity", 100.0))
		var flameout := float(data.get("engine_flameout_s", 0.0))
		if bool(data.get("engine_dead", false)):
			alarms.append("ENGINE DEAD - glide or balloon [B] to a habitat")
		elif flameout > 0.0:
			alarms.append("LIGHTNING STRIKE - ENGINE FLAMEOUT %ds" % ceili(flameout))
		elif engine < 99.5:
			alarms.append("ENGINE %.0f%% - repair at a habitat" % engine)
	if bool(data.get("stalled", false)):
		alarms.append("RAREFACTION STALL - descend")
	elif state == STATE_FLYING and bool(data.get("is_stalled_aoa", false)):
		alarms.append("AERODYNAMIC STALL - lower the nose")
	# Tuta consumata dall'acido: al 100% ustioni mortali, si ripara solo attraccati.
	var wear := float(data.get("acid_wear", 0.0))
	if state == STATE_FLYING and wear >= ACID_WEAR_WARN_PCT:
		alarms.append("ACID WEAR %.0f%% - suit failing, dock to repair" % wear)
	if bool(data.get("overheat_warning", false)) or str(atmo.get("zone_name", "")) == "LETHAL_HEAT":
		alarms.append("OVERHEATING - suit heat %.0f%%" % float(data.get("suit_heat", 0.0)))
	# Stessa regola delle particelle: l'avviso compare solo dove piove davvero.
	if state == STATE_FLYING and AtmosphereVisualsScript.acid_rain_active(
			float(atmo.get("acid_intensity", 0.0)), float(data.get("alt_km", NAN))):
		alarms.append("ACID RAIN")
	if bool(data.get("balloon_active", false)):
		alarms.append("BALLOON ACTIVE")
	if state == STATE_FLYING:
		if bool(data.get("in_storm", false)) or float(data.get("storm_intensity", 0.0)) >= 0.5:
			alarms.append("ELECTRIC STORM")
		if bool(data.get("in_vortex", false)):
			alarms.append("VORTEX - rotating wind %.0f m/s" % float(data.get("swirl_ms", 0.0)))
		var updraft := float(data.get("updraft_ms", 0.0))
		if updraft > 3.0:
			alarms.append("UPDRAFT +%.0f m/s" % updraft)
		elif updraft < -3.0:
			alarms.append("DOWNDRAFT %.0f m/s" % updraft)
	if float(data.get("oxygen", 100.0)) < 20.0 and state == STATE_FLYING:
		alarms.append("LOW OXYGEN")
	if float(data.get("energy", 100.0)) <= 0.0 and state == STATE_FLYING:
		alarms.append("BATTERY DEPLETED - engine and cooling off")
	if state == STATE_FLYING and not str(data.get("pad_zone_name", "")).is_empty():
		var zone_name := str(data.get("pad_zone_name", ""))
		match str(data.get("pad_zone_kind", "")):
			"wild_floater":
				alarms.append("CROWN OF %s - slow below 18 m/s or press F to perch (O2 + gas, no energy)" % zone_name)
			"harvester":
				alarms.append("HARVESTER RING %s - slow below 18 m/s or press F" % zone_name)
			_:
				alarms.append("PAD ZONE %s - slow below 18 m/s or press F" % zone_name)
	_alarm_label.text = "\n".join(alarms)


## refresh_text = false: solo posizione e opacita' (testi e stili restano quelli dell'ultimo giro).
func _update_markers(refresh_text: bool = true) -> void:
	if camera == null or player == null:
		return
	if refresh_text:
		_marker_text_accum = 0.0
	var target := get_selected_target()
	for i in range(mini(_markers.size(), stations.size())):
		var station: Node3D = stations[i]
		var marker := _markers[i]
		if not is_instance_valid(station):
			marker.visible = false
			continue
		var selected := station == target
		var base_color: Color = _marker_colors[i] if i < _marker_colors.size() else Color.WHITE
		var col: Color = TARGET_COLOR if selected else base_color
		if marker.get_meta("font_color", Color(0, 0, 0, 0)) != col:
			marker.set_meta("font_color", col)
			marker.add_theme_color_override("font_color", col)
		_place_world_marker(marker, station, TARGET_PREFIX if selected else "", selected, refresh_text)
	# Marker dedicato solo se il bersaglio e' un organismo (harvester o wild floater).
	if _target_marker != null:
		var is_organism := target != null and not stations.has(target)
		_target_marker.visible = is_organism
		if is_organism:
			_place_world_marker(_target_marker, target, TARGET_PREFIX, true, refresh_text)


## Testo, opacita' e posizione di un marker 3D->2D: dentro il viewport, lontano da radar e cruscotto.
func _place_world_marker(marker: Label, node: Node3D, prefix: String, selected: bool = false, refresh_text: bool = true) -> void:
	var viewport_size := _root.get_viewport_rect().size
	var margin := 10.0
	var half := MARKER_SIZE * 0.5
	var world_pos: Vector3 = node.call("get_beacon_position") if node.has_method("get_beacon_position") else node.global_position
	var dist := player.global_position.distance_to(world_pos)
	var st_alt := float(node.get("alt_km")) if node.get("alt_km") != null else 0.0
	var alt_now := float(_last_data.get("alt_km", st_alt))
	var arrow := "="
	if st_alt - alt_now > 0.3:
		arrow = "^"
	elif st_alt - alt_now < -0.3:
		arrow = "v"
	var behind := camera.is_position_behind(world_pos)
	if refresh_text or marker.get_meta("behind", not behind) != behind:
		marker.set_meta("behind", behind)
		var text: String
		if behind and not selected:
			text = "‹ %s %.0fm" % [_target_name(node), dist]
		else:
			text = "%s%s\n%.0fm · %.1f km %s" % [prefix, _target_name(node), dist, st_alt, arrow]
		if marker.text != text:
			marker.text = text
	var font_size := MARKER_SELECTED_FONT_SIZE if selected else MARKER_FONT_SIZE
	if marker.get_meta("font_size", 0) != font_size:
		marker.set_meta("font_size", font_size)
		marker.add_theme_font_size_override("font_size", font_size)
	marker.modulate.a = compute_marker_alpha(dist, behind, selected)
	marker.clip_text = true
	marker.visible = true
	var screen := camera.unproject_position(world_pos)
	if behind:
		# Bersaglio alle spalle: marker sul bordo inferiore, dal lato opposto.
		screen = viewport_size - screen
		screen.y = viewport_size.y
	if marker.size != MARKER_SIZE:
		marker.size = MARKER_SIZE
	marker.position = clamp_marker_center(screen, viewport_size, margin) - half
	# Il marker non deve coprire il pannello strumenti: se lo tocca, si sposta alla sua sinistra.
	if instrument_panel != null:
		marker.position = avoid_panel(marker.position, instrument_panel.get_global_rect(), margin)


## Posizione di un marker (angolo in alto a sinistra) che non copre il pannello: se lo tocca,
## si sposta alla sua sinistra (mai oltre il margine sinistro dello schermo).
static func avoid_panel(pos: Vector2, panel_rect: Rect2, margin: float) -> Vector2:
	if not Rect2(pos, MARKER_SIZE).intersects(panel_rect):
		return pos
	return Vector2(maxf(panel_rect.position.x - MARKER_SIZE.x - 4.0, margin), pos.y)


## Opacita' dei marker: bersaglio selezionato ben visibile, gli altri discreti
## (piu' tenui se lontani, quasi trasparenti se alle spalle).
static func compute_marker_alpha(distance_m: float, behind: bool, is_selected: bool) -> float:
	if is_selected:
		return 0.65 if behind else 0.92
	if behind:
		return 0.22
	if is_nan(distance_m) or is_inf(distance_m):
		return 0.34
	return lerpf(0.55, 0.34, clampf((distance_m - 150.0) / 600.0, 0.0, 1.0))


## Centro del marker limitato in modo che l'etichetta (MARKER_SIZE) resti tutta nel viewport.
static func clamp_marker_center(screen: Vector2, viewport_size: Vector2, margin: float = 10.0) -> Vector2:
	var half := MARKER_SIZE * 0.5
	var min_x := half.x + margin
	var max_x := maxf(viewport_size.x - half.x - margin, min_x)
	var min_y := half.y + margin
	var max_y := maxf(viewport_size.y - half.y - margin, min_y)
	return Vector2(clampf(screen.x, min_x, max_x), clampf(screen.y, min_y, max_y))


## Moltiplicatore di portata del radar dai potenziamenti del pilota (1 senza).
func _radar_range_mult() -> float:
	var mods: Variant = player.get("upgrade_modifiers") if player != null else null
	var radar_mult: Variant = (mods as Dictionary).get("radar_range_mult", 1.0) if mods is Dictionary else 1.0
	return float(radar_mult) if (radar_mult is float or radar_mult is int) else 1.0


func _update_radar(data: Dictionary) -> void:
	if radar_minimap == null:
		return
	var atmo: Dictionary = data.get("atmo", {})
	var pos: Variant = data.get("position", Vector3.ZERO)
	radar_minimap.range_multiplier = _radar_range_mult()
	radar_minimap.update_radar(pos if pos is Vector3 else Vector3.ZERO, float(data.get("heading_deg", 0.0)),
		stations, weather_cells, float(atmo.get("wind_speed_ms", 0.0)), organisms, get_selected_target())


# --- Costruzione UI ---------------------------------------------------------------

func _build() -> void:
	_root = Control.new()
	_root.name = "HudRoot"
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)

	# Effetti del visore: primo figlio, dietro a pannelli e testi.
	visor_overlay = VisorOverlayScript.new()
	visor_overlay.name = "VisorOverlay"
	visor_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(visor_overlay)
	visor_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	# Pannello strumenti laterale a tutta altezza a destra: cruscotto in alto, radar in basso.
	instrument_panel = InstrumentPanelScript.new()
	instrument_panel.name = "InstrumentPanel"
	_root.add_child(instrument_panel)
	_place(instrument_panel, Control.PRESET_RIGHT_WIDE, -(InstrumentPanelScript.PANEL_WIDTH + 8.0), 8.0, -8.0, -8.0)
	cockpit_dashboard = instrument_panel.dashboard
	radar_minimap = instrument_panel.radar

	_compass_label = _make_label(18, Color(1.0, 1.0, 1.0))
	_compass_label.name = "CompassLabel"
	_compass_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_root.add_child(_compass_label)
	_place(_compass_label, Control.PRESET_CENTER_TOP, -260.0, 12.0, 260.0, 42.0)

	_target_label = _make_label(15, TARGET_COLOR)
	_target_label.name = "TargetLabel"
	_target_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_target_label.add_theme_constant_override("outline_size", 4)
	_target_label.add_theme_color_override("font_outline_color", Color(0.0, 0.0, 0.0, 0.8))
	_target_label.clip_text = true
	_root.add_child(_target_label)
	_place(_target_label, Control.PRESET_CENTER_TOP, -260.0, 44.0, 260.0, 66.0)

	_alarm_label = _make_label(20, Color(1.0, 0.35, 0.25))
	_alarm_label.name = "AlarmLabel"
	_alarm_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_alarm_label.add_theme_constant_override("outline_size", 5)
	_alarm_label.add_theme_color_override("font_outline_color", Color(0.0, 0.0, 0.0, 0.85))
	_root.add_child(_alarm_label)
	_place(_alarm_label, Control.PRESET_CENTER_TOP, -300.0, 72.0, 300.0, 240.0)

	_message_label = _make_label(20, Color.WHITE)
	_message_label.name = "MessageLabel"
	_message_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_message_label.add_theme_constant_override("outline_size", 5)
	_message_label.add_theme_color_override("font_outline_color", Color(0.0, 0.0, 0.0, 0.85))
	_root.add_child(_message_label)
	_place(_message_label, Control.PRESET_CENTER_BOTTOM, -300.0, -120.0, 300.0, -80.0)

	# Al posto della vecchia riga di comandi: solo il rimando all'aiuto [H].
	_hint_label = _make_label(13, Color(1.0, 1.0, 1.0, 0.55))
	_hint_label.name = "HintLabel"
	_hint_label.text = HELP_HINT_TEXT
	_root.add_child(_hint_label)
	_place(_hint_label, Control.PRESET_BOTTOM_LEFT, 16.0, -34.0, 120.0, -12.0)

	_target_marker = _make_marker_label(TARGET_COLOR)
	_target_marker.name = "TargetMarker"
	_target_marker.visible = false
	_root.add_child(_target_marker)

	_game_over = ColorRect.new()
	_game_over.color = Color(0.25, 0.03, 0.0, 0.72)
	_game_over.name = "GameOver"
	_game_over.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_game_over.visible = false
	_root.add_child(_game_over)
	_game_over.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_game_over_label = _make_label(28, Color(1.0, 0.85, 0.7))
	_game_over_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_game_over_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_game_over_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_game_over.add_child(_game_over_label)
	_game_over_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	# Schermata iniziale e aiuto [H]: sopra l'HUD, sotto terminali e menu pausa
	# (mentre e' aperta il gioco e' in pausa e gli altri pannelli non si aprono).
	help_screen = HelpScreenScript.new()
	_root.add_child(help_screen)
	help_screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	# Terminale di stazione: sopra l'HUD, sotto il menu pausa.
	station_terminal = StationTerminalScript.new()
	station_terminal.name = "StationTerminal"
	_root.add_child(station_terminal)
	station_terminal.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	# Terminale di navigazione [T]: stessa lista di TAB, sotto il menu pausa.
	nav_terminal = NavTerminalScript.new()
	nav_terminal.name = "NavTerminal"
	_root.add_child(nav_terminal)
	nav_terminal.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	nav_terminal.target_chosen.connect(select_target)
	nav_terminal.target_cleared.connect(clear_target)

	# Menu pausa: ultimo figlio, sopra tutto il resto.
	pause_menu = PauseMenuScript.new()
	_root.add_child(pause_menu)
	pause_menu.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


## Ancora un controllo con un preset e imposta gli offset relativi agli anchor
## (in Godot 4 `position` e' relativo all'origine del parent, non all'anchor).
func _place(control: Control, preset: int, left: float, top: float, right: float, bottom: float) -> void:
	control.set_anchors_preset(preset)
	control.offset_left = left
	control.offset_top = top
	control.offset_right = right
	control.offset_bottom = bottom


## Etichetta compatta per i marker 3D->2D (font piccolo, outline leggero).
func _make_marker_label(color: Color) -> Label:
	var marker := _make_label(MARKER_FONT_SIZE, color)
	marker.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	marker.add_theme_constant_override("outline_size", MARKER_OUTLINE_SIZE)
	marker.add_theme_color_override("font_outline_color", MARKER_OUTLINE_COLOR)
	# Interlinea stretta: due righe a 11-12 pt stanno nei 30 px di MARKER_SIZE.
	marker.add_theme_constant_override("line_spacing", MARKER_LINE_SPACING)
	return marker


func _make_label(font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label


func _compass_strip(heading: float) -> String:
	var marks := ["N", "NE", "E", "SE", "S", "SW", "W", "NW"]
	var idx := int(round(heading / 45.0)) % 8
	var left: String = marks[(idx + 7) % 8]
	var right: String = marks[(idx + 1) % 8]
	return "%s ---- [%s] ---- %s" % [left, marks[idx], right]


func _cardinal(heading: float) -> String:
	# Il vento di super-rotazione soffia verso +X (Est).
	if heading >= 45.0 and heading < 135.0:
		return "(downwind)"
	if heading >= 225.0 and heading < 315.0:
		return "(upwind)"
	return "(crosswind)"
