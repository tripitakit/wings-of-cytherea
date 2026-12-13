class_name AviatorTraffic
extends Node3D

## Traffico di aviatori NPC tra gli habitat. Ogni NPC e' pilotato da un NpcPilot sulla fisica
## di volo vera (FlightPhysics): decollo, crociera, avvicinamento, attracco, sosta. Puo' sbagliare:
## riattaccate, pallone, perdita sotto 44 km (rimpiazzo dopo RESPAWN_DELAY_S).
## Gli NPC d'alta quota volano tra gli habitat >= HIGH_ALT_KM, quelli di profondita' tra gli
## habitat bassi/medi, le rotte miste attraversano la soglia. state_at (tappe a tempo) serve solo
## a piazzare gli NPC all'avvio.

const AviatorModelScript := preload("res://src/aviator_model.gd")
const PlayerControllerScript := preload("res://src/player_controller.gd")
const NpcPilotScript := preload("res://src/npc_pilot.gd")
const AtmosphereModelScript := preload("res://src/atmosphere_model.gd")
const FlightPhysicsScript := preload("res://src/flight_physics.gd")

const HIGH_ALT_KM: float = 58.0
const CRUISE_SPEED_MIN: float = 18.0
const CRUISE_SPEED_MAX: float = 22.0
const REST_MIN_S: float = 20.0
const REST_MAX_S: float = 60.0
## Punto di sosta: di lato rispetto al punto d'attracco del giocatore, mai sopra di esso.
const REST_SIDE_OFFSET_M: float = 6.0
const REST_UP_M: float = 0.0
## Curva di Bezier della tappa: uscita/ingresso lungo la direzione d'attracco.
const LEG_HANDLE_M: float = 120.0
const LEG_HANDLE_UP_M: float = 20.0
const LEG_SWAY_MAX_M: float = 60.0
const LEG_SAMPLES: int = 64
const MAX_LEGS: int = 10000
const VEL_SAMPLE_S: float = 0.05
## Schivata: previsione dell'avvicinamento minimo nei prossimi DODGE_HORIZON_S secondi; sotto
## DODGE_TRIGGER_M il pilota NPC vira verso uno scarto di DODGE_CLEARANCE_M (manovra vera).
const DODGE_HORIZON_S: float = 3.0
const DODGE_TRIGGER_M: float = 15.0
const DODGE_CLEARANCE_M: float = 22.0
## Urto col giocatore: spinta e barcollamento, poi rientro in rotta.
const STAGGER_S: float = 2.0
const STAGGER_PUSH_MS: float = 6.0

## Livello di dettaglio: modello entro MODEL_SPAWN_M dal pilota, liberato oltre MODEL_FREE_M;
## corpo solido entro COLLISION_RADIUS_M e solo col pilota in volo.
const MODEL_SPAWN_M: float = 3000.0
const MODEL_FREE_M: float = 3600.0
const COLLISION_RADIUS_M: float = 300.0
## Dettaglio: modello articolato sotto LOD_NEAR_M, mesh cotta oltre LOD_FAR_M (isteresi).
const LOD_NEAR_M: float = 110.0
const LOD_FAR_M: float = 130.0
const PLAYER_FLYING_STATE: int = PlayerControllerScript.FlightState.FLYING
## Piazzamento iniziale (state_at): velocita' da EASE_V0_MS a crociera lungo i primi/ultimi EASE_DIST_M.
const EASE_V0_MS: float = 6.0
const EASE_DIST_M: float = 40.0
## Vicino ai pad (primi PAD_GRACE_S dal decollo, ultimi PAD_CLEAR_M dal pad) l'NPC non e' solido.
const PAD_GRACE_S: float = 3.0
const PAD_CLEAR_M: float = 40.0
## Il corpo si accende solo se non si sovrappone gia' al pilota (niente spinte al decollo).
const COLLISION_ARM_CLEAR_M: float = 6.0
## Modelli costruiti tutti in setup() (nascosti); in volo solo di riserva, al massimo uno per passo.
## Oltre MODEL_FREE_M il modello resta in memoria nascosto e riappare senza ricostruirlo.
const MAX_BUILDS_PER_STEP: int = 1
const MAX_FRAME_DT_S: float = 8.0 / 60.0
## Posti di sosta: REST_SLOTS posizioni distinte sui due lati del pad, a passi di REST_SLOT_STEP_M.
const REST_SLOTS: int = 20
const REST_SLOT_STEP_M: float = 1.5
## NPC perso: rimpiazzo dopo RESPAWN_DELAY_S, in sosta su un habitat lontano dal pilota
## (>= MODEL_SPAWN_M); se non ce n'e', nuovo tentativo ogni RESPAWN_RETRY_S.
const RESPAWN_DELAY_S: float = 45.0
const RESPAWN_RETRY_S: float = 1.0
## Dopo il pallone: nuova rotta verso l'habitat piu' vicino, escluso quello entro REROUTE_SKIP_M.
const REROUTE_SKIP_M: float = 50.0
## Rotte: campioni della curva; elica di salita/discesa per le tappe troppo ripide.
const ROUTE_SAMPLES: int = 12
const HELIX_RADIUS_M: float = 250.0
const HELIX_POINTS_PER_TURN: int = 12
const HELIX_GAMMA_FRACTION: float = 0.6
const DESCENT_GAMMA_RAD: float = 0.2

