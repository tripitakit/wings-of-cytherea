class_name MissionSystem
extends RefCounted
## Progressione economica del PoC: crediti, contratti di consegna a difficolta' crescente
## (tier 1..4), mercato legale e illegale di upgrade. Modello deterministico senza nodi:
## Main lo collega a attracco/morte del pilota, HUD e StationTerminal.
##
## Un contratto passa da NONE a PICKUP (ritiro all'habitat d'origine) a DELIVERY (consegna
## alla destinazione) e paga `reward_credits`. Completare una missione del tier massimo
## sbloccato apre il tier successivo. La morte annulla il contratto senza completarlo.

enum Stage { NONE = 0, PICKUP = 1, DELIVERY = 2 }

const MARKET_NONE: String = ""
const MARKET_LEGAL: String = "legal"
const MARKET_ILLEGAL: String = "illegal"

const LEGAL_CATEGORIES: Array = ["suit", "oxygen", "engine", "wing_kit", "comms_maser", "floater_tech"]
const ILLEGAL_CATEGORIES: Array = ["weapons", "defense", "illegal_tweaks"]
const MAX_TIER: int = 4
const DEFAULT_DATA_PATH: String = "res://data/venus_atmosphere.json"

## Catalogo di riserva (identico al JSON): usato se "missions"/"upgrades" mancano.
const DEFAULT_MISSIONS: Array = [
	{"id": "smuggle_medicines_01", "title": "Smuggling: Sealed Medicine Crates", "kind": "smuggling", "tier": 1,
		"origin_id": "windward_rest", "destination_id": "shadow_cove", "cargo": "Sealed Medicine Crates", "reward_credits": 300,
		"description": "Carry unlisted antibiotics from Windward Rest down into the acidic haze of Shadow Cove."},
	{"id": "courier_charts_01", "title": "Courier: Wind Charts to Fairwind", "kind": "courier", "tier": 1,
		"origin_id": "windward_rest", "destination_id": "fairwind_exchange", "cargo": "Wind Survey Reels", "reward_credits": 180,
		"description": "Deliver wind-corridor telemetry reels to the merchants of Fairwind Exchange."},
	{"id": "supply_relay_cells_02", "title": "Supply: High-Alt Solar Cells", "kind": "supply", "tier": 2,
		"origin_id": "fairwind_exchange", "destination_id": "highgale", "cargo": "Solar Relay Cells", "reward_credits": 450,
		"description": "Climb to the upper administrative aerostat at 61.5 km with delicate solar cells."},
	{"id": "smuggle_live_cultures_03", "title": "Smuggling: Live Cloud Cultures", "kind": "smuggling", "tier": 3,
		"origin_id": "shadow_cove", "destination_id": "sextant_observatory", "cargo": "Pressurized Bio-Samples", "reward_credits": 800,
		"description": "Haul forbidden deep-cloud organisms from 46.4 km all the way to 62.8 km."},
	{"id": "extremis_cryo_core_04", "title": "Extremis: Maser Cryo-Core", "kind": "extremis", "tier": 4,
		"origin_id": "fairwind_exchange", "destination_id": "albatross_catamaran", "cargo": "Maser Cryo-Core", "reward_credits": 1300,
		"description": "Long-range upwind crossing to the far western frontier at 61.8 km."},
]

const DEFAULT_UPGRADES: Array = [
	{"id": "engine_overdrive_mk1", "category": "engine", "name": "Turbine Overdrive Mk.I (+20% Thrust)", "cost": 250, "market": "legal", "effects": {"thrust_mult": 1.2}},
	{"id": "suit_ceramic_weave", "category": "suit", "name": "Ceramic Acid-Weave Lining", "cost": 300, "market": "legal", "effects": {"acid_wear_mult": 0.75}},
	{"id": "oxygen_rebreather_mk2", "category": "oxygen", "name": "Closed-Loop O2 Rebreather", "cost": 280, "market": "legal", "effects": {"o2_drain_mult": 0.8}},
	{"id": "wing_carbon_spars", "category": "wing_kit", "name": "Reinforced Carbon Wing Spars", "cost": 340, "market": "legal", "effects": {"wing_damage_mult": 0.7}},
	{"id": "comms_maser_dish", "category": "comms_maser", "name": "Coherent Maser & Radar Booster", "cost": 260, "market": "legal", "effects": {"radar_range_mult": 1.35}},
	{"id": "floater_symbiont_rig", "category": "floater_tech", "name": "Floater Domestication Symbiont", "cost": 380, "market": "legal", "effects": {"floater_refuel_mult": 1.5}},
	{"id": "weapon_arc_lance", "category": "weapons", "name": "Concealed Electrostatic Lance", "cost": 520, "market": "illegal", "effects": {"weapon_installed": true}},
	{"id": "defense_acid_chaff", "category": "defense", "name": "Thermal & Radar Chaff Dispenser", "cost": 440, "market": "illegal", "effects": {"defense_installed": true}},
	{"id": "illegal_governor_cut", "category": "illegal_tweaks", "name": "Removed Turbine Governor (+15% Thrust)", "cost": 580, "market": "illegal", "effects": {"thrust_mult": 1.15, "acid_wear_mult": 1.1}},
]

