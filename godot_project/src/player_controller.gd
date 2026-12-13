class_name PlayerController
extends CharacterBody3D
## Pilota *skyrunner* in terza persona: tuta pressurizzata, wing-kit motorizzato
## e pallone di sicurezza. Integra AtmosphereModel + FlightPhysics + SuitSystems.

const AtmosphereModelScript := preload("res://src/atmosphere_model.gd")
const FlightPhysicsScript := preload("res://src/flight_physics.gd")
const SuitSystemsScript := preload("res://src/suit_systems.gd")
const WeatherSystemScript := preload("res://src/weather_system.gd")
const PilotAnimatorScript := preload("res://src/pilot_animator.gd")
const AviatorModelScript := preload("res://src/aviator_model.gd")
const FlightEffectsScript := preload("res://src/flight_effects.gd")
const BalloonModelScript := preload("res://src/balloon_model.gd")

enum FlightState { DOCKED, FLYING, DEAD }

signal telemetry_updated(data: Dictionary)
signal state_changed(new_state: int)
signal hud_message(text: String, color: Color)
signal docked(station: Node3D)
signal launched(station: Node3D)
signal died(cause: String, respawn_station_name: String)
signal respawned(station: Node3D)
signal lightning_struck(intensity: float, distance_m: float)
## Fulmine sul pilota ({"hit": true, danni...}) o deviato dal chaff ({"deflected": true}).
signal lightning_hit(result: Dictionary)
signal collided(impact_speed: float, severity: float, obstacle_name: String)

## Fondo solido: la picchiata piu' veloce muore di calore verso 24 km, rallentata dall'aria densa.
const SAFETY_FLOOR_ALT_KM: float = 15.0
const DOCK_MAX_SPEED: float = 8.0
const DOCK_SPEED_BY_ALT: Array = [[49.0, 8.0], [50.0, 9.5], [52.0, 11.0], [54.0, 12.5], [56.0, 14.5], [58.0, 16.0],
	[59.0, 17.5], [60.0, 20.5], [61.0, 23.0], [62.0, 25.5], [63.0, 28.0], [64.0, 30.0]]
const LAUNCH_SPEED: float = 22.0
const LAUNCH_LIFT: float = 3.5
## Stallo aerodinamico: il muso cala da solo (rad/s) finche' punta sopra questa soglia.
const STALL_RECOVERY_PITCH_RATE: float = 0.55
const STALL_RECOVERY_NOSE_Y: float = -0.15
## Comando morbido: negli ultimi STALL_SOFT_BAND_RAD prima dello stallo il muso su scende
## fino a STALL_SOFT_MIN del comando.
const STALL_SOFT_BAND_RAD: float = 0.14
const STALL_SOFT_MIN: float = 0.35
## Stabilita' di beccheggio: senza comando, se l'incidenza supera quella di planata (8 gradi) il
## muso scende a PITCH_STABILITY_GAIN rad/s per radiante di scarto, al massimo 0.6 rad/s. Mai
## verso l'alto: nelle termiche alzerebbe il muso da solo e la salita crescerebbe di 6 volte.
const PITCH_TRIM_AOA_RAD: float = 0.1396
const PITCH_STABILITY_GAIN: float = 1.5
const PITCH_STABILITY_MAX_RATE: float = 0.6
const AUTO_DOCK_COOLDOWN: float = 2.0
## Urti contro scafi e organismi: rimbalzo lungo la normale, danno sopra 6 m/s effettivi.
const IMPACT_COOLDOWN_S: float = 0.45
const LAUNCH_IMPACT_COOLDOWN_S: float = 0.25
## Contatto lieve (2.5..6 m/s): rimbalzo, colpetto audio, scossa e flash, nessun danno alla tuta.
const CONTACT_FEEDBACK_SPEED_MS: float = 2.5
const CONTACT_FEEDBACK_SEVERITY: float = 0.18
const CONTACT_COOLDOWN_RATIO: float = 0.75
## Collider alare: capsula orizzontale lungo X (apertura), attiva solo in volo.
const WING_COLLIDER_RADIUS: float = 0.42
const WING_COLLIDER_HEIGHT: float = 5.4
const WING_COLLIDER_POS: Vector3 = Vector3(0.0, 0.25, 0.15)
const RESTITUTION_RIGID: float = 0.35
const RESTITUTION_BIO: float = 0.52
const TANGENT_RETENTION: float = 0.72
const IMPACT_MIN_PUSH_MS: float = 3.5
const IMPACT_BIO_MULT: float = 0.65
## Ventaglio delle penne remiganti: alias di AviatorModel.
const PRIMARY_FAN_BASE: float = AviatorModelScript.PRIMARY_FAN_BASE
const PRIMARY_FAN_STEP: float = AviatorModelScript.PRIMARY_FAN_STEP
const PRIMARY_COUNT: int = AviatorModelScript.PRIMARY_COUNT
const KIND_HABITAT: String = "habitat"
const KIND_WILD_FLOATER: String = "wild_floater"
const KIND_HARVESTER: String = "harvester"

@export var pitch_rate: float = 1.15
@export var roll_rate: float = 1.47
@export var yaw_from_bank: float = 1.1
@export var auto_level_rate: float = 0.7

var atmosphere: AtmosphereModelScript
var physics: FlightPhysicsScript = FlightPhysicsScript.new()
var suit: SuitSystemsScript = SuitSystemsScript.new()
var weather: WeatherSystemScript = null

var state: int = FlightState.FLYING
var balloon_active: bool = false
var thrust_ratio: float = 0.0
## Potenza motore persistente scelta con 1..9 / 0 (100%) e spenta con '\'. Shift da' un impulso al 100%.
var throttle_preset: float = 0.0
## Vista in prima persona attiva (casco nascosto per non occludere la camera).
var is_first_person_active: bool = false
var current_station: Node3D = null
var last_station: Node3D = null
var pad_zone_station: Node3D = null
var death_cause: String = ""
var last_atmo: Dictionary = {}
var last_flight: Dictionary = {}
var last_weather: Dictionary = {}
var last_lightning: Dictionary = {}
## Pose procedurali del pilota (in piedi, salto, volo, atterraggio).
var animator: PilotAnimatorScript = PilotAnimatorScript.new()
var last_pose: Dictionary = {}
## Scie alari, scia motore e vapore di decontaminazione.
var flight_effects: FlightEffectsScript
## Ultima telemetria emessa (usata anche dagli effetti di volo).
var last_telemetry: Dictionary = {}

## Ultimi modificatori degli upgrade applicati (vedi MissionSystem.compute_modifiers).
var upgrade_modifiers: Dictionary = {}
var weapon_installed: bool = false
var defense_installed: bool = false

var _dock_cooldown: float = 0.0
var _impact_cooldown: float = 0.0
var _wing_collider: CollisionShape3D
var _pitch_input: float = 0.0
var _roll_input: float = 0.0
var _anim_time: float = 0.0

# Nodi visivi procedurali.
var _visual_root: Node3D
var _body_pivot: Node3D
var _helmet_root: Node3D
var _arm_pivots: Array = []
var _leg_pivots: Array = []
var _knee_pivots: Array = []
var _ankle_pivots: Array = []
var _wing_left: Node3D
var _wing_right: Node3D
var _engine_material: StandardMaterial3D
var _engine_light: OmniLight3D
## Scia del motore (la stessa degli NPC).
var _plume: MeshInstance3D
var _balloon_root: BalloonModelScript
var _balloon_scale: float = 0.0
## Ultima rotta orizzontale valida: serve quando il pilota punta il muso in verticale.
var _balloon_flat_heading: Vector3 = Vector3.FORWARD
var _visor_material: StandardMaterial3D
## Rotazione di radice delle ali: solo rollio differenziale e diedro (la freccia sta nelle giunzioni).
var _wing_flight_left: Vector3 = Vector3.ZERO
var _wing_flight_right: Vector3 = Vector3.ZERO
## Ritrazione delle ali col pallone aperto [0, 1] e chiusura dovuta al beccheggio [0, 1].
var _balloon_retract: float = 0.0
var _pitch_wing_closure: float = 0.0
## Velocita' normalizzata (freccia extra) e fase dell'onda elastica sulle giunzioni.
var _wing_speed_k: float = 0.0
var _wing_flex_phase: float = 0.0


