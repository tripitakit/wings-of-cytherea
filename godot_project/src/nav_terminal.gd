class_name NavTerminal
extends Control
## Terminale di navigazione (tasto [T], in volo o attraccati): lista delle destinazioni
## possibili divisa in HABITATS e FAUNA. Un clic imposta il bersaglio e chiude il pannello.
##
## Mentre e' aperto il gioco e' in pausa (get_tree().paused): il pannello lavora con
## PROCESS_MODE_ALWAYS. L'HUD gli passa la stessa lista usata da TAB (nav_targets).

const RadarMinimapScript := preload("res://src/radar_minimap.gd")

signal target_chosen(target: Node3D)
signal target_cleared()
signal closed()

const TAB_HABITATS: String = "habitats"
const TAB_FAUNA: String = "fauna"

const PANEL_SIZE: Vector2 = Vector2(780.0, 560.0)
const FONT_SIZE: int = 14
const ROW_HEIGHT: float = 30.0
const STAR_COLUMN_PX: float = 30.0
## Larghezze minime delle colonne: nome, quota, distanza (il dettaglio prende il resto).
const COLUMN_WIDTHS: Array = [300.0, 120.0, 90.0]
const TITLE_COLOR: Color = Color(1.0, 0.84, 0.35)
const TEXT_COLOR: Color = Color(0.95, 0.93, 0.85)
const DIM_COLOR: Color = Color(0.6, 0.58, 0.52)
const STAR_COLOR: Color = Color(1.0, 0.84, 0.35)
const MARKET_DETAILS: Dictionary = {"legal": "Legal Market", "illegal": "Black Market"}

## Tab attiva; resta tra un'apertura e l'altra.
var current_tab: String = TAB_HABITATS

var _habitat_list: VBoxContainer
var _fauna_list: VBoxContainer
var _habitat_page: Control
var _fauna_page: Control
var _tab_habitats: Button
var _tab_fauna: Button


func _ready() -> void:
	_build()


# --- Helper statici (testati in isolamento) --------------------------------------------

## "820 m" sotto il chilometro, "1.4 km" sopra.
static func format_distance(m: float) -> String:
	if m < 999.5:
		return "%d m" % roundi(m)
	return "%.1f km" % (m / 1000.0)


## Tab per un tasto: 1 -> HABITATS, 2 -> FAUNA (riga principale e tastierino); "" per gli altri.
static func tab_from_key(keycode: int, physical_keycode: int) -> String:
	for code in [keycode, physical_keycode]:
		if code == KEY_1 or code == KEY_KP_1:
			return TAB_HABITATS
		if code == KEY_2 or code == KEY_KP_2:
			return TAB_FAUNA
	return ""


## Righe della lista: habitat (fauna = false) o organismi (fauna = true). Nodi non validi
## saltati; l'obiettivo del contratto in cima, poi per distanza crescente.
static func build_rows(targets: Array, player_pos: Vector3, player_alt_km: float, objective_id: String, fauna: bool) -> Array:
	var rows: Array = []
	for t: Variant in targets:
		if t == null or not is_instance_valid(t) or not (t is Node3D):
			continue
		var node := t as Node3D
		var kind: Variant = node.get("organism_kind")
		var is_fauna := kind != null
		if is_fauna != fauna:
			continue
		var pos := node.global_position if node.is_inside_tree() else node.position
		var alt_v: Variant = node.get("alt_km")
		var alt := float(alt_v) if alt_v != null else player_alt_km
		var name_v: Variant = node.get("display_name")
		var detail := ""
		var objective := false
		if is_fauna:
			detail = "Harvester herd" if str(kind) == "harvester" else "Wild floater"
		else:
			var mkt: Variant = node.get("market_type")
			detail = str(MARKET_DETAILS.get(str(mkt), "")) if mkt != null else ""
			var hid: Variant = node.get("habitat_id")
			objective = not objective_id.is_empty() and hid != null and str(hid) == objective_id
		rows.append({
			"node": node,
			"name": str(name_v) if name_v != null and not str(name_v).is_empty() else str(node.name),
			"alt_km": alt,
			"glyph": RadarMinimapScript.altitude_glyph(alt - player_alt_km),
			"distance_m": player_pos.distance_to(pos),
			"detail": detail,
			"objective": objective,
		})
	rows.sort_custom(_row_before)
	return rows


static func _row_before(a: Dictionary, b: Dictionary) -> bool:
	if bool(a["objective"]) != bool(b["objective"]):
		return bool(a["objective"])
	return float(a["distance_m"]) < float(b["distance_m"])


# --- Costruzione ----------------------------------------------------------------------

func _build() -> void:
	if _habitat_list != null:
		return
	visible = false
	process_mode = Node.PROCESS_MODE_ALWAYS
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
	var title := _make_label("NAVIGATION - select destination", 20, TITLE_COLOR)
	title.name = "TitleLabel"
	box.add_child(title)

	var tabs := HBoxContainer.new()
	tabs.name = "Tabs"
	tabs.add_theme_constant_override("separation", 4)
	box.add_child(tabs)
	_tab_habitats = _make_tab_button("TabHabitats", "[1] HABITATS", TAB_HABITATS)
	tabs.add_child(_tab_habitats)
	_tab_fauna = _make_tab_button("TabFauna", "[2] FAUNA", TAB_FAUNA)
	tabs.add_child(_tab_fauna)

	_habitat_page = _make_page("HabitatPage")
	box.add_child(_habitat_page)
	_habitat_list = _make_list("HabitatList")
	_habitat_page.add_child(_habitat_list)
	_fauna_page = _make_page("FaunaPage")
	box.add_child(_fauna_page)
	_fauna_list = _make_list("FaunaList")
	_fauna_page.add_child(_fauna_list)

	var footer := HBoxContainer.new()
	footer.name = "Footer"
	box.add_child(footer)
	var clear := Button.new()
	clear.name = "ClearButton"
	clear.text = "[Clear target]"
	clear.pressed.connect(clear_and_close)
	footer.add_child(clear)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	footer.add_child(spacer)
	var close := Button.new()
	close.name = "CloseButton"
	close.text = "[T] Close"
	close.pressed.connect(close_nav)
	footer.add_child(close)
	select_tab(current_tab)


