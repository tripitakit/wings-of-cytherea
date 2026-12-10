class_name HelpScreen
extends Control
## Pannello comandi a tutto schermo, in due modi:
## - MODE_TITLE: schermata iniziale (titolo, introduzione, comandi). Si chiude con ENTER
##   o col pulsante Start; SPACE non chiude, per non far decollare il pilota all'istante.
## - MODE_HELP: aiuto del tasto [H] (comandi e promemoria). L'HUD lo chiude con H o ESC.
## Aperto, mette il gioco in pausa (get_tree().paused) e lavora con PROCESS_MODE_ALWAYS.

signal closed()

const ControlsHelpScript := preload("res://src/controls_help.gd")

const MODE_TITLE: String = "title"
const MODE_HELP: String = "help"
const GAME_TITLE: String = "WINGS OF CYTHEREA"
const INTRO_TEXT: String = "Venus, fifty kilometres up. Below you, a sea of acid cloud; above, air too thin to hold you.\nYou fly a winged pressure suit between floating habitats, hauling cargo contracts for credits.\nWatch oxygen, heat and wing damage. When things go wrong, the emergency balloon keeps you aloft."
const START_HINT: String = "Press ENTER to start"
const HELP_HINT: String = "Press H or ESC to resume"
const GRID_FONT: int = 15

var mode: String = MODE_HELP
var title_label: Label
var intro_label: Label
var hint_label: Label
var start_button: Button
var controls_grid: GridContainer

var _open: bool = false


func _init() -> void:
	name = "HelpScreen"
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build()


func is_open() -> bool:
	return _open


func open_title() -> void:
	_open_as(MODE_TITLE)


func open_help() -> void:
	_open_as(MODE_HELP)


func close_screen() -> void:
	if not _open:
		return
	_open = false
	visible = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	if is_inside_tree():
		get_tree().paused = false
		var focused := get_viewport().gui_get_focus_owner()
		if focused != null and is_ancestor_of(focused):
			focused.release_focus()
	closed.emit()


## ENTER chiude la schermata iniziale. Tutti gli altri tasti sono ignorati finche' e' aperta
## (l'HUD controlla is_open() prima di gestire i suoi).
func _input(event: InputEvent) -> void:
	if not _open or mode != MODE_TITLE:
		return
	if is_start_event(event):
		close_screen()
		if is_inside_tree():
			get_viewport().set_input_as_handled()


static func is_start_event(event: InputEvent) -> bool:
	if not (event is InputEventKey):
		return false
	var k := event as InputEventKey
	if not k.pressed or k.echo:
		return false
	for code in [k.keycode, k.physical_keycode]:
		if code == KEY_ENTER or code == KEY_KP_ENTER:
			return true
	return false


func _open_as(m: String) -> void:
	mode = m
	var title := m == MODE_TITLE
	title_label.text = GAME_TITLE if title else "CONTROLS"
	intro_label.visible = title
	hint_label.text = START_HINT if title else HELP_HINT
	start_button.visible = title
	_open = true
	visible = true
	mouse_filter = Control.MOUSE_FILTER_STOP
	if is_inside_tree():
		get_tree().paused = true


func _build() -> void:
	var shade := ColorRect.new()
	shade.name = "Shade"
	shade.color = Color(0.04, 0.02, 0.0, 0.72)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var panel := PanelContainer.new()
	panel.name = "HelpPanel"
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.1, 0.06, 0.03, 0.94)
	style.border_color = Color(0.85, 0.66, 0.3)
	style.set_border_width_all(2)
	style.set_corner_radius_all(8)
	style.set_content_margin_all(22.0)
	panel.add_theme_stylebox_override("panel", style)
	add_child(panel)
	panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	panel.custom_minimum_size = Vector2(640.0, 0.0)
	panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	panel.grow_vertical = Control.GROW_DIRECTION_BOTH

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	panel.add_child(box)

	title_label = _label(GAME_TITLE, 34, Color(1.0, 0.85, 0.5))
	title_label.name = "TitleLabel"
	title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(title_label)

	intro_label = _label(INTRO_TEXT, 15, Color(0.95, 0.92, 0.85))
	intro_label.name = "IntroLabel"
	intro_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(intro_label)

	box.add_child(HSeparator.new())
	controls_grid = ControlsHelpScript.build_grid(GRID_FONT)
	box.add_child(controls_grid)
	box.add_child(HSeparator.new())
	box.add_child(ControlsHelpScript.build_tips(14))

	hint_label = _label(START_HINT, 17, Color(1.0, 0.85, 0.5))
	hint_label.name = "HintLabel"
	hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(hint_label)

	start_button = Button.new()
	start_button.name = "StartButton"
	start_button.text = "Start"
	start_button.focus_mode = Control.FOCUS_NONE
	start_button.pressed.connect(close_screen)
	box.add_child(start_button)


func _label(text: String, font_size: int, color: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", color)
	return l
