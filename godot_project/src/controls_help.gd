class_name ControlsHelp
extends RefCounted
## Tabella unica dei comandi: la usano schermata iniziale, pannello [H] e menu pausa.
## Ogni riga: tasti, funzione, azioni della mappa input coperte (vuoto per i tasti diretti).

const ROWS: Array = [
	["W / S  or  UP / DOWN", "Nose down / nose up", ["pitch_down", "pitch_up"]],
	["A / D  or  LEFT / RIGHT", "Roll left / right", ["roll_left", "roll_right"]],
	["1 - 9, 0", "Throttle 10% - 100%", []],
	["\\", "Throttle off", []],
	["SHIFT / J  (hold)", "Full thrust boost", ["thrust"]],
	["B", "Deploy / stow balloon", ["toggle_balloon"]],
	["SPACE / F", "Take off / jump from a perch", ["dock_or_launch"]],
	["TAB", "Next target", ["cycle_target"]],
	["T", "Navigation list", ["toggle_nav"]],
	["M", "Station terminal (docked at a habitat)", ["toggle_terminal"]],
	["V", "Third / first person view", ["toggle_camera"]],
	["R", "Respawn after death", ["restart"]],
	["H", "This help (pauses the game)", ["help"]],
	["ESC", "Pause menu: volume, statistics", ["pause"]],
]

const TIPS: PackedStringArray = [
	"Below 44 km the suit overheats. Above ~64 km the air is too thin to fly.",
	"Dock at a habitat to refill, repair wings and engine, and take contracts.",
]


## Tutte le azioni della mappa input citate nella tabella.
static func covered_actions() -> PackedStringArray:
	var out := PackedStringArray()
	for row in ROWS:
		for a in row[2]:
			out.append(str(a))
	return out


## Testo a colonne: tasti allineati a sinistra su larghezza fissa (per font monospazio o Label).
static func controls_text() -> String:
	var lines := PackedStringArray()
	for row in ROWS:
		lines.append("%-26s %s" % [str(row[0]), str(row[1])])
	return "\n".join(lines)


## Griglia a due colonne (tasti in oro, funzione in chiaro) per i pannelli.
static func build_grid(font_size: int) -> GridContainer:
	var grid := GridContainer.new()
	grid.name = "ControlsGrid"
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 22)
	grid.add_theme_constant_override("v_separation", 3)
	for row in ROWS:
		grid.add_child(_cell(str(row[0]), font_size, Color(1.0, 0.82, 0.45)))
		grid.add_child(_cell(str(row[1]), font_size, Color(0.95, 0.92, 0.85)))
	return grid


static func build_tips(font_size: int) -> Label:
	var l := _cell("\n".join(TIPS), font_size, Color(0.75, 0.95, 1.0))
	l.name = "TipsLabel"
	return l


static func _cell(text: String, font_size: int, color: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", color)
	return l