func _ready() -> void:
	_build_collision()
	_build_visuals()
	_build_flight_effects()


func _build_flight_effects() -> void:
	flight_effects = FlightEffectsScript.new()
	add_child(flight_effects)
	flight_effects.configure(
		_wing_left.get_node_or_null("Primaries/WingTipLeft") as Node3D if _wing_left else null,
		_wing_right.get_node_or_null("Primaries/WingTipRight") as Node3D if _wing_right else null,
		_body_pivot.get_node_or_null("FlatpackEngine/PlumeOrigin") as Node3D if _body_pivot else null)


func setup(model: AtmosphereModelScript, weather_system: WeatherSystemScript = null) -> void:
	atmosphere = model
	weather = weather_system


## Applica i modificatori cumulati degli upgrade acquistati (chiavi mancanti = baseline 1.0 / false).
## Il radar_range_mult viene letto dall'HUD tramite `upgrade_modifiers`.
func apply_upgrade_modifiers(mods: Dictionary) -> void:
	upgrade_modifiers = mods.duplicate()
	physics.thrust_power_multiplier = _mod(mods, "thrust_mult")
	suit.acid_wear_mult = _mod(mods, "acid_wear_mult")
	suit.o2_drain_mult = _mod(mods, "o2_drain_mult")
	suit.wing_damage_mult = _mod(mods, "wing_damage_mult")
	suit.floater_refuel_mult = _mod(mods, "floater_refuel_mult")
	weapon_installed = bool(mods.get("weapon_installed", false))
	defense_installed = bool(mods.get("defense_installed", false))


static func _mod(mods: Dictionary, key: String) -> float:
	var v: Variant = mods.get(key, 1.0)
	if not (v is float or v is int):
		return 1.0
	var f := float(v)
	return 1.0 if (is_nan(f) or is_inf(f)) else maxf(f, 0.0)


func get_altitude_km() -> float:
	if atmosphere == null:
		return AtmosphereModelScript.ALTITUDE_MIN_KM + global_position.y / AtmosphereModelScript.WORLD_Y_PER_KM
	return atmosphere.world_y_to_altitude_km(global_position.y)


# --- Ciclo principale -----------------------------------------------------------

func _physics_process(delta: float) -> void:
	if atmosphere == null:
		return
	_anim_time += delta
	_dock_cooldown = maxf(_dock_cooldown - delta, 0.0)
	_impact_cooldown = maxf(_impact_cooldown - delta, 0.0)
	var alt := get_altitude_km()
	last_atmo = atmosphere.sample(alt)
	_update_weather(delta, alt)

	if state != FlightState.DEAD:
		last_pose = animator.step(delta)

	match state:
		FlightState.DOCKED:
			_process_docked(delta)
		FlightState.FLYING:
			_process_flying(delta, alt)
		FlightState.DEAD:
			_process_dead(delta)

	_update_visuals(delta)


## Telemetria ed effetti di volo una volta per frame disegnato, dopo tutti i passi di fisica:
## HUD, radar, cruscotto, cielo e audio si aggiornano con lo stato piu' recente. A ogni passo
## di fisica, con frame lenti, i ridisegni si moltiplicavano e rallentavano ancora il frame.
func _process(delta: float) -> void:
	if atmosphere == null:
		return
	_emit_telemetry()
	if flight_effects != null:
		flight_effects.update_effects(delta, last_telemetry)


func _process_flying(delta: float, alt: float) -> void:
	# Con le ali spezzate restano solo il corpo e i tronchi: comandi al 35%.
	var ctrl_scale := BROKEN_WING_CONTROL_SCALE if suit.is_wings_broken() else 1.0
	_pitch_input = Input.get_axis("pitch_down", "pitch_up") * ctrl_scale
	_roll_input = Input.get_axis("roll_left", "roll_right") * ctrl_scale

	transform.basis = step_attitude(transform.basis, _pitch_input, _roll_input,
		bool(last_flight.get("is_stalled_aoa", false)), balloon_active, ctrl_scale, delta,
		pitch_rate, roll_rate, yaw_from_bank, auto_level_rate, deg_to_rad(float(last_flight.get("aoa_deg", NAN))))

	thrust_ratio = effective_thrust_ratio(throttle_preset, Input.get_action_strength("thrust"), suit.can_use_thrust()) * suit.engine_health_ratio()

	if Input.is_action_just_pressed("toggle_balloon"):
		_toggle_balloon()

	var extra_wind: Vector3 = last_weather.get("wind_delta", Vector3.ZERO)
	last_flight = physics.compute_step(velocity, global_transform.basis, last_atmo, thrust_ratio, balloon_active, delta, extra_wind, suit.wing_health_ratio())
	velocity = last_flight["velocity"]
	var pre_slide_vel := velocity
	move_and_slide()

	# Attracco prima degli urti: un atterraggio morbido nella zona pad non fa danni.
	# Solo automatico (nessun tasto): zona stretta sopra il pad e velocita' relativa bassa.
	if pad_zone_station != null:
		if _dock_cooldown <= 0.0 and relative_approach_speed(pre_slide_vel, pad_zone_station, _air_drift()) < station_dock_limit(pad_zone_station, _pilot_alt_km()):
			dock_at(pad_zone_station)
			return
	_resolve_collisions(pre_slide_vel)

	# Pallone a circuito chiuso: nessun ritiro automatico (il gas non si consuma).
	suit.step(delta, last_atmo, thrust_ratio, balloon_active, false)

	# Fondo solido a SAFETY_FLOOR_ALT_KM: non si scende oltre. Nessuna morte istantanea: la tuta
	# continua a scaldarsi gradualmente (SuitSystems.MAX_HEAT_RISE_PER_S).
	var floor_y := atmosphere.altitude_km_to_world_y(SAFETY_FLOOR_ALT_KM)
	if global_position.y < floor_y or alt < SAFETY_FLOOR_ALT_KM:
		global_position.y = floor_y
		velocity.y = maxf(velocity.y, 0.0)

	if suit.status != SuitSystemsScript.Status.ALIVE:
		_die(suit.status)
		return


## Meteo: correnti nel punto del pilota e fulmini (anche da attraccato o morto, per la scena).
func _update_weather(delta: float, alt: float) -> void:
	if weather == null:
		last_weather = {}
		return
	last_weather = weather.sample_flow(global_position, alt, _anim_time)
	var chaff := bool(upgrade_modifiers.get("defense_installed", false))
	var strike := weather.step_lightning(delta, global_position, alt, state == FlightState.FLYING, chaff)
	if bool(strike.get("struck", false)):
		last_lightning = strike
		lightning_struck.emit(float(strike["flash_intensity"]), float(strike["distance_m"]))
	if bool(strike.get("hit", false)):
		var dmg := suit.apply_lightning_hit(float(strike.get("hit_severity", 0.0)))
		dmg["hit"] = true
		lightning_hit.emit(dmg)
	elif bool(strike.get("deflected", false)):
		lightning_hit.emit({"deflected": true})


