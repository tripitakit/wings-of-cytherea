class_name UpgradeCard
extends PanelContainer
## Scheda di un upgrade nel mercato dello StationTerminal: icona disegnata in codice
## (una per categoria), nome, righe d'effetto, prezzo e bottone d'acquisto.
##
## Tre stati: acquistabile, crediti insufficienti (scheda grigia, prezzo rosso) e
## installato (bordo verde + spunta sull'icona). Nessuna immagine: tutto via _draw().

signal buy_pressed(upgrade_id: String)

const STATE_BUY: String = "buy"
const STATE_POOR: String = "poor"
const STATE_INSTALLED: String = "installed"

const CARD_SIZE: Vector2 = Vector2(236.0, 170.0)
const ICON_SIZE: Vector2 = Vector2(64.0, 56.0)
const FLASH_DURATION: float = 0.6

const LEGAL_LINE: Color = Color(1.0, 0.84, 0.35)
const ILLEGAL_LINE: Color = Color(1.0, 0.5, 0.4)
const NAME_COLOR: Color = Color(0.95, 0.93, 0.85)
const PRICE_COLOR: Color = Color(1.0, 0.84, 0.35)
const PRICE_POOR_COLOR: Color = Color(1.0, 0.48, 0.4)
const GOOD_COLOR: Color = Color(0.62, 0.88, 0.62)
const HARMFUL_COLOR: Color = Color(1.0, 0.5, 0.4)
const INSTALLED_COLOR: Color = Color(0.37, 0.75, 0.37)
const BORDER_COLOR: Color = Color(0.54, 0.42, 0.2)
const BG_COLOR: Color = Color(0.14, 0.1, 0.055)
const POOR_MODULATE: Color = Color(0.55, 0.55, 0.55)
const FLASH_COLOR: Color = Color(0.6, 1.0, 0.6)

## Chiave d'effetto -> [etichetta, true se un moltiplicatore > 1 e' dannoso].
const MULT_LABELS: Dictionary = {
	"thrust_mult": ["thrust", false],
	"acid_wear_mult": ["acid wear", true],
	"o2_drain_mult": ["O2 use", true],
	"wing_damage_mult": ["wing damage", true],
	"radar_range_mult": ["radar range", false],
	"floater_refuel_mult": ["floater refuel", false],
}
const FLAG_LABELS: Dictionary = {
	"weapon_installed": "Weapon installed",
	"defense_installed": "Countermeasures installed",
}

var upgrade_id: String = ""
var category: String = ""
var state: String = STATE_BUY
var illegal: bool = false

var _icon: Control
var _style: StyleBoxFlat
var _flash_left: float = 0.0


# --- Helper statici (testati in isolamento) --------------------------------------------

static func card_state(installed: bool, credits: int, cost: int) -> String:
	if installed:
		return STATE_INSTALLED
	return STATE_BUY if credits >= cost else STATE_POOR


static func button_text(card_st: String, credits: int, cost: int) -> String:
	match card_st:
		STATE_INSTALLED:
			return "INSTALLED"
		STATE_POOR:
			return "NEED %d CR" % maxi(cost - credits, 0)
		_:
			return "BUY"


## Righe leggibili degli effetti, ordinate per chiave: [{"text", "harmful"}].
static func effect_lines(effects: Dictionary) -> Array:
	var keys: Array = effects.keys()
	keys.sort()
	var out: Array = []
	for key: Variant in keys:
		var k := str(key)
		var v: Variant = effects[key]
		if MULT_LABELS.has(k) and (v is float or v is int):
			var f := float(v)
			var pct := roundi((f - 1.0) * 100.0)
			if pct == 0:
				continue
			var info: Array = MULT_LABELS[k]
			var higher_is_bad: bool = info[1]
			out.append({"text": "%+d%% %s" % [pct, str(info[0])], "harmful": (f > 1.0) == higher_is_bad})
		elif FLAG_LABELS.has(k) and v is bool and v:
			out.append({"text": str(FLAG_LABELS[k]), "harmful": false})
	return out


# --- Costruzione ----------------------------------------------------------------------

