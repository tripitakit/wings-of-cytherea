class_name AviatorTraffic
extends Node3D

## Traffico di aviatori NPC tra gli habitat: scenografia deterministica (nessun numero casuale).
## Ogni NPC ripete tappe decollo -> crociera -> atterraggio -> sosta; la posizione dipende
## solo dal tempo di gioco. Gli NPC d'alta quota volano tra gli habitat >= HIGH_ALT_KM,
## quelli di profondita' tra gli habitat bassi/medi, le rotte miste attraversano la soglia.

const AviatorModelScript := preload("res://src/aviator_model.gd")
const PlayerControllerScript := preload("res://src/player_controller.gd")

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
## Schivata: previsione dell'avvicinamento minimo nei prossimi DODGE_HORIZON_S secondi;
## sotto DODGE_TRIGGER_M l'NPC si sposta di DODGE_CLEARANCE_M con accelerazione e velocita'
## limitate (simili al giocatore): un frontale veloce scoperto tardi resta possibile.
const DODGE_HORIZON_S: float = 3.0
const DODGE_TRIGGER_M: float = 15.0
const DODGE_CLEARANCE_M: float = 22.0
const DODGE_ACCEL: float = 9.0
const DODGE_MAX_SPEED: float = 12.0
const DODGE_OMEGA: float = 2.0
## Urto col giocatore: spinta e barcollamento, poi rientro in rotta.
const STAGGER_S: float = 2.0
const STAGGER_PUSH_MS: float = 6.0

## Livello di dettaglio: modello entro MODEL_SPAWN_M dal pilota, liberato oltre MODEL_FREE_M;
## corpo solido entro COLLISION_RADIUS_M e solo col pilota in volo.
const MODEL_SPAWN_M: float = 1500.0
const MODEL_FREE_M: float = 1800.0
const COLLISION_RADIUS_M: float = 300.0
## Dettaglio: modello articolato sotto LOD_NEAR_M, mesh cotta oltre LOD_FAR_M (isteresi).
const LOD_NEAR_M: float = 110.0
const LOD_FAR_M: float = 130.0
## Motore acceso: al decollo e in salita (oltre CLIMB_THRUST_MIN_MS di velocita' verticale).
const TAKEOFF_THRUST_S: float = 4.0
const CLIMB_THRUST_MIN_MS: float = 0.5
const CLIMB_THRUST_SPAN_MS: float = 3.0
## Rollio in virata dall'accelerazione laterale (atan(a/g)), limitato e smorzato.
const BANK_MAX_RAD: float = 0.6
const BANK_SMOOTH_RATE: float = 3.0
const GRAVITY_MS2: float = 9.81
const PLAYER_FLYING_STATE: int = PlayerControllerScript.FlightState.FLYING
## Decollo e atterraggio: velocita' da EASE_V0_MS a crociera lungo i primi/ultimi EASE_DIST_M.
const EASE_V0_MS: float = 6.0
const EASE_DIST_M: float = 40.0
## Vicino ai pad (primi/ultimi PAD_GRACE_S della tappa) l'NPC non e' solido: corridoio libero.
const PAD_GRACE_S: float = 3.0
## Il corpo si accende solo se non si sovrappone gia' al pilota (niente spinte al decollo).
const COLLISION_ARM_CLEAR_M: float = 6.0
## Costruzione dei modelli: al massimo uno per passo (niente scatti); oltre MODEL_FREE_M il
## modello resta in memoria nascosto e riappare senza ricostruirlo.
const MAX_BUILDS_PER_STEP: int = 1
## Negli ultimi LANDING_FADE_S secondi della tappa la schivata si spegne: atterraggio morbido.
const MAX_FRAME_DT_S: float = 8.0 / 60.0
const LANDING_FADE_S: float = 4.0
## Posti di sosta: REST_SLOTS posizioni distinte sui due lati del pad, a passi di REST_SLOT_STEP_M.
const REST_SLOTS: int = 20
const REST_SLOT_STEP_M: float = 1.5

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


## Costruisce rotte e popolazione dagli habitat in scena (HabitatStation).
func setup(stations: Array, player: Node3D) -> void:
	_player = player
	_npc_script = load("res://src/aviator_npc.gd")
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
	records = make_population(classes, high_count, deep_count, mixed_count)
	for r in records:
		r["_off"] = Vector3.ZERO
		r["_ov"] = Vector3.ZERO
		r["_bank"] = 0.0
		r["_prev_vel"] = Vector3.ZERO
		r["_pos"] = Vector3.ZERO
		r["_resting"] = false


## Una volta per frame disegnato (come gli organismi), non per ogni passo di fisica:
## a frame rate basso _physics_process girerebbe 2-3 volte per frame.
func _process(delta: float) -> void:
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


