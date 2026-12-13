extends Node3D
## Orchestratore di scena: carica l'atmosfera VIRA, istanzia i 4 habitat e l'ecosistema
## (wild floaters e harvesters), posiziona il pilota sul pad di Windward Rest e collega
## pilota, visuals, HUD e telecamera.

const AtmosphereModelScript := preload("res://src/atmosphere_model.gd")
const HabitatStationScript := preload("res://src/habitat_station.gd")
const WeatherSystemScript := preload("res://src/weather_system.gd")
const EcosystemModelScript := preload("res://src/ecosystem_model.gd")
const FloatingOrganismScript := preload("res://src/floating_organism.gd")
const AviatorTrafficScript := preload("res://src/aviator_traffic.gd")
const MissionSystemScript := preload("res://src/mission_system.gd")
const SaveGameScript := preload("res://src/save_game.gd")
## Velocita' del suono per ritardare il tuono rispetto al lampo (con un tetto giocabile).
const SPEED_OF_SOUND_MS: float = 343.0
const MAX_THUNDER_DELAY_S: float = 2.6
## Entro questa distanza il tuono e' sincrono col lampo.
const THUNDER_SYNC_DIST_M: float = 40.0
const DATA_PATH: String = "res://data/venus_atmosphere.json"

## Mappa input di riserva (se project.godot non la definisse).
const DEFAULT_INPUTS: Dictionary = {
	"pitch_up": [KEY_S, KEY_DOWN],
	"pitch_down": [KEY_W, KEY_UP],
	"roll_left": [KEY_A, KEY_LEFT],
	"roll_right": [KEY_D, KEY_RIGHT],
	"thrust": [KEY_SHIFT, KEY_J],
	"toggle_balloon": [KEY_B],
	"dock_or_launch": [KEY_SPACE, KEY_F],
	"restart": [KEY_R],
	"cycle_target": [KEY_TAB],
	"pause": [KEY_ESCAPE],
	"toggle_camera": [KEY_V],
	"toggle_terminal": [KEY_M],
	"toggle_nav": [KEY_T],
	"help": [KEY_H],
}

## Schermata iniziale (titolo e comandi) all'avvio; i test la spengono prima di add_child.
@export var show_title_on_start: bool = true
## File del salvataggio; vuoto = niente salvataggi (i test lo svuotano prima di add_child).
@export var save_path: String = SaveGameScript.DEFAULT_PATH

@onready var visuals: Node3D = $AtmosphereVisuals
@onready var habitats_root: Node3D = $Habitats
@onready var player: CharacterBody3D = $Player
@onready var chase_camera: Camera3D = $ChaseCamera
@onready var hud: CanvasLayer = $HUD
@onready var audio: Node = $ProceduralAudio

var atmosphere: AtmosphereModelScript
var stations: Array = []
var weather: WeatherSystemScript
var ecosystem: EcosystemModelScript
## Crediti, contratti e upgrade della sessione (collegati a terminale, HUD e pilota).
var missions: MissionSystemScript
var organisms: Array = []
var ecosystem_root: Node3D
var aviator_traffic: AviatorTrafficScript
var _spawn_done: bool = false
## Vero dopo il caricamento: prima nessun salvataggio (non sovrascrive quello su disco).
var _save_loaded: bool = false


