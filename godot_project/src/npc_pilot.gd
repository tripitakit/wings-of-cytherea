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
	var atmo: Dictionary = atmosphere.sample(alt_km)
	var flow := Vector3.ZERO
	if weather != null:
		var w: Variant = weather.sample_flow(pos, alt_km, t).get("wind_delta", Vector3.ZERO)
		flow = w if w is Vector3 and (w as Vector3).is_finite() else Vector3.ZERO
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


## Comandi del pilota automatico: Vector3(pitch_in, roll_in, throttle).
func _autopilot(atmo: Dictionary, flow: Vector3) -> Vector3:
	if mode == Mode.TAKEOFF:
		return _takeoff(atmo, flow)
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
	var F := FlightPhysicsScript
	var q_m := 0.5 * rho * v * v * F.WING_AREA_OVER_MASS
	var cl := clampf(F.VENUS_GRAVITY / maxf(q_m, 0.01), 0.0, F.CL_MAX)
	var drag := q_m * (F.CD_ZERO + F.INDUCED_DRAG_K * cl * cl) + F.BASE_LINEAR_DRAG * v
	var thrust := F.THRUST_MAX_ACCEL * clampf(rho / F.THRUST_DENSITY_REF, F.THRUST_FACTOR_MIN, F.THRUST_FACTOR_MAX)
	return asin(clampf((thrust - drag) / F.VENUS_GRAVITY, 0.0, sin(GAMMA_MAX_RAD)))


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
	# Proiezione sul segmento corrente e i successivi (solo in avanti).
	var best_s := _route_s
	var best_d := INF
	for i in range(_route_seg, mini(_route_seg + 3, _route.size() - 1)):
		var a := _route[i]
		var b := _route[i + 1]
		var ab := b - a
		var L2 := ab.length_squared()
		var f := 0.0 if L2 < 1e-6 else clampf((pos - a).dot(ab) / L2, 0.0, 1.0)
		var d := pos.distance_to(a + ab * f)
		if d < best_d:
			best_d = d
			best_s = _route_cum[i] + f * sqrt(L2)
			if best_s >= _route_s:
				_route_seg = i
	_route_s = maxf(_route_s, best_s)
	var look := maxf(LOOKAHEAD_MIN_M, vel.length() * LOOKAHEAD_S)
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
	gamma_des -= K_SPEED_GAMMA * maxf(v_target - airspeed, 0.0) / v_target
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
