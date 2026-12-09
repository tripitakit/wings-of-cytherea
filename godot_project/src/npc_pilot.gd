class_name NpcPilot
extends RefCounted
## Pilota automatico di un aviatore NPC: stessa aerodinamica del giocatore (FlightPhysics) e
## stessi comandi (beccheggio, rollio, gas, pallone) con lo stesso assetto (step_attitude).
## Il pilota automatico non sposta mai l'NPC: decide i comandi, la fisica fa il resto.

const FlightPhysicsScript := preload("res://src/flight_physics.gd")
const PlayerControllerScript := preload("res://src/player_controller.gd")

enum Mode { RESTING, TAKEOFF, CRUISE, APPROACH, GO_AROUND, BALLOON, LOST }

const SUBSTEP_S: float = 1.0 / 60.0
## Margine sulla velocita' di stallo per safe_speed e pavimento assoluto (m/s).
const SAFE_FACTOR: float = 1.35
const SAFE_MIN_MS: float = 14.0
const BANK_MAX_RAD: float = 0.5
const GAMMA_MAX_RAD: float = 0.45
const GAMMA_MIN_RAD: float = -0.35
const LOOKAHEAD_MIN_M: float = 60.0
const LOOKAHEAD_S: float = 2.0
const LOOKAHEAD_FINAL_S: float = 2.0
## Guadagni del pilota automatico.
const K_HEADING: float = 1.2
const K_ROLL: float = 2.5
const K_PITCH: float = 3.0
const K_GAMMA: float = 0.8
const K_SPEED_GAMMA: float = 1.2
const K_SPEED_THR: float = 1.5
## Decollo: passa in crociera a questo multiplo della velocita' di stallo.
const TAKEOFF_EXIT_MARGIN: float = 1.2
const LAUNCH_UP_M: float = 1.5
## Frazione dell'incidenza di stallo che il pilota automatico non supera mai.
const ALPHA_LIMIT: float = 0.75
## Avvicinamento: a questa distanza dalla fine rotta si prepara l'attracco.
const APPROACH_START_M: float = 1200.0
## Tratto rettilineo prima del punto di richiamata (stabilizza velocita' e direzione).
const FINAL_STRAIGHT_M: float = 400.0
## Zona del pad rispetto al punto d'attracco: raggio orizzontale e fascia verticale.
const PAD_ZONE_RADIUS_M: float = 9.0
const PAD_ZONE_BELOW_M: float = 3.0
const PAD_ZONE_ABOVE_M: float = 3.0
## Richiamata: candidati (multiplo della velocita' di stallo, angolo del muso in gradi).
const ZOOM_SPEEDS: Array = [1.4, 1.7, 2.0, 2.4]
const ZOOM_PITCH_DEG: Array = [30.0, 35.0, 40.0, 45.0, 50.0, 55.0, 60.0, 65.0]
## Finestra utile: velocita' sotto questa frazione del limite d'attracco.
const ZOOM_MARGIN: float = 0.85
const ZOOM_MAX_S: float = 12.0
## Velocita' all'ingresso della richiamata accettata entro questa frazione di quella pianificata.
const ZOOM_ENTRY_TOL: float = 0.2
const GO_AROUND_M: float = 300.0
## Pallone: margine sotto la quota minima della tratta, soglia per gli NPC bassi, uscita, perdita.
const BALLOON_BELOW_ROUTE_KM: float = 2.5
const BALLOON_DEEP_ALT_KM: float = 45.0
const BALLOON_EXIT_KM: float = 1.0
const BALLOON_EXIT_VY: float = 1.0
const BALLOON_EXIT_S: float = 3.0
const LOST_ALT_KM: float = 44.0
## Schivata: niente schivate cosi' vicino al pad in avvicinamento; distanza del punto di mira.
const DODGE_PAD_EXCLUSION_M: float = 60.0
const DODGE_AIM_AHEAD_M: float = 20.0
const DODGE_AIM_GAIN: float = 2.0
## Correzione laterale nella richiamata (rad di inclinazione per metro fuori dal piano).
const ZOOM_K_LATERAL: float = 0.06
## Controllo predittivo della richiamata: ogni quanto si ripianifica, passo e orizzonte della
## previsione, politiche provate (scarto del muso in gradi, gas).
const ZOOM_REPLAN_S: float = 0.8
const ZOOM_PREDICT_DT: float = 1.0 / 10.0
## Passo della simulazione del piano di richiamata (piu' grosso del passo di volo: costo).
const ZOOM_PLAN_DT: float = 1.0 / 20.0
const ZOOM_PREDICT_EVERY: int = 2
## Vento meteo campionato a questa frequenza; atmosfera ricalcolata oltre ATMO_REUSE_KM di quota.
const WEATHER_SAMPLE_HZ: float = 10.0
const ATMO_REUSE_KM: float = 0.025
const ZOOM_PREDICT_S: float = 10.0
const ZOOM_POLICIES: Array = [Vector3(0, 0, 0), Vector3(8, 0, 0), Vector3(-8, 0, 0), Vector3(0, 0.5, 0), Vector3(-8, 0.7, 0),
	Vector3(0, 0, 0.15), Vector3(0, 0, -0.15), Vector3(8, 0, 0.15), Vector3(8, 0, -0.15), Vector3(15, 0, 0), Vector3(-15, 1.0, 0)]
