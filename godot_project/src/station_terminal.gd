class_name StationTerminal
extends Control
## Terminale di stazione (tasto [M] da attraccati a un habitat): contratti a tier crescenti,
## crediti e mercato di upgrade (legale o illegale a seconda dell'habitat).
## Due tab: CONTRACTS (lista dei contratti) e MARKET (griglia di schede UpgradeCard),
## si cambia con un clic o con i tasti 1/2; il terminale ricorda l'ultima tab usata.
##
## Il terminale opera direttamente sul MissionSystem passato a open_for_station(); i segnali
## avvisano Main, che aggiorna HUD, bersaglio di navigazione e modificatori del pilota.

const MissionSystemScript := preload("res://src/mission_system.gd")
const UpgradeCardScript := preload("res://src/upgrade_card.gd")

signal mission_accepted(mission_id: String)
signal mission_abandoned()
signal upgrade_purchased(upgrade_id: String)
signal closed()

const PANEL_SIZE: Vector2 = Vector2(780.0, 560.0)
const FONT_SIZE: int = 14
const TITLE_COLOR: Color = Color(1.0, 0.84, 0.35)
const CREDITS_COLOR: Color = Color(0.6, 1.0, 0.6)
const TEXT_COLOR: Color = Color(0.95, 0.93, 0.85)
const DIM_COLOR: Color = Color(0.6, 0.58, 0.52)
const ILLEGAL_COLOR: Color = Color(1.0, 0.5, 0.4)
const TAB_ON_COLOR: Color = Color(1.0, 0.84, 0.35)
const TAB_OFF_COLOR: Color = Color(0.6, 0.58, 0.52)
const MARKET_COLUMNS: int = 3

const TAB_CONTRACTS: String = "contracts"
const TAB_MARKET: String = "market"

const MARKET_TITLES: Dictionary = {
	MissionSystemScript.MARKET_LEGAL: "LEGAL MARKET - certified upgrades",
	MissionSystemScript.MARKET_ILLEGAL: "DEEP BLACK MARKET - no questions asked",
}

var mission_system: MissionSystemScript = null
var station: Node3D = null
## Tab attiva; resta tra una chiusura e l'altra (memoria dell'ultima tab).
var current_tab: String = TAB_CONTRACTS

var _credits_label: Label
var _header_label: Label
var _status_label: Label
var _mission_list: VBoxContainer
var _market_list: VBoxContainer
var _market_grid: GridContainer
var _market_title: Label
var _contracts_page: VBoxContainer
var _market_page: VBoxContainer
var _tab_contracts: Button
var _tab_market: Button
var _abandon_button: Button


func _ready() -> void:
	_build()