func _ready() -> void:
	_ensure_input_actions()

	atmosphere = AtmosphereModelScript.new()
	var err := atmosphere.load_from_file(DATA_PATH)
	if err != OK:
		push_warning("venus_atmosphere.json not loaded (error %d): using fallback VIRA profile." % err)

	weather = WeatherSystemScript.new()
	var werr := weather.load_from_file(DATA_PATH)
	if werr != OK:
		push_warning("weather_cells not loaded (error %d): using fallback cells." % werr)

	ecosystem = EcosystemModelScript.new()
	var eerr := ecosystem.load_from_file(DATA_PATH)
	if eerr != OK:
		push_warning("ecosystem not loaded (error %d): using fallback ecosystem." % eerr)

	missions = MissionSystemScript.new()
	var merr := missions.load_from_file(DATA_PATH)
	if merr != OK:
		push_warning("missions/upgrades not loaded (error %d): using fallback catalog." % merr)

	_spawn_habitats()
	_spawn_ecosystem()

	player.call("setup", atmosphere, weather)
	player.connect("lightning_struck", _on_lightning_struck)
	player.connect("lightning_hit", _on_lightning_hit)
	player.connect("telemetry_updated", _on_telemetry)
	player.connect("hud_message", Callable(hud, "show_message"))
	player.connect("died", _on_player_died)
	player.connect("respawned", _on_player_respawned)
	player.connect("collided", _on_player_collided)

	# LOD di prossimita': fisica e animazioni CPU di habitat e organismi dipendono dal pilota.
	for station in stations:
		station.set("lod_target", player)
	for org in organisms:
		org.set("lod_target", player)
	# Aviatori NPC tra gli habitat (scenografia solida in volo).
	aviator_traffic = AviatorTrafficScript.new()
	aviator_traffic.name = "AviatorTraffic"
	add_child(aviator_traffic)
	aviator_traffic.setup(stations, player, atmosphere, weather)

	visuals.call("setup", atmosphere, player)
	visuals.call("setup_weather", weather.cells)
	hud.call("setup", player, chase_camera, stations, weather.cells, organisms)
	hud.call("setup_audio", audio)
	hud.call("setup_missions", missions)
	var terminal: Control = hud.get("station_terminal")
	terminal.connect("mission_accepted", _on_mission_accepted)
	terminal.connect("mission_abandoned", _on_mission_abandoned)
	terminal.connect("upgrade_purchased", _on_upgrade_purchased)
	player.connect("docked", _on_player_docked)
	var menu: Control = hud.get("pause_menu")
	menu.connect("new_game_requested", _on_new_game_requested)

	load_saved_game(SaveGameScript.read(save_path) if not save_path.is_empty() else {})
	_spawn_done = true
	chase_camera.call("set_target", player)
	if show_title_on_start:
		hud.call("show_title")


func _spawn_habitats() -> void:
	for data in atmosphere.habitats:
		var station: Node3D = HabitatStationScript.new()
		station.call("configure", data, atmosphere.altitude_km_to_world_y(float(data["alt_km"])))
		habitats_root.add_child(station)
		station.connect("pilot_entered_pad", Callable(player, "on_pad_entered"))
		station.connect("pilot_exited_pad", Callable(player, "on_pad_exited"))
		stations.append(station)


## Wild floaters (singoli e branchi) e mandrie di harvesters nel nodo Main/Ecosystem.
func _spawn_ecosystem() -> void:
	ecosystem_root = Node3D.new()
	ecosystem_root.name = "Ecosystem"
	add_child(ecosystem_root)
	for spec in ecosystem.organisms:
		var org: Node3D = FloatingOrganismScript.new()
		org.call("configure", spec, weather)
		ecosystem_root.add_child(org)
		org.connect("pilot_entered_pad", Callable(player, "on_pad_entered"))
		org.connect("pilot_exited_pad", Callable(player, "on_pad_exited"))
		organisms.append(org)


## Ripristina una partita salvata ({} o dati rotti = partita nuova): progressi, potenziamenti
## montati, pilota attraccato all'habitat salvato (o a quello iniziale), bersaglio sul contratto.
func load_saved_game(data: Dictionary) -> void:
	_save_loaded = false
	missions.progress_from_dict(data.get("progress", {}))
	player.call("apply_upgrade_modifiers", missions.compute_modifiers())
	var station := _station_by_id(str(data.get("station_id", "")))
	if station == null or not bool(player.call("is_safe_respawn_station", station)):
		station = _find_spawn_station()
	if station != null:
		player.set("last_station", station)
		player.call("respawn")
	var objective := missions.get_objective_station_id()
	if objective.is_empty():
		hud.call("clear_target")
	else:
		hud.call("select_target_station_by_id", objective)
	hud.call("update_mission_panel")
	_save_loaded = true
	save_progress()