## Contatore diagnostico delle costruzioni di tappa (i test verificano la cache).
static var leg_info_calls: int = 0

@export var high_count: int = 12
@export var deep_count: int = 5
@export var mixed_count: int = 2

var classes: Dictionary = {}
var records: Array = []
var game_time: float = 0.0
var _player: Node3D = null
var _npcs: Dictionary = {}
var _npc_script: GDScript = null
var _atmo = null
var _weather = null
## Contatori (diagnostica e test di lunga durata).
var losses: int = 0
var docks: int = 0
var legs_started: int = 0


## Costruisce rotte e popolazione dagli habitat in scena (HabitatStation). atmosphere nullo:
## modello caricato dal file; weather nullo: niente raffiche.
func setup(stations: Array, player: Node3D, atmosphere = null, weather = null) -> void:
	_player = player
	_npc_script = load("res://src/aviator_npc.gd")
	_atmo = atmosphere
	if _atmo == null:
		_atmo = AtmosphereModelScript.new()
		_atmo.load_from_file()
	_weather = weather
	var habs: Array = []
	for st in stations:
		var node := st as Node3D
		if node == null or not node.has_method("get_dock_position"):
			continue
		var fwd: Vector3 = node.call("get_dock_forward") if node.has_method("get_dock_forward") else Vector3.RIGHT
		habs.append({"id": str(node.get("habitat_id")), "alt_km": float(node.get("alt_km")),
			"dock_pos": node.call("get_dock_position"), "dock_fwd": fwd, "node": node})
	classes = classify(habs)
	# Dati degli habitat non caricati: nessun aviatore (niente giri intorno all'origine).
	if habs.is_empty():
		records = []
		return
	# Piani di richiamata calcolati al caricamento, non al primo avvicinamento (niente scatti).
	for h in habs:
		NpcPilotScript.zoom_plan(_atmo, float(h["alt_km"]))
	records = make_population(classes, high_count, deep_count, mixed_count)
	for r in records:
		_place_initial(r)
	# Modelli costruiti qui, nascosti (~16 ms l'uno): in volo compaiono senza scatti.
	for r in records:
		var npc := _spawn_npc(r)
		npc.visible = false
		npc.call("set_collision_active", false)


## Piazzamento all'avvio dalla fase della tappa (state_at): in sosta o in crociera lungo la rotta.
func _place_initial(r: Dictionary) -> void:
	var st := state_at(r, classes, 0.0)
	var info: Dictionary = st["info"]
	r["leg"] = int(st["leg"])
	r["from"] = info["from"]
	r["to"] = info["to"]
	r["_launch_t"] = -INF
	r["_lost_t"] = -INF
	r["_retry_t"] = 0.0
	var pilot := _new_pilot(r)
	r["pilot"] = pilot
	if bool(st["resting"]):
		_rest_at(r, info["to"], float(info["flight_s"]) + float(info["rest_s"]) - float(st["local_t"]))
		return
	var pos: Vector3 = st["pos"]
	var dir := _flat_dir(st["vel"] as Vector3, (info["to"]["dock_pos"] as Vector3) - pos)
	var alt := float(_atmo.world_y_to_altitude_km(pos.y))
	var atmo: Dictionary = _atmo.sample(alt)
	pilot.pos = pos
	pilot.vel = dir * NpcPilotScript.safe_speed(float(atmo.get("density_kg_m3", 1.0))) + FlightPhysicsScript.air_drift(atmo, Vector3.ZERO)
	pilot.basis = Basis.looking_at(dir, Vector3.UP)
	pilot.mode = NpcPilotScript.Mode.CRUISE
	_set_leg(r, info["from"], info["to"], pos, dir)
	r["_pos"] = pos
	r["_resting"] = false


func _new_pilot(r: Dictionary) -> NpcPilotScript:
	var idx := int(r["index"])
	var pilot := NpcPilotScript.new(_atmo, _weather, lerpf(0.3, 0.9, weyl(idx * 17 + 3)), weyl(idx * 29 + 1) * 100.0)
	pilot.cruise_speed = float(r.get("speed", CRUISE_SPEED_MIN))
	pilot.deep = str(r.get("group", "")) == "deep"
	return pilot