## Avanza il traffico di dt secondi di gioco (fermo in pausa: _process non gira).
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
		var st := state_at(r, classes, game_time)
		var base_pos: Vector3 = st["pos"]
		var base_vel: Vector3 = st["vel"]
		var resting := bool(st["resting"])
		var npc: Node3D = _npcs.get(idx)
		if npc != null and not is_instance_valid(npc):
			_npcs.erase(idx)
			npc = null
		var off: Vector3 = r["_off"]
		var ov: Vector3 = r["_ov"]
		if npc != null:
			var kick: Vector3 = npc.get("pending_kick")
			if kick != Vector3.ZERO:
				ov += kick
				npc.set("pending_kick", Vector3.ZERO)
		var target := Vector3.ZERO
		var near := ppos.is_finite() and (base_pos + off).distance_to(ppos) < COLLISION_RADIUS_M
		if not resting and flying and near:
			var fade := clampf((float(st["flight_s"]) - float(st["local_t"])) / LANDING_FADE_S, 0.0, 1.0)
			target = dodge_target(base_pos + off, base_vel + ov, ppos, pvel, bool(r.get("_armed", false))) * fade
		r["_armed"] = target != Vector3.ZERO
		# Anche in sosta lo spostamento rientra con dolcezza: nessun salto all'atterraggio.
		var res := step_offset(off, ov, target, dt)
		off = res[0]
		ov = res[1]
		r["_off"] = off
		r["_ov"] = ov
		var info: Dictionary = st["info"]
		var bob := _bob_delta(info["to"]) if resting else _bob_delta(info["from"]).lerp(_bob_delta(info["to"]), float(st["s"]))
		var pos := base_pos + off + bob
		var vel := base_vel + ov
		# Rollio dall'accelerazione laterale rispetto alla direzione di volo.
		var accel := (vel - (r["_prev_vel"] as Vector3)) / dt
		r["_prev_vel"] = vel
		var bank := 0.0
		if not resting and vel.length() > 1.0:
			var right := vel.normalized().cross(Vector3.UP)
			if right.length_squared() > 0.0001:
				bank = clampf(atan(accel.dot(right.normalized()) / GRAVITY_MS2), -BANK_MAX_RAD, BANK_MAX_RAD)
		r["_bank"] = lerpf(float(r["_bank"]), bank, clampf(dt * BANK_SMOOTH_RATE, 0.0, 1.0))
		r["_pos"] = pos
		r["_resting"] = resting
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
			var face: Vector3 = (info["to"] as Dictionary).get("dock_fwd", Vector3.RIGHT)
			var thrust := 0.0 if resting else thrust_for(vel.y, float(st["local_t"]))
			npc.call("apply_state", pos, vel, float(r["_bank"]), dt, resting, face, thrust)
			var was_active := (npc as CollisionObject3D).collision_layer != 0
			npc.call("set_collision_active", collision_wanted(flying, resting, dist, float(st["local_t"]), float(st["flight_s"]), was_active))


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
## Corpo solido dell'NPC: pilota in volo, NPC in crociera (non vicino ai pad), entro
## COLLISION_RADIUS_M; si accende solo se non e' gia' sovrapposto al pilota.
static func collision_wanted(flying: bool, resting: bool, dist: float, local_t: float, flight_s: float, was_active: bool) -> bool:
	if not flying or resting or is_nan(dist) or dist >= COLLISION_RADIUS_M:
		return false
	if local_t < PAD_GRACE_S or flight_s - local_t < PAD_GRACE_S:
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


## Spinta del motore NPC: piena nei primi TAKEOFF_THRUST_S secondi della tappa, poi
## proporzionale alla salita (0 in planata o discesa).
static func thrust_for(vel_y: float, local_t: float) -> float:
	if is_nan(vel_y) or is_inf(vel_y) or is_nan(local_t):
		return 0.0
	if local_t >= 0.0 and local_t < TAKEOFF_THRUST_S:
		return 1.0
	return clampf((vel_y - CLIMB_THRUST_MIN_MS) / CLIMB_THRUST_SPAN_MS, 0.0, 1.0)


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


## Un passo dello spostamento di schivata verso target: smorzamento critico con
## accelerazione <= DODGE_ACCEL e velocita' <= DODGE_MAX_SPEED. Ritorna [offset, offset_vel].
static func step_offset(offset: Vector3, offset_vel: Vector3, target: Vector3, dt: float) -> Array:
	var off := offset if offset.is_finite() else Vector3.ZERO
	var ov := offset_vel if offset_vel.is_finite() else Vector3.ZERO
	var tgt := target if target.is_finite() else Vector3.ZERO
	var step := dt if (not is_nan(dt) and not is_inf(dt)) else 0.0
	step = clampf(step, 0.0, 0.1)
	var acc := (tgt - off) * (DODGE_OMEGA * DODGE_OMEGA) - ov * (2.0 * DODGE_OMEGA)
	acc = acc.limit_length(DODGE_ACCEL)
	ov = (ov + acc * step).limit_length(DODGE_MAX_SPEED)
	off += ov * step
	return [off, ov]


## Spinta impressa all'NPC dall'urto: lungo il moto relativo del giocatore, in alto di riserva.
static func stagger_kick(player_vel: Vector3, npc_vel: Vector3) -> Vector3:
	var rel := player_vel - npc_vel
	if not rel.is_finite() or rel.length() < 0.01:
		return Vector3.UP * STAGGER_PUSH_MS
	return rel.normalized() * STAGGER_PUSH_MS