func _make_page(node_name: String) -> ScrollContainer:
	var scroll := ScrollContainer.new()
	scroll.name = node_name
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	return scroll


func _make_list(node_name: String) -> VBoxContainer:
	var list := VBoxContainer.new()
	list.name = node_name
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 2)
	return list


# --- Apertura, chiusura, scelta ---------------------------------------------------------

func is_open() -> bool:
	return visible


func open_with(targets: Array, player_pos: Vector3, player_alt_km: float, objective_id: String, selected: Node3D) -> void:
	_build()
	_fill(_habitat_list, build_rows(targets, player_pos, player_alt_km, objective_id, false), selected)
	_fill(_fauna_list, build_rows(targets, player_pos, player_alt_km, objective_id, true), selected)
	select_tab(current_tab)
	visible = true
	if is_inside_tree():
		get_tree().paused = true


func close_nav() -> void:
	if not visible:
		return
	visible = false
	if is_inside_tree():
		get_tree().paused = false
	closed.emit()


func choose(target: Node3D) -> void:
	target_chosen.emit(target)
	close_nav()


func clear_and_close() -> void:
	target_cleared.emit()
	close_nav()


## Mostra la tab richiesta (TAB_HABITATS o TAB_FAUNA) e nasconde l'altra.
func select_tab(tab: String) -> void:
	_build()
	current_tab = TAB_FAUNA if tab == TAB_FAUNA else TAB_HABITATS
	var on_fauna := current_tab == TAB_FAUNA
	_fauna_page.visible = on_fauna
	_habitat_page.visible = not on_fauna
	_style_tab(_tab_habitats, not on_fauna)
	_style_tab(_tab_fauna, on_fauna)


## Tasti 1/2 cambiano tab solo a pannello aperto.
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


func _fill(list: VBoxContainer, rows: Array, selected: Node3D) -> void:
	for child in list.get_children():
		list.remove_child(child)
		child.queue_free()
	if rows.is_empty():
		var empty := _make_label("Nothing in range.", FONT_SIZE, DIM_COLOR)
		empty.name = "EmptyLabel"
		list.add_child(empty)
		return
	for r: Dictionary in rows:
		list.add_child(_row_button(r, selected))


func _row_button(r: Dictionary, selected: Node3D) -> Button:
	var node: Node3D = r["node"]
	var b := Button.new()
	b.name = "Row_%s" % node.name
	b.custom_minimum_size = Vector2(0.0, ROW_HEIGHT)
	b.toggle_mode = true
	b.focus_mode = Control.FOCUS_NONE
	b.set_pressed_no_signal(node == selected)
	b.add_theme_font_size_override("font_size", FONT_SIZE)
	b.add_theme_color_override("font_pressed_color", TITLE_COLOR)
	b.pressed.connect(choose.bind(node))
	# Colonne allineate: nome (oro se e' il bersaglio attuale), quota con freccia, distanza, dettaglio.
	var cols := HBoxContainer.new()
	cols.name = "Cols"
	cols.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cols.add_theme_constant_override("separation", 8)
	b.add_child(cols)
	cols.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	cols.offset_left = STAR_COLUMN_PX
	var texts: Array = [str(r["name"]), "%.1f km %s" % [float(r["alt_km"]), str(r["glyph"])],
		format_distance(float(r["distance_m"])), str(r["detail"])]
	for i in texts.size():
		var col_color := TITLE_COLOR if node == selected else (TEXT_COLOR if i < 3 else DIM_COLOR)
		var l := _make_label(str(texts[i]), FONT_SIZE, col_color)
		l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		if i < COLUMN_WIDTHS.size():
			l.custom_minimum_size = Vector2(float(COLUMN_WIDTHS[i]), 0.0)
			l.clip_text = true
		else:
			l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cols.add_child(l)
	var star := Control.new()
	star.name = "Star"
	star.mouse_filter = Control.MOUSE_FILTER_IGNORE
	star.position = Vector2(6.0, (ROW_HEIGHT - 18.0) * 0.5)
	star.size = Vector2(18.0, 18.0)
	star.set_meta("objective", bool(r["objective"]))
	star.draw.connect(_draw_star.bind(star))
	b.add_child(star)
	return b


func _draw_star(star: Control) -> void:
	if not bool(star.get_meta("objective", false)):
		return
	var c := star.size * 0.5
	var pts := PackedVector2Array()
	for i in 10:
		var a := -PI * 0.5 + PI * float(i) / 5.0
		var rad := 9.0 if i % 2 == 0 else 3.8
		pts.append(c + Vector2(cos(a), sin(a)) * rad)
	star.draw_colored_polygon(pts, STAR_COLOR)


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
	b.add_theme_color_override("font_color", TITLE_COLOR if active else DIM_COLOR)
	b.add_theme_color_override("font_pressed_color", TITLE_COLOR)


func _make_label(text: String, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label