func _process_docked(delta: float) -> void:
	thrust_ratio = 0.0
	if current_station != null:
		global_position = current_station.get_dock_position()
	velocity = Vector3.ZERO
	suit.step(delta, last_atmo, 0.0, false, true)
	var prof: Dictionary = {}
	if current_station != null and current_station.has_method("get_refuel_profile"):
		prof = current_station.call("get_refuel_profile")
	# Il simbionte (floater_tech) accelera l'estrazione di O2 e gas sui wild floater.
	var refuel_rate := suit.floater_refuel_mult if station_kind(current_station) == KIND_WILD_FLOATER else 1.0
	suit.refuel(delta, SuitSystemsScript._mult(refuel_rate), prof)
	last_flight = {
		"velocity": Vector3.ZERO, "lift_force": 0.0, "thrust_force": 0.0, "buoyancy_force": 0.0,
		"is_stalled_rarefaction": false, "airspeed": 0.0, "turbulence": 0.0,
		"aoa_deg": 0.0, "is_stalled_aoa": false,
	}
	if Input.is_action_just_pressed("dock_or_launch"):
		launch()


func _process_dead(delta: float) -> void:
	thrust_ratio = 0.0
	velocity = velocity.lerp(Vector3.ZERO, clampf(delta * 1.5, 0.0, 1.0))
	if Input.is_action_just_pressed("restart"):
		respawn()


# --- Azioni ---------------------------------------------------------------------

## Pallone a circuito chiuso: al dispiegamento presta O2 dalle bombole, alla chiusura lo rende.
func _toggle_balloon() -> void:
	if balloon_active:
		var rec := suit.retract_balloon()
		balloon_active = false
		_sync_wing_collider()
		hud_message.emit("Balloon stowed: +%.0f%% O2 recovered" % rec, Color(0.9, 0.9, 0.9))
	elif suit.deploy_balloon():
		balloon_active = true
		_sync_wing_collider()
		hud_message.emit("BALLOON DEPLOYED (-%.0f%% O2 transferred)" % SuitSystemsScript.BALLOON_O2_COST, Color(0.6, 0.9, 1.0))
	else:
		hud_message.emit("BALLOON REFUSED: not enough O2 (need >= %.0f%%)" % SuitSystemsScript.BALLOON_MIN_O2, Color(1.0, 0.35, 0.3))


## instant = true (spawn / respawn): subito in piedi. Dal volo: animazione di atterraggio.
func dock_at(station: Node3D, instant: bool = false) -> void:
	if station == null or state == FlightState.DEAD:
		return
	throttle_preset = 0.0
	var previous_state := state
	if instant or previous_state != FlightState.FLYING:
		animator.reset_standing()
		_balloon_retract = 0.0
		_pitch_wing_closure = 0.0
	else:
		animator.start_landing()
	last_pose = animator.step(0.0)
	_apply_pose(last_pose)
	if current_station != station:
		_set_station_pilot_docked(current_station, false)
	current_station = station
	_set_station_pilot_docked(station, true)
	# Respawn solo su stazioni sicure (habitat): floaters e harvesters non diventano punto di rinascita.
	if is_safe_respawn_station(station):
		last_station = station
	state = FlightState.DOCKED
	_sync_wing_collider()
	# All'attracco il pallone si chiude e l'O2 prestato torna nelle bombole.
	if balloon_active or suit.balloon_stored_o2 > 0.0:
		suit.retract_balloon()
	balloon_active = false
	velocity = Vector3.ZERO
	# Atterra livellato. Sugli habitat il muso punta sempre verso l'esterno (scafo alle spalle),
	# cosi' il salto non finisce contro la struttura; sugli organismi resta la rotta d'arrivo.
	var fwd := -global_transform.basis.z
	if station.has_method("get_dock_forward"):
		var df: Variant = station.call("get_dock_forward")
		if df is Vector3 and (df as Vector3).is_finite():
			fwd = df
	fwd.y = 0.0
	if fwd.length_squared() < 0.0001:
		fwd = Vector3.FORWARD
	var dir := fwd.normalized()
	var dock_pos: Vector3 = station.get_dock_position()
	if is_inside_tree():
		global_position = dock_pos
		look_at(dock_pos + dir, Vector3.UP)
	else:
		transform = Transform3D(Basis.looking_at(dir, Vector3.UP), dock_pos)
	if flight_effects != null:
		flight_effects.clear_trails()
	state_changed.emit(state)
	docked.emit(station)
	var wing_note := " - wings not repaired here, dock at a habitat" if suit.wing_integrity < SuitSystemsScript.RESOURCE_MAX else ""
	match station_kind(station):
		KIND_WILD_FLOATER:
			hud_message.emit("PERCHED on %s: extracting O2 and gas, no energy recharge%s" % [_station_name(station), wing_note], Color(0.7, 1.0, 0.45))
		KIND_HARVESTER:
			hud_message.emit("DOCKED on harvester %s: reduced resupply%s" % [_station_name(station), wing_note], Color(0.5, 1.0, 0.85))
		_:
			hud_message.emit("DOCKED at %s: resupplying" % _station_name(station), Color(0.5, 1.0, 0.6))


func launch() -> void:
	if state != FlightState.DOCKED:
		return
	var station := current_station
	state = FlightState.FLYING
	throttle_preset = 0.0
	_sync_wing_collider()
	current_station = null
	_set_station_pilot_docked(station, false)
	_dock_cooldown = AUTO_DOCK_COOLDOWN
	_impact_cooldown = LAUNCH_IMPACT_COOLDOWN_S
	var fwd := -global_transform.basis.z
	velocity = fwd * LAUNCH_SPEED + Vector3.UP * LAUNCH_LIFT
	# Salto da un organismo in deriva: eredita la sua velocita' orizzontale.
	if station != null and is_instance_valid(station) and station.has_method("get_drift_velocity"):
		var drift: Variant = station.call("get_drift_velocity")
		if drift is Vector3 and (drift as Vector3).is_finite():
			velocity += Vector3((drift as Vector3).x, 0.0, (drift as Vector3).z)
	global_position += Vector3.UP * 1.5
	animator.start_launch()
	last_pose = animator.step(0.0)
	_apply_pose(last_pose)
	state_changed.emit(state)
	launched.emit(station)
	hud_message.emit("Released: flying", Color(0.9, 0.9, 0.9))


func respawn() -> void:
	_set_station_pilot_docked(current_station, false)
	suit.reset()
	balloon_active = false
	throttle_preset = 0.0
	death_cause = ""
	state = FlightState.FLYING
	_sync_wing_collider()
	_balloon_retract = 0.0
	_pitch_wing_closure = 0.0
	velocity = Vector3.ZERO
	var station := last_station
	if station != null:
		dock_at(station, true)
	_update_wing_damage_visuals()
	if flight_effects != null:
		flight_effects.clear_trails()
	respawned.emit(station)


func _die(status_value: int) -> void:
	_set_station_pilot_docked(current_station, false)
	state = FlightState.DEAD
	_sync_wing_collider()
	_balloon_retract = 0.0
	_pitch_wing_closure = 0.0
	balloon_active = false
	thrust_ratio = 0.0
	throttle_preset = 0.0
	death_cause = SuitSystemsScript.status_name(status_value)
	state_changed.emit(state)
	died.emit(death_cause, _station_name(last_station))


## Rimbalzo contro un ostacolo (normale verso il pilota): la componente normale si inverte
## con restituzione (membrane biologiche piu' elastiche) e spinta minima, quella tangenziale
## viene smorzata. effective_speed e' la velocita' normale d'urto (-35% sulle membrane).
static func compute_collision_rebound(pilot_vel: Vector3, obstacle_vel: Vector3, normal: Vector3, is_biological: bool) -> Dictionary:
	var pv := pilot_vel if pilot_vel.is_finite() else Vector3.ZERO
	var ov := obstacle_vel if obstacle_vel.is_finite() else Vector3.ZERO
	var n := normal.normalized() if (normal.is_finite() and normal.length_squared() > 0.000001) else Vector3.UP
	var rel := pv - ov
	var vn := rel.dot(n)
	var closing := maxf(-vn, 0.0)
	if closing <= 0.0:
		return {"velocity": pv, "closing_speed": 0.0, "effective_speed": 0.0}
	var tangent := rel - n * vn
	var e := RESTITUTION_BIO if is_biological else RESTITUTION_RIGID
	var out_rel := tangent * TANGENT_RETENTION + n * maxf(closing * e, IMPACT_MIN_PUSH_MS)
	return {
		"velocity": ov + out_rel,
		"closing_speed": closing,
		"effective_speed": closing * (IMPACT_BIO_MULT if is_biological else 1.0),
	}