func _build() -> void:
	if _credits_label != null:
		return
	visible = false
	mouse_filter = Control.MOUSE_FILTER_STOP
	var dim := ColorRect.new()
	dim.name = "Dim"
	dim.color = Color(0.0, 0.0, 0.0, 0.55)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dim)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var panel := PanelContainer.new()
	panel.name = "Panel"
	panel.custom_minimum_size = PANEL_SIZE
	add_child(panel)
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.offset_left = -PANEL_SIZE.x * 0.5
	panel.offset_right = PANEL_SIZE.x * 0.5
	panel.offset_top = -PANEL_SIZE.y * 0.5
	panel.offset_bottom = PANEL_SIZE.y * 0.5
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.1, 0.075, 0.045, 0.96)
	style.border_color = Color(0.85, 0.66, 0.3)
	style.set_border_width_all(3)
	style.set_corner_radius_all(6)
	style.set_content_margin_all(16)
	panel.add_theme_stylebox_override("panel", style)

	var box := VBoxContainer.new()
	box.name = "Box"
	box.add_theme_constant_override("separation", 6)
	panel.add_child(box)

	_header_label = _make_label("", 20, TITLE_COLOR)
	_header_label.name = "HeaderLabel"
	box.add_child(_header_label)
	_credits_label = _make_label("", 18, CREDITS_COLOR)
	_credits_label.name = "CreditsLabel"
	box.add_child(_credits_label)
	var tabs := HBoxContainer.new()
	tabs.name = "Tabs"
	tabs.add_theme_constant_override("separation", 4)
	box.add_child(tabs)
	_tab_contracts = _make_tab_button("TabContracts", "[1] CONTRACTS", TAB_CONTRACTS)
	tabs.add_child(_tab_contracts)
	_tab_market = _make_tab_button("TabMarket", "[2] MARKET", TAB_MARKET)
	tabs.add_child(_tab_market)
	var tab_spacer := Control.new()
	tab_spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tabs.add_child(tab_spacer)
	_market_title = _make_label("", FONT_SIZE, TEXT_COLOR)
	_market_title.name = "MarketTitle"
	tabs.add_child(_market_title)

	_contracts_page = VBoxContainer.new()
	_contracts_page.name = "ContractsPage"
	_contracts_page.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(_contracts_page)
	_contracts_page.add_child(_make_label("CONTRACTS", FONT_SIZE, TITLE_COLOR))
	var scroll := ScrollContainer.new()
	scroll.name = "Scroll"
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_contracts_page.add_child(scroll)
	_mission_list = VBoxContainer.new()
	_mission_list.name = "MissionList"
	_mission_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_mission_list.add_theme_constant_override("separation", 3)
	scroll.add_child(_mission_list)

	_market_page = VBoxContainer.new()
	_market_page.name = "MarketPage"
	_market_page.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(_market_page)
	_market_list = VBoxContainer.new()
	_market_list.name = "MarketList"
	_market_page.add_child(_market_list)
	_market_grid = GridContainer.new()
	_market_grid.name = "MarketGrid"
	_market_grid.columns = MARKET_COLUMNS
	_market_grid.add_theme_constant_override("h_separation", 8)
	_market_grid.add_theme_constant_override("v_separation", 8)
	_market_grid.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_market_page.add_child(_market_grid)

	_status_label = _make_label("", FONT_SIZE, TEXT_COLOR)
	_status_label.name = "StatusLabel"
	box.add_child(_status_label)
	var footer := HBoxContainer.new()
	footer.name = "Footer"
	box.add_child(footer)
	_abandon_button = Button.new()
	_abandon_button.name = "AbandonButton"
	_abandon_button.text = "[Abandon]"
	_abandon_button.pressed.connect(abandon_mission)
	footer.add_child(_abandon_button)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	footer.add_child(spacer)
	var close_button := Button.new()
	close_button.name = "CloseButton"
	close_button.text = "[M] Close"
	close_button.pressed.connect(close_terminal)
	footer.add_child(close_button)


func is_open() -> bool:
	return visible


func open_for_station(station_node: Node3D, mission_sys: MissionSystemScript) -> void:
	_build()
	station = station_node
	mission_system = mission_sys
	_status_label.text = ""
	visible = true
	refresh()
	select_tab(current_tab)


## Mostra la tab richiesta (TAB_CONTRACTS o TAB_MARKET) e nasconde l'altra.
func select_tab(tab: String) -> void:
	_build()
	current_tab = TAB_MARKET if tab == TAB_MARKET else TAB_CONTRACTS
	var on_market := current_tab == TAB_MARKET
	_market_page.visible = on_market
	_contracts_page.visible = not on_market
	_market_title.visible = on_market
	_style_tab(_tab_contracts, not on_market)
	_style_tab(_tab_market, on_market)


## Tab per un tasto: 1 -> CONTRACTS, 2 -> MARKET (riga principale e tastierino); "" per gli altri.
static func tab_from_key(keycode: int, physical_keycode: int) -> String:
	for code in [keycode, physical_keycode]:
		if code == KEY_1 or code == KEY_KP_1:
			return TAB_CONTRACTS
		if code == KEY_2 or code == KEY_KP_2:
			return TAB_MARKET
	return ""