## Tetto dei crediti (protegge da salvataggi alterati).
const MAX_CREDITS: int = 1000000000

var credits: int = 0
var completed_mission_ids: Array = []
var purchased_upgrade_ids: Array = []
var active_mission_id: String = ""
var active_stage: int = Stage.NONE
var missions: Array = []
var upgrades: Array = []


func _init() -> void:
	load_from_dict({})


## Carica il catalogo (missions + upgrades). Sezioni mancanti o vuote -> cataloghi di riserva.
## Non tocca crediti e progressi.
func load_from_dict(data: Dictionary) -> void:
	missions = _normalize_list(data.get("missions", []), DEFAULT_MISSIONS, true)
	upgrades = _normalize_list(data.get("upgrades", []), DEFAULT_UPGRADES, false)


func load_from_file(path: String = DEFAULT_DATA_PATH) -> Error:
	if not FileAccess.file_exists(path):
		return ERR_FILE_NOT_FOUND
	var text := FileAccess.get_file_as_string(path)
	if text.is_empty():
		return ERR_FILE_CANT_READ
	var parsed: Variant = JSON.parse_string(text)
	if not (parsed is Dictionary):
		return ERR_PARSE_ERROR
	load_from_dict(parsed)
	return OK


## Azzera crediti, progressi e contratto attivo (nuova partita); il catalogo resta.
func reset_progress() -> void:
	credits = 0
	completed_mission_ids.clear()
	purchased_upgrade_ids.clear()
	active_mission_id = ""
	active_stage = Stage.NONE


## Progressi da salvare su disco.
func progress_to_dict() -> Dictionary:
	return {"credits": credits, "completed_mission_ids": completed_mission_ids.duplicate(),
		"purchased_upgrade_ids": purchased_upgrade_ids.duplicate(), "active_mission_id": active_mission_id,
		"active_stage": active_stage}


## Ripristina i progressi salvati. Scarta id sconosciuti, doppioni e valori non validi.
func progress_from_dict(data: Variant) -> void:
	reset_progress()
	if not (data is Dictionary):
		return
	var d: Dictionary = data
	var c: Variant = d.get("credits", 0)
	if (c is int or c is float) and is_finite(float(c)):
		credits = int(clampf(float(c), 0.0, float(MAX_CREDITS)))
	for id: Variant in _as_array(d.get("completed_mission_ids", [])):
		if id is String and not get_mission(id).is_empty() and not (id in completed_mission_ids):
			completed_mission_ids.append(id)
	for id: Variant in _as_array(d.get("purchased_upgrade_ids", [])):
		if id is String and not get_upgrade(id).is_empty() and not (id in purchased_upgrade_ids):
			purchased_upgrade_ids.append(id)
	var active: Variant = d.get("active_mission_id", "")
	var stage: Variant = d.get("active_stage", Stage.NONE)
	var stage_i := int(stage) if (stage is int or stage is float) else Stage.NONE
	if active is String and not get_mission(active).is_empty() and not is_mission_completed(active) \
			and stage_i in [Stage.PICKUP, Stage.DELIVERY]:
		active_mission_id = active
		active_stage = stage_i


static func _as_array(v: Variant) -> Array:
	return v if v is Array else []


# --- Catalogo ------------------------------------------------------------------------