const ZOOM_BANK_MAX_RAD: float = 0.35
## Anticipo (s) del punto del piano verso cui si corregge di lato.
const ZOOM_AIM_AHEAD_S: float = 0.5
const ZOOM_K_LATERAL_VEL: float = 0.15
const ZOOM_SAMPLE_S: float = 0.1
## Ritardo dei comandi usato nel piano (pilota di abilita' media).
const PLAN_LAG_S: float = 0.375
## Tratto livellato prima della richiamata e tolleranze d'ingresso (m, rad).
const LEVEL_RUN_M: float = 350.0
## Pendenza in meno (rad) per ogni frazione di velocita' mancante, in salita.
const K_ENERGY_GAMMA: float = 0.5
const LEVEL_RUN_MIN_M: float = 120.0
## Velocita' prudente (x stallo) da cui si calcola la picchiata prima della richiamata.
const DIVE_REF_FACTOR: float = 1.15
## Linea d'arrivo: distanza laterale per considerarsi allineati e tratto di raccordo.
const ON_LINE_M: float = 40.0
const JOIN_M: float = 300.0
## Finestra minima perche' una velocita' d'ingresso sia accettata.
const ZOOM_MIN_WINDOW_S: float = 0.5
const ZOOM_ENTRY_POS_M: float = 6.0
const ZOOM_ENTRY_LATERAL_M: float = 30.0
const ZOOM_ENTRY_VERTICAL_M: float = 15.0
## Mancato massimo previsto (m) per tentare la richiamata.
const ZOOM_ENTRY_MAX_MISS_M: float = 3.0
const ZOOM_ENTRY_GAMMA_RAD: float = 0.1

## Piani di richiamata gia' calcolati, per quota e direzione d'arrivo.
static var _zoom_plans: Dictionary = {}
static var zoom_plans_computed: int = 0

var pos: Vector3 = Vector3.ZERO
var vel: Vector3 = Vector3.ZERO
var basis: Basis = Basis()
var throttle: float = 0.0
var balloon: bool = false
var mode: int = Mode.RESTING
var skill: float = 0.5
var alt_km: float = 50.0
var last_flight: Dictionary = {}
var physics: FlightPhysicsScript
## Velocita' di crociera nominale della rotta (m/s): la quota alta la alza fino al margine.
var cruise_speed: float = 20.0
## Passi di fisica eseguiti (diagnostica: i test contano i sotto-passi).
var substeps: int = 0

var atmosphere
var weather
var _acc: float = 0.0
var _route: PackedVector3Array = PackedVector3Array()
var _route_cum: PackedFloat32Array = PackedFloat32Array()
var _route_s: float = 0.0
var _route_seg: int = 0
var _pitch_f: float = 0.0
var _roll_f: float = 0.0
var _thr_f: float = 0.0
var _replan_t: float = 0.0
var _zoom_policy: Vector3 = Vector3.ZERO
var _zoom_wind: Vector3 = Vector3.ZERO
## Previsione spalmata sui passi: indice della politica in prova (-1: ferma), attesa, migliore.
var _pred_i: int = -1
var _pred_wait: int = 0
var _pred_best: Vector3 = Vector3.ZERO
var _pred_cost: float = INF
var _predict_physics: FlightPhysicsScript = null
## Campioni riusati: vento meteo (aggiornato a WEATHER_SAMPLE_HZ) e atmosfera (per quota).
var _flow: Vector3 = Vector3.ZERO
var _flow_t: float = -INF
var _atmo_cache: Dictionary = {}
var _atmo_alt: float = INF

## Attracco: pad di destinazione (station puo' essere null nei test: pad fermo in pad_point).
var has_pad: bool = false
var pad_station: Node3D = null
var pad_point: Vector3 = Vector3.ZERO
var pad_fwd: Vector3 = Vector3.RIGHT
var rest_offset: Vector3 = Vector3.ZERO
var pad_alt_km: float = 50.0
var docked_this_step: bool = false
var dock_speed: float = INF
var approach_attempts: int = 0
var approach_attempts_last: int = 0
var _zoom: Dictionary = {}
var _zooming: bool = false
var _zoom_t: float = 0.0
var _zoom_entry: Vector3 = Vector3.ZERO
var _approach_dir: Vector3 = Vector3.LEFT
var _zoom_heading: Vector3 = Vector3.LEFT
## Motivo dell'ultima riattaccata (diagnostica).
var last_go_around_reason: String = ""

## Pallone e perdita. route_min_alt_km: quota piu' bassa della tratta (la imposta il traffico).
var route_min_alt_km: float = 0.0
## NPC delle quote basse: pallone gia' sotto BALLOON_DEEP_ALT_KM.
var deep: bool = false
## Solo per i test: false impedisce di aprire il pallone.
var allow_balloon: bool = true
## Dopo il pallone serve una nuova rotta (la calcola il traffico).
var needs_reroute: bool = false
var lost_this_step: bool = false
var _balloon_calm_t: float = 0.0
## Minaccia (giocatore): posizione e velocita'; Vector3.INF = nessuna.
var _threat_pos: Vector3 = Vector3.INF
var _threat_vel: Vector3 = Vector3.ZERO


func _init(atmo_model, weather_system, skill_value: float = 0.5, turbulence_phase: float = 0.0) -> void:
	atmosphere = atmo_model
	weather = weather_system
	skill = clampf(skill_value if not is_nan(skill_value) else 0.5, 0.0, 1.0)
	physics = FlightPhysicsScript.new()
	physics._time = turbulence_phase if is_finite(turbulence_phase) else 0.0


## Velocita' minima di sostentamento (m/s) alla densita' data: portanza massima = peso.
static func stall_speed(rho: float) -> float:
	var r := maxf(rho if is_finite(rho) else 0.0, 0.01)
	var F := FlightPhysicsScript
	return sqrt(2.0 * F.VENUS_GRAVITY / (r * F.WING_AREA_OVER_MASS * F.CL_MAX))


static func safe_speed(rho: float) -> float:
	return maxf(stall_speed(rho) * SAFE_FACTOR, SAFE_MIN_MS)


## Rotta come spezzata in coordinate mondo; il progresso riparte dall'inizio.
func set_route(points: PackedVector3Array) -> void:
	_route = PackedVector3Array()
	for p in points:
		if p.is_finite():
			_route.append(p)
	_route_cum = PackedFloat32Array()
	var acc := 0.0
	for i in range(_route.size()):
		if i > 0:
			acc += _route[i].distance_to(_route[i - 1])
		_route_cum.append(acc)
	_route_s = 0.0
	_route_seg = 0