## Dopo move_and_slide: sceglie l'urto piu' forte, rimbalza e applica il danno alla tuta.
func _resolve_collisions(pre_slide_vel: Vector3) -> void:
	var count := get_slide_collision_count()
	if count <= 0:
		return
	var best: Dictionary = {}
	var best_station: Node3D = null
	var best_bio := false
	var best_wing_hit := false
	for i in range(count):
		var col := get_slide_collision(i)
		if col == null:
			continue
		var station := _collision_station(col.get_collider() as Node)
		var obstacle_vel := Vector3.ZERO
		if station != null and station.has_method("get_drift_velocity"):
			var dv: Variant = station.call("get_drift_velocity")
			if dv is Vector3 and (dv as Vector3).is_finite():
				obstacle_vel = dv
		var bio := is_biological_station(station)
		var r := compute_collision_rebound(pre_slide_vel, obstacle_vel, col.get_normal(), bio)
		if best.is_empty() or float(r["closing_speed"]) > float(best["closing_speed"]):
			best = r
			best_station = station
			best_bio = bio
			best_wing_hit = _wing_collider != null and col.get_local_shape() == _wing_collider
	if best.is_empty() or float(best["closing_speed"]) <= 0.0:
		return
	velocity = best["velocity"]
	var eff := float(best["effective_speed"])
	if _impact_cooldown > 0.0 or eff < CONTACT_FEEDBACK_SPEED_MS:
		return
	# Aviatore NPC urtato: barcolla e viene spinto via, poi riprende la rotta.
	if best_station != null and best_station.has_method("notify_struck"):
		best_station.call("notify_struck", pre_slide_vel)
	var obstacle := _station_name(best_station) if best_station != null else "struttura"
	if eff < SuitSystemsScript.IMPACT_SAFE_SPEED_MS:
		# Contatto lieve: si sente e si vede, la tuta resta integra.
		_impact_cooldown = IMPACT_COOLDOWN_S * CONTACT_COOLDOWN_RATIO
		collided.emit(eff, CONTACT_FEEDBACK_SEVERITY, obstacle)
		hud_message.emit("Contact with %s (%.1f m/s)" % [obstacle, eff], Color(0.95, 0.85, 0.55))
		return
	_impact_cooldown = IMPACT_COOLDOWN_S
	var res := suit.apply_impact(eff, best_wing_hit)
	# Ali appena spezzate: il collider largo sparisce nello stesso frame.
	_sync_wing_collider()
	var sev := float(res.get("severity", 0.0))
	collided.emit(eff, maxf(sev, 0.15), obstacle)
	if bool(res.get("lethal", false)):
		hud_message.emit("CRASH into %s (%.0f m/s)" % [obstacle, eff], Color(1.0, 0.3, 0.2))
	elif bool(res.get("wings_broken", false)):
		hud_message.emit("WINGS BROKEN on %s (%.0f m/s): deploy balloon [B] and reach a habitat" % [obstacle, eff], Color(1.0, 0.3, 0.2))
	else:
		var what := "membrane of" if best_bio else "hull of"
		var wing_txt := ", wings %.0f%%" % suit.wing_integrity if float(res.get("wing_damage", 0.0)) > 0.0 else ""
		hud_message.emit("IMPACT with %s %s (%.0f m/s): suit damaged%s" % [what, obstacle, eff, wing_txt], Color(1.0, 0.7, 0.25))


## Stazione (habitat o organismo) che possiede il collider urtato, o null.
static func _collision_station(collider: Node) -> Node3D:
	var n := collider
	while n != null:
		# Habitat e organismi (attraccabili) o aviatori NPC (ostacoli in moto, non attraccabili).
		if n.has_method("get_dock_position") or n.has_method("is_aviator"):
			return n as Node3D
		n = n.get_parent()
	return null


## Organismi e bio-harvester: membrane elastiche che attutiscono l'urto.
static func is_biological_station(station: Node3D) -> bool:
	if station == null or not is_instance_valid(station):
		return false
	if station.get("organism_kind") != null:
		return true
	return str(station.get("style")) == "bio_harvester"


## Velocita' del pilota relativa alla stazione: sottrae la deriva di un organismo in moto.
## Gli habitat sono fermi ma il pilota vola dentro il vento (9-11 m/s in quota): per loro conta
## la velocita' rispetto all'aria (air_drift), cosi' una frenata col pallone attracca da ogni lato.
static func relative_approach_speed(pilot_vel: Vector3, station: Node3D, air_drift: Vector3 = Vector3.ZERO) -> float:
	var v := pilot_vel if pilot_vel.is_finite() else Vector3.ZERO
	if station != null and is_instance_valid(station) and station.has_method("get_drift_velocity"):
		var drift: Variant = station.call("get_drift_velocity")
		if drift is Vector3 and (drift as Vector3).is_finite():
			return (v - (drift as Vector3)).length()
	var air := air_drift if air_drift.is_finite() else Vector3.ZERO
	return (v - air).length()


## Assetto di un passo, condiviso da pilota e aviatori NPC: beccheggio e rollio locali,
## coppia di recupero in stallo (muso giu'), virata indotta dall'inclinazione, livellamento
## automatico senza comando di rollio. Input non finiti valgono zero.
static func step_attitude(b: Basis, pitch_in: float, roll_in: float, stalled_aoa: bool, balloon: bool,
		ctrl_scale: float, dt: float, p_rate: float = 1.15, r_rate: float = 1.47,
		yaw_bank: float = 1.1, level_rate: float = 0.7, aoa_rad: float = NAN) -> Basis:
	var h := 0.0 if (is_nan(dt) or is_inf(dt)) else dt
	var p := 0.0 if (is_nan(pitch_in) or is_inf(pitch_in)) else pitch_in
	var r := 0.0 if (is_nan(roll_in) or is_inf(roll_in)) else roll_in
	var c := 1.0 if (is_nan(ctrl_scale) or is_inf(ctrl_scale)) else ctrl_scale
	var out := b if (b.x.is_finite() and b.y.is_finite() and b.z.is_finite()) else Basis()
	var aoa_ok := not (is_nan(aoa_rad) or is_inf(aoa_rad))
	var pitch := p
	# Comando morbido: vicino allo stallo il muso su perde forza (il muso giu' resta pieno).
	if aoa_ok and pitch > 0.0:
		var stall := FlightPhysicsScript.STALL_AOA_RAD
		pitch *= lerpf(1.0, STALL_SOFT_MIN, smoothstep(stall - STALL_SOFT_BAND_RAD, stall, aoa_rad))
	out = out * Basis(Vector3.RIGHT, pitch * p_rate * h)
	# Stabilita' di beccheggio: senza comando il muso scende verso il flusso d'aria (mai su).
	if aoa_ok and absf(p) < 0.1 and not stalled_aoa and not balloon:
		var turn := clampf(PITCH_STABILITY_GAIN * (aoa_rad - PITCH_TRIM_AOA_RAD), 0.0, PITCH_STABILITY_MAX_RATE)
		out = out * Basis(Vector3.RIGHT, -turn * h)
	out = out * Basis(Vector3.FORWARD, r * r_rate * h)
	# Stallo aerodinamico: coppia di recupero che abbassa il muso per riprendere velocita'.
	if stalled_aoa and not balloon and (-out.z).y > STALL_RECOVERY_NOSE_Y:
		out = out * Basis(Vector3.RIGHT, -STALL_RECOVERY_PITCH_RATE * h)
	var right_y := out.x.y
	out = Basis(Vector3.UP, right_y * yaw_bank * h) * out
	if absf(r) < 0.1:
		out = out * Basis(Vector3.FORWARD, right_y * level_rate * c * h)
	return out.orthonormalized()