func get_mission(mission_id: String) -> Dictionary:
	for m: Dictionary in missions:
		if str(m["id"]) == mission_id:
			return m
	return {}


func get_upgrade(upgrade_id: String) -> Dictionary:
	for u: Dictionary in upgrades:
		if str(u["id"]) == upgrade_id:
			return u
	return {}


## Contratti ordinati per tier crescente (a parita' di tier, ordine del catalogo).
func missions_sorted() -> Array:
	var out: Array = missions.duplicate()
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["tier"]) < int(b["tier"]))
	return out


# --- Progressione ---------------------------------------------------------------------

func max_unlocked_tier() -> int:
	if completed_mission_ids.is_empty():
		return 1
	var highest := 0
	for id in completed_mission_ids:
		var m := get_mission(str(id))
		if not m.is_empty():
			highest = maxi(highest, int(m["tier"]))
	return clampi(highest + 1, 1, MAX_TIER)


func is_mission_completed(mission_id: String) -> bool:
	return mission_id in completed_mission_ids


func is_mission_unlocked(mission_id: String) -> bool:
	var m := get_mission(mission_id)
	return not m.is_empty() and int(m["tier"]) <= max_unlocked_tier()


func can_accept_mission(mission_id: String) -> bool:
	return active_mission_id.is_empty() and is_mission_unlocked(mission_id) and not is_mission_completed(mission_id)


## Tier da completare per sbloccare il contratto (0 se gia' sbloccato o sconosciuto).
func tier_required_to_unlock(mission_id: String) -> int:
	var m := get_mission(mission_id)
	if m.is_empty() or is_mission_unlocked(mission_id):
		return 0
	return int(m["tier"]) - 1


# --- Contratto attivo -----------------------------------------------------------------

## Accetta un contratto. Se si e' gia' all'habitat d'origine il carico e' subito a bordo.
func accept_mission(mission_id: String, current_station_id: String = "") -> Dictionary:
	if not can_accept_mission(mission_id):
		return {"ok": false, "reason": "locked_or_busy"}
	var m := get_mission(mission_id)
	active_mission_id = mission_id
	active_stage = Stage.DELIVERY if current_station_id == str(m["origin_id"]) else Stage.PICKUP
	return {"ok": true, "mission_id": mission_id, "stage": active_stage, "target_station_id": get_objective_station_id()}


func get_active_mission() -> Dictionary:
	return get_mission(active_mission_id) if not active_mission_id.is_empty() else {}


## Habitat obiettivo: origine in PICKUP, destinazione in DELIVERY, "" senza contratto.
func get_objective_station_id() -> String:
	var m := get_active_mission()
	if m.is_empty():
		return ""
	match active_stage:
		Stage.PICKUP:
			return str(m["origin_id"])
		Stage.DELIVERY:
			return str(m["destination_id"])
		_:
			return ""


func abandon_mission() -> void:
	active_mission_id = ""
	active_stage = Stage.NONE


## Chiamato all'attracco. Eventi: "pickup", "completed" oppure "none".
func on_station_docked(station_id: String) -> Dictionary:
	var m := get_active_mission()
	if m.is_empty():
		return {"event": "none"}
	if active_stage == Stage.PICKUP and station_id == str(m["origin_id"]):
		active_stage = Stage.DELIVERY
		return {"event": "pickup", "mission": m, "target_station_id": str(m["destination_id"])}
	if active_stage == Stage.DELIVERY and station_id == str(m["destination_id"]):
		var reward := int(m["reward_credits"])
		credits += reward
		if not is_mission_completed(active_mission_id):
			completed_mission_ids.append(active_mission_id)
		active_mission_id = ""
		active_stage = Stage.NONE
		return {"event": "completed", "mission": m, "reward": reward, "credits": credits}
	return {"event": "none"}


## Morte del pilota: il carico va perso, il contratto non e' completato e resta riaccettabile.
func on_player_died() -> Dictionary:
	if active_mission_id.is_empty():
		return {"event": "none"}
	var failed_id := active_mission_id
	active_mission_id = ""
	active_stage = Stage.NONE
	return {"event": "failed", "mission_id": failed_id}


# --- Mercati e upgrade ----------------------------------------------------------------

func upgrades_for_market(market_type: String) -> Array:
	var out: Array = []
	for u: Dictionary in upgrades:
		if str(u["market"]) == market_type:
			out.append(u)
	return out