func route_length() -> float:
	return _route_cum[_route_cum.size() - 1] if _route_cum.size() > 0 else 0.0


func route_remaining() -> float:
	return maxf(route_length() - _route_s, 0.0)


## Lancio dal pad come il pilota: spinta in avanti e in alto piu' la deriva orizzontale del pad.
func launch(from_pos: Vector3, dock_fwd: Vector3, pad_drift: Vector3) -> void:
	var fwd := _flat(dock_fwd)
	pos = (from_pos if from_pos.is_finite() else Vector3.ZERO) + Vector3.UP * LAUNCH_UP_M
	basis = Basis.looking_at(fwd, Vector3.UP)
	vel = fwd * PlayerControllerScript.LAUNCH_SPEED + Vector3.UP * PlayerControllerScript.LAUNCH_LIFT
	if pad_drift.is_finite():
		vel += Vector3(pad_drift.x, 0.0, pad_drift.z)
	mode = Mode.TAKEOFF
	balloon = false
	last_flight = {}
	_pitch_f = 0.0
	_roll_f = 0.0
	_thr_f = 1.0
	_acc = 0.0


## Avanza di dt secondi in sotto-passi fissi da SUBSTEP_S; il resto passa al giro dopo.
func step(dt: float, time_s: float) -> void:
	if not is_finite(dt) or dt <= 0.0:
		return
	var t := time_s if is_finite(time_s) else 0.0
	docked_this_step = false
	lost_this_step = false
	_acc += dt
	var n := 0
	while _acc >= SUBSTEP_S - 1e-9:
		_acc -= SUBSTEP_S
		_substep(SUBSTEP_S, t + n * SUBSTEP_S)
		n += 1


func _substep(h: float, t: float) -> void:
	substeps += 1
	if mode == Mode.RESTING or mode == Mode.LOST:
		return
	alt_km = atmosphere.world_y_to_altitude_km(pos.y)
	if absf(alt_km - _atmo_alt) > ATMO_REUSE_KM or _atmo_cache.is_empty():
		_atmo_cache = atmosphere.sample(alt_km)
		_atmo_alt = alt_km
	var atmo: Dictionary = _atmo_cache
	if weather != null and absf(t - _flow_t) >= 1.0 / WEATHER_SAMPLE_HZ - 1e-6:
		_flow_t = t
		var w: Variant = weather.sample_flow(pos, alt_km, t).get("wind_delta", Vector3.ZERO)
		_flow = w if w is Vector3 and (w as Vector3).is_finite() else Vector3.ZERO
	var flow := _flow
	if alt_km < LOST_ALT_KM:
		mode = Mode.LOST
		balloon = false
		_zooming = false
		lost_this_step = true
		return
	if not balloon and allow_balloon and _needs_balloon():
		balloon = true
		mode = Mode.BALLOON
		_zooming = false
		_balloon_calm_t = 0.0
	var cmd := _autopilot(atmo, flow)
	var lag := lerpf(0.6, 0.15, skill)
	var k := clampf(h / lag, 0.0, 1.0)
	_pitch_f = lerpf(_pitch_f, cmd.x, k)
	_roll_f = lerpf(_roll_f, cmd.y, k)
	_thr_f = lerpf(_thr_f, cmd.z, k)
	throttle = clampf(_thr_f, 0.0, 1.0)
	var stalled := bool(last_flight.get("is_stalled_aoa", false))
	basis = PlayerControllerScript.step_attitude(basis, clampf(_pitch_f, -1.0, 1.0), clampf(_roll_f, -1.0, 1.0),
		stalled, balloon, 1.0, h)
	last_flight = physics.compute_step(vel, basis, atmo, throttle, balloon, h, flow, 1.0)
	var nv: Variant = last_flight.get("velocity", vel)
	vel = nv if nv is Vector3 and (nv as Vector3).is_finite() else Vector3.ZERO
	pos += vel * h
	if not pos.is_finite():
		pos = Vector3.ZERO
	if has_pad and (mode == Mode.APPROACH or mode == Mode.GO_AROUND):
		_check_dock(atmo, flow)
	if balloon:
		_balloon_exit_check(h)
	if _zooming:
		_zoom_t += h


## Comandi del pilota automatico: Vector3(pitch_in, roll_in, throttle).
func _autopilot(atmo: Dictionary, flow: Vector3) -> Vector3:
	if mode == Mode.TAKEOFF:
		return _takeoff(atmo, flow)
	if mode == Mode.BALLOON:
		return _balloon_hold()
	if mode == Mode.CRUISE and has_pad and route_remaining() < APPROACH_START_M:
		begin_approach()
	if mode == Mode.GO_AROUND and route_remaining() < 40.0:
		begin_approach()
	var dodge := _dodge_offset()
	if dodge != Vector3.ZERO:
		if _zooming:
			_go_around("schivata")
		var fwd := _flat(vel) if Vector2(vel.x, vel.z).length() > 1.0 else _flat(-basis.z)
		return _fly_towards(pos + fwd * DODGE_AIM_AHEAD_M + dodge * DODGE_AIM_GAIN, atmo, flow, _target_speed(atmo))
	if mode == Mode.APPROACH:
		return _approach(atmo, flow)
	var target := _lookahead_point()
	return _fly_towards(target, atmo, flow, _target_speed(atmo))


## Decollo: ali livellate, incidenza bassa (poca resistenza), gas pieno; lascia cadere il muso
## finche' la velocita' non basta a volare, poi crociera.
func _takeoff(atmo: Dictionary, flow: Vector3) -> Vector3:
	var F := FlightPhysicsScript
	var rho := float(atmo.get("density_kg_m3", 1.0))
	var v_air := vel - F.air_drift(atmo, flow)
	var airspeed := v_air.length()
	if airspeed >= stall_speed(rho) * TAKEOFF_EXIT_MARGIN and not bool(last_flight.get("is_stalled_aoa", false)):
		mode = Mode.CRUISE
	var roll := atan2(-basis.x.y, basis.y.y)
	var fwd := -basis.z
	var alpha_now := atan2(-v_air.dot(basis.y), maxf(v_air.dot(fwd), 0.5))
	return Vector3(clampf(K_PITCH * (0.05 - alpha_now), -1.0, 1.0), clampf(-K_ROLL * roll, -1.0, 1.0), 1.0)