## NPC in sosta su hab per rest_s secondi.
func _rest_at(r: Dictionary, hab: Dictionary, rest_s: float) -> void:
	var pilot: NpcPilotScript = r["pilot"]
	pilot.mode = NpcPilotScript.Mode.RESTING
	pilot.vel = Vector3.ZERO
	pilot.balloon = false
	pilot.has_pad = false
	pilot.pos = rest_spot(hab, int(r["index"])) + _bob_delta(hab)
	r["_hab"] = hab
	r["_info"] = {"to": hab}
	r["_rest_left"] = maxf(rest_s, 0.0)
	r["_pos"] = pilot.pos
	r["_resting"] = true


## Rotta e pad della tappa from -> to, partendo da start con direzione dir.
func _set_leg(r: Dictionary, from: Dictionary, to: Dictionary, start: Vector3, dir: Vector3) -> void:
	var pilot: NpcPilotScript = r["pilot"]
	var idx := int(r["index"])
	r["from"] = from
	r["to"] = to
	r["_info"] = {"from": from, "to": to}
	var dock := (to.get("dock_pos", Vector3.ZERO) as Vector3) + _bob_delta(to)
	pilot.set_route(plan_route(_atmo, start, dir, dock, to.get("dock_fwd", Vector3.RIGHT), (weyl(idx * 7 + int(r["leg"]) * 3) - 0.5) * 2.0 * LEG_SWAY_MAX_M))
	var node: Variant = to.get("node")
	pilot.set_target_pad(node if node is Node3D else null, dock, to.get("dock_fwd", Vector3.RIGHT),
		rest_spot(to, idx) - (to.get("dock_pos", Vector3.ZERO) as Vector3), float(to.get("alt_km", 50.0)))
	pilot.route_min_alt_km = minf(float(from.get("alt_km", 50.0)), float(to.get("alt_km", 50.0)))


static func _flat_dir(v: Vector3, fallback: Vector3) -> Vector3:
	var f := Vector3(v.x, 0.0, v.z)
	if not f.is_finite() or f.length_squared() < 0.01:
		f = Vector3(fallback.x, 0.0, fallback.z)
	if not f.is_finite() or f.length_squared() < 0.0001:
		return Vector3.FORWARD
	return f.normalized()


## Pallone visibile sull'NPC: solo in volo con il pilota automatico in modalita' pallone.
static func npc_balloon_on(pilot: NpcPilotScript) -> bool:
	return pilot != null and pilot.balloon and pilot.mode != NpcPilotScript.Mode.RESTING \
		and pilot.mode != NpcPilotScript.Mode.LOST


## Rotta da start (direzione dir) al punto d'attracco dock: curva della tappa campionata; se la
## pendenza supera quella sostenibile, un'elica alla partenza sale (o scende) quasi tutta la quota.
static func plan_route(atmo_model, start: Vector3, dir: Vector3, dock: Vector3, dock_fwd: Vector3, sway: float) -> PackedVector3Array:
	var pts := PackedVector3Array([start])
	var d := _flat_dir(dir, dock - start)
	var horiz := Vector2(dock.x - start.x, dock.z - start.z).length()
	var dh := dock.y - start.y
	var g_ok := DESCENT_GAMMA_RAD
	if dh > 0.0 and atmo_model != null:
		var alt_top := float(atmo_model.world_y_to_altitude_km(dock.y))
		var rho := float((atmo_model.sample(alt_top) as Dictionary).get("density_kg_m3", 1.0))
		g_ok = maxf(NpcPilotScript.climb_gamma(rho, NpcPilotScript.safe_speed(rho)) * HELIX_GAMMA_FRACTION, 0.03)
	var leg_dh := horiz * tan(g_ok)
	var a := start
	if absf(dh) > leg_dh:
		# Elica: quota da fare in cerchio, alla pendenza g_ok, centro di lato rispetto alla prua.
		var helix_dh := (absf(dh) - leg_dh) * signf(dh)
		var turn_len := TAU * HELIX_RADIUS_M
		var turns := maxi(1, ceili(absf(helix_dh) / (turn_len * tan(g_ok))))
		var side := Vector3(-d.z, 0.0, d.x)
		var center := start + side * HELIX_RADIUS_M
		var n := turns * HELIX_POINTS_PER_TURN
		var r0 := start - center
		for i in range(1, n + 1):
			var ang := -TAU * float(i) / HELIX_POINTS_PER_TURN
			pts.append(center + r0.rotated(Vector3.UP, ang) + Vector3.UP * helix_dh * float(i) / n)
		a = pts[pts.size() - 1]
	var fwd := Vector3(dock_fwd.x, 0.0, dock_fwd.z)
	fwd = fwd.normalized() if fwd.is_finite() and fwd.length_squared() > 0.0001 else Vector3.RIGHT
	for i in range(1, ROUTE_SAMPLES + 1):
		pts.append(leg_point(a, d, dock, fwd, float(i) / ROUTE_SAMPLES, sway))
	return pts


## Al passo fisso della fisica: il pilota NPC integra a 1/60 s, voli riproducibili.
func _physics_process(delta: float) -> void:
	step(frame_dt(delta))