## Scrive i progressi su disco (dopo il caricamento e solo se save_path non e' vuoto).
func save_progress() -> void:
	if save_path.is_empty() or not _save_loaded:
		return
	var st: Variant = player.get("last_station")
	var sid := ""
	if st is Node3D and is_instance_valid(st) and (st as Node3D).get("habitat_id") != null:
		sid = str((st as Node3D).get("habitat_id"))
	var err := SaveGameScript.write(save_path, {"version": SaveGameScript.VERSION, "progress": missions.progress_to_dict(), "station_id": sid})
	if err != OK:
		push_warning("Save failed (error %d): %s" % [err, save_path])


## "New game" dal menu pausa: via il salvataggio, progressi azzerati, ripartenza dall'habitat iniziale.
func _on_new_game_requested() -> void:
	if not save_path.is_empty():
		SaveGameScript.erase(save_path)
	load_saved_game({})
	var menu: Variant = hud.get("pause_menu")
	if menu != null:
		menu.call("reset_stats")
	hud.call("show_message", "New game: progress reset", Color(0.9, 0.9, 0.9))


func _station_by_id(habitat_id: String) -> Node3D:
	if habitat_id.is_empty():
		return null
	for s in stations:
		if str(s.get("habitat_id")) == habitat_id:
			return s
	return null


func _find_spawn_station() -> Node3D:
	for s in stations:
		if bool(s.get("is_spawn")):
			return s
	return stations[0] if not stations.is_empty() else null


func _on_telemetry(data: Dictionary) -> void:
	visuals.call("update_for_altitude", float(data["alt_km"]), data["atmo"], data["position"])
	hud.call("on_telemetry", data)
	chase_camera.call("update_from_telemetry", data)
	audio.call("update_from_telemetry", data)


## Fulmine sul pilota o deviato dal chaff: messaggio al centro dell'HUD.
func _on_lightning_hit(result: Dictionary) -> void:
	if bool(result.get("deflected", false)):
		hud.call("show_message", "CHAFF DEFLECTED A LIGHTNING STRIKE", Color(1.0, 0.84, 0.35))
	elif bool(result.get("hit", false)):
		hud.call("show_message", "STRUCK BY LIGHTNING - wings -%.0f%%, engine -%.0f%%" % [
			float(result.get("wing_damage", 0.0)), float(result.get("engine_damage", 0.0))], Color(1.0, 0.4, 0.3))


## Lampo subito, tuono ritardato in base alla distanza (velocita' del suono).
func _on_lightning_struck(intensity: float, distance_m: float) -> void:
	var strike: Dictionary = player.get("last_lightning")
	visuals.call("trigger_lightning", strike.get("strike_pos", player.global_position + Vector3(0, 80, 0)),
		strike.get("strike_end", player.global_position), intensity)
	var delay := thunder_delay_for_distance(distance_m)
	if delay <= 0.01:
		audio.call("trigger_thunder", intensity, distance_m)
	else:
		get_tree().create_timer(delay).timeout.connect(
			func() -> void: audio.call("trigger_thunder", intensity, distance_m))


## Ritardo acustico del tuono: 0 s entro 40 m, < 0.55 s per i vicini (< 220 m), fino a 2.6 s.
static func thunder_delay_for_distance(distance_m: float) -> float:
	if is_nan(distance_m):
		return 0.0
	return clampf(maxf(distance_m - THUNDER_SYNC_DIST_M, 0.0) / SPEED_OF_SOUND_MS, 0.0, MAX_THUNDER_DELAY_S)


## Statistiche di sessione: atterraggi per tipo di stazione (spawn escluso). Gestisce anche
## ritiro e consegna del contratto attivo sugli habitat.
func _on_player_docked(station: Node3D) -> void:
	var habitat_id: Variant = station.get("habitat_id")
	if habitat_id != null:
		_handle_mission_event(missions.on_station_docked(str(habitat_id)))
	if not _spawn_done:
		return
	var menu: Variant = hud.get("pause_menu")
	if menu != null:
		menu.call("record_landing", str(player.call("station_kind", station)))