## Soglia d'attracco per quota (km, m/s): fino a 49 km 8 m/s; sopra, l'aria rarefatta frena meno
## e la soglia e' la velocita' minima di una richiamata reale (fisica vera) piu' circa 3 m/s.
static func dock_speed_limit(alt_km: float) -> float:
	if is_nan(alt_km) or is_inf(alt_km):
		return DOCK_MAX_SPEED
	var table := DOCK_SPEED_BY_ALT
	if alt_km <= float(table[0][0]):
		return DOCK_MAX_SPEED
	for i in range(1, table.size()):
		var a0: float = table[i - 1][0]
		var a1: float = table[i][0]
		if alt_km <= a1:
			return lerpf(float(table[i - 1][1]), float(table[i][1]), (alt_km - a0) / (a1 - a0))
	return float(table[table.size() - 1][1])


## Soglia alla quota della stazione (habitat e organismi hanno alt_km), altrimenti a quella del pilota.
static func station_dock_limit(station: Node3D, pilot_alt_km: float) -> float:
	var alt := pilot_alt_km
	if station != null and is_instance_valid(station):
		var a: Variant = station.get("alt_km")
		if a is float or a is int:
			alt = float(a)
	return dock_speed_limit(alt)


func _pilot_alt_km() -> float:
	return float(last_atmo.get("alt_km", NAN))


## Aria in cui vola il pilota adesso (vento medio + vento meteo orizzontale).
func _air_drift() -> Vector3:
	var extra: Variant = last_weather.get("wind_delta", Vector3.ZERO)
	return FlightPhysicsScript.air_drift(last_atmo, extra if extra is Vector3 else Vector3.ZERO)


func _set_station_pilot_docked(station: Node3D, is_docked: bool) -> void:
	if station != null and is_instance_valid(station) and station.has_method("set_pilot_docked"):
		station.call("set_pilot_docked", is_docked)


## Chiamati dai segnali di HabitatStation.
func on_pad_entered(station: Node3D, body: Node3D) -> void:
	if body != self:
		return
	pad_zone_station = station
	if state == FlightState.FLYING and _dock_cooldown <= 0.0 and relative_approach_speed(velocity, station, _air_drift()) < station_dock_limit(station, _pilot_alt_km()):
		dock_at(station)


func on_pad_exited(station: Node3D, body: Node3D) -> void:
	if body != self:
		return
	if pad_zone_station == station:
		pad_zone_station = null


# --- Telemetria -----------------------------------------------------------------

## Stallo da mostrare: solo in volo e senza pallone (appeso al pallone, ali retratte, lo stallo
## aerodinamico non conta: step_attitude lo ignora gia').
static func telemetry_stall(physics_stall: bool, flying: bool, balloon: bool) -> bool:
	return physics_stall and flying and not balloon


## Velocita' verticale in m/s di quota reale. La scala verticale del mondo e' compressa
## (WORLD_Y_PER_KM m di mondo per km), quindi 1 m/s di mondo vale 1000/WORLD_Y_PER_KM m/s di quota:
## cosi' il variometro torna con la variazione dell'altimetro.
static func vertical_speed_ms(world_vy: float) -> float:
	return world_vy * 1000.0 / AtmosphereModelScript.WORLD_Y_PER_KM

func _emit_telemetry() -> void:
	var attitude := get_attitude_deg() if state == FlightState.FLYING else Vector2.ZERO
	var fwd := -global_transform.basis.z
	var heading := fposmod(rad_to_deg(atan2(fwd.x, -fwd.z)), 360.0)
	var data := {
		"alt_km": get_altitude_km(),
		"atmo": last_atmo,
		"velocity": velocity,
		"airspeed": float(last_flight.get("airspeed", velocity.length())),
		"ground_speed": velocity.length(),
		"vertical_speed": vertical_speed_ms(velocity.y),
		"heading_deg": heading,
		"position": global_position,
		"state": state,
		"thrust": thrust_ratio,
		"balloon_active": balloon_active,
		"stalled": bool(last_flight.get("is_stalled_rarefaction", false)),
		"aoa_deg": float(last_flight.get("aoa_deg", 0.0)) if state == FlightState.FLYING else 0.0,
		"is_stalled_aoa": telemetry_stall(bool(last_flight.get("is_stalled_aoa", false)), state == FlightState.FLYING, balloon_active),
		"lift_force": float(last_flight.get("lift_force", 0.0)),
		"thrust_force": float(last_flight.get("thrust_force", 0.0)),
		"thrust_mult": physics.thrust_power_multiplier,
		"buoyancy_force": float(last_flight.get("buoyancy_force", 0.0)),
		"turbulence": float(last_flight.get("turbulence", 0.0)),
		"energy": suit.energy,
		"oxygen": suit.oxygen,
		"balloon_gas": suit.balloon_gas,
		"balloon_stored_o2": suit.balloon_stored_o2,
		"suit_heat": suit.suit_heat,
		"acid_wear": suit.acid_wear,
		"wing_integrity": suit.wing_integrity,
		"wings_broken": suit.is_wings_broken(),
		"engine_integrity": suit.engine_integrity,
		"engine_flameout_s": suit.engine_flameout_s,
		"engine_dead": suit.is_engine_dead(),
		"overheat_warning": suit.is_overheating_warning(),
		"status": suit.status,
		"death_cause": death_cause,
		"station_name": _station_name(current_station),
		"pad_zone_name": _station_name(pad_zone_station),
		"docked_kind": station_kind(current_station) if state == FlightState.DOCKED else "",
		"pad_zone_kind": station_kind(pad_zone_station),
		"density_factor": clampf(float(last_atmo.get("density_kg_m3", 1.225)) / FlightPhysicsScript.REF_DENSITY_KG_M3, 0.04, 2.2),
		"weather_wind": last_weather.get("wind_delta", Vector3.ZERO),
		"updraft_ms": float(last_weather.get("updraft_ms", 0.0)),
		"swirl_ms": float(last_weather.get("swirl_ms", 0.0)),
		"storm_intensity": float(last_weather.get("storm_intensity", 0.0)),
		"in_storm": bool(last_weather.get("in_storm", false)),
		"in_vortex": bool(last_weather.get("in_vortex", false)),
		"weather_cell_kind": str(last_weather.get("active_cell_kind", "")),
		"flash_intensity": weather.flash_intensity if weather != null else 0.0,
		"pitch_deg": attitude.x,
		"roll_deg": attitude.y,
		"roll_input": _roll_input if state == FlightState.FLYING else 0.0,
		"decon_active": is_decon_active(),
		"pose_state": animator.pose,
		"pose_progress": animator.progress,
	}
	last_telemetry = data
	telemetry_updated.emit(data)


## Assetto in gradi: x = beccheggio (muso su > 0), y = rollio (ala destra giu' > 0).
func get_attitude_deg() -> Vector2:
	var b := global_transform.basis.orthonormalized()
	var fwd := -b.z
	var pitch := rad_to_deg(asin(clampf(fwd.y, -1.0, 1.0)))
	var roll := rad_to_deg(atan2(-b.x.y, b.y.y))
	return Vector2(_finite(pitch), _finite(roll))


## Profilo di rifornimento della stazione corrente (habitat = 1.0 ovunque).
func current_refuel_profile() -> Dictionary:
	if current_station != null and is_instance_valid(current_station) and current_station.has_method("get_refuel_profile"):
		var prof: Variant = current_station.call("get_refuel_profile")
		if prof is Dictionary:
			return prof
	return {}


## Vapore di decontaminazione: attraccato, usura acido > 0.5 e stazione che la ripara.
func is_decon_active() -> bool:
	if state != FlightState.DOCKED or current_station == null or suit.acid_wear <= 0.5:
		return false
	var prof := current_refuel_profile()
	return SuitSystemsScript._profile_rate(prof, "acid_repair") > 0.0