## Pendenza massima di salita sostenibile (rad) a velocita' v: spinta in eccesso sulla resistenza.
static func climb_gamma(rho: float, v: float) -> float:
	return clampf(hold_gamma(rho, v), 0.0, GAMMA_MAX_RAD)


## Pendenza (rad, negativa se serve scendere) con cui a pieno gas si mantiene la velocita' v.
static func hold_gamma(rho: float, v: float) -> float:
	var F := FlightPhysicsScript
	var q_m := 0.5 * rho * v * v * F.WING_AREA_OVER_MASS
	var cl := clampf(F.VENUS_GRAVITY / maxf(q_m, 0.01), 0.0, F.CL_MAX)
	var drag := q_m * (F.CD_ZERO + F.INDUCED_DRAG_K * cl * cl) + F.BASE_LINEAR_DRAG * v
	var thrust := F.THRUST_MAX_ACCEL * clampf(rho / F.THRUST_DENSITY_REF, F.THRUST_FACTOR_MIN, F.THRUST_FACTOR_MAX)
	return asin(clampf((thrust - drag) / F.VENUS_GRAVITY, -1.0, 1.0))


func _target_speed(atmo: Dictionary) -> float:
	var rho := float(atmo.get("density_kg_m3", 1.0))
	var factor := lerpf(1.45, 1.25, skill)
	return maxf(cruise_speed, maxf(stall_speed(rho) * factor, SAFE_MIN_MS))


## Punto di mira sulla rotta, LOOKAHEAD davanti alla proiezione della posizione.
func _lookahead_point() -> Vector3:
	if _route.size() == 0:
		return pos + _flat(-basis.z) * 100.0
	if _route.size() == 1:
		return _route[0]
	# Proiezione sul solo tratto corrente; si passa al successivo quando la sua fine e' superata
	# o piu' vicina della distanza di mira (le rotte che tornano indietro non si saltano).
	var look := maxf(LOOKAHEAD_MIN_M, vel.length() * (LOOKAHEAD_FINAL_S if mode == Mode.APPROACH else LOOKAHEAD_S))
	while true:
		var a := _route[_route_seg]
		var b := _route[_route_seg + 1]
		var ab := b - a
		var L2 := ab.length_squared()
		var f := 0.0 if L2 < 1e-6 else (pos - a).dot(ab) / L2
		_route_s = maxf(_route_s, _route_cum[_route_seg] + clampf(f, 0.0, 1.0) * sqrt(L2))
		var last := _route_seg >= _route.size() - 2
		if last or not (f >= 1.0 or pos.distance_to(b) < look):
			break
		_route_seg += 1
		_route_s = maxf(_route_s, _route_cum[_route_seg])
	return _point_at(_route_s + look)


func _point_at(s: float) -> Vector3:
	var total := route_length()
	if s >= total:
		return _route[_route.size() - 1]
	for i in range(_route_seg, _route.size() - 1):
		if _route_cum[i + 1] >= s:
			var seg := _route_cum[i + 1] - _route_cum[i]
			var f := 0.0 if seg <= 0.0 else (s - _route_cum[i]) / seg
			return _route[i].lerp(_route[i + 1], f)
	return _route[_route.size() - 1]