func _handle_mission_event(event: Dictionary) -> void:
	match str(event.get("event", "none")):
		"pickup":
			var cargo := str((event["mission"] as Dictionary)["cargo"])
			hud.call("show_message", "Cargo loaded: %s. Deliver to %s" % [cargo, _habitat_name(str(event["target_station_id"]))], Color(1.0, 0.85, 0.4))
			hud.call("select_target_station_by_id", str(event["target_station_id"]))
		"completed":
			var tier_note := ""
			if missions.max_unlocked_tier() > int((event["mission"] as Dictionary)["tier"]):
				tier_note = " - Tier %d contracts unlocked" % missions.max_unlocked_tier()
			hud.call("show_message", "CONTRACT COMPLETE: +%d CR (total %d CR)%s" % [int(event["reward"]), int(event["credits"]), tier_note], Color(0.6, 1.0, 0.6))
		"failed":
			hud.call("show_message", "CONTRACT FAILED: cargo lost", Color(1.0, 0.45, 0.35))
	hud.call("update_mission_panel")
	save_progress()


func _habitat_name(habitat_id: String) -> String:
	for s in stations:
		if str(s.get("habitat_id")) == habitat_id:
			return str(s.get("display_name"))
	return habitat_id


func _on_mission_accepted(mission_id: String) -> void:
	var m := missions.get_mission(mission_id)
	var target_id := missions.get_objective_station_id()
	hud.call("select_target_station_by_id", target_id)
	if missions.active_stage == MissionSystemScript.Stage.DELIVERY:
		hud.call("show_message", "Cargo on board: %s. Deliver to %s" % [str(m.get("cargo", "")), _habitat_name(target_id)], Color(1.0, 0.85, 0.4))
	else:
		hud.call("show_message", "Contract accepted: pick up at %s" % _habitat_name(target_id), Color(1.0, 0.85, 0.4))
	hud.call("update_mission_panel")
	save_progress()


func _on_mission_abandoned() -> void:
	hud.call("show_message", "Contract abandoned", Color(0.85, 0.85, 0.85))
	hud.call("update_mission_panel")
	save_progress()


func _on_upgrade_purchased(upgrade_id: String) -> void:
	player.call("apply_upgrade_modifiers", missions.compute_modifiers())
	var u := missions.get_upgrade(upgrade_id)
	hud.call("show_message", "UPGRADE INSTALLED: %s" % str(u.get("name", upgrade_id)), Color(0.6, 1.0, 0.6))
	hud.call("update_mission_panel")
	save_progress()


func _on_player_died(cause: String, station_name: String) -> void:
	_handle_mission_event(missions.on_player_died())
	hud.call("show_game_over", cause, station_name)


## Urto strutturale: colpo sordo nel casco, scossa della camera e lampo sul visore.
func _on_player_collided(_impact_speed: float, severity: float, _obstacle_name: String) -> void:
	if audio != null:
		audio.call("trigger_impact", severity)
	if chase_camera != null and chase_camera.has_method("add_impact_shake"):
		chase_camera.call("add_impact_shake", severity)
	var visor: Variant = hud.get("visor_overlay") if hud != null else null
	if visor is Object and is_instance_valid(visor) and (visor as Object).has_method("trigger_impact_flash"):
		(visor as Object).call("trigger_impact_flash", severity)


func _on_player_respawned(_station: Node3D) -> void:
	hud.call("hide_game_over")
	chase_camera.call("snap_to_target")


func _ensure_input_actions() -> void:
	for action in DEFAULT_INPUTS.keys():
		if InputMap.has_action(action) and not InputMap.action_get_events(action).is_empty():
			continue
		if not InputMap.has_action(action):
			InputMap.add_action(action)
		for keycode in DEFAULT_INPUTS[action]:
			var ev := InputEventKey.new()
			ev.physical_keycode = keycode
			InputMap.action_add_event(action, ev)
