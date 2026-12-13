class_name InstrumentPanel
extends Control
## Pannello strumenti laterale a tutta altezza (a destra, sovrapposto alla scena 3D):
## sfondo traslucido in ottone, cruscotto in alto (CockpitDashboard) e radar ingrandito in basso
## (RadarMinimap, stesso strumento della finestra di navigazione, solo scalato).

const CockpitDashboardScript := preload("res://src/cockpit_dashboard.gd")
const RadarMinimapScript := preload("res://src/radar_minimap.gd")

const PANEL_WIDTH: float = 248.0
const RADAR_SCALE: float = 1.2
const RADAR_BOTTOM_MARGIN: float = 16.0

var dashboard: CockpitDashboardScript
## Il cruscotto si disegna in questa texture, aggiornata solo quando chiede un ridisegno: nella
## scena resta una sola immagine invece di ~125 draw call (archi, cerchi, testi) a ogni frame.
var dashboard_view: SubViewport
var dashboard_image: TextureRect
var radar: RadarMinimapScript


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	dashboard_view = SubViewport.new()
	dashboard_view.name = "DashboardView"
	dashboard_view.transparent_bg = true
	dashboard_view.disable_3d = true
	dashboard_view.gui_disable_input = true
	add_child(dashboard_view)
	dashboard = CockpitDashboardScript.new()
	dashboard.name = "CockpitDashboard"
	dashboard.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dashboard.position = Vector2.ZERO
	dashboard.size = CockpitDashboardScript.DASHBOARD_SIZE
	dashboard_view.add_child(dashboard)
	dashboard.redraw_requested.connect(_refresh_dashboard_image)
	dashboard_image = TextureRect.new()
	dashboard_image.name = "DashboardImage"
	dashboard_image.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dashboard_image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	dashboard_image.stretch_mode = TextureRect.STRETCH_SCALE
	dashboard_image.position = Vector2.ZERO
	dashboard_image.size = CockpitDashboardScript.DASHBOARD_SIZE
	dashboard_image.texture = dashboard_view.get_texture()
	# La texture trasparente contiene colori gia' moltiplicati per l'alfa.
	var premult := CanvasItemMaterial.new()
	premult.blend_mode = CanvasItemMaterial.BLEND_MODE_PREMULT_ALPHA
	dashboard_image.material = premult
	add_child(dashboard_image)
	fit_dashboard_view(1.0)
	radar = RadarMinimapScript.new()
	radar.name = "RadarMinimap"
	radar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	radar.size = RadarMinimapScript.RADAR_SIZE
	radar.scale = Vector2(RADAR_SCALE, RADAR_SCALE)
	add_child(radar)


func _ready() -> void:
	_layout()
	get_viewport().size_changed.connect(_fit_to_screen)
	_fit_to_screen()


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		_layout()
		queue_redraw()
		if is_inside_tree():
			_fit_to_screen()


## Texture alla risoluzione reale dello schermo (stretch canvas_items): testi sempre nitidi.
func fit_dashboard_view(screen_scale: float) -> void:
	var s := clampf(screen_scale, 0.5, 4.0) if is_finite(screen_scale) else 1.0
	var px := Vector2i((CockpitDashboardScript.DASHBOARD_SIZE * s).round())
	if dashboard_view.size != px:
		dashboard_view.size = px
	dashboard_view.size_2d_override = Vector2i(CockpitDashboardScript.DASHBOARD_SIZE)
	dashboard_view.size_2d_override_stretch = true
	_refresh_dashboard_image()


func _fit_to_screen() -> void:
	fit_dashboard_view(get_screen_transform().get_scale().x)


func _refresh_dashboard_image() -> void:
	dashboard_view.render_target_update_mode = SubViewport.UPDATE_ONCE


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