## Comandi per volare verso target alla velocita' v_target (m/s, relativa all'aria).
func _fly_towards(target: Vector3, atmo: Dictionary, flow: Vector3, v_target: float) -> Vector3:
	var F := FlightPhysicsScript
	var rho := float(atmo.get("density_kg_m3", 1.0))
	var v_air := vel - F.air_drift(atmo, flow)
	var airspeed := maxf(v_air.length(), 0.1)
	var to := target - pos
	var to_h := Vector3(to.x, 0.0, to.z)
	var dh := maxf(to_h.length(), 1.0)
	# Direzione: errore tra la traccia al suolo e il punto di mira.
	var track := _flat(vel) if Vector2(vel.x, vel.z).length() > 1.0 else _flat(-basis.z)
	var right_t := track.cross(Vector3.UP)
	var head_err := atan2(to_h.dot(right_t), to_h.dot(track))
	# Inclinazione massima ridotta quando il margine sullo stallo e' piccolo.
	var margin := airspeed / stall_speed(rho)
	var stalled := bool(last_flight.get("is_stalled_aoa", false))
	var bank_max := BANK_MAX_RAD * clampf((margin - 1.0) / 0.35, 0.3, 1.0)
	# Riserva di portanza: in virata serve CL / cos(bank); mai oltre l'80% di quella al limite.
	var q0 := 0.5 * rho * airspeed * airspeed * F.WING_AREA_OVER_MASS
	var cl_lim := F.CL_ZERO + F.CL_SLOPE * F.STALL_AOA_RAD * ALPHA_LIMIT
	var cos_min := clampf(F.VENUS_GRAVITY / maxf(q0 * cl_lim, 0.1), 0.0, 1.0)
	bank_max = minf(bank_max, acos(cos_min) * 0.8)
	var bank_des := 0.0 if stalled else clampf(K_HEADING * head_err, -bank_max, bank_max)
	var roll := atan2(-basis.x.y, basis.y.y)
	var roll_in := clampf(K_ROLL * (bank_des - roll), -1.0, 1.0)
	# Pendenza voluta, ridotta se la velocita' cala sotto quella voluta.
	var gamma_des := atan2(to.y, dh)
	# Si cede quota per la velocita' solo vicino allo stallo; sopra, ci pensa il gas.
	var v_guard := minf(v_target, stall_speed(rho) * lerpf(1.45, 1.25, skill))
	gamma_des -= K_SPEED_GAMMA * maxf(v_guard - airspeed, 0.0) / v_guard
	# Salita solo con la spinta in eccesso: oltre si scambia velocita' per quota e si oscilla.
	# Velocita' di riferimento: mai oltre quella di crociera (v0 della richiamata si prende in picchiata).
	var v_ref := minf(v_target, _target_speed(atmo))
	var gamma_cap := hold_gamma(rho, airspeed) * 0.8 + K_ENERGY_GAMMA * (airspeed - v_ref) / maxf(v_ref, 1.0)
	gamma_des = minf(gamma_des, maxf(gamma_cap, 0.0))
	gamma_des = clampf(gamma_des, GAMMA_MIN_RAD, GAMMA_MAX_RAD)
	var gamma := asin(clampf(v_air.y / airspeed, -1.0, 1.0))
	# Incidenza voluta: quella che regge il peso (piu' portanza in virata) piu' la correzione
	# di pendenza; mai oltre ALPHA_LIMIT dello stallo. In stallo: incidenza zero.
	var q_m := 0.5 * rho * airspeed * airspeed * F.WING_AREA_OVER_MASS
	var cl_req := F.VENUS_GRAVITY * cos(gamma_des) / maxf(q_m * cos(roll), 0.1)
	var alpha_trim := (cl_req - F.CL_ZERO) / F.CL_SLOPE
	var alpha_cmd := clampf(alpha_trim + K_GAMMA * (gamma_des - gamma), -0.2, F.STALL_AOA_RAD * ALPHA_LIMIT)
	if stalled:
		alpha_cmd = 0.0
	var fwd := -basis.z
	var alpha_now := atan2(-v_air.dot(basis.y), maxf(v_air.dot(fwd), 0.5))
	var pitch_in := clampf(K_PITCH * (alpha_cmd - alpha_now), -1.0, 1.0)
	# Gas: resistenza stimata + salita voluta + correzione di velocita'.
	var cl := clampf(cl_req, -F.CL_MAX, F.CL_MAX)
	var drag := q_m * (F.CD_ZERO + F.INDUCED_DRAG_K * cl * cl) + F.BASE_LINEAR_DRAG * airspeed
	var thrust_max := F.THRUST_MAX_ACCEL * clampf(rho / F.THRUST_DENSITY_REF, F.THRUST_FACTOR_MIN, F.THRUST_FACTOR_MAX)
	var need := drag + F.VENUS_GRAVITY * sin(gamma_des) + K_SPEED_THR * (v_target - airspeed)
	var saturated := alpha_trim + K_GAMMA * (gamma_des - gamma) >= F.STALL_AOA_RAD * ALPHA_LIMIT
	var thr := 1.0 if (stalled or saturated) else clampf(need / maxf(thrust_max, 0.01), 0.0, 1.0)
	return Vector3(pitch_in, roll_in, thr)


static func _flat(v: Vector3) -> Vector3:
	var f := Vector3(v.x, 0.0, v.z)
	return f.normalized() if f.length_squared() > 1e-6 else Vector3.FORWARD


# --- Attracco ---------------------------------------------------------------------------

## Pad di destinazione. station (HabitatStation) da' la posizione viva del pad che ondeggia;
## dock_fwd e' il lato da cui si arriva (lo stesso del decollo).
func set_target_pad(station: Node3D, dock_point: Vector3, dock_fwd: Vector3, rest_off: Vector3, alt: float) -> void:
	has_pad = true
	pad_station = station
	pad_point = dock_point
	pad_fwd = _flat(dock_fwd)
	rest_offset = rest_off
	pad_alt_km = alt
	approach_attempts = 0


func live_pad_point() -> Vector3:
	if pad_station != null and is_instance_valid(pad_station) and pad_station.has_method("get_dock_position"):
		var p: Variant = pad_station.call("get_dock_position")
		if p is Vector3 and (p as Vector3).is_finite():
			return p
	return pad_point


func in_pad_zone(dock_point: Vector3) -> bool:
	var d := pos - dock_point
	return Vector2(d.x, d.z).length() <= PAD_ZONE_RADIUS_M and d.y >= -PAD_ZONE_BELOW_M and d.y <= PAD_ZONE_ABOVE_M


## Prepara un tentativo con arrivo diretto: direzione dalla posizione attuale al pad, piano di
## richiamata per la quota del pad, punto d'ingresso, tratto livellato e picchiata per la velocita'.
func begin_approach() -> void:
	mode = Mode.APPROACH
	approach_attempts += 1
	_zooming = false
	var pad := live_pad_point()
	_approach_dir = _flat(pad - pos)
	_zoom = zoom_plan(atmosphere, pad_alt_km)
	var atmo_pad: Dictionary = atmosphere.sample(pad_alt_km)
	var wind := FlightPhysicsScript.air_drift(atmo_pad, Vector3.ZERO)
	var v0 := float(_zoom["v0"])
	_zoom_heading = crab_heading(_approach_dir, wind, v0)
	_zoom_wind = wind
	_zoom_entry = pad - zoom_displacement(_zoom, _zoom_heading, wind, float(_zoom["t_mid"]))
	var rho := float(atmo_pad["density_kg_m3"])
	# Velocita' di riferimento prudente: quella tipica dopo una virata, non quella attuale.
	var v_now := minf((vel - wind).length(), stall_speed(rho) * DIVE_REF_FACTOR)
	var dive := maxf(0.0, (v0 * v0 - v_now * v_now) / (2.0 * FlightPhysicsScript.VENUS_GRAVITY)) * 1.3
	var dive_run := clampf(dive / 0.25, 60.0, FINAL_STRAIGHT_M)
	var heading := _flat(vel) if Vector2(vel.x, vel.z).length() > 1.0 else _flat(-basis.z)
	# Gia' sulla linea d'arrivo e nel verso giusto: se lo spazio basta, tratto livellato accorciato.
	# Altrimenti ci si allontana lungo la linea fino a un punto di raccordo, poi si rientra.
	var rel_e := pos - _zoom_entry
	var lat_e := rel_e - _approach_dir * rel_e.dot(_approach_dir)
	var on_line := Vector2(lat_e.x, lat_e.z).length() < ON_LINE_M and heading.dot(_approach_dir) > cos(deg_to_rad(35.0))
	var available := -rel_e.dot(_approach_dir)
	var level := LEVEL_RUN_M
	var join := false
	if on_line and available >= LEVEL_RUN_MIN_M + dive_run + 20.0:
		level = clampf(available - dive_run - 20.0, LEVEL_RUN_MIN_M, LEVEL_RUN_M)
	else:
		join = true
	var level_start := _zoom_entry - _approach_dir * level
	var gate := level_start - _approach_dir * dive_run + Vector3.UP * dive
	var pts := PackedVector3Array([pos])
	if join:
		# Sotto il cancello: piu' strada per risalire con la pendenza possibile.
		var climb := maxf(gate.y - pos.y, 0.0)
		var g_ok := maxf(climb_gamma(rho, stall_speed(rho) * SAFE_FACTOR) * 0.6, 0.05)
		pts.append(gate - _approach_dir * (JOIN_M + climb / tan(g_ok)))
	pts.append(gate)
	pts.append(level_start)
	pts.append(_zoom_entry)
	pts.append(_zoom_entry + _approach_dir * 100.0)
	set_route(pts)