## Passo del traffico per un frame disegnato, limitato come il pilota (8 tick di fisica):
## dopo un blocco lungo gli NPC non saltano avanti rispetto al pilota.
static func frame_dt(delta: float) -> float:
	if is_nan(delta) or is_inf(delta):
		return 0.0
	return clampf(delta, 0.0, MAX_FRAME_DT_S)


## Modelli visibili (quelli lontani restano nascosti in memoria).
func model_count() -> int:
	var n := 0
	for npc in _npcs.values():
		if is_instance_valid(npc) and (npc as Node3D).visible:
			n += 1
	return n


## Spostamento attuale del punto d'attracco rispetto a quello registrato (habitat che ondeggia).
static func _bob_delta(hab: Dictionary) -> Vector3:
	var node: Variant = hab.get("node")
	if node is Node3D and is_instance_valid(node) and (node as Node3D).has_method("get_dock_position"):
		var now: Vector3 = (node as Node3D).call("get_dock_position")
		var d: Vector3 = now - (hab.get("dock_pos", now) as Vector3)
		return d if d.is_finite() else Vector3.ZERO
	return Vector3.ZERO


## Avanza il traffico di dt secondi di gioco (fermo in pausa).
func step(dt: float) -> void:
	if records.is_empty() or is_nan(dt) or is_inf(dt) or dt <= 0.0:
		return
	game_time += dt
	var has_player := _player != null and is_instance_valid(_player)
	var ppos := _player.global_position if has_player and _player.is_inside_tree() else Vector3.INF
	var pvel := Vector3.ZERO
	var flying := false
	if has_player:
		var v: Variant = _player.get("velocity")
		pvel = v if v is Vector3 else Vector3.ZERO
		flying = int(_player.get("state")) == PLAYER_FLYING_STATE
	var builds := 0
	for r in records:
		var idx := int(r["index"])
		var pilot: NpcPilotScript = r["pilot"]
		var npc: Node3D = _npcs.get(idx)
		if npc != null and not is_instance_valid(npc):
			_npcs.erase(idx)
			npc = null
		if pilot.mode == NpcPilotScript.Mode.LOST:
			_step_lost(r, ppos)
			pilot = r["pilot"]
			if pilot.mode == NpcPilotScript.Mode.LOST:
				if npc != null:
					npc.visible = false
					npc.call("set_collision_active", false)
				continue
		if npc != null:
			var kick: Vector3 = npc.get("pending_kick")
			if kick != Vector3.ZERO:
				pilot.apply_kick(kick)
				npc.set("pending_kick", Vector3.ZERO)
		if pilot.mode == NpcPilotScript.Mode.RESTING:
			_step_resting(r, dt)
		var resting := pilot.mode == NpcPilotScript.Mode.RESTING
		var near := ppos.is_finite() and pilot.pos.distance_to(ppos) < COLLISION_RADIUS_M
		if not resting and flying and near:
			pilot.set_threat(ppos, pvel)
		else:
			pilot.set_threat(Vector3.INF, Vector3.ZERO)
		pilot.step(dt, game_time)
		if pilot.docked_this_step:
			docks += 1
			_rest_at(r, r["to"], lerpf(REST_MIN_S, REST_MAX_S, weyl(idx * 31 + int(r["leg"]))))
		if pilot.needs_reroute:
			pilot.needs_reroute = false
			_reroute(r)
		if pilot.lost_this_step:
			losses += 1
			r["_lost_t"] = game_time
			r["_retry_t"] = game_time + RESPAWN_DELAY_S
			if npc != null:
				npc.visible = false
				npc.call("set_collision_active", false)
			continue
		resting = pilot.mode == NpcPilotScript.Mode.RESTING
		if resting:
			pilot.pos = rest_spot(r["_hab"], idx) + _bob_delta(r["_hab"])
		r["_pos"] = pilot.pos
		r["_resting"] = resting
		var pos := pilot.pos
		var dist := pos.distance_to(ppos) if ppos.is_finite() else INF
		if npc == null and dist < MODEL_SPAWN_M and builds < MAX_BUILDS_PER_STEP:
			npc = _spawn_npc(r)
			builds += 1
		elif npc != null and npc.visible and dist > MODEL_FREE_M:
			npc.visible = false
			npc.call("set_collision_active", false)
		elif npc != null and not npc.visible and dist < MODEL_SPAWN_M:
			npc.visible = true
		if npc != null and npc.visible:
			var near_now := bool(npc.get("is_near"))
			if near_now and dist > LOD_FAR_M:
				npc.call("set_lod", false)
			elif not near_now and dist < LOD_NEAR_M:
				npc.call("set_lod", true)
			var face_hab: Dictionary = r["_hab"] if resting else r["to"]
			var face: Vector3 = face_hab.get("dock_fwd", Vector3.RIGHT)
			npc.call("set_balloon_active", npc_balloon_on(pilot))
			npc.call("apply_flight", pos, pilot.vel, pilot.basis, dt, resting, face, 0.0 if resting else pilot.throttle)
			var was_active := (npc as CollisionObject3D).collision_layer != 0
			var pad_d := pos.distance_to(pilot.live_pad_point()) if pilot.has_pad else INF
			npc.call("set_collision_active", collision_wanted(flying, resting, dist, game_time - float(r["_launch_t"]), pad_d, was_active))