func has_upgrade(upgrade_id: String) -> bool:
	return upgrade_id in purchased_upgrade_ids


## Motivo del rifiuto ("" se l'acquisto e' possibile).
func buy_block_reason(upgrade_id: String, current_market_type: String) -> String:
	var u := get_upgrade(upgrade_id)
	if u.is_empty():
		return "unknown_upgrade"
	if has_upgrade(upgrade_id):
		return "already_installed"
	if str(u["market"]) != current_market_type:
		return "wrong_market"
	if credits < int(u["cost"]):
		return "insufficient_credits"
	return ""


func can_buy_upgrade(upgrade_id: String, current_market_type: String) -> bool:
	return buy_block_reason(upgrade_id, current_market_type).is_empty()


func buy_upgrade(upgrade_id: String, current_market_type: String) -> Dictionary:
	var reason := buy_block_reason(upgrade_id, current_market_type)
	if not reason.is_empty():
		return {"ok": false, "reason": reason}
	var u := get_upgrade(upgrade_id)
	credits -= int(u["cost"])
	purchased_upgrade_ids.append(upgrade_id)
	return {"ok": true, "upgrade": u, "credits": credits, "modifiers": compute_modifiers()}


## Moltiplicatori cumulati: le chiavi "*_mult" si moltiplicano, i flag booleani si sommano (OR).
func compute_modifiers() -> Dictionary:
	var mods := {
		"thrust_mult": 1.0,
		"acid_wear_mult": 1.0,
		"o2_drain_mult": 1.0,
		"wing_damage_mult": 1.0,
		"radar_range_mult": 1.0,
		"floater_refuel_mult": 1.0,
		"weapon_installed": false,
		"defense_installed": false,
	}
	for id in purchased_upgrade_ids:
		var u := get_upgrade(str(id))
		if u.is_empty():
			continue
		var effects: Dictionary = u["effects"]
		for key: String in effects:
			var v: Variant = effects[key]
			if v is bool:
				mods[key] = bool(mods.get(key, false)) or v
			elif v is float or v is int:
				mods[key] = float(mods.get(key, 1.0)) * float(v)
	return mods


# --- Normalizzazione -----------------------------------------------------------------

static func _normalize_list(raw: Variant, fallback: Array, is_mission: bool) -> Array:
	var out: Array = []
	if raw is Array:
		for entry in raw:
			if entry is Dictionary:
				var n := _normalize_mission(entry) if is_mission else _normalize_upgrade(entry)
				if not str(n["id"]).is_empty():
					out.append(n)
	if out.is_empty():
		for entry: Dictionary in fallback:
			out.append(_normalize_mission(entry) if is_mission else _normalize_upgrade(entry))
	return out


static func _normalize_mission(e: Dictionary) -> Dictionary:
	return {
		"id": str(e.get("id", "")),
		"title": str(e.get("title", "")),
		"kind": str(e.get("kind", "courier")),
		"tier": clampi(_to_int(e.get("tier", 1), 1), 1, MAX_TIER),
		"origin_id": str(e.get("origin_id", "")),
		"destination_id": str(e.get("destination_id", "")),
		"cargo": str(e.get("cargo", "")),
		"reward_credits": maxi(_to_int(e.get("reward_credits", 0), 0), 0),
		"description": str(e.get("description", "")),
	}


static func _normalize_upgrade(e: Dictionary) -> Dictionary:
	var effects: Dictionary = {}
	var raw_effects: Variant = e.get("effects", {})
	if raw_effects is Dictionary:
		for key: Variant in raw_effects:
			var v: Variant = raw_effects[key]
			if v is bool:
				effects[str(key)] = v
			elif (v is float or v is int) and is_finite(float(v)):
				effects[str(key)] = float(v)
	return {
		"id": str(e.get("id", "")),
		"category": str(e.get("category", "")),
		"name": str(e.get("name", "")),
		"cost": maxi(_to_int(e.get("cost", 0), 0), 0),
		"market": str(e.get("market", MARKET_LEGAL)),
		"effects": effects,
	}


static func _to_int(value: Variant, fallback: int) -> int:
	if value is int:
		return value
	if value is float and is_finite(value):
		return int(value)
	return fallback