## Direzione (orizzontale, nell'aria) per avanzare al suolo lungo d con vento w a velocita' v.
static func crab_heading(d: Vector3, w: Vector3, v: float) -> Vector3:
	var w_perp := w - d * w.dot(d)
	var along := sqrt(maxf(v * v - w_perp.length_squared(), 1.0))
	return _flat(d * along - w_perp)


## Spostamento al suolo dopo t secondi di richiamata con prua h (nell'aria) e vento w.
static func zoom_displacement(plan: Dictionary, h: Vector3, w: Vector3, t: float) -> Vector3:
	var fw: PackedFloat32Array = plan["fwd"]
	var up: PackedFloat32Array = plan["up"]
	var i := clampi(int(t / ZOOM_SAMPLE_S), 0, fw.size() - 1)
	return h * fw[i] + Vector3.UP * up[i] + Vector3(w.x, 0.0, w.z) * t


func _approach(atmo: Dictionary, flow: Vector3) -> Vector3:
	var F := FlightPhysicsScript
	var v_air := vel - F.air_drift(atmo, flow)
	var airspeed := v_air.length()
	var v0 := float(_zoom["v0"])
	if not _zooming:
		if (pos - _zoom_entry).dot(_approach_dir) >= 0.0 and route_remaining() < 150.0:
			var off := pos - _zoom_entry
			var lat := off - _approach_dir * off.dot(_approach_dir)
			var lateral := Vector2(lat.x, lat.z).length()
			var gamma := asin(clampf(v_air.y / maxf(airspeed, 0.1), -1.0, 1.0))
			# Decide la previsione: si tenta solo se una manovra porta nella zona sotto il limite.
			var good := absf(airspeed - v0) <= v0 * ZOOM_ENTRY_TOL and lateral <= ZOOM_ENTRY_POS_M * 2.5 \
					and absf(off.y) <= ZOOM_ENTRY_POS_M and absf(gamma) <= ZOOM_ENTRY_GAMMA_RAD
			var pred := Vector4(0.0, 0.0, 0.0, 0.0)
			if not good:
				pred = Vector4(0, 0, 0, INF)
				# Ingresso imperfetto ma vicino: una sola prova della politica neutra (costo limitato);
				# poi la previsione spalmata corregge durante la richiamata.
				if lateral <= ZOOM_ENTRY_LATERAL_M and absf(off.y) <= ZOOM_ENTRY_VERTICAL_M:
					_zoom_t = 0.0
					pred.w = _policy_cost(atmo, Vector3.ZERO)
			if pred.w <= ZOOM_ENTRY_MAX_MISS_M:
				_zooming = true
				_zoom_t = 0.0
				_replan_t = 0.0
				_pred_i = -1
				_zoom_policy = Vector3(pred.x, pred.y, pred.z)
			else:
				_go_around("ingresso: v %.1f/%.1f lat %.1f dy %.1f gamma %.2f miss %.1f" % [airspeed, v0, lateral, off.y, gamma, pred.w])
				return _fly_towards(_lookahead_point(), atmo, flow, _target_speed(atmo))
		else:
			return _fly_towards(_lookahead_point(), atmo, flow, v0)
	# Richiamata: muso all'angolo pianificato, gas a zero, ali livellate.
	if _zoom_t > float(_zoom["t_end"]) + 1.5 or (pos - live_pad_point()).dot(_approach_dir) > 25.0:
		_go_around("richiamata mancata")
		return _fly_towards(_lookahead_point(), atmo, flow, _target_speed(atmo))
	# Controllo predittivo: ogni ZOOM_REPLAN_S si simulano in avanti alcune combinazioni di
	# angolo del muso e gas; si tiene quella che porta piu' vicino alla zona del pad sotto il limite.
	# Il costo si spalma: una politica ogni ZOOM_PREDICT_EVERY passi, poi si adotta la migliore.
	_replan_t -= SUBSTEP_S
	if _pred_i < 0 and _replan_t <= 0.0:
		_pred_i = 0
		_pred_wait = 0
		_pred_best = _zoom_policy
		_pred_cost = INF
	if _pred_i >= 0:
		_pred_wait -= 1
		if _pred_wait <= 0:
			_pred_wait = ZOOM_PREDICT_EVERY
			var pol: Vector3 = ZOOM_POLICIES[_pred_i]
			var c := _policy_cost(atmo, pol)
			if c < _pred_cost - 0.01:
				_pred_cost = c
				_pred_best = pol
			_pred_i += 1
			if _pred_i >= ZOOM_POLICIES.size():
				_zoom_policy = _pred_best
				_pred_i = -1
				_replan_t = ZOOM_REPLAN_S
	return _zoom_command(pos, vel, basis, bool(last_flight.get("is_stalled_aoa", false)), _zoom_policy, _zoom_t)