## Tasti 1/2 cambiano tab solo a terminale aperto (da attraccati la manetta e' inattiva).
func _unhandled_input(event: InputEvent) -> void:
	if not visible or not (event is InputEventKey):
		return
	var k := event as InputEventKey
	if not k.pressed or k.echo:
		return
	var tab := tab_from_key(k.keycode, k.physical_keycode)
	if tab.is_empty():
		return
	select_tab(tab)
	if is_inside_tree():
		get_viewport().set_input_as_handled()


func close_terminal() -> void:
	if not visible:
		return
	visible = false
	closed.emit()


# --- Stato delle righe (usato dai bottoni e dai test) -----------------------------------

func station_id() -> String:
	var v: Variant = station.get("habitat_id") if station != null and is_instance_valid(station) else null
	return str(v) if v != null else ""


func market_type() -> String:
	var v: Variant = station.get("market_type") if station != null and is_instance_valid(station) else null
	return str(v) if v != null else MissionSystemScript.MARKET_NONE


## "Accept", "Active", "Completed" oppure "Locked - Complete Tier X".
func mission_state(mission_id: String) -> String:
	if mission_system == null:
		return ""
	if mission_system.is_mission_completed(mission_id):
		return "Completed"
	if mission_system.active_mission_id == mission_id:
		return "Active"
	if not mission_system.is_mission_unlocked(mission_id):
		return "Locked - Complete Tier %d" % mission_system.tier_required_to_unlock(mission_id)
	return "Accept"


## "Installed", "Buy" oppure "" se l'upgrade non e' in vendita in questo mercato.
func upgrade_state(upgrade_id: String) -> String:
	if mission_system == null:
		return ""
	if mission_system.has_upgrade(upgrade_id):
		return "Installed"
	var u := mission_system.get_upgrade(upgrade_id)
	if u.is_empty() or str(u["market"]) != market_type():
		return ""
	return "Buy"


func accept_mission(mission_id: String) -> bool:
	if mission_system == null:
		return false
	var res := mission_system.accept_mission(mission_id, station_id())
	if bool(res.get("ok", false)):
		_status_label.text = "Contract accepted: %s" % str(mission_system.get_active_mission().get("title", mission_id))
		mission_accepted.emit(mission_id)
	else:
		_status_label.text = "Cannot accept this contract now."
	refresh()
	return bool(res.get("ok", false))


func abandon_mission() -> void:
	if mission_system == null or mission_system.active_mission_id.is_empty():
		return
	mission_system.abandon_mission()
	_status_label.text = "Contract abandoned."
	mission_abandoned.emit()
	refresh()


func buy_upgrade(upgrade_id: String) -> bool:
	if mission_system == null:
		return false
	var res := mission_system.buy_upgrade(upgrade_id, market_type())
	if bool(res.get("ok", false)):
		_status_label.text = "Installed: %s" % str((res["upgrade"] as Dictionary)["name"])
		upgrade_purchased.emit(upgrade_id)
	else:
		_status_label.text = _block_text(str(res.get("reason", "")))
	refresh()
	if bool(res.get("ok", false)):
		var card := _market_grid.get_node_or_null("Upgrade_%s" % upgrade_id) as UpgradeCardScript
		if card != null:
			card.start_flash()
	return bool(res.get("ok", false))


static func _block_text(reason: String) -> String:
	match reason:
		"insufficient_credits":
			return "Not enough credits."
		"wrong_market":
			return "Not sold at this market."
		"already_installed":
			return "Already installed."
		_:
			return "Purchase refused."


# --- Costruzione delle liste --------------------------------------------------------------