## Sosta: allo scadere, nuova tappa verso la prossima destinazione e decollo.
func _step_resting(r: Dictionary, dt: float) -> void:
	r["_rest_left"] = float(r["_rest_left"]) - dt
	if float(r["_rest_left"]) > 0.0:
		return
	var idx := int(r["index"])
	var here: Dictionary = r["_hab"]
	var leg := int(r["leg"])
	var dest: Dictionary = here
	for _k in range(6):
		leg += 1
		dest = _destination(str(r["group"]), classes, idx, leg, _dest_cache(r))
		if str(dest.get("id", "")) != str(here.get("id", "")):
			break
	r["leg"] = leg
	if str(dest.get("id", "")) == str(here.get("id", "")):
		r["_rest_left"] = REST_MIN_S
		return
	var pilot: NpcPilotScript = r["pilot"]
	var fwd: Vector3 = here.get("dock_fwd", Vector3.RIGHT)
	pilot.launch(rest_spot(here, idx) + _bob_delta(here), fwd, Vector3.ZERO)
	_set_leg(r, here, dest, pilot.pos, fwd)
	r["_launch_t"] = game_time
	legs_started += 1


static func _dest_cache(r: Dictionary) -> Dictionary:
	if not (r.get("_dest_cache") is Dictionary):
		r["_dest_cache"] = {}
	return r["_dest_cache"]


## Dopo il pallone: rotta verso l'habitat piu' vicino (escluso quello entro REROUTE_SKIP_M).
func _reroute(r: Dictionary) -> void:
	var pilot: NpcPilotScript = r["pilot"]
	var best: Dictionary = {}
	var best_d := INF
	for h in (classes.get("high", []) as Array) + (classes.get("low", []) as Array):
		var d := pilot.pos.distance_to(h["dock_pos"] as Vector3)
		if d > REROUTE_SKIP_M and d < best_d:
			best_d = d
			best = h
	if best.is_empty():
		return
	pilot.mode = NpcPilotScript.Mode.CRUISE
	_set_leg(r, r.get("from", best), best, pilot.pos, pilot.vel)
	# Si riparte dalla quota del pallone: e' quella la quota minima della nuova tappa.
	pilot.route_min_alt_km = minf(pilot.alt_km, float(best.get("alt_km", pilot.alt_km)))


## NPC perso: dopo RESPAWN_DELAY_S, in sosta sul primo habitat del suo gruppo lontano dal pilota.
func _step_lost(r: Dictionary, ppos: Vector3) -> void:
	if game_time < float(r["_retry_t"]):
		return
	r["_retry_t"] = game_time + RESPAWN_RETRY_S
	var idx := int(r["index"])
	for h in _pool(str(r["group"]), classes, int(r["leg"])):
		var spot := rest_spot(h, idx)
		if ppos.is_finite() and spot.distance_to(ppos) < MODEL_SPAWN_M:
			continue
		r["pilot"] = _new_pilot(r)
		_rest_at(r, h, lerpf(REST_MIN_S, REST_MAX_S, weyl(idx * 31 + int(r["leg"]))))
		return


func _spawn_npc(r: Dictionary) -> Node3D:
	if _npc_script == null:
		_npc_script = load("res://src/aviator_npc.gd")
	var npc: Node3D = _npc_script.new()
	npc.name = "Aviator_%d" % int(r["index"])
	npc.call("setup", r)
	add_child(npc)
	var d := (r["_pos"] as Vector3).distance_to(_player.global_position) if _player != null and is_instance_valid(_player) and _player.is_inside_tree() else INF
	npc.call("set_lod", d < LOD_FAR_M)
	_npcs[int(r["index"])] = npc
	return npc


static func weyl(n: int) -> float:
	return fposmod(float(n) * 0.6180339887 + 0.1234, 1.0)


## Divide gli habitat ({id, alt_km, dock_pos, dock_fwd}) in alti (>= HIGH_ALT_KM) e bassi.
static func classify(habitats: Array) -> Dictionary:
	var high: Array = []
	var low: Array = []
	for h in habitats:
		if not (h is Dictionary):
			continue
		if float((h as Dictionary).get("alt_km", 0.0)) >= HIGH_ALT_KM:
			high.append(h)
		else:
			low.append(h)
	return {"high": high, "low": low}


static func make_population(classes: Dictionary, high_n: int, deep_n: int, mixed_n: int) -> Array:
	var out: Array = []
	var plan := [["high", maxi(high_n, 0)], ["deep", maxi(deep_n, 0)], ["mixed", maxi(mixed_n, 0)]]
	for entry in plan:
		for _i in range(int(entry[1])):
			var idx := out.size()
			var group: String = entry[0]
			out.append({
				"index": idx,
				"group": group,
				"kind": AviatorModelScript.KIND_HITECH if group == "high" else AviatorModelScript.KIND_STEAMPUNK,
				"palette_index": idx,
				"speed": lerpf(CRUISE_SPEED_MIN, CRUISE_SPEED_MAX, weyl(idx * 11 + 5)),
			})
	return out