## Comandi della richiamata per lo stato dato e la politica Vector3(scarto del muso in gradi, gas,
## inclinazione aggiunta).
func _zoom_command(p: Vector3, v: Vector3, b: Basis, stalled: bool, policy: Vector3, t: float) -> Vector3:
	var theta := asin(clampf((-b.z).y, -1.0, 1.0))
	var deg_cmd := float(_zoom["deg"]) + policy.x
	var pitch_in := clampf(4.0 * (deg_to_rad(deg_cmd) - theta) + (0.48 if stalled else 0.0), -1.0, 1.0)
	# Correzione laterale verso la traiettoria pianificata (che tiene conto della deriva del vento),
	# non verso il pad: puntare al pad annullerebbe la compensazione del vento.
	# Termine di posizione piu' termine di velocita' laterale (smorza la sbandata).
	var aim := _zoom_entry + zoom_displacement(_zoom, _zoom_heading, _zoom_wind, t)
	var aim_next := _zoom_entry + zoom_displacement(_zoom, _zoom_heading, _zoom_wind, t + ZOOM_AIM_AHEAD_S)
	var v_plan := (aim_next - aim) / ZOOM_AIM_AHEAD_S
	var side := _flat(v).cross(Vector3.UP)
	var e_pos := (aim - p).dot(side)
	var e_vel := (v_plan - v).dot(side)
	var bank_des := clampf(ZOOM_K_LATERAL * e_pos + ZOOM_K_LATERAL_VEL * e_vel + policy.z, -ZOOM_BANK_MAX_RAD, ZOOM_BANK_MAX_RAD)
	var roll := atan2(-b.x.y, b.y.y)
	return Vector3(pitch_in, clampf(K_ROLL * (bank_des - roll), -1.0, 1.0), policy.y)


## Distanza dalla zona del pad (0 = dentro).
func _zone_miss(p: Vector3, pad: Vector3) -> float:
	var d := p - pad
	var hd := maxf(Vector2(d.x, d.z).length() - PAD_ZONE_RADIUS_M, 0.0)
	var dy := maxf(d.y - PAD_ZONE_ABOVE_M, 0.0) + maxf(-PAD_ZONE_BELOW_M - d.y, 0.0)
	return hd + dy


## Simula in avanti la richiamata con la politica pol; ritorna il mancato (m) dalla zona del pad
## sotto il limite di velocita', o 100 + distanza piu' vicina (con penalita' di velocita').
func _policy_cost(atmo: Dictionary, pol: Vector3) -> float:
	var F := FlightPhysicsScript
	var pad := live_pad_point()
	var lim := PlayerControllerScript.dock_speed_limit(pad_alt_km)
	var air := F.air_drift(atmo, Vector3.ZERO)
	var h := ZOOM_PREDICT_DT
	var lag := lerpf(0.6, 0.15, skill)
	var horizon := clampf(float(_zoom["t_end"]) + 1.5 - _zoom_t, 1.0, ZOOM_PREDICT_S)
	var n_steps := int(horizon / h)
	if _predict_physics == null:
		_predict_physics = F.new()
		_predict_physics.turbulence_enabled = false
	var fp := _predict_physics
	var p := pos
	var v := vel
	var b := basis
	var st := bool(last_flight.get("is_stalled_aoa", false))
	var pf := _pitch_f
	var rf := _roll_f
	var tf := _thr_f
	var cost := INF
	var near := INF
	var k := clampf(h / lag, 0.0, 1.0)
	for i in range(n_steps):
		var c := _zoom_command(p, v, b, st, pol, _zoom_t + i * h)
		pf = lerpf(pf, c.x, k)
		rf = lerpf(rf, c.y, k)
		tf = lerpf(tf, c.z, k)
		b = PlayerControllerScript.step_attitude(b, clampf(pf, -1.0, 1.0), clampf(rf, -1.0, 1.0), st, false, 1.0, h)
		var r := fp.compute_step(v, b, atmo, clampf(tf, 0.0, 1.0), false, h)
		v = r["velocity"]
		st = bool(r["is_stalled_aoa"])
		p += v * h
		var a := (v - air).length()
		near = minf(near, _zone_miss(p, pad) + 2.0 * maxf(a - lim * 0.97, 0.0))
		if a < lim * 0.97:
			cost = minf(cost, _zone_miss(p, pad))
			if cost <= 0.0:
				break
		if (p - pad).dot(_approach_dir) > 30.0:
			break
	return cost if cost < INF else 100.0 + near


## Minaccia del giocatore per la schivata (Vector3.INF = nessuna).
func set_threat(player_pos: Vector3, player_vel: Vector3) -> void:
	_threat_pos = player_pos
	_threat_vel = player_vel if player_vel.is_finite() else Vector3.ZERO


## Urto: la spinta si somma alla velocita'.
func apply_kick(kick: Vector3) -> void:
	if kick.is_finite():
		vel += kick


## Si schiva in volo, ma non in avvicinamento a meno di DODGE_PAD_EXCLUSION_M dal pad.
func dodge_allowed() -> bool:
	if mode == Mode.APPROACH and has_pad:
		return pos.distance_to(live_pad_point()) > DODGE_PAD_EXCLUSION_M
	return mode == Mode.CRUISE or mode == Mode.GO_AROUND or mode == Mode.APPROACH


func _dodge_offset() -> Vector3:
	if not _threat_pos.is_finite() or not dodge_allowed():
		return Vector3.ZERO
	return AviatorTraffic.dodge_target(pos, vel, _threat_pos, _threat_vel)


## Quando aprire il pallone: aria troppo rarefatta, troppo sotto la tratta mentre si scende,
## o NPC delle quote basse sotto BALLOON_DEEP_ALT_KM.
func _needs_balloon() -> bool:
	if bool(last_flight.get("is_stalled_rarefaction", false)):
		return true
	if alt_km < route_min_alt_km - BALLOON_BELOW_ROUTE_KM and vel.y < 0.0:
		return true
	return deep and alt_km < BALLOON_DEEP_ALT_KM