func setup(upgrade: Dictionary, card_st: String, credits: int, is_illegal: bool) -> void:
	upgrade_id = str(upgrade.get("id", ""))
	category = str(upgrade.get("category", ""))
	state = card_st
	illegal = is_illegal
	var cost := int(upgrade.get("cost", 0))
	name = "Upgrade_%s" % upgrade_id
	custom_minimum_size = CARD_SIZE
	mouse_filter = Control.MOUSE_FILTER_PASS
	_style = StyleBoxFlat.new()
	_style.bg_color = BG_COLOR
	_style.border_color = INSTALLED_COLOR if state == STATE_INSTALLED else BORDER_COLOR
	_style.set_border_width_all(2)
	_style.set_corner_radius_all(5)
	_style.set_content_margin_all(6)
	add_theme_stylebox_override("panel", _style)
	modulate = POOR_MODULATE if state == STATE_POOR else Color.WHITE

	var box := VBoxContainer.new()
	box.name = "Box"
	box.add_theme_constant_override("separation", 1)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(box)
	_icon = Control.new()
	_icon.name = "Icon"
	_icon.custom_minimum_size = ICON_SIZE
	_icon.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_icon.draw.connect(_draw_icon)
	box.add_child(_icon)

	var title := _label(str(upgrade.get("name", upgrade_id)), 12, NAME_COLOR)
	title.name = "NameLabel"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	box.add_child(title)
	var effects: Variant = upgrade.get("effects", {})
	for line: Dictionary in effect_lines(effects if effects is Dictionary else {}):
		var el := _label(str(line["text"]), 11, HARMFUL_COLOR if bool(line["harmful"]) else GOOD_COLOR)
		el.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		box.add_child(el)
	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(spacer)
	var price := _label("%d CR" % cost, 13, PRICE_POOR_COLOR if state == STATE_POOR else PRICE_COLOR)
	price.name = "PriceLabel"
	price.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(price)
	var button := Button.new()
	button.name = "Buy_%s" % upgrade_id
	button.text = button_text(state, credits, cost)
	button.disabled = state != STATE_BUY
	button.pressed.connect(func() -> void: buy_pressed.emit(upgrade_id))
	box.add_child(button)