static func _fallback_habitat() -> Dictionary:
	return {"id": "", "alt_km": 0.0, "dock_pos": Vector3.ZERO, "dock_fwd": Vector3.RIGHT}


static func _pool(group: String, classes: Dictionary, leg: int) -> Array:
	var high: Array = classes.get("high", [])
	var low: Array = classes.get("low", [])
	var pool: Array
	match group:
		"high":
			pool = high
		"deep":
			pool = low
		_:
			# Rotta mista: tappe pari verso l'alto, dispari (e la partenza) verso il basso.
			pool = high if posmod(leg, 2) == 0 else low
	if pool.is_empty():
		pool = high if not high.is_empty() else low
	return pool


## Habitat di arrivo della tappa leg (leg = -1: punto di partenza). Le rotte non miste
## avanzano di un passo in [1, n-1] nel pool: due arrivi consecutivi non coincidono mai.
## Corpo solido dell'NPC: pilota in volo, NPC in crociera (non nei primi PAD_GRACE_S dal decollo,
## non entro PAD_CLEAR_M dal pad d'arrivo), entro COLLISION_RADIUS_M; si accende solo se non e'
## gia' sovrapposto al pilota.
static func collision_wanted(flying: bool, resting: bool, dist: float, since_launch_s: float, pad_dist_m: float, was_active: bool) -> bool:
	if not flying or resting or is_nan(dist) or dist >= COLLISION_RADIUS_M:
		return false
	if since_launch_s < PAD_GRACE_S or pad_dist_m < PAD_CLEAR_M:
		return false
	return was_active or dist >= COLLISION_ARM_CLEAR_M


static func _destination(group: String, classes: Dictionary, npc_index: int, leg: int, cache: Dictionary = {}) -> Dictionary:
	var target := clampi(leg, -1, MAX_LEGS)
	if group == "mixed":
		var pool_m := _pool(group, classes, target)
		if pool_m.is_empty():
			return _fallback_habitat()
		return pool_m[int(weyl(npc_index * 131 + target * 17) * pool_m.size()) % pool_m.size()]
	var pool := _pool(group, classes, 0)
	if pool.is_empty():
		return _fallback_habitat()
	var n := pool.size()
	var idx := int(weyl(npc_index * 53 + 7) * n) % n
	var from_j := 0
	# Cache (nel record): riprende dall'ultima tappa calcolata, costo lineare nelle tappe.
	if int(cache.get("n", -1)) == n and int(cache.get("leg", MAX_LEGS + 1)) <= target:
		idx = int(cache["idx"])
		from_j = int(cache["leg"]) + 1
	if n > 1:
		for j in range(from_j, target + 1):
			idx = (idx + 1 + int(weyl(npc_index * 131 + j * 17) * (n - 1))) % n
	cache["n"] = n
	cache["leg"] = target
	cache["idx"] = idx
	return pool[idx]


## [partenza, arrivo] della tappa leg: la partenza e' l'arrivo della tappa precedente.
static func leg_endpoints(group: String, classes: Dictionary, npc_index: int, leg: int, cache: Dictionary = {}) -> Array:
	return [_destination(group, classes, npc_index, leg - 1, cache), _destination(group, classes, npc_index, leg, cache)]


static func _horizontal_side(dir: Vector3) -> Vector3:
	var side := Vector3(-dir.z, 0.0, dir.x)
	if not side.is_finite() or side.length_squared() < 0.0001:
		return Vector3.RIGHT
	return side.normalized()


## Punto di sosta accanto al pad (lato alternato per indice), mai sul punto d'attracco.
static func rest_spot(hab: Dictionary, npc_index: int) -> Vector3:
	var dock: Vector3 = hab.get("dock_pos", Vector3.ZERO)
	var fwd: Vector3 = hab.get("dock_fwd", Vector3.RIGHT)
	var fwd_h := Vector3(fwd.x, 0.0, fwd.z)
	fwd_h = fwd_h.normalized() if fwd_h.is_finite() and fwd_h.length_squared() > 0.0001 else Vector3.RIGHT
	var slot := posmod(npc_index, REST_SLOTS)
	var sign := 1.0 if slot % 2 == 0 else -1.0
	var along := (float(slot / 2) - float(REST_SLOTS / 2 - 1) * 0.5) * REST_SLOT_STEP_M
	return dock + _horizontal_side(fwd) * REST_SIDE_OFFSET_M * sign + fwd_h * along + Vector3.UP * REST_UP_M