## "habitat", "wild_floater", "harvester" oppure "" senza stazione.
static func station_kind(station: Node3D) -> String:
	if station == null or not is_instance_valid(station):
		return ""
	var k: Variant = station.get("organism_kind")
	return str(k) if k != null else KIND_HABITAT


static func is_safe_respawn_station(station: Node3D) -> bool:
	if station == null:
		return false
	var safe: Variant = station.get("is_safe_respawn")
	return safe == null or bool(safe)


func _station_name(station: Node3D) -> String:
	if station == null:
		return ""
	var n: Variant = station.get("display_name")
	return str(n) if n != null else str(station.name)


# --- Costruzione procedurale (stile steampunk) ----------------------------------

const BRASS_COLOR: Color = AviatorModelScript.BRASS_COLOR
const VISOR_SILVER: Color = AviatorModelScript.VISOR_SILVER
const WING_SEGMENTS: int = 3
## Ali spezzate: autorita' residua dei comandi (solo corpo e tronchi d'ala).
const BROKEN_WING_CONTROL_SCALE: float = 0.35
## Soglie visive del danno alle ali (integrita' %): sotto 75 via le remiganti,
## sotto 40 via le sezioni media ed esterna, a 0 ali assenti.
const WING_DAMAGE_PRIMARIES_PCT: float = 75.0
const WING_DAMAGE_OUTER_PCT: float = 40.0
## Pose delle 3 porzioni alari (spalla/omero, gomito/avambraccio, polso/mano), in rad:
## freccia (sweep, verso dietro), arco/diedro (arch, verso l'alto), torsione della corda (twist).
## Aperto: arco naturale da gabbiano/rapace.
const WING_OPEN_SWEEPS: Array = [0.12, 0.26, 0.42]
const WING_OPEN_ARCH: Array = [0.14, 0.02, -0.07]
const WING_OPEN_TWIST: Array = [0.04, 0.0, -0.04]
## Picchiata o cabrata ripida: ali raccolte all'indietro come un falco.
const WING_DIVE_SWEEPS: Array = [1.10, 1.32, 1.48]
const WING_DIVE_ARCH: Array = [0.24, -0.08, -0.22]
const WING_DIVE_TWIST: Array = [0.0, 0.0, 0.0]
## Piega anatomica compatta (pallone aperto / pad): gomito sollevato lungo il fianco.
const WING_FOLD_SWEEPS: Array = [1.45, -1.25, 1.50]
const WING_FOLD_ARCH: Array = [0.20, 0.44, -0.20]
const WING_FOLD_TWIST: Array = [0.0, 0.0, 0.0]
## Chiusura col beccheggio: piena a -75 gradi (picchiata) e a +85 gradi (cabrata quasi verticale).
const WING_PITCH_DIVE_FULL_DEG: float = -75.0
const WING_PITCH_OPEN_HIGH_DEG: float = 45.0
const WING_PITCH_CLIMB_FULL_DEG: float = 85.0
## Velocita' (1/s) di ritrazione col pallone e di chiusura col beccheggio.
const BALLOON_WING_RETRACT_RATE: float = 2.2
const PITCH_WING_CLOSURE_RATE: float = 5.0


func _build_collision() -> void:
	var shape := CollisionShape3D.new()
	var sphere := SphereShape3D.new()
	sphere.radius = 1.2
	shape.shape = sphere
	add_child(shape)
	# Ali: le punte toccano gli scafi prima del busto. Forma non scalata, ruotata lungo X.
	_wing_collider = CollisionShape3D.new()
	_wing_collider.name = "WingCollider"
	var capsule := CapsuleShape3D.new()
	capsule.radius = WING_COLLIDER_RADIUS
	capsule.height = WING_COLLIDER_HEIGHT
	_wing_collider.shape = capsule
	_wing_collider.position = WING_COLLIDER_POS
	_wing_collider.rotation = Vector3(0.0, 0.0, PI * 0.5)
	add_child(_wing_collider)
	_sync_wing_collider()


## Collider alare attivo solo in volo ad ali aperte: attraccato, morto o col pallone aperto
## (ali retratte) niente contatti fantasma larghi 5.4 m.
## Danno visibile alle ali: remiganti perse sotto 75%, sezioni media/esterna sotto 40%,
## ali assenti a rottura totale.
func _update_wing_damage_visuals() -> void:
	var wi := suit.wing_integrity
	var wings_visible := wi > 0.0
	for wing in [_wing_left, _wing_right]:
		if wing == null or not is_instance_valid(wing):
			continue
		(wing as Node3D).visible = wings_visible
		var parts := {"WingSegment_0": wings_visible, "WingSegment_1": wi >= WING_DAMAGE_OUTER_PCT,
			"WingSegment_2": wi >= WING_DAMAGE_OUTER_PCT, "Primaries": wi >= WING_DAMAGE_PRIMARIES_PCT}
		for part in parts:
			var n := (wing as Node3D).get_node_or_null(part) as Node3D
			if n != null:
				n.visible = bool(parts[part])


func _sync_wing_collider() -> void:
	if _wing_collider != null:
		_wing_collider.disabled = (state != FlightState.FLYING) or balloon_active or suit.is_wings_broken()


func _build_visuals() -> void:
	_visual_root = Node3D.new()
	_visual_root.name = "Visual"
	add_child(_visual_root)
	_body_pivot = Node3D.new()
	_body_pivot.name = "BodyRig"
	_visual_root.add_child(_body_pivot)
	var model := AviatorModelScript.new(AviatorModelScript.KIND_STEAMPUNK, AviatorModelScript.PLAYER_PALETTE)
	model.build(_body_pivot)
	_helmet_root = model._helmet_root
	_arm_pivots = model._arm_pivots
	_leg_pivots = model._leg_pivots
	_knee_pivots = model._knee_pivots
	_ankle_pivots = model._ankle_pivots
	_wing_left = model.wing_left
	_wing_right = model.wing_right
	_engine_material = model._engine_material
	_engine_light = model._engine_light
	_visor_material = model._visor_material
	_plume = AviatorModelScript.build_plume(_visual_root.find_child("PlumeOrigin", true, false) as Node3D)
	_build_balloon()


## Punto di vista degli occhi nel sistema locale del casco (davanti al centro, sotto la visiera).
const FIRST_PERSON_EYE_LOCAL: Vector3 = Vector3(0.0, 0.04, -0.22)


## Rotazione Euler della penna f-esima: alias di AviatorModel.primary_feather_rotation.
static func primary_feather_rotation(side: float, f: int) -> Vector3:
	return AviatorModelScript.primary_feather_rotation(side, f)


## Trasformata globale degli occhi del pilota: segue il casco (e quindi assetto e animazioni).
func get_first_person_transform() -> Transform3D:
	if _helmet_root != null and is_instance_valid(_helmet_root):
		var xform := _helmet_root.global_transform if _helmet_root.is_inside_tree() else _helmet_root.transform
		var origin := xform * FIRST_PERSON_EYE_LOCAL
		var basis := xform.basis.orthonormalized()
		if origin.is_finite() and basis.is_finite():
			return Transform3D(basis, origin)
	return global_transform if is_inside_tree() else transform


## In prima persona il guscio del casco sparisce: la camera e' dentro di esso.
func set_first_person_view(enabled: bool) -> void:
	is_first_person_active = enabled
	if _helmet_root != null and is_instance_valid(_helmet_root):
		_helmet_root.visible = not enabled