## Sotto il pallone: ali livellate, muso orizzontale, motore spento.
func _balloon_hold() -> Vector3:
	var theta := asin(clampf((-basis.z).y, -1.0, 1.0))
	var roll := atan2(-basis.x.y, basis.y.y)
	return Vector3(clampf(-K_PITCH * theta, -1.0, 1.0), clampf(-K_ROLL * roll, -1.0, 1.0), 0.0)


## Ritiro del pallone: vicino alla quota neutra e quasi fermi in verticale per qualche secondo.
func _balloon_exit_check(h: float) -> void:
	var calm := absf(alt_km - FlightPhysicsScript.BALLOON_EQUILIBRIUM_ALT_KM) < BALLOON_EXIT_KM \
			and absf(vel.y) < BALLOON_EXIT_VY
	_balloon_calm_t = _balloon_calm_t + h if calm else 0.0
	if _balloon_calm_t >= BALLOON_EXIT_S:
		balloon = false
		needs_reroute = true
		mode = Mode.CRUISE
		_balloon_calm_t = 0.0


func _go_around(reason: String = "") -> void:
	last_go_around_reason = reason
	mode = Mode.GO_AROUND
	_zooming = false
	var ahead := _flat(vel) if Vector2(vel.x, vel.z).length() > 1.0 else _approach_dir
	set_route(PackedVector3Array([pos, pos + ahead * GO_AROUND_M + Vector3.UP * 20.0]))


## Attracco con la regola del pilota: dentro la zona del pad e sotto il limite di velocita'.
func _check_dock(atmo: Dictionary, flow: Vector3) -> void:
	var pad := live_pad_point()
	if not in_pad_zone(pad):
		return
	var air := FlightPhysicsScript.air_drift(atmo, flow)
	var speed := PlayerControllerScript.relative_approach_speed(vel, pad_station, air)
	var lim := PlayerControllerScript.station_dock_limit(pad_station, pad_alt_km) if pad_station != null else PlayerControllerScript.dock_speed_limit(pad_alt_km)
	if speed >= lim:
		return
	dock_speed = speed
	docked_this_step = true
	approach_attempts_last = approach_attempts
	approach_attempts = 0
	has_pad = false
	_zooming = false
	mode = Mode.RESTING
	pos = pad + rest_offset
	vel = Vector3.ZERO
	throttle = 0.0
	last_flight = {}


## Piano di richiamata alla quota alt, nel riferimento dell'aria (senza vento: la fisica
## dipende solo dalla velocita' rispetto all'aria). Sceglie la velocita' d'ingresso piu' bassa
## con una finestra utile sotto il limite d'attracco, e tra gli angoli quello con la finestra
## piu' lunga. fwd/up: spostamento campionato ogni ZOOM_SAMPLE_S.
static func zoom_plan(atmo_model, alt: float) -> Dictionary:
	var key := "%.2f" % alt
	if _zoom_plans.has(key):
		return _zoom_plans[key]
	var F := FlightPhysicsScript
	var atmo: Dictionary = (atmo_model.sample(alt) as Dictionary).duplicate()
	atmo["wind_speed_ms"] = 0.0
	var rho := float(atmo.get("density_kg_m3", 1.0))
	var lim := PlayerControllerScript.dock_speed_limit(alt) * ZOOM_MARGIN
	var vs := stall_speed(rho)
	var h := ZOOM_PLAN_DT
	var every := int(round(ZOOM_SAMPLE_S / h))
	var best := {}
	var best_min := INF
	for k in ZOOM_SPEEDS:
		var best_k := {}
		for deg in ZOOM_PITCH_DEG:
			var fp := F.new()
			fp.turbulence_enabled = false
			var b := Basis.looking_at(Vector3.FORWARD, Vector3.UP)
			var v: Vector3 = Vector3.FORWARD * vs * float(k)
			var p := Vector3.ZERO
			var st := false
			var w0 := -1.0
			var w1 := -1.0
			var pin_f := 0.0
			var fw := PackedFloat32Array()
			var up := PackedFloat32Array()
			var mina := INF
			var t_min := 0.0
			for i in range(int(ZOOM_MAX_S / h)):
				if i % every == 0:
					fw.append(-p.z)
					up.append(p.y)
				var th := asin(clampf((-b.z).y, -1.0, 1.0))
				var pin := clampf(4.0 * (deg_to_rad(float(deg)) - th) + (0.48 if st else 0.0), -1.0, 1.0)
				pin_f = lerpf(pin_f, pin, clampf(h / PLAN_LAG_S, 0.0, 1.0))
				b = PlayerControllerScript.step_attitude(b, pin_f, 0.0, st, false, 1.0, h)
				var r := fp.compute_step(v, b, atmo, 0.0, false, h)
				v = r["velocity"]
				st = bool(r["is_stalled_aoa"])
				p += v * h
				var a := v.length()
				if a < mina:
					mina = a
					t_min = i * h
				if a < lim:
					if w0 < 0.0:
						w0 = i * h
					w1 = i * h
				elif w0 >= 0.0:
					break
			var cand := {"k": float(k), "deg": float(deg), "v0": vs * float(k), "fwd": fw, "up": up,
				"t_mid": (w0 + w1) * 0.5 if w0 >= 0.0 else t_min, "t_end": w1 if w0 >= 0.0 else t_min,
				"window_s": maxf(w1 - w0, 0.0) if w0 >= 0.0 else 0.0, "min_speed": mina}
			if float(cand["window_s"]) > float(best_k.get("window_s", -1.0)):
				best_k = cand
			if mina < best_min:
				best_min = mina
				if best.is_empty() or float(best["window_s"]) < ZOOM_MIN_WINDOW_S:
					best = cand
		if float(best_k.get("window_s", 0.0)) >= ZOOM_MIN_WINDOW_S:
			best = best_k
			break
	_zoom_plans[key] = best
	zoom_plans_computed += 1
	return best