static func leg_point(a: Vector3, a_out: Vector3, b: Vector3, b_out: Vector3, s: float, sway: float) -> Vector3:
	if not (a.is_finite() and a_out.is_finite() and b.is_finite() and b_out.is_finite()) or is_nan(s) or is_nan(sway):
		return a if a.is_finite() else Vector3.ZERO
	var t := clampf(s, 0.0, 1.0)
	var up := Vector3.UP * LEG_HANDLE_UP_M
	var p1 := a + a_out * LEG_HANDLE_M + up
	var p2 := b + b_out * LEG_HANDLE_M + up
	var u := 1.0 - t
	var p := a * (u * u * u) + p1 * (3.0 * u * u * t) + p2 * (3.0 * u * t * t) + b * (t * t * t)
	return p + _horizontal_side(b - a) * sin(PI * t) * sway


static func _arc_table(a: Vector3, a_out: Vector3, b: Vector3, b_out: Vector3, sway: float) -> PackedFloat32Array:
	var table := PackedFloat32Array()
	table.append(0.0)
	var prev := leg_point(a, a_out, b, b_out, 0.0, sway)
	var acc := 0.0
	for i in range(1, LEG_SAMPLES + 1):
		var p := leg_point(a, a_out, b, b_out, float(i) / LEG_SAMPLES, sway)
		acc += prev.distance_to(p)
		table.append(acc)
		prev = p
	return table


static func leg_length(a: Vector3, a_out: Vector3, b: Vector3, b_out: Vector3, sway: float) -> float:
	var table := _arc_table(a, a_out, b, b_out, sway)
	return table[table.size() - 1]


## Parametro s della curva alla distanza d percorsa (velocita' costante lungo la tappa).
static func _s_at_distance(table: PackedFloat32Array, d: float) -> float:
	var total := table[table.size() - 1]
	if total <= 0.0:
		return 0.0
	var dd := clampf(d, 0.0, total)
	for i in range(1, table.size()):
		if table[i] >= dd:
			var seg := table[i] - table[i - 1]
			var f := (dd - table[i - 1]) / seg if seg > 0.0 else 0.0
			return (float(i - 1) + f) / float(table.size() - 1)
	return 1.0


## Geometria e tempi della tappa leg dell'NPC record.
static func leg_info(record: Dictionary, classes: Dictionary, leg: int) -> Dictionary:
	leg_info_calls += 1
	var idx := int(record.get("index", 0))
	var group := str(record.get("group", "high"))
	if not (record.get("_dest_cache") is Dictionary):
		record["_dest_cache"] = {}
	var ends := leg_endpoints(group, classes, idx, leg, record["_dest_cache"])
	var from: Dictionary = ends[0]
	var to: Dictionary = ends[1]
	var a := rest_spot(from, idx)
	var b := rest_spot(to, idx)
	var a_out: Vector3 = from.get("dock_fwd", Vector3.RIGHT)
	var b_out: Vector3 = to.get("dock_fwd", Vector3.RIGHT)
	var sway := (weyl(idx * 7 + leg * 3) - 0.5) * 2.0 * LEG_SWAY_MAX_M
	var table := _arc_table(a, a_out, b, b_out, sway)
	var speed := clampf(float(record.get("speed", CRUISE_SPEED_MIN)), CRUISE_SPEED_MIN, CRUISE_SPEED_MAX)
	var length := maxf(table[table.size() - 1], 1.0)
	return {"from": from, "to": to, "a": a, "b": b, "a_out": a_out, "b_out": b_out, "sway": sway,
		"table": table, "length": length, "speed": speed, "flight_s": leg_flight_time(length, speed),
		"rest_s": lerpf(REST_MIN_S, REST_MAX_S, weyl(idx * 31 + leg))}


## Profilo di velocita' della tappa: rampa da EASE_V0_MS alla crociera lungo EASE_DIST_M
## (accelerazione costante), crociera, rampa simmetrica in atterraggio. Tappe corte: rampe
## accorciate a meta' lunghezza (picco sotto la crociera).
static func _ease_params(length: float, speed: float) -> Array:
	var v := maxf(speed, EASE_V0_MS + 1.0)
	var acc := (v * v - EASE_V0_MS * EASE_V0_MS) / (2.0 * EASE_DIST_M)
	var e := minf(EASE_DIST_M, maxf(length, 0.0) * 0.5)
	var vp := sqrt(EASE_V0_MS * EASE_V0_MS + 2.0 * acc * e)
	var t_ramp := (vp - EASE_V0_MS) / acc
	return [acc, e, vp, t_ramp]


static func leg_flight_time(length: float, speed: float) -> float:
	var p := _ease_params(length, speed)
	return 2.0 * float(p[3]) + (maxf(length, 0.0) - 2.0 * float(p[1])) / float(p[2])