func refresh() -> void:
	if mission_system == null or _credits_label == null:
		return
	var mkt := market_type()
	var name_text := str(station.get("display_name")) if station != null and station.get("display_name") != null else "Habitat"
	var alt_text := ""
	if station != null and station.get("alt_km") != null:
		alt_text = " | %.1f km" % float(station.get("alt_km"))
	var market_text := "Legal Market" if mkt == MissionSystemScript.MARKET_LEGAL else ("Deep Black Market" if mkt == MissionSystemScript.MARKET_ILLEGAL else "No market")
	_header_label.text = "%s%s | %s" % [name_text, alt_text, market_text]
	_credits_label.text = "CREDITS: %d CR" % mission_system.credits
	_clear(_mission_list)
	for m: Dictionary in mission_system.missions_sorted():
		_mission_list.add_child(_mission_row(m))
	_abandon_button.visible = not mission_system.active_mission_id.is_empty()
	_clear(_market_list)
	_clear(_market_grid)
	_market_title.text = ""
	if mkt == MissionSystemScript.MARKET_NONE:
		var l := _make_label("No market here. Legal upgrades: Fairwind Exchange (54.6 km, Legal Market).\nIllegal upgrades: Shadow Cove (46.4 km, Deep Black Market).", FONT_SIZE, DIM_COLOR)
		l.name = "NoMarketLabel"
		_market_list.add_child(l)
		return
	_market_title.text = str(MARKET_TITLES.get(mkt, ""))
	_market_title.add_theme_color_override("font_color", ILLEGAL_COLOR if mkt == MissionSystemScript.MARKET_ILLEGAL else TEXT_COLOR)
	for u: Dictionary in mission_system.upgrades_for_market(mkt):
		_market_grid.add_child(_upgrade_card(u))


func _mission_row(m: Dictionary) -> Control:
	var id := str(m["id"])
	var row := HBoxContainer.new()
	row.name = "Mission_%s" % id
	var state := mission_state(id)
	var dim := state.begins_with("Locked") or state == "Completed"
	var info := VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.add_theme_constant_override("separation", -2)
	var label := _make_label("T%d  %s  +%d CR" % [int(m["tier"]), str(m["title"]), int(m["reward_credits"])], FONT_SIZE, DIM_COLOR if dim else TEXT_COLOR)
	label.clip_text = true
	info.add_child(label)
	var route := _make_label("%s -> %s | %s" % [_habitat_label(str(m["origin_id"])), _habitat_label(str(m["destination_id"])), str(m["cargo"])], 11, DIM_COLOR)
	route.clip_text = true
	info.add_child(route)
	row.add_child(info)
	var button := Button.new()
	button.name = "Accept_%s" % id
	button.text = "[%s]" % state
	button.custom_minimum_size = Vector2(190.0, 0.0)
	button.disabled = state != "Accept"
	if state == "Accept":
		button.pressed.connect(accept_mission.bind(id))
	row.add_child(button)
	return row


func _upgrade_card(u: Dictionary) -> Control:
	var id := str(u["id"])
	var mkt := market_type()
	var card := UpgradeCardScript.new()
	var st := UpgradeCardScript.card_state(mission_system.has_upgrade(id), mission_system.credits, int(u["cost"]))
	card.setup(u, st, mission_system.credits, mkt == MissionSystemScript.MARKET_ILLEGAL)
	card.buy_pressed.connect(buy_upgrade)
	return card


func _make_tab_button(node_name: String, text: String, tab: String) -> Button:
	var b := Button.new()
	b.name = node_name
	b.text = text
	b.toggle_mode = true
	b.focus_mode = Control.FOCUS_NONE
	b.pressed.connect(select_tab.bind(tab))
	return b


func _style_tab(b: Button, active: bool) -> void:
	b.set_pressed_no_signal(active)
	b.add_theme_color_override("font_color", TAB_ON_COLOR if active else TAB_OFF_COLOR)
	b.add_theme_color_override("font_pressed_color", TAB_ON_COLOR)


## Nome dell'habitat per id, se presente nella scena (altrimenti l'id stesso).
func _habitat_label(habitat_id: String) -> String:
	if station != null and is_instance_valid(station) and station.is_inside_tree():
		for s in station.get_tree().get_nodes_in_group("habitats"):
			if str(s.get("habitat_id")) == habitat_id:
				return str(s.get("display_name"))
	return habitat_id.replace("_", " ").capitalize()


static func _clear(container: Node) -> void:
	for child in container.get_children():
		container.remove_child(child)
		child.queue_free()


func _make_label(text: String, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label