## Aggancio del pallone all'imbragatura, vicino al baricentro del pilota.
const BALLOON_ANCHOR_LOCAL: Vector3 = Vector3(0.0, 0.35, 0.0)
## Punti sul pilota (riferimento del Player, ruotano con lui): imbragatura tra le spalle,
## dove arrivano i tiranti, e attacco del tubo sul fianco dello zaino-motore.
const BALLOON_HARNESS_LOCAL: Vector3 = Vector3(0.0, 0.45, -0.15)
## Sul fianco del motore, tra la gondola hitech (larga 0.32) e lo zaino steampunk (0.39).
const BALLOON_BACKPACK_LOCAL: Vector3 = Vector3(0.37, 0.5, 0.44)
## Gonfiaggio completo in 0.8 s (stesso tempo per sgonfiare).
const BALLOON_INFLATE_RATE: float = 1.25


## Basis ortonormale sempre verticale (+Y == Vector3.UP), orientata lungo la proiezione
## orizzontale della rotta del pilota. A beccheggio +-90 gradi usa fallback_flat.
static func upright_balloon_basis(pilot_basis: Basis, fallback_flat: Vector3 = Vector3.FORWARD) -> Basis:
	var fwd := -pilot_basis.z
	var flat := Vector3(fwd.x, 0.0, fwd.z)
	if not flat.is_finite() or flat.length_squared() < 0.0001:
		flat = Vector3(fallback_flat.x, 0.0, fallback_flat.z)
	if not flat.is_finite() or flat.length_squared() < 0.0001:
		flat = Vector3.FORWARD
	return Basis.looking_at(flat.normalized(), Vector3.UP)


## Pallone di sicurezza (BalloonModel): rete, tiranti e tubo, gonfiato da 0 a 1 quando attivo.
## Resta figlio di Visual, ma _update_visuals lo tiene sempre verticale sopra il pilota.
func _build_balloon() -> void:
	_balloon_root = BalloonModelScript.new()
	_balloon_root.position = BALLOON_ANCHOR_LOCAL
	_visual_root.add_child(_balloon_root)


func _update_visuals(delta: float) -> void:
	if _visual_root == null:
		return
	_update_wing_damage_visuals()
	var flying := state == FlightState.FLYING
	# Radice delle ali: diedro col beccheggio (entrambe le spalle su) e rollio differenziale.
	# La freccia (anche quella da velocita') sta nelle tre giunzioni.
	var speed_k := clampf(velocity.length() / FlightPhysicsScript.MAX_SPEED, 0.0, 1.0) if flying else 0.0
	var turbulence := clampf(_finite(last_flight.get("turbulence", 0.0)), 0.0, 1.0)
	var dihedral := (0.08 + _pitch_input * 0.12) if flying else 0.25
	var flap := sin(_anim_time * 7.0) * 0.015 * turbulence
	var k := clampf(delta * 6.0, 0.0, 1.0)
	_wing_flight_left = _wing_flight_left.lerp(Vector3(-_roll_input * 0.14, 0.0, -(dihedral + flap)), k)
	_wing_flight_right = _wing_flight_right.lerp(Vector3(_roll_input * 0.14, 0.0, dihedral + flap), k)
	_wing_speed_k = lerpf(_wing_speed_k, speed_k, k)
	_wing_flex_phase = fmod(_wing_flex_phase + delta * (2.5 + 4.0 * speed_k + 3.0 * turbulence), TAU * 64.0)
	# Pallone aperto: ali retratte. Picchiata o cabrata quasi verticale: ali chiuse indietro.
	if flying:
		_balloon_retract = move_toward(_balloon_retract, 1.0 if balloon_active else 0.0, delta * BALLOON_WING_RETRACT_RATE)
		var target_c := pitch_wing_closure(get_attitude_deg().x) if not balloon_active else 0.0
		_pitch_wing_closure = move_toward(_pitch_wing_closure, target_c, delta * PITCH_WING_CLOSURE_RATE)
	else:
		_balloon_retract = 0.0
		_pitch_wing_closure = 0.0
	if last_pose.is_empty():
		last_pose = animator.step(0.0)
	_apply_pose(last_pose)

	# Motore come gli NPC: ugelli e scia azzurri, solo in volo con spinta.
	var engine_t := thrust_ratio if state == FlightState.FLYING else 0.0
	AviatorModelScript.apply_engine_thrust(engine_t, _engine_material, _plume)
	_engine_light.light_energy = engine_t * 2.5

	var target := 1.0 if balloon_active else 0.0
	_balloon_scale = move_toward(_balloon_scale, target, delta * BALLOON_INFLATE_RATE)
	_update_balloon_pose()

	# Visiera argentata: tinta rossa ed emissione solo al crescere del calore della tuta.
	var heat_k := clampf((suit.suit_heat - 40.0) / 60.0, 0.0, 1.0)
	_visor_material.albedo_color = VISOR_SILVER.lerp(Color(0.95, 0.55, 0.5), heat_k * 0.6)
	_visor_material.emission_energy_multiplier = heat_k * 2.0


## Il pallone non segue beccheggio e rollio: resta verticale (+Y mondo) sopra il centro
## del pilota e ruota solo con la rotta orizzontale. Il pilota (BodyRig) ruota sotto di lui.
func _update_balloon_pose() -> void:
	var pilot_basis := global_transform.basis.orthonormalized() if is_inside_tree() else transform.basis.orthonormalized()
	var fwd := -pilot_basis.z
	var flat := Vector3(fwd.x, 0.0, fwd.z)
	if flat.is_finite() and flat.length_squared() > 0.01:
		_balloon_flat_heading = flat.normalized()
	var upright := upright_balloon_basis(pilot_basis, _balloon_flat_heading)
	_balloon_root.set_inflation(_balloon_scale)
	if not _balloon_root.visible:
		return
	if _balloon_root.is_inside_tree():
		# Origine esattamente sulla verticale del centro del pilota (scarto orizzontale nullo).
		_balloon_root.global_transform = Transform3D(upright, global_position + BALLOON_ANCHOR_LOCAL)
	else:
		_balloon_root.basis = pilot_basis.inverse() * upright
		_balloon_root.position = pilot_basis.inverse() * BALLOON_ANCHOR_LOCAL
	# Tiranti e tubo: punti del pilota portati nel riferimento verticale del pallone.
	var to_local := upright.inverse()
	_balloon_root.update_rig(to_local * (pilot_basis * BALLOON_HARNESS_LOCAL - BALLOON_ANCHOR_LOCAL),
		to_local * (pilot_basis * BALLOON_BACKPACK_LOCAL - BALLOON_ANCHOR_LOCAL))


## Applica la posa del PilotAnimator al rig: busto, casco, braccia, gambe e ali.
func _apply_pose(pose: Dictionary) -> void:
	if _body_pivot == null:
		return
	var body_pitch := _finite(pose.get("body_pitch", 0.0))
	var leg_bend := _finite(pose.get("leg_bend", 0.0))
	var leg_spread := _finite(pose.get("leg_spread", 0.0))
	var arm_pitch := _finite(pose.get("arm_pitch", 0.0))
	var foot_flex := _finite(pose.get("foot_flex", 0.0))
	# Piega effettiva: animator (pad/atterraggio) oppure ritrazione col pallone aperto.
	var anim_fold := clampf(_finite(pose.get("wing_fold", 0.0)), 0.0, 1.0)
	var fold := maxf(anim_fold, clampf(_balloon_retract, 0.0, 1.0))
	var flare := clampf(_finite(pose.get("wing_flare", 0.0)), 0.0, 1.0)
	_body_pivot.rotation = Vector3(body_pitch, 0.0, 0.0)
	_body_pivot.position = Vector3(0.0, _finite(pose.get("body_y_offset", 0.0)), 0.0)
	# Il casco contro-ruota: la visiera argentata guarda sempre avanti (-Z).
	_helmet_root.rotation = Vector3(_finite(pose.get("helmet_pitch", -body_pitch)), 0.0, 0.0)
	# Braccia: +pitch in avanti (lato ventre), apertura laterale quando si bilancia.
	for arm in _arm_pivots:
		var side: float = signf((arm as Node3D).position.x)
		(arm as Node3D).rotation = Vector3(arm_pitch, side * absf(arm_pitch) * 0.35, 0.0)
	# Gambe: anca in avanti, ginocchio indietro (doppio), caviglia compensa; foot_flex appoggia la pianta in piedi.
	for i in range(_leg_pivots.size()):
		var hip := _leg_pivots[i] as Node3D
		var side: float = signf(hip.position.x)
		hip.rotation = Vector3(leg_bend, side * leg_spread, 0.0)
		(_knee_pivots[i] as Node3D).rotation = Vector3(-2.0 * leg_bend, 0.0, 0.0)
		(_ankle_pivots[i] as Node3D).rotation = Vector3(leg_bend + foot_flex, 0.0, 0.0)
	_apply_wing_pose(_wing_left, _wing_flight_left, fold, flare)
	_apply_wing_pose(_wing_right, _wing_flight_right, fold, flare)