func _label(text: String, font_size: int, color: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", color)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


# --- Lampeggio d'acquisto -------------------------------------------------------------

## Godot accende _process al READY: resta spento finche' non serve un lampeggio.
func _ready() -> void:
	set_process(_flash_left > 0.0)


func start_flash() -> void:
	_flash_left = FLASH_DURATION
	set_process(true)


func is_flashing() -> bool:
	return _flash_left > 0.0


func _process(delta: float) -> void:
	if _flash_left <= 0.0:
		set_process(false)
		return
	_flash_left = maxf(_flash_left - delta, 0.0)
	var t := _flash_left / FLASH_DURATION
	if _style != null:
		_style.bg_color = BG_COLOR.lerp(FLASH_COLOR.darkened(0.45), t)
		_style.border_color = INSTALLED_COLOR.lerp(FLASH_COLOR, t)


# --- Icone ------------------------------------------------------------------------------

func _draw_icon() -> void:
	var col := ILLEGAL_LINE if illegal else LEGAL_LINE
	draw_category_icon(_icon, category, ICON_SIZE * 0.5, col, 2.5)
	if state == STATE_INSTALLED:
		var b := Vector2(ICON_SIZE.x - 9.0, 9.0)
		_icon.draw_circle(b, 8.0, INSTALLED_COLOR)
		_icon.draw_polyline(PackedVector2Array([b + Vector2(-4, 0), b + Vector2(-1, 3), b + Vector2(4, -3)]), Color.WHITE, 2.0, true)


## Icona della categoria centrata in c (circa 56 x 52 unita'), su qualsiasi CanvasItem:
## la usano le schede del mercato e i badge del pannello strumenti (scalata).
static func draw_category_icon(ci: CanvasItem, cat: String, c: Vector2, col: Color, w: float) -> void:
	match cat:
		"engine":
			_draw_turbine(ci, c, col, w)
		"suit":
			_draw_shield(ci, c, col, w)
		"oxygen":
			_draw_tank(ci, c, col, w)
		"wing_kit":
			_draw_wing(ci, c, col, w)
		"comms_maser":
			_draw_dish(ci, c, col, w)
		"floater_tech":
			_draw_floater(ci, c, col, w)
		"weapons":
			_draw_lance(ci, c, col, w)
		"defense":
			_draw_chaff(ci, c, col, w)
		"illegal_tweaks":
			_draw_governor(ci, c, col, w)
		_:
			_draw_gear(ci, c, col, w)


static func _draw_turbine(ci: CanvasItem, c: Vector2, col: Color, w: float) -> void:
	ci.draw_arc(c, 22.0, 0.0, TAU, 40, col, w, true)
	ci.draw_arc(c, 4.0, 0.0, TAU, 16, col, w, true)
	for i in 8:
		var a := TAU * float(i) / 8.0
		var d := Vector2(cos(a), sin(a))
		var p := Vector2(-d.y, d.x)
		ci.draw_line(c + d * 5.0, c + d * 20.0 + p * 6.0, col, w * 0.8, true)


static func _draw_shield(ci: CanvasItem, c: Vector2, col: Color, w: float) -> void:
	var pts := PackedVector2Array([c + Vector2(0, -24), c + Vector2(18, -17), c + Vector2(18, -2),
		c + Vector2(12, 14), c + Vector2(0, 24), c + Vector2(-12, 14), c + Vector2(-18, -2),
		c + Vector2(-18, -17), c + Vector2(0, -24)])
	ci.draw_polyline(pts, col, w, true)
	for i in 3:
		var y := -10.0 + float(i) * 9.0
		ci.draw_line(c + Vector2(-11, y), c + Vector2(11, y + 4.0), col, 1.5, true)


static func _draw_tank(ci: CanvasItem, c: Vector2, col: Color, w: float) -> void:
	_rounded_rect(ci, Rect2(c + Vector2(-11, -16), Vector2(22, 40)), 9.0, col, w)
	ci.draw_polyline(PackedVector2Array([c + Vector2(-4, -16), c + Vector2(-4, -23), c + Vector2(4, -23), c + Vector2(4, -16)]), col, w, true)
	ci.draw_line(c + Vector2(4, -21), c + Vector2(12, -21), col, w, true)
	var font := ThemeDB.fallback_font
	if font != null:
		ci.draw_string(font, c + Vector2(-11, 9), "O2", HORIZONTAL_ALIGNMENT_CENTER, 22, 13, col)


static func _draw_wing(ci: CanvasItem, c: Vector2, col: Color, w: float) -> void:
	var a := c + Vector2(-28, 10)
	var b := c + Vector2(28, -14)
	var d := c + Vector2(10, 14)
	ci.draw_polyline(PackedVector2Array([a, b, d, a]), col, w, true)
	for i in 3:
		var t := 0.3 + float(i) * 0.22
		var top := a.lerp(b, t)
		ci.draw_line(top, top + Vector2(3, 8 - float(i) * 2.0), col, 1.8, true)


static func _draw_dish(ci: CanvasItem, c: Vector2, col: Color, w: float) -> void:
	var o := c + Vector2(-6, 6)
	ci.draw_arc(o, 18.0, PI * 0.75, PI * 1.75, 20, col, w, true)
	ci.draw_line(o + Vector2(-12.7, 12.7), o + Vector2(12.7, -12.7), col, w, true)
	ci.draw_line(o, o + Vector2(10, -10), col, w, true)
	ci.draw_line(o + Vector2(0, 2), o + Vector2(-4, 20), col, w, true)
	for r: float in [10.0, 17.0]:
		ci.draw_arc(o + Vector2(10, -10), r, -PI * 0.45, -PI * 0.05, 10, col, 1.8, true)


static func _draw_floater(ci: CanvasItem, c: Vector2, col: Color, w: float) -> void:
	var o := c + Vector2(0, -8)
	ci.draw_arc(o, 18.0, PI, TAU, 24, col, w, true)
	ci.draw_line(o + Vector2(-18, 0), o + Vector2(18, 0), col, w, true)
	for x: float in [-11.0, -4.0, 4.0, 11.0]:
		ci.draw_polyline(PackedVector2Array([o + Vector2(x, 0), o + Vector2(x - 3.0, 10), o + Vector2(x + 2.0, 20), o + Vector2(x - 1.0, 28)]), col, 1.8, true)


static func _draw_lance(ci: CanvasItem, c: Vector2, col: Color, w: float) -> void:
	ci.draw_line(c + Vector2(-22, 20), c + Vector2(14, -16), col, w, true)
	ci.draw_line(c + Vector2(-14, 20), c + Vector2(-22, 12), col, w, true)
	ci.draw_polyline(PackedVector2Array([c + Vector2(14, -16), c + Vector2(10, -8), c + Vector2(18, -10), c + Vector2(22, -24)]), col, w, true)
	ci.draw_polyline(PackedVector2Array([c + Vector2(20, -20), c + Vector2(26, -14), c + Vector2(23, -8), c + Vector2(28, -2)]), col, 1.6, true)


static func _draw_chaff(ci: CanvasItem, c: Vector2, col: Color, w: float) -> void:
	ci.draw_arc(c + Vector2(-14, 14), 7.0, 0.0, TAU, 16, col, w, true)
	for i in 6:
		var a := -PI * 0.5 + PI * 0.5 * float(i) / 5.0 - 0.1
		var d := Vector2(cos(a), sin(a))
		var s := c + Vector2(-14, 14) + d * 12.0
		ci.draw_line(s, s + d * (8.0 + float(i % 2) * 8.0), col, w * 0.8, true)
		ci.draw_rect(Rect2(s + d * 22.0 - Vector2(1.5, 1.5), Vector2(3, 3)), col)


static func _draw_governor(ci: CanvasItem, c: Vector2, col: Color, w: float) -> void:
	ci.draw_arc(c + Vector2(0, 4), 20.0, PI, TAU, 24, col, w, true)
	ci.draw_line(c + Vector2(-20, 4), c + Vector2(20, 4), col, w, true)
	ci.draw_line(c + Vector2(0, 4), c + Vector2(15, -11), col, w, true)
	# Sigillo spezzato: una X sopra la lancetta.
	ci.draw_line(c + Vector2(-9, 10), c + Vector2(9, 24), col, w, true)
	ci.draw_line(c + Vector2(9, 10), c + Vector2(-9, 24), col, w, true)


static func _draw_gear(ci: CanvasItem, c: Vector2, col: Color, w: float) -> void:
	ci.draw_arc(c, 14.0, 0.0, TAU, 32, col, w, true)
	ci.draw_arc(c, 5.0, 0.0, TAU, 16, col, w, true)
	for i in 8:
		var a := TAU * float(i) / 8.0
		var d := Vector2(cos(a), sin(a))
		ci.draw_line(c + d * 14.0, c + d * 21.0, col, w * 1.6, true)


static func _rounded_rect(ci: CanvasItem, r: Rect2, radius: float, col: Color, w: float) -> void:
	var tl := r.position
	var br := r.end
	ci.draw_line(Vector2(tl.x + radius, tl.y), Vector2(br.x - radius, tl.y), col, w, true)
	ci.draw_line(Vector2(tl.x + radius, br.y), Vector2(br.x - radius, br.y), col, w, true)
	ci.draw_line(Vector2(tl.x, tl.y + radius), Vector2(tl.x, br.y - radius), col, w, true)
	ci.draw_line(Vector2(br.x, tl.y + radius), Vector2(br.x, br.y - radius), col, w, true)
	ci.draw_arc(Vector2(tl.x + radius, tl.y + radius), radius, PI, PI * 1.5, 8, col, w, true)
	ci.draw_arc(Vector2(br.x - radius, tl.y + radius), radius, PI * 1.5, TAU, 8, col, w, true)
	ci.draw_arc(Vector2(br.x - radius, br.y - radius), radius, 0.0, PI * 0.5, 8, col, w, true)
	ci.draw_arc(Vector2(tl.x + radius, br.y - radius), radius, PI * 0.5, PI, 8, col, w, true)
