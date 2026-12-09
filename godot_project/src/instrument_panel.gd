class_name InstrumentPanel
extends Control
## Pannello strumenti laterale a tutta altezza (a destra, sovrapposto alla scena 3D):
## sfondo traslucido in ottone, cruscotto in alto (CockpitDashboard) e radar ingrandito in basso
## (RadarMinimap, stesso strumento della finestra di navigazione, solo scalato).

const CockpitDashboardScript := preload("res://src/cockpit_dashboard.gd")
const RadarMinimapScript := preload("res://src/radar_minimap.gd")

const PANEL_WIDTH: float = 376.0
const RADAR_SCALE: float = 1.28
const RADAR_BOTTOM_MARGIN: float = 16.0

var dashboard: CockpitDashboardScript
var radar: RadarMinimapScript


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	dashboard = CockpitDashboardScript.new()
	dashboard.name = "CockpitDashboard"
	dashboard.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dashboard.position = Vector2.ZERO
	dashboard.size = CockpitDashboardScript.DASHBOARD_SIZE
	add_child(dashboard)
	radar = RadarMinimapScript.new()
	radar.name = "RadarMinimap"
	radar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	radar.size = RadarMinimapScript.RADAR_SIZE
	radar.scale = Vector2(RADAR_SCALE, RADAR_SCALE)
	add_child(radar)


func _ready() -> void:
	_layout()


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		_layout()
		queue_redraw()


## Angolo in alto a sinistra del radar scalato: centrato in orizzontale, in fondo al pannello.
static func radar_position(panel_size: Vector2) -> Vector2:
	var side := RadarMinimapScript.RADAR_SIZE * RADAR_SCALE
	return Vector2((panel_size.x - side.x) * 0.5, panel_size.y - side.y - RADAR_BOTTOM_MARGIN)


func _layout() -> void:
	if radar != null:
		radar.size = RadarMinimapScript.RADAR_SIZE
		radar.position = radar_position(size)


func _draw() -> void:
	var D := CockpitDashboardScript
	var rect := Rect2(Vector2.ZERO, size)
	draw_rect(rect, D.PANEL_BG)
	draw_rect(rect, D.BRASS, false, 2.0)
	var radar_top := radar_position(size).y - 10.0
	draw_line(Vector2(12.0, radar_top), Vector2(size.x - 12.0, radar_top), D.BRASS_DARK, 1.0)
	for p: Vector2 in [Vector2(6.0, 6.0), Vector2(size.x - 6.0, 6.0), Vector2(6.0, size.y - 6.0), Vector2(size.x - 6.0, size.y - 6.0)]:
		draw_circle(p, 2.6, D.BRASS_DARK)
		draw_circle(p, 1.6, D.BRASS.lightened(0.15))