## Chiusura delle ali [0, 1] dal beccheggio: aperte tra 0 e +45 gradi, chiuse
## gradualmente in picchiata (piena a -75) e verso la verticale (piena a +85). NaN/INF -> 0.
static func pitch_wing_closure(pitch_deg: float) -> float:
	if is_nan(pitch_deg) or is_inf(pitch_deg):
		return 0.0
	if pitch_deg < 0.0:
		var t := clampf(-pitch_deg / absf(WING_PITCH_DIVE_FULL_DEG), 0.0, 1.0)
		return lerpf(t, t * t * (3.0 - 2.0 * t), 0.45)
	if pitch_deg > WING_PITCH_OPEN_HIGH_DEG:
		var span := maxf(WING_PITCH_CLIMB_FULL_DEG - WING_PITCH_OPEN_HIGH_DEG, 1.0)
		var t := clampf((pitch_deg - WING_PITCH_OPEN_HIGH_DEG) / span, 0.0, 1.0)
		return lerpf(t, t * t * (3.0 - 2.0 * t), 0.5)
	return 0.0


## Rotazioni Euler (twist, freccia, arco) delle 3 porzioni alari: volo aperto -> picchiata
## con pitch_closure, poi piega compatta con fold. sy > 0 porta entrambe le ali indietro (+Z),
## sz > 0 le solleva (+Y). speed_k aggiunge freccia, flex_wave un'onda elastica sulle giunzioni.
static func compute_wing_segment_rotations(side: float, fold: float, pitch_closure: float,
		speed_k: float = 0.0, flex_wave: float = 0.0) -> Array[Vector3]:
	var sd := 1.0 if (is_nan(side) or side >= 0.0) else -1.0
	var c := clampf(_finite(pitch_closure), 0.0, 1.0)
	var f := clampf(_finite(fold), 0.0, 1.0)
	var sk := clampf(_finite(speed_k), 0.0, 1.0)
	var wave := _finite(flex_wave)
	var out: Array[Vector3] = []
	for i in range(WING_SEGMENTS):
		var sy_flight := lerpf(float(WING_OPEN_SWEEPS[i]), float(WING_DIVE_SWEEPS[i]), c) + 0.08 * sk * (1.0 - c) * (0.4 + 0.3 * float(i))
		var wave_att := 1.0 - maxf(c, f)
		var joint_wave := sin(wave - float(i) * 0.45) * 0.05 * (0.5 + 0.5 * float(i)) * wave_att
		var sz_flight := lerpf(float(WING_OPEN_ARCH[i]), float(WING_DIVE_ARCH[i]), c) + joint_wave
		var sx_flight := lerpf(float(WING_OPEN_TWIST[i]), float(WING_DIVE_TWIST[i]), c)
		var sy := lerpf(sy_flight, float(WING_FOLD_SWEEPS[i]), f)
		var sz := lerpf(sz_flight, float(WING_FOLD_ARCH[i]), f)
		var sx := lerpf(sx_flight, float(WING_FOLD_TWIST[i]), f)
		out.append(Vector3(sx, -sd * sy, sd * sz))
	return out


## Ala: radice (rollio differenziale + diedro, attenuati da piega e chiusura), flare in frenata,
## catena cinematica 3D sulle tre giunzioni (sempre congiunte) e remiganti allineate all'ultima.
func _apply_wing_pose(wing: Node3D, flight_rot: Vector3, fold: float, flare: float) -> void:
	if wing == null:
		return
	var side: float = wing.get_meta("side", 1.0)
	var spans: Array = wing.get_meta("spans", [])
	var root_att := 1.0 - maxf(fold, _pitch_wing_closure * 0.7)
	wing.rotation = flight_rot * root_att + Vector3(-flare * 0.55, 0.0, -side * flare * 0.3) * (1.0 - fold)
	var seg_rots := compute_wing_segment_rotations(side, fold, _pitch_wing_closure, _wing_speed_k, _wing_flex_phase)
	var pos := Vector3.ZERO
	for i in range(mini(spans.size(), seg_rots.size())):
		var seg := wing.get_node_or_null("WingSegment_%d" % i) as Node3D
		if seg == null:
			continue
		seg.position = pos
		seg.rotation = seg_rots[i]
		pos += seg.basis * Vector3(side * float(spans[i]) * 0.95, 0.0, 0.0)
	AviatorModelScript.pose_primaries(wing, pos)


## Preset motore da un tasto: 1..9 -> 0.1..0.9, 0 -> 1.0 (riga principale e tastierino),
## '\\' -> 0.0 (KEY_BACKSLASH o unicode 92, anche su layout italiano). -1.0 per gli altri tasti.
static func throttle_preset_from_key(keycode: int, physical_keycode: int = 0, unicode: int = 0) -> float:
	if keycode == KEY_BACKSLASH or physical_keycode == KEY_BACKSLASH or unicode == 92:
		return 0.0
	for code in [keycode, physical_keycode]:
		if code >= KEY_1 and code <= KEY_9:
			return float(code - KEY_1 + 1) * 0.1
		if code == KEY_0 or code == KEY_KP_0:
			return 1.0
		if code >= KEY_KP_1 and code <= KEY_KP_9:
			return float(code - KEY_KP_1 + 1) * 0.1
	return -1.0


## Spinta effettiva: il massimo tra preset persistente e impulso Shift, zero senza energia.
static func effective_thrust_ratio(preset: float, boost_action: float, can_thrust: bool) -> float:
	if not can_thrust:
		return 0.0
	return clampf(maxf(clampf(_finite(preset), 0.0, 1.0), clampf(_finite(boost_action), 0.0, 1.0)), 0.0, 1.0)


func _unhandled_input(event: InputEvent) -> void:
	if state != FlightState.FLYING:
		return
	if is_inside_tree() and get_tree().paused:
		return
	if not (event is InputEventKey):
		return
	var k := event as InputEventKey
	if not k.pressed or k.echo:
		return
	var preset := throttle_preset_from_key(k.keycode, k.physical_keycode, k.unicode)
	if preset >= 0.0:
		throttle_preset = preset
		if is_inside_tree():
			get_viewport().set_input_as_handled()


static func _finite(v: Variant) -> float:
	var f := float(v) if (v is float or v is int) else 0.0
	return 0.0 if (is_nan(f) or is_inf(f)) else f


func _add_mesh(parent: Node3D, mesh: Mesh, material: Material, pos: Vector3,
		rot: Vector3 = Vector3.ZERO, scl: Vector3 = Vector3.ONE) -> MeshInstance3D:
	return AviatorModelScript._add_mesh(parent, mesh, material, pos, rot, scl)


func _cylinder(radius: float, height: float) -> CylinderMesh:
	return AviatorModelScript._cylinder(radius, height)


func _mat(color: Color, roughness: float, metallic: float = 0.0) -> StandardMaterial3D:
	return AviatorModelScript._mat(color, roughness, metallic)


func _brass_mat() -> StandardMaterial3D:
	return AviatorModelScript._brass_mat()


func _iron_mat() -> StandardMaterial3D:
	return AviatorModelScript._iron_mat()