## Distanza percorsa lungo la tappa dopo local_t secondi di volo.
static func leg_distance(info: Dictionary, local_t: float) -> float:
	var length := maxf(float(info.get("length", 0.0)), 0.0)
	var p := _ease_params(length, float(info.get("speed", CRUISE_SPEED_MIN)))
	var acc: float = p[0]
	var e: float = p[1]
	var vp: float = p[2]
	var tr: float = p[3]
	var fs := 2.0 * tr + (length - 2.0 * e) / vp
	var t := clampf(local_t if not is_nan(local_t) else 0.0, 0.0, fs)
	if t < tr:
		return EASE_V0_MS * t + 0.5 * acc * t * t
	if t < fs - tr:
		return e + vp * (t - tr)
	var tau := fs - t
	return length - (EASE_V0_MS * tau + 0.5 * acc * tau * tau)


static func _point_on_leg(info: Dictionary, local_t: float) -> Vector3:
	var s := _s_at_distance(info["table"], leg_distance(info, local_t))
	return leg_point(info["a"], info["a_out"], info["b"], info["b_out"], s, float(info["sway"]))


## Stato dell'NPC al tempo di gioco t: {pos, vel, resting, leg}. Memorizza nel record l'ultima
## tappa raggiunta (_leg, _leg_start), cosi' il calcolo riparte da li' e non da zero.
static func state_at(record: Dictionary, classes: Dictionary, t: float) -> Dictionary:
	var time := t if (not is_nan(t) and not is_inf(t)) else 0.0
	var idx := int(record.get("index", 0))
	var leg := 0
	var start := 0.0
	# Sfasamento iniziale (NPC sparsi lungo il ciclo): calcolato una volta e memorizzato.
	var info: Dictionary = {}
	if not record.has("_phase_s"):
		info = leg_info(record, classes, 0)
		record["_phase_s"] = weyl(idx) * (float(info["flight_s"]) + float(info["rest_s"]))
	var t_eff := time + float(record["_phase_s"])
	var cached: Variant = record.get("_info")
	if record.has("_leg") and float(record.get("_leg_start", 0.0)) <= t_eff and cached is Dictionary:
		leg = int(record["_leg"])
		start = float(record["_leg_start"])
		info = cached
	elif info.is_empty():
		info = leg_info(record, classes, 0)
	var guard := 0
	while t_eff >= start + float(info["flight_s"]) + float(info["rest_s"]) and guard < MAX_LEGS:
		start += float(info["flight_s"]) + float(info["rest_s"])
		leg += 1
		guard += 1
		info = leg_info(record, classes, leg)
	record["_leg"] = leg
	record["_leg_start"] = start
	record["_info"] = info
	var local_t := t_eff - start
	if local_t >= float(info["flight_s"]):
		return {"pos": info["b"], "vel": Vector3.ZERO, "resting": true, "leg": leg, "info": info,
			"local_t": local_t, "flight_s": info["flight_s"], "s": 1.0}
	var pos := _point_on_leg(info, local_t)
	var ahead := _point_on_leg(info, local_t + VEL_SAMPLE_S)
	var vel := (ahead - pos) / VEL_SAMPLE_S
	if local_t + VEL_SAMPLE_S > float(info["flight_s"]):
		vel = (pos - _point_on_leg(info, maxf(local_t - VEL_SAMPLE_S, 0.0))) / VEL_SAMPLE_S
	return {"pos": pos, "vel": vel, "resting": false, "leg": leg, "info": info,
		"local_t": local_t, "flight_s": info["flight_s"], "s": clampf(local_t / maxf(float(info["flight_s"]), 0.001), 0.0, 1.0)}


## Spostamento desiderato per schivare il giocatore (Vector3.ZERO se non c'e' minaccia).
## armed: schivata gia' in corso; resta attiva finche' il passaggio previsto e' sotto
## DODGE_CLEARANCE_M (niente tremolio al bordo di DODGE_TRIGGER_M).
static func dodge_target(npc_pos: Vector3, npc_vel: Vector3, player_pos: Vector3, player_vel: Vector3, armed: bool = false) -> Vector3:
	if not (npc_pos.is_finite() and npc_vel.is_finite() and player_pos.is_finite() and player_vel.is_finite()):
		return Vector3.ZERO
	var dp := npc_pos - player_pos
	var dv := npc_vel - player_vel
	var dv2 := dv.length_squared()
	var t_star := 0.0
	if dv2 > 0.0001:
		t_star = clampf(-dp.dot(dv) / dv2, 0.0, DODGE_HORIZON_S)
	var miss := dp + dv * t_star
	if miss.length() >= (DODGE_CLEARANCE_M if armed else DODGE_TRIGGER_M):
		return Vector3.ZERO
	var dir := miss.normalized() if miss.length() > 0.01 else _horizontal_side(npc_vel)
	return dir * DODGE_CLEARANCE_M


static func stagger_kick(player_vel: Vector3, npc_vel: Vector3) -> Vector3:
	var rel := player_vel - npc_vel
	if not rel.is_finite() or rel.length() < 0.01:
		return Vector3.UP * STAGGER_PUSH_MS
	return rel.normalized() * STAGGER_PUSH_MS
