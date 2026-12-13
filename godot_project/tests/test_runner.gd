extends SceneTree
## Runner di test headless.
##   godot --headless --path godot_project --script res://tests/test_runner.gd
## Esce con codice 0 se tutti i test passano, 1 altrimenti.
##
## Parte 1 (sincrona): test unitari di AtmosphereModel, SuitSystems, FlightPhysics.
## Parte 2 (frame reali): smoke test di integrazione della scena principale.

const AtmosphereModelScript := preload("res://src/atmosphere_model.gd")
const SuitSystemsScript := preload("res://src/suit_systems.gd")
const FlightPhysicsScript := preload("res://src/flight_physics.gd")
const ChaseCameraScript := preload("res://src/chase_camera.gd")
const HudControllerScript := preload("res://src/hud_controller.gd")
const WeatherSystemScript := preload("res://src/weather_system.gd")
const ProceduralAudioScript := preload("res://src/procedural_audio.gd")
const RadarMinimapScript := preload("res://src/radar_minimap.gd")
const AtmosphereVisualsScript := preload("res://src/atmosphere_visuals.gd")
const PilotAnimatorScript := preload("res://src/pilot_animator.gd")
const EcosystemModelScript := preload("res://src/ecosystem_model.gd")
const FloatingOrganismScript := preload("res://src/floating_organism.gd")
const FlightEffectsScript := preload("res://src/flight_effects.gd")
const VisorOverlayScript := preload("res://src/visor_overlay.gd")
const FlightInstrumentsScript := preload("res://src/flight_instruments.gd")
const CockpitDashboardScript := preload("res://src/cockpit_dashboard.gd")
const PauseMenuScript := preload("res://src/pause_menu.gd")
const ControlsHelpScript := preload("res://src/controls_help.gd")
const HelpScreenScript := preload("res://src/help_screen.gd")
const MainScript := preload("res://src/main.gd")
const PlayerControllerScript := preload("res://src/player_controller.gd")
const BalloonModelScript := preload("res://src/balloon_model.gd")
const AviatorModelScript := preload("res://src/aviator_model.gd")
const AviatorTrafficScript := preload("res://src/aviator_traffic.gd")
const AviatorNpcScript := preload("res://src/aviator_npc.gd")
const HabitatStationScript := preload("res://src/habitat_station.gd")
const MissionSystemScript := preload("res://src/mission_system.gd")
const StationTerminalScript := preload("res://src/station_terminal.gd")
const UpgradeCardScript := preload("res://src/upgrade_card.gd")
const NavTerminalScript := preload("res://src/nav_terminal.gd")
const InstrumentPanelScript := preload("res://src/instrument_panel.gd")
const NpcPilotScript := preload("res://src/npc_pilot.gd")
const MeshLoftScript := preload("res://src/mesh_loft.gd")
const SaveGameScript := preload("res://src/save_game.gd")
const MAIN_SCENE_PATH: String = "res://scenes/main.tscn"
const SMOKE_FRAMES: int = 90

var _passed: int = 0
var _failed: int = 0
var _current: String = ""
var _scene: Node = null
var _frames: int = 0
var _done: bool = false


func _initialize() -> void:
	print("== Wings of Cytherea test runner ==")
	_run("atmosphere_reference_values", _test_atmosphere_reference_values)
	_run("storm_funnel_geometry", _test_storm_funnel_geometry)
	_run("storm_haze_factor", _test_storm_haze_factor)
	_run("atmosphere_clamping_and_nan", _test_atmosphere_clamping)
	_run("atmosphere_deep_profile", _test_atmosphere_deep_profile)
	_run("deep_dive_dies_before_floor", _test_deep_dive_dies_before_floor)
	_run("atmosphere_world_y_conversion", _test_world_y_conversion)
	_run("atmosphere_zones", _test_zones)
	_run("atmosphere_json_habitats", _test_json_habitats)
	_run("atmosphere_out_of_range_layers", _test_out_of_range_layers)
	_run("suit_overheat_at_42km", _test_suit_overheat_42km)
	_run("suit_heat_rise_capped", _test_suit_heat_rise_capped)
	_run("suit_cooling_compensates_at_47km", _test_suit_cooling_47km)
	_run("suit_no_energy_dangerous_at_47km", _test_suit_no_energy)
	_run("suit_resources_drain_and_hypoxia", _test_suit_hypoxia)
	_run("suit_acid_burns", _test_suit_acid_burns)
	_run("suit_balloon_gas", _test_suit_balloon)
	_run("suit_refuel", _test_suit_refuel)
	_run("suit_docked_no_consumption", _test_suit_docked)
	_run("suit_engine_and_lightning_hit", _test_suit_engine_hit)
	_run("player_roll_rate_smoother", _test_player_roll_rate)
	_run("player_model_snapshot", _test_player_model_snapshot)
	_run("aviator_palettes", _test_aviator_palettes)
	_run("aviator_hitech_model", _test_aviator_hitech_model)
	_run("aviator_traffic_model", _test_aviator_traffic_model)
	_run("aviator_dodge", _test_aviator_dodge)
	_run("aviator_review_fixes_unit", _test_aviator_review_unit)
	_run("aviator_minor_fixes", _test_aviator_minor_fixes)
	_run("aviator_far_lod", _test_aviator_far_lod)
	_run("aviator_engine_and_flex", _test_aviator_engine_flex)
	_run("engine_feedback_shared_azure", _test_engine_feedback_shared)
	_run("aviator_review2_minors", _test_aviator_review2_minors)
	_run("aviator_far_lod_transparency", _test_aviator_far_transparency)
	_run("dock_speed_relative_to_air", _test_dock_relative_to_air)
	_run("dock_reachable_with_balloon", _test_dock_reachable_balloon)
	_run("dock_speed_limit_by_altitude", _test_dock_limit_by_altitude)
	_run("dock_reachable_by_flare", _test_dock_reachable_flare)
	_run("aviator_npc_unit", _test_aviator_npc_unit)
	_run("aviator_npc_balloon", _test_aviator_npc_balloon)
	_run("attitude_step_shared", _test_attitude_step_shared)
	_run("stall_tolerance", _test_stall_tolerance)
	_run("full_pull_to_vertical", _test_full_pull_to_vertical)
	_run("npc_pilot_cruise", _test_npc_pilot_cruise)
	_run("npc_pilot_takeoff", _test_npc_pilot_takeoff)
	_run("npc_pilot_docking", _test_npc_pilot_docking)
	_run("npc_pilot_balloon_and_loss", _test_npc_pilot_balloon_and_loss)
	_run("npc_pilot_dodge", _test_npc_pilot_dodge)
	_run("traffic_steep_leg", _test_traffic_steep_leg)
	_run("traffic_cost", _test_traffic_cost)
	_run("traffic_long_run", _test_traffic_long_run)
	_run("physics_rarefaction_stall_66km", _test_physics_stall)
	_run("physics_balloon_buoyancy", _test_physics_balloon)
	_run("physics_edge_cases", _test_physics_edge_cases)
	_run("physics_wind_drift", _test_physics_wind)
	_run("physics_level_flight_52km", _test_physics_level_flight)
	_run("physics_polar_and_stall_coeffs", _test_physics_polar)
	_run("physics_lift_adds_no_energy", _test_physics_energy)
	_run("physics_realistic_climb", _test_physics_realistic_climb)
	_run("physics_steep_climb_stalls", _test_physics_steep_climb_stalls)
	_run("physics_glide_and_dive", _test_physics_glide_and_dive)
	_run("physics_habitats_reachable", _test_physics_habitats_reachable)
	_run("physics_thrust_retune", _test_physics_thrust_retune)
	_run("balloon_upright_basis", _test_balloon_upright_basis)
	_run("balloon_model_unit", _test_balloon_model_unit)
	_run("weather_cells_loaded", _test_weather_cells)
	_run("weather_flow_updraft_downdraft_vortex", _test_weather_flow)
	_run("weather_lightning_underclouds_vs_calm", _test_weather_lightning)
	_run("lightning_hit_chance", _test_lightning_hit_chance)
	_run("physics_extra_wind", _test_physics_extra_wind)
	_run("audio_synthesis", _test_audio_synthesis)
	_run("audio_svf_bandpass", _test_audio_svf_bandpass)
	_run("audio_helmet_wind", _test_audio_helmet_wind)
	_run("radar_projection", _test_radar_projection)
	_run("pilot_animator_poses", _test_pilot_animator_poses)
	_run("pilot_animator_edge_cases", _test_pilot_animator_edge_cases)
	_run("ecosystem_composition", _test_ecosystem_composition)
	_run("expanded_world_variants", _test_expanded_world_variants)
	_run("ecosystem_drift_and_cohesion", _test_ecosystem_drift)
	_run("ecosystem_profiles_and_fallback", _test_ecosystem_profiles)
	_run("ecosystem_wind_drift", _test_ecosystem_wind_drift)
	_run("organism_wind_trail_and_dock_speed", _test_organism_trail_and_dock_speed)
	_run("suit_refuel_profiles", _test_suit_refuel_profiles)
	_run("flight_effects_unit", _test_flight_effects_unit)
	_run("visor_state", _test_visor_state)
	_run("flight_instruments_unit", _test_flight_instruments_unit)
	_run("pause_menu_and_audio_unit", _test_pause_menu_unit)
	_run("controls_help_unit", _test_controls_help_unit)
	_run("help_screen_unit", _test_help_screen_unit)
	_run("suit_relaxed_balance", _test_suit_relaxed_balance)
	_run("audio_electric_engine_and_soft_alarm", _test_audio_engine_alarm)
	_run("cockpit_dashboard_unit", _test_cockpit_dashboard_unit)
	_run("cockpit_dashboard_redraw_throttled", _test_dashboard_redraw_throttled)
	_run("dashboard_vsi_and_stall", _test_dashboard_vsi_and_stall)
	_run("instrument_panel_unit", _test_instrument_panel_unit)
	_run("suit_gauges_dashboard", _test_suit_gauges)
	_run("collision_rebound", _test_collision_rebound)
	_run("primary_feathers_orientation", _test_primary_feathers_unit)
	_run("mesh_loft", _test_mesh_loft)
	_run("npc_standing_boots_flat", _test_npc_standing_boots_flat)
	_run("human_proportions", _test_human_proportions)
	_run("aviator_base_body", _test_aviator_base_body)
	_run("aviator_variant_details", _test_aviator_variant_details)
	_run("wing_membranes", _test_wing_membranes)
	_run("wing_folds_without_twist", _test_wing_folds_without_twist)
	_run("primaries_follow_last_segment", _test_primaries_follow_last_segment)
	_run("aviator_meshes_shared", _test_aviator_meshes_shared)
	_run("mesh_loft_membrane", _test_mesh_membrane)
	_run("wing_pitch_closure_curve", _test_wing_pitch_closure)
	_run("wing_segment_rotations", _test_wing_segment_rotations)
	_run("expanded_world_data", _test_expanded_world_data)
	_run("impact_shake_and_visor_flash", _test_impact_shake_flash_unit)
	_run("suit_apply_impact", _test_suit_apply_impact)
	_run("audio_impact_thud", _test_audio_impact)
	_run("hud_marker_alpha_unit", _test_marker_alpha_unit)
	_run("lightning_irregular_thresholds", _test_lightning_thresholds)
	_run("thunder_envelope_near_far", _test_thunder_envelope)
	_run("thunder_synthesis_near_vs_far", _test_thunder_synthesis)
	_run("thunder_delay_by_distance", _test_thunder_delay)
	_run("calm_band_factor", _test_calm_band_factor)
	_run("surface_glow_factor", _test_surface_glow_factor)
	_run("throttle_keys_and_boost", _test_throttle_keys)
	_run("doubled_drafts", _test_doubled_drafts)
	_run("flight_gauges_integrated", _test_flight_gauges_integrated)
	_run("first_person_basis_and_glint", _test_first_person_units)
	_run("helmet_visor_overlay", _test_helmet_visor_overlay)
	_run("acid_wear_halved", _test_acid_wear_halved)
	_run("wing_damage_suit", _test_wing_damage_suit)
	_run("wing_lift_scale_physics", _test_wing_lift_physics)
	_run("wing_damage_hud_dashboard_effects", _test_wing_damage_ui)
	_run("mission_catalog_and_json", _test_mission_catalog)
	_run("mission_progression_and_contracts", _test_mission_progression)
	_run("save_game_unit", _test_save_game_unit)
	_run("market_upgrades_and_modifiers", _test_market_upgrades)
	_run("engine_overdrive_thrust_plus_20", _test_engine_overdrive_physics)
	_run("upgrade_suit_and_radar_modifiers", _test_upgrade_suit_radar)
	_run("upgrade_card_helpers", _test_upgrade_card_helpers)
	_run("nav_terminal_helpers", _test_nav_terminal_helpers)

	var packed: PackedScene = load(MAIN_SCENE_PATH)
	_current = "main_scene_loads"
	_check(packed != null, "main.tscn caricabile")
	if packed != null:
		_scene = packed.instantiate()
		_check(bool(_scene.get("show_title_on_start")), "schermata iniziale attiva di default")
		# La schermata iniziale metterebbe in pausa la scena condivisa dai test.
		_scene.set("show_title_on_start", false)
		_check(str(_scene.get("save_path")) == SaveGameScript.DEFAULT_PATH, "di default il gioco salva su user://savegame.json")
		# I test non leggono ne' scrivono il salvataggio del giocatore.
		_scene.set("save_path", "")
		root.add_child(_scene)
	else:
		_finish()


func _process(_delta: float) -> bool:
	if _done:
		return true
	if _scene == null:
		return false
	_frames += 1
	if _frames >= SMOKE_FRAMES:
		_run("pilot_standing_at_spawn", _test_pilot_standing_at_spawn)
		_run("main_scene_smoke", _test_scene_smoke)
		_run("hud_layout_inside_viewport", _test_hud_layout)
		_run("hud_marker_clamp", _test_hud_marker_clamp)
		_run("hud_aoa_and_stall_alarm", _test_hud_aoa_and_stall_alarm)
		_run("hud_acid_rain_alarm", _test_hud_acid_rain_alarm)
		_run("hud_acid_wear_alarm", _test_hud_acid_wear_alarm)
		_run("chase_camera_vertical_pitch", _test_camera_vertical)
		_run("scene_weather_audio_radar", _test_scene_weather_audio_radar)
		_run("scene_lightning_visuals", _test_scene_lightning_visuals)
		_run("steampunk_pilot", _test_steampunk_pilot)
		_run("steampunk_habitats", _test_steampunk_habitats)
		_run("pilot_launch_and_landing", _test_pilot_launch_and_landing)
		_run("ecosystem_scene_crowns", _test_ecosystem_scene_crowns)
		_run("dock_on_wild_floaters_and_harvester", _test_dock_on_organisms)
		_run("organisms_wind_drift_in_scene", _test_organisms_wind_scene)
		_run("ecosystem_radar_and_hud", _test_ecosystem_radar_hud)
		_run("flight_effects_in_scene", _test_flight_effects_scene)
		_run("hud_phase1_layout", _test_hud_phase1_layout)
		_run("target_cycling", _test_target_cycling)
		_run("pause_menu_in_scene", _test_pause_menu_scene)
		_run("title_and_help_in_scene", _test_title_and_help_scene)
		_run("hud_discreet_markers", _test_hud_discreet_markers)
		_run("hud_marker_text_throttled", _test_hud_marker_text_throttled)
		_run("telemetry_once_per_frame", _test_telemetry_once_per_frame)
		_run("radar_throttled", _test_radar_throttled)
		_run("balloon_closed_loop_in_scene", _test_balloon_closed_loop_scene)
		_run("balloon_upright_in_scene", _test_balloon_upright_scene)
		_run("cloud_decks_3d_and_billows", _test_cloud_decks_scene)
		_run("calm_band_visuals", _test_calm_band_visuals)
		_run("hull_colliders_in_scene", _test_hull_colliders_scene)
		_run("collisions_in_scene", _test_collisions_scene)
		_run("aviators_in_scene", _test_scene_aviators)
		_run("aviators_review_fixes_scene", _test_scene_aviators_review)
		_run("traffic_physics_step", _test_traffic_physics_step)
		_run("traffic_reroute_and_respawn", _test_traffic_reroute_and_respawn)
		_run("stricter_docking", _test_stricter_docking)
		_run("engine_feedback_player", _test_engine_feedback_player)
		_run("aviators_lod_in_scene", _test_scene_aviator_lod)
		_run("primary_feathers_in_scene", _test_primary_feathers_scene)
		_run("wing_no_vertical_spoilers", _test_wing_no_spoilers_scene)
		_run("wing_3d_articulation_in_scene", _test_wing_articulation_scene)
		_run("wing_balloon_retract_in_scene", _test_wing_balloon_retract_scene)
		_run("opaque_organisms", _test_opaque_organisms_scene)
		_run("new_habitat_styles", _test_new_habitat_styles)
		_run("harvester_variant_models", _test_harvester_variant_models)
		_run("floater_variant_models", _test_floater_variant_models)
		_run("physics_bodies_synced", _test_physics_sync_scene)
		_run("wing_collider_lateral_contact", _test_wing_collider_scene)
		_run("collided_feedback_wiring", _test_collided_wiring_scene)
		_run("drafts_doubled_in_scene", _test_drafts_scene)
		_run("storm_funnels_in_scene", _test_storm_funnels_scene)
		_run("surface_glow_in_scene", _test_surface_glow_scene)
		_run("throttle_in_scene", _test_throttle_scene)
		_run("launch_outward_from_habitats_in_scene", _test_launch_outward_scene)
		_run("first_person_camera_in_scene", _test_first_person_scene)
		_run("wing_damage_in_scene", _test_wing_damage_scene)
		_run("lightning_hit_in_scene", _test_lightning_hit_scene)
		_run("safety_floor_not_instant_death", _test_safety_floor_scene)
		_run("lightning_hit_hud", _test_lightning_hit_hud)
		_run("scene_performance_budget", _test_scene_performance_budget)
		_run("habitat_lod_physics_and_animation", _test_habitat_lod)
		_run("organism_lod_physics_and_animation", _test_organism_lod)
		_run("organism_far_proxy", _test_organism_far_proxy)
		_run("shared_materials_lights_and_detail_fade", _test_shared_materials_and_fade)
		_run("market_habitats_in_scene", _test_market_habitats_scene)
		_run("station_terminal_ui", _test_station_terminal_scene)
		_run("nav_terminal_ui", _test_nav_terminal_scene)
		_run("mission_end_to_end_flow", _test_mission_flow_scene)
		_run("mission_failure_on_death_in_scene", _test_mission_death_scene)
		_run("save_game_in_scene", _test_save_game_scene)
		_finish()
		return true
	return false


func _finish() -> void:
	_done = true
	print("== RISULTATO: %d passati, %d falliti ==" % [_passed, _failed])
	quit(0 if _failed == 0 else 1)


# --- Infrastruttura ---------------------------------------------------------------

## TEST_FILTER (variabile d'ambiente): esegue solo i test il cui nome la contiene.
var _filter: String = OS.get_environment("TEST_FILTER")


func _run(test_name: String, fn: Callable) -> void:
	if _filter != "" and not test_name.contains(_filter):
		return
	_current = test_name
	var before := _failed
	fn.call()
	if _failed == before:
		print("  [OK]   %s" % test_name)


func _check(cond: bool, msg: String) -> void:
	if cond:
		_passed += 1
	else:
		_failed += 1
		printerr("  [FAIL] %s: %s" % [_current, msg])


func _approx(a: float, b: float, tol: float, msg: String) -> void:
	_check(absf(a - b) <= tol, "%s (atteso %.4f, ottenuto %.4f)" % [msg, b, a])


func _model() -> AtmosphereModelScript:
	var m := AtmosphereModelScript.new()
	var err := m.load_from_file("res://data/venus_atmosphere.json")
	_check(err == OK, "venus_atmosphere.json caricato")
	return m


func _level_basis() -> Basis:
	return Basis.IDENTITY


func _pitched_basis(deg: float) -> Basis:
	return Basis(Vector3.RIGHT, deg_to_rad(deg))


# --- AtmosphereModel ----------------------------------------------------------

func _test_atmosphere_reference_values() -> void:
	var m := _model()
	var s50 := m.sample(50.0)
	_approx(s50["temp_c"], 75.0, 0.5, "T(50)")
	_approx(s50["pressure_bar"], 1.08, 0.01, "P(50)")
	_approx(s50["density_kg_m3"], 1.62, 0.01, "rho(50)")
	var s40 := m.sample(40.0)
	_approx(s40["temp_c"], 143.0, 0.5, "T(40)")
	_approx(s40["pressure_bar"], 3.55, 0.01, "P(40)")
	var s65 := m.sample(65.0)
	_approx(s65["temp_c"], -30.0, 0.5, "T(65)")
	_approx(s65["pressure_bar"], 0.10, 0.01, "P(65)")
	_approx(s65["density_kg_m3"], 0.21, 0.01, "rho(65)")
	var s525 := m.sample(52.5)
	_approx(s525["temp_c"], 51.0, 0.01, "interpolazione lineare T(52.5)")
	_check(s50["fog_color"] is Color, "fog_color e' un Color")
	for key in ["alt_km", "temp_c", "pressure_bar", "density_kg_m3", "wind_speed_ms", "acid_intensity", "fog_color", "fog_density", "zone_name"]:
		_check(s50.has(key), "sample() contiene la chiave %s" % key)


func _test_atmosphere_clamping() -> void:
	var m := _model()
	var low := m.sample(-10.0)
	var high := m.sample(120.0)
	_approx(low["temp_c"], 462.0, 0.001, "clamp sotto 0 km (superficie)")
	_approx(high["temp_c"], -43.0, 0.001, "clamp sopra 70 km")
	var nan_s := m.sample(NAN)
	for key in ["temp_c", "pressure_bar", "density_kg_m3", "wind_speed_ms", "acid_intensity", "fog_density"]:
		_check(not is_nan(float(nan_s[key])), "sample(NAN) senza NaN su %s" % key)
	var inf_s := m.sample(INF)
	_check(not is_nan(float(inf_s["temp_c"])), "sample(INF) senza NaN")


## Sotto i 40 km il profilo VIRA continua fino alla superficie: piu' caldo e piu' denso.
func _test_atmosphere_deep_profile() -> void:
	var m := _model()
	_approx(float((m.layers[0] as Dictionary)["alt_km"]), 0.0, 0.0, "profilo fino alla superficie (0 km)")
	_approx(m.sample(35.0)["temp_c"], 180.0, 0.5, "35 km ~180 C")
	_approx(m.sample(30.0)["density_kg_m3"], 10.4, 0.05, "30 km ~10.4 kg/m3")
	_approx(m.sample(15.0)["density_kg_m3"], 27.6, 0.05, "15 km ~27.6 kg/m3")
	_approx(m.sample(0.0)["temp_c"], 462.0, 0.5, "superficie ~462 C")
	var prev := m.sample(70.0)
	var mono := true
	for k in range(69, -1, -1):
		var cur := m.sample(float(k))
		mono = mono and float(cur["density_kg_m3"]) > float(prev["density_kg_m3"]) and float(cur["pressure_bar"]) > float(prev["pressure_bar"])
		if k <= 55:
			mono = mono and float(cur["temp_c"]) > float(prev["temp_c"])
		prev = cur
	_check(mono, "scendendo densita', pressione e (sotto 55 km) temperatura crescono sempre")
	_check(float(m.sample(20.0)["wind_speed_ms"]) < float(m.sample(40.0)["wind_speed_ms"]), "vento piu' debole in profondita'")
	_approx(m.sample(25.0)["acid_intensity"], 0.0, 0.0001, "sotto le nubi l'acido evapora (25 km)")
	_check(float(m.sample(20.0)["fog_density"]) > float(m.sample(40.0)["fog_density"]), "foschia piu' fitta in profondita'")
	_approx(PlayerControllerScript.SAFETY_FLOOR_ALT_KM, 15.0, 0.0, "fondo a 15 km")
	_approx(float(m.constants.get("safety_floor_alt_km", 0.0)), 15.0, 0.0, "fondo a 15 km anche nei dati")


## La picchiata piu' veloce (verticale, gas pieno) rallenta nell'aria densa e muore di calore
## ben sopra il fondo: il pilota non sbatte mai contro un muro invisibile.
func _test_deep_dive_dies_before_floor() -> void:
	var m := _model()
	for c in [[-90.0, 1.0], [-90.0, 0.0], [-60.0, 1.0]]:
		var fp := FlightPhysicsScript.new()
		fp.turbulence_enabled = false
		var suit := SuitSystemsScript.new()
		var pitch := deg_to_rad(float(c[0]))
		var dir := Vector3(0.0, sin(pitch), -cos(pitch)).normalized()
		var b := Basis.looking_at(dir, Vector3.FORWARD if absf(float(c[0])) > 89.0 else Vector3.UP)
		var y := m.altitude_km_to_world_y(47.0)
		var v := dir * 25.0
		var dt := 1.0 / 60.0
		var t := 0.0
		var max_down := 0.0
		var down_at_30 := -1.0
		while suit.status == SuitSystemsScript.Status.ALIVE and t < 300.0:
			var alt := m.world_y_to_altitude_km(y)
			var a := m.sample(alt)
			v = fp.compute_step(v, b, a, float(c[1]), false, dt)["velocity"]
			y += v.y * dt
			suit.step(dt, a, float(c[1]), false, false)
			max_down = maxf(max_down, -v.y)
			if down_at_30 < 0.0 and alt <= 30.0:
				down_at_30 = -v.y
			t += dt
		var death_alt := m.world_y_to_altitude_km(y)
		var label := "picchiata %.0f gradi, gas %.0f" % [float(c[0]), float(c[1])]
		_check(suit.status == SuitSystemsScript.Status.OVERHEAT, "%s: muore di calore" % label)
		_check(death_alt > PlayerControllerScript.SAFETY_FLOOR_ALT_KM + 5.0,
			"%s: morte a %.1f km, ben sopra il fondo (%.0f km)" % [label, death_alt, PlayerControllerScript.SAFETY_FLOOR_ALT_KM])
		_check(t >= 20.0, "%s: almeno 20 s (t=%.1f)" % [label, t])
		if down_at_30 > 0.0:
			_check(down_at_30 < 0.75 * max_down, "%s: l'aria densa rallenta la discesa (%.0f m/s a 30 km, max %.0f)" % [label, down_at_30, max_down])


func _test_world_y_conversion() -> void:
	var m := _model()
	_approx(m.altitude_km_to_world_y(40.0), 0.0, 0.0001, "40 km -> y=0")
	_approx(AtmosphereModelScript.WORLD_Y_PER_KM, 1000.0 / 3.0, 0.0001, "scala verticale 3x: 333 m di mondo per km")
	_approx(m.altitude_km_to_world_y(70.0), 10000.0, 0.001, "70 km -> y=10000")
	_approx(m.world_y_to_altitude_km(4000.0), 52.0, 0.0001, "y=4000 -> 52 km")
	_approx(m.world_y_to_altitude_km(-500.0), 38.5, 0.0001, "y=-500 -> 38.5 km")
	for alt in [41.3, 52.0, 63.7]:
		_approx(m.world_y_to_altitude_km(m.altitude_km_to_world_y(alt)), alt, 0.0001, "round trip %.1f" % alt)


func _test_zones() -> void:
	var m := _model()
	_check(m.sample(42.0)["zone_name"] == "LETHAL_HEAT", "42 km = LETHAL_HEAT")
	_check(m.sample(46.0)["zone_name"] == "UNDERCLOUDS", "46 km = UNDERCLOUDS")
	_check(m.sample(52.0)["zone_name"] == "TEMPERATE", "52 km = TEMPERATE")
	_check(m.sample(60.0)["zone_name"] == "HIGH_CHARTER", "60 km = HIGH_CHARTER")
	_check(m.sample(66.0)["zone_name"] == "RAREFACTION", "66 km = RAREFACTION")


func _test_json_habitats() -> void:
	var m := _model()
	_check(m.habitats.size() == 20, "20 habitat nel JSON (%d)" % m.habitats.size())
	var high := 0
	var max_alt := 0.0
	for h in m.habitats:
		if float(h["alt_km"]) >= 58.0:
			high += 1
		max_alt = maxf(max_alt, float(h["alt_km"]))
	_check(high == 14, "14 habitat d'alta quota >= 58 km (%d)" % high)
	_approx(max_alt, 62.8, 0.001, "habitat piu' alto a 62.8 km")
	var by_id := {}
	for h in m.habitats:
		by_id[str(h["id"])] = h
	# I 4 habitat storici: stessa quota e stile, posizione orizzontale x3 (mondo allargato).
	for ref in [["windward_rest", 52.0, Vector2(0.0, 0.0), "frontier_aerostat"],
			["lowgale", 46.0, Vector2(960.0, -720.0), "bio_harvester"],
			["midchannel_post", 56.0, Vector2(-1080.0, -840.0), "charter_relay"],
			["highgale", 61.5, Vector2(360.0, -1860.0), "charter_aerostat"]]:
		var h: Dictionary = by_id.get(ref[0], {})
		_check(not h.is_empty() and is_equal_approx(float(h["alt_km"]), ref[1]) and (h["pos_xz"] as Vector2).is_equal_approx(ref[2])
			and str(h["style"]) == ref[3], "habitat storico %s invariato" % ref[0])
	var names: Array = []
	for h in m.habitats:
		names.append(h["name"])
	for expected in ["Windward Rest", "Lowgale", "Midchannel Post", "Highgale"]:
		_check(expected in names, "habitat %s presente" % expected)
	var spawn := m.get_spawn_habitat()
	_check(spawn.get("id", "") == "windward_rest", "spawn su Windward Rest")
	_approx(float(spawn.get("alt_km", 0.0)), 52.0, 0.001, "spawn a 52 km")


func _test_out_of_range_layers() -> void:
	var m := AtmosphereModelScript.new()
	m.load_from_dict({"layers": [
		{"alt_km": 20.0, "temp_c": 300.0, "pressure_bar": 9.0, "density_kg_m3": 9.0, "wind_speed_ms": 10.0, "acid_intensity": 3.0, "fog_color_hex": "#ff0000", "fog_density": 0.02},
		{"alt_km": 90.0, "temp_c": -80.0, "pressure_bar": 0.001, "density_kg_m3": -1.0, "wind_speed_ms": 120.0, "acid_intensity": -1.0, "fog_color_hex": "nope", "fog_density": 0.0},
	]})
	for alt in [10.0, 40.0, 55.0, 70.0, 99.0]:
		var s := m.sample(alt)
		_check(not is_nan(float(s["temp_c"])), "nessun NaN a %.0f km" % alt)
		_check(float(s["density_kg_m3"]) >= 0.0, "densita' non negativa a %.0f km" % alt)
		_check(float(s["acid_intensity"]) >= 0.0 and float(s["acid_intensity"]) <= 1.0, "acido in [0,1] a %.0f km" % alt)
	var empty := AtmosphereModelScript.new()
	empty.load_from_dict({})
	_approx(empty.sample(50.0)["temp_c"], 75.0, 0.5, "profilo di riserva con dizionario vuoto")


# --- SuitSystems --------------------------------------------------------------

func _simulate_suit(suit: SuitSystemsScript, atmo: Dictionary, seconds: float, dt: float, thrust: float, balloon: bool) -> float:
	var t := 0.0
	while t < seconds and suit.status == SuitSystemsScript.Status.ALIVE:
		suit.step(dt, atmo, thrust, balloon, false)
		t += dt
	return t


func _test_suit_overheat_42km() -> void:
	var m := _model()
	var atmo := m.sample(42.0)
	_check(float(atmo["temp_c"]) > 125.0, "42 km ~130 C")
	var suit := SuitSystemsScript.new()
	var t := _simulate_suit(suit, atmo, 60.0, 1.0 / 60.0, 0.0, false)
	_check(suit.status == SuitSystemsScript.Status.OVERHEAT, "OVERHEAT a 42 km")
	_check(t >= 18.0 and t <= 26.0, "a 42 km morte in ~18-26 s (t=%.2f)" % t)
	_approx(suit.suit_heat, 100.0, 0.001, "suit_heat = 100")
	_check(suit.energy > 0.0, "morto con energia ancora disponibile (raffreddamento attivo)")
	var suit2 := SuitSystemsScript.new()
	var t2 := _simulate_suit(suit2, m.sample(43.5), 90.0, 1.0 / 60.0, 0.0, false)
	_check(suit2.status == SuitSystemsScript.Status.OVERHEAT, "OVERHEAT a 43.5 km")
	_check(t2 >= 32.0 and t2 <= 50.0, "a 43.5 km morte in ~32-50 s (t=%.2f)" % t2)


## Il calore della tuta sale al massimo di MAX_HEAT_RISE_PER_S: da 0 a 100 servono almeno 20 s,
## a qualsiasi temperatura, anche senza energia e con la tuta corrosa. Niente salti.
func _test_suit_heat_rise_capped() -> void:
	_approx(SuitSystemsScript.MAX_HEAT_RISE_PER_S, 5.0, 0.0, "calore: al massimo +5%/s")
	var m := _model()
	for case in [[143.0, false], [160.0, false], [250.0, false], [143.0, true]]:
		var suit := SuitSystemsScript.new()
		if bool(case[1]):
			suit.energy = 0.0
			suit.acid_wear = 100.0
		var atmo := m.sample(40.0)
		atmo["temp_c"] = float(case[0])
		# Solo il calore: senza acido nell'aria la tuta consumata non uccide per ustioni.
		atmo["acid_intensity"] = 0.0
		var dt := 1.0 / 60.0
		var t := 0.0
		var max_jump := 0.0
		var prev := suit.suit_heat
		while t < 60.0 and suit.status == SuitSystemsScript.Status.ALIVE:
			suit.step(dt, atmo, 0.0, false, false)
			max_jump = maxf(max_jump, suit.suit_heat - prev)
			prev = suit.suit_heat
			t += dt
		var label := "%.0f C%s" % [float(case[0]), " senza energia, tuta corrosa" if bool(case[1]) else ""]
		_check(suit.status == SuitSystemsScript.Status.OVERHEAT, "%s: alla fine OVERHEAT" % label)
		_check(t >= 20.0 - 0.001, "%s: almeno 20 s da 0 a 100 (t=%.2f)" % [label, t])
		_check(max_jump <= SuitSystemsScript.MAX_HEAT_RISE_PER_S * dt + 1e-5, "%s: nessun salto (max %.4f per passo)" % [label, max_jump])


## Bug: a 39.5 km (143 C) il pavimento di sicurezza uccideva all'istante con il calore a 100%.
## Ora e' un fondo solido: il pilota resta in vita e il calore sale gradualmente fino alla morte.
func _test_safety_floor_scene() -> void:
	var player := _scene.get_node_or_null("Player") as CharacterBody3D
	if player == null:
		_check(false, "Player presente")
		return
	if int(player.get("state")) == 2:
		player.call("respawn")
	if int(player.get("state")) == 0:
		player.call("launch")
	var suit: SuitSystemsScript = player.get("suit")
	suit.reset()
	var atmo_model: Variant = player.get("atmosphere")
	var floor_y: float = atmo_model.call("altitude_km_to_world_y", PlayerControllerScript.SAFETY_FLOOR_ALT_KM)
	var saved := player.global_position
	player.global_position = Vector3(saved.x + 3000.0, floor_y - 5.0, saved.z)
	player.velocity = Vector3(0.0, -30.0, 20.0)
	player.set("pad_zone_station", null)   # lontano dagli habitat (le Area non si aggiornano qui)
	var dt := 1.0 / 60.0
	var t := 0.0
	var prev := suit.suit_heat
	var max_jump := 0.0
	var lowest := INF
	while t < 40.0 and int(player.get("state")) == 1:
		player.velocity.y = minf(player.velocity.y, -5.0)   # continua a picchiare verso il basso
		player.set("pad_zone_station", null)
		player.call("_physics_process", dt)
		max_jump = maxf(max_jump, suit.suit_heat - prev)
		prev = suit.suit_heat
		lowest = minf(lowest, player.global_position.y)
		t += dt
		if is_equal_approx(t, 1.0):
			_check(suit.status == SuitSystemsScript.Status.ALIVE and suit.suit_heat < 10.0,
				"dopo 1 s sul fondo: vivo, calore %.1f%%" % suit.suit_heat)
	_check(lowest >= floor_y - 0.01, "il pilota non scende sotto il fondo (%.2f / %.2f)" % [lowest, floor_y])
	_check(int(player.get("state")) == 2 and suit.status == SuitSystemsScript.Status.OVERHEAT, "alla fine muore di calore (stato %d, causa %s, calore %.1f, O2 %.1f, energia %.1f)" % [int(player.get("state")), str(player.get("death_cause")), suit.suit_heat, suit.oxygen, suit.energy])
	_check(t >= 20.0 - 0.001, "morte dopo almeno 20 s (t=%.2f)" % t)
	_check(max_jump <= SuitSystemsScript.MAX_HEAT_RISE_PER_S * dt + 1e-4, "calore senza salti (max %.4f per passo)" % max_jump)
	player.call("respawn")
	player.global_position = saved


func _test_suit_cooling_47km() -> void:
	var m := _model()
	var suit := SuitSystemsScript.new()
	_simulate_suit(suit, m.sample(47.0), 60.0, 0.1, 0.5, false)
	_check(suit.status == SuitSystemsScript.Status.ALIVE, "a 47 km il raffreddamento attivo compensa")
	_check(suit.energy > 0.0, "energia ancora disponibile dopo 60 s")
	_check(suit.suit_heat < 1.0, "calore stabile a 47 km")
	_check(suit.energy < 100.0, "il raffreddamento consuma energia")


func _test_suit_no_energy() -> void:
	var m := _model()
	var suit := SuitSystemsScript.new()
	suit.energy = 0.0
	_check(not suit.can_use_thrust(), "senza energia niente spinta")
	suit.step(1.0, m.sample(47.0), 1.0, false, false)
	_check(suit.suit_heat > 0.0, "senza energia il calore sale a 47 km")
	_check(suit.energy == 0.0, "energia non negativa")


func _test_suit_hypoxia() -> void:
	var m := _model()
	var atmo := m.sample(55.0)
	var suit := SuitSystemsScript.new()
	suit.step(1.0, atmo, 1.0, false, false)
	_check(suit.energy < 100.0, "l'energia cala con il motore acceso")
	_check(suit.oxygen < 100.0, "l'ossigeno cala in volo")
	_approx(100.0 - suit.oxygen, SuitSystemsScript.OXYGEN_RATE, 0.0001, "consumo base 0.05 %/s")
	var hot := SuitSystemsScript.new()
	hot.suit_heat = 80.0
	hot.step(0.1, m.sample(52.0), 0.0, false, false)
	_approx((100.0 - hot.oxygen) / 0.1, SuitSystemsScript.OXYGEN_RATE * SuitSystemsScript.OXYGEN_HEAT_MULTIPLIER, 0.0001, "consumo O2 +25% con suit_heat > 50")
	suit.oxygen = SuitSystemsScript.OXYGEN_RATE * 0.5
	suit.step(1.0, atmo, 0.0, false, false)
	_check(suit.status == SuitSystemsScript.Status.HYPOXIA, "oxygen = 0 -> HYPOXIA")
	_check(suit.oxygen == 0.0, "ossigeno non negativo")


func _test_suit_balloon() -> void:
	var m := _model()
	var S := SuitSystemsScript
	_approx(S.BALLOON_GAS_RATE, 0.0, 0.0, "pallone a circuito chiuso: nessuna perdita di gas")
	var suit := S.new()
	_check(suit.can_deploy_balloon(), "pallone disponibile al 100%")
	_check(suit.deploy_balloon(), "dispiegamento riuscito")
	_approx(suit.oxygen, 100.0 - S.BALLOON_O2_COST, 0.0001, "15% di O2 trasferito al pallone")
	_approx(suit.balloon_stored_o2, S.BALLOON_O2_COST, 0.0001, "O2 conservato nel pallone")
	_check(not suit.deploy_balloon(), "secondo dispiegamento rifiutato (pallone gia' gonfio)")
	# 30 s di volo con il pallone aperto: gas e O2 nel pallone invariati.
	var o2_before := suit.oxygen
	_simulate_suit(suit, m.sample(53.0), 30.0, 1.0 / 60.0, 0.0, true)
	_approx(suit.balloon_gas, 100.0, 0.0001, "gas invariato dopo 30 s")
	_approx(suit.balloon_stored_o2, S.BALLOON_O2_COST, 0.0001, "O2 nel pallone invariato dopo 30 s")
	var breathed := o2_before - suit.oxygen
	_approx(breathed, S.OXYGEN_RATE * 30.0, 0.05, "solo consumo respiratorio in 30 s (%.3f)" % breathed)
	var o2_mid := suit.oxygen
	_approx(suit.retract_balloon(), S.BALLOON_O2_COST, 0.0001, "retract restituisce tutto l'O2")
	_approx(suit.oxygen, o2_mid + S.BALLOON_O2_COST, 0.0001, "O2 tornato nelle bombole")
	_approx(suit.balloon_stored_o2, 0.0, 0.0, "pallone vuoto dopo il ritiro")
	_approx(suit.retract_balloon(), 0.0, 0.0, "secondo ritiro: niente da restituire")
	var low := S.new()
	low.oxygen = 15.9
	_check(not low.can_deploy_balloon() and not low.deploy_balloon(), "rifiutato con O2 < 16%")
	_approx(low.oxygen, 15.9, 0.0, "O2 intatto dopo il rifiuto")
	low.oxygen = 16.0
	_check(low.deploy_balloon(), "consentito con O2 = 16%")
	_approx(low.oxygen, 1.0, 0.0001, "O2 = 16 - 15")
	_check(low.can_deploy_balloon(), "pallone gonfio: richiudibile")
	low.reset()
	_approx(low.balloon_stored_o2, 0.0, 0.0, "reset svuota il pallone")
	var dead := S.new()
	dead.kill(S.Status.OVERHEAT)
	_check(not dead.deploy_balloon(), "niente pallone da morto")


func _test_suit_refuel() -> void:
	var suit := SuitSystemsScript.new()
	suit.energy = 3.0
	suit.oxygen = 12.0
	suit.balloon_gas = 0.0
	suit.suit_heat = 80.0
	suit.acid_wear = 60.0
	for i in range(10):
		suit.refuel(0.5)
	_approx(suit.energy, 100.0, 0.0001, "energia 100")
	_approx(suit.oxygen, 100.0, 0.0001, "ossigeno 100")
	_approx(suit.balloon_gas, 100.0, 0.0001, "gas 100")
	_approx(suit.suit_heat, 0.0, 0.0001, "calore 0")
	_approx(suit.acid_wear, 0.0, 0.0001, "acido 0")
	suit.refuel(-1.0)
	_approx(suit.energy, 100.0, 0.0001, "refuel con dt negativo ignorato")


func _test_suit_docked() -> void:
	var m := _model()
	var suit := SuitSystemsScript.new()
	suit.step(10.0, m.sample(46.0), 1.0, true, true)
	_approx(suit.oxygen, 100.0, 0.0001, "nessun consumo di O2 attraccato")
	_approx(suit.suit_heat, 0.0, 0.0001, "nessun calore attraccato")


# --- FlightPhysics --------------------------------------------------------------

func _test_physics_stall() -> void:
	var m := _model()
	var atmo := m.sample(66.0)
	_check(float(atmo["density_kg_m3"]) < 0.20, "rho(66) < 0.20")
	for pitch in [0.0, 20.0, 45.0, 80.0]:
		var fp := FlightPhysicsScript.new()
		var v := Vector3(0.0, 0.0, -50.0)
		var basis := _pitched_basis(pitch)
		var vy_start := v.y
		var stalled_all := true
		for i in range(60):
			var r := fp.compute_step(v, basis, atmo, 1.0, false, 1.0 / 60.0)
			stalled_all = stalled_all and bool(r["is_stalled_rarefaction"])
			_check((r["velocity"] as Vector3).y < v.y, "vy decresce (pitch %.0f, step %d)" % [pitch, i])
			v = r["velocity"]
		_check(stalled_all, "is_stalled_rarefaction sempre true a 66 km (pitch %.0f)" % pitch)
		_check(v.y < vy_start, "nessuna salita possibile a 66 km (pitch %.0f)" % pitch)
	var fp2 := FlightPhysicsScript.new()
	var ok := fp2.compute_step(Vector3(0, 0, -40), Basis.IDENTITY, m.sample(55.0), 1.0, false, 0.016)
	_check(not bool(ok["is_stalled_rarefaction"]), "nessuno stallo a 55 km")


func _test_physics_balloon() -> void:
	var m := _model()
	var fp := FlightPhysicsScript.new()
	fp.turbulence_enabled = false
	var r := fp.compute_step(Vector3.ZERO, Basis.IDENTITY, m.sample(45.0), 0.0, true, 0.05)
	_check(float(r["buoyancy_force"]) > FlightPhysicsScript.VENUS_GRAVITY, "spinta pallone > g a 45 km")
	_check((r["velocity"] as Vector3).y > 0.0, "accelerazione verso l'alto a 45 km")
	var b45 := FlightPhysicsScript.compute_buoyancy(45.0, float(m.sample(45.0)["density_kg_m3"]))
	var b55 := FlightPhysicsScript.compute_buoyancy(55.0, float(m.sample(55.0)["density_kg_m3"]))
	_check(b55 < b45, "spinta attenuata sopra la quota neutra")
	_check(b55 <= FlightPhysicsScript.VENUS_GRAVITY, "sopra 54 km nessuna salita netta")
	var off := fp.compute_step(Vector3.ZERO, Basis.IDENTITY, m.sample(45.0), 0.0, false, 0.05)
	_approx(float(off["buoyancy_force"]), 0.0, 0.0001, "nessuna spinta con pallone chiuso")
	# Frenata delle picchiate.
	var dive := Vector3(0.0, -60.0, 0.0)
	var with_b := fp.compute_step(dive, Basis.IDENTITY, m.sample(55.0), 0.0, true, 0.1)
	var without_b := fp.compute_step(dive, Basis.IDENTITY, m.sample(55.0), 0.0, false, 0.1)
	_check((with_b["velocity"] as Vector3).y > (without_b["velocity"] as Vector3).y, "il pallone frena la picchiata")


func _test_physics_edge_cases() -> void:
	var m := _model()
	var fp := FlightPhysicsScript.new()
	var atmo := m.sample(52.0)
	var r0 := fp.compute_step(Vector3.ZERO, Basis.IDENTITY, atmo, 0.0, false, 0.0)
	_check((r0["velocity"] as Vector3) == Vector3.ZERO, "dt = 0 lascia la velocita' invariata")
	var rneg := fp.compute_step(Vector3(1, 2, 3), Basis.IDENTITY, atmo, 1.0, false, -1.0)
	_check((rneg["velocity"] as Vector3) == Vector3(1, 2, 3), "dt negativo ignorato")
	var rz := fp.compute_step(Vector3.ZERO, Basis.IDENTITY, atmo, 1.0, false, 0.016)
	var vz: Vector3 = rz["velocity"]
	_check(not (is_nan(vz.x) or is_nan(vz.y) or is_nan(vz.z)), "velocita' nulla senza NaN")
	var rnan := fp.compute_step(Vector3(NAN, 0, 0), Basis.IDENTITY, atmo, NAN, false, NAN)
	var vn: Vector3 = rnan["velocity"]
	_check(not (is_nan(vn.x) or is_nan(vn.y) or is_nan(vn.z)), "input NaN gestiti")
	var rneg_thrust := fp.compute_step(Vector3(0, 0, -20), Basis.IDENTITY, atmo, -1.0, false, 0.016)
	_check(float(rneg_thrust["thrust_force"]) == 0.0, "spinta negativa clampata a 0")
	var rzero_thrust := fp.compute_step(Vector3(0, 0, -20), Basis.IDENTITY, atmo, 0.0, false, 0.016)
	_check(float(rzero_thrust["thrust_force"]) == 0.0, "spinta nulla senza input")
	var fast := fp.compute_step(Vector3(0, 0, -500), Basis.IDENTITY, atmo, 1.0, false, 0.016)
	_check((fast["velocity"] as Vector3).length() <= FlightPhysicsScript.MAX_SPEED + 0.0001, "velocita' limitata a 75 m/s")
	# dt enorme clampato a 0.1.
	var fp_a := FlightPhysicsScript.new()
	fp_a.turbulence_enabled = false
	var fp_b := FlightPhysicsScript.new()
	fp_b.turbulence_enabled = false
	var big := fp_a.compute_step(Vector3(0, 0, -30), Basis.IDENTITY, atmo, 1.0, false, 5.0)
	var capped := fp_b.compute_step(Vector3(0, 0, -30), Basis.IDENTITY, atmo, 1.0, false, 0.1)
	_check((big["velocity"] as Vector3).is_equal_approx(capped["velocity"]), "dt clampato a 0.1")
	# Spinta dipendente dalla densita'.
	var t52 := fp.compute_step(Vector3.ZERO, Basis.IDENTITY, m.sample(52.0), 1.0, false, 0.016)
	var t66 := fp.compute_step(Vector3.ZERO, Basis.IDENTITY, m.sample(66.0), 1.0, false, 0.016)
	_check(float(t66["thrust_force"]) < float(t52["thrust_force"]) * 0.5, "spinta ridotta in rarefazione")


func _test_physics_wind() -> void:
	var m := _model()
	var fp := FlightPhysicsScript.new()
	fp.turbulence_enabled = false
	var v := Vector3.ZERO
	for i in range(300):
		v = fp.compute_step(v, Basis.IDENTITY, m.sample(60.0), 0.0, true, 0.05)["velocity"]
	_check(v.x > 3.0, "deriva verso +X per il vento di super-rotazione (vx=%.2f)" % v.x)
	_check(v.x <= 90.0 * FlightPhysicsScript.WIND_DRIFT_SCALE + 0.5, "deriva limitata dalla scala giocabile")


func _test_physics_level_flight() -> void:
	var m := _model()
	var fp := FlightPhysicsScript.new()
	fp.turbulence_enabled = false
	var r := fp.compute_step(Vector3(0.0, 0.0, -30.0), Basis.IDENTITY, m.sample(52.0), 0.0, false, 0.016)
	_check(absf(float(r["lift_force"]) - FlightPhysicsScript.VENUS_GRAVITY) < 1.5, "portanza ~ g a 30 m/s e 52 km")
	_check(not bool(r["is_stalled_rarefaction"]), "nessuno stallo a 52 km")


## Simula un assetto fisso (pitch in gradi) a quota fissa, senza turbolenza.
## Ritorna {v, vy_min, stalled_seen, aoa_deg}.
func _fly_fixed(alt_km: float, pitch_deg: float, throttle: float, seconds: float, v0: Vector3 = Vector3(0.0, 0.0, -30.0)) -> Dictionary:
	var m := _model()
	var atmo := m.sample(alt_km)
	var fp := FlightPhysicsScript.new()
	fp.turbulence_enabled = false
	var basis := _pitched_basis(pitch_deg)
	var v := v0
	var vy_min := INF
	var stalled_seen := false
	var aoa := 0.0
	var dt := 1.0 / 60.0
	for i in range(int(seconds / dt)):
		var r := fp.compute_step(v, basis, atmo, throttle, false, dt)
		v = r["velocity"]
		aoa = float(r["aoa_deg"])
		stalled_seen = stalled_seen or bool(r["is_stalled_aoa"])
		if i >= 60:
			vy_min = minf(vy_min, v.y)
	var wind := Vector3(float(atmo["wind_speed_ms"]) * FlightPhysicsScript.WIND_DRIFT_SCALE, 0.0, 0.0)
	return {"v": v, "airspeed": (v - wind).length(), "vy_min": vy_min, "stalled_seen": stalled_seen, "aoa_deg": aoa}


func _test_physics_polar() -> void:
	var c0 := FlightPhysicsScript.lift_drag_coeffs(0.0)
	_approx(c0.x, FlightPhysicsScript.CL_ZERO, 0.0001, "CL(0) = CL_ZERO")
	_approx(c0.y, FlightPhysicsScript.CD_ZERO + FlightPhysicsScript.INDUCED_DRAG_K * c0.x * c0.x, 0.0001, "CD(0) = CD0 + k CL^2")
	var edge := FlightPhysicsScript.STALL_AOA_RAD
	var below := FlightPhysicsScript.lift_drag_coeffs(edge - 0.0001)
	var above := FlightPhysicsScript.lift_drag_coeffs(edge + 0.0001)
	_check(absf(below.x - above.x) < 0.01 and absf(below.y - above.y) < 0.01, "polare continua alla soglia di stallo")
	var deep := FlightPhysicsScript.lift_drag_coeffs(edge + 0.6)
	_check(deep.x < below.x * 0.75, "la portanza crolla in stallo profondo (%.2f vs %.2f)" % [deep.x, below.x])
	_check(deep.y > below.y + 0.3, "la resistenza cresce in stallo profondo")
	var prev := FlightPhysicsScript.lift_drag_coeffs(-PI)
	var max_jump := 0.0
	for i in range(1, 2001):
		var a := -PI + TAU * float(i) / 2000.0
		var cur := FlightPhysicsScript.lift_drag_coeffs(a)
		if is_nan(cur.x) or is_nan(cur.y):
			_check(false, "polare senza NaN (aoa %.3f)" % a)
		max_jump = maxf(max_jump, maxf(absf(cur.x - prev.x), absf(cur.y - prev.y)))
		if cur.y < FlightPhysicsScript.CD_ZERO - 0.0001 or absf(cur.x) > FlightPhysicsScript.CL_MAX + 0.0001:
			_check(false, "CD >= CD0 e |CL| <= CL_MAX (aoa %.3f)" % a)
		prev = cur
	_check(max_jump < 0.05, "polare senza salti su [-PI, PI] (max %.4f)" % max_jump)
	for bad in [NAN, INF, -INF]:
		var cb := FlightPhysicsScript.lift_drag_coeffs(bad)
		_check(not (is_nan(cb.x) or is_nan(cb.y)), "aoa non finito gestito")
	_check(FlightPhysicsScript.THRUST_MAX_ACCEL * FlightPhysicsScript.THRUST_FACTOR_MAX < FlightPhysicsScript.VENUS_GRAVITY, "spinta massima sotto la gravita' (T/W < 1)")


func _test_physics_energy() -> void:
	# Senza motore, vento e pallone: dE/dt = v . a_aero <= 0 (portanza perpendicolare al flusso).
	var fp := FlightPhysicsScript.new()
	fp.turbulence_enabled = false
	var g := FlightPhysicsScript.VENUS_GRAVITY
	var worst := -INF
	for rho in [0.45, 1.35, 2.73]:
		var atmo := {"density_kg_m3": rho, "alt_km": 52.0, "wind_speed_ms": 0.0, "acid_intensity": 0.0}
		for pitch in [-60.0, -10.0, 0.0, 8.0, 25.0, 60.0]:
			for roll in [0.0, 0.8, 1.5707963]:
				var basis := Basis(Vector3.RIGHT, deg_to_rad(pitch)).rotated(Vector3.FORWARD, roll)
				for v in [Vector3(0, 0, -30), Vector3(4, -6, -22), Vector3(-3, 9, -15), Vector3(0, -20, -5), Vector3(12, 0, 0)]:
					var h := 0.01
					var r := fp.compute_step(v, basis, atmo, 0.0, false, h)
					var a: Vector3 = ((r["velocity"] as Vector3) - v) / h + Vector3.UP * g
					worst = maxf(worst, v.dot(a))
	_check(worst <= 0.001, "forze aerodinamiche solo dissipative senza motore (max dE/dt = %.5f)" % worst)
	# Lungo il flusso agisce solo la resistenza attesa: la portanza non ha componente lungo v_air.
	var max_err := 0.0
	for rho in [0.45, 1.35, 2.73]:
		var atmo := {"density_kg_m3": rho, "alt_km": 52.0, "wind_speed_ms": 0.0, "acid_intensity": 0.0}
		for pitch in [-30.0, -6.0, -3.0, 0.0, 4.0, 12.0, 40.0]:
			for v in [Vector3(0, 0, -30), Vector3(0, 2, -30), Vector3(0, -6, -22), Vector3(0, 9, -15), Vector3(0, -20, -5)]:
				var h := 0.01
				var r := fp.compute_step(v, _pitched_basis(pitch), atmo, 0.0, false, h)
				var a: Vector3 = ((r["velocity"] as Vector3) - v) / h + Vector3.UP * g
				var speed: float = (v as Vector3).length()
				var cd: float = FlightPhysicsScript.lift_drag_coeffs(deg_to_rad(float(r["aoa_deg"]))).y
				var drag: float = 0.5 * rho * speed * speed * FlightPhysicsScript.WING_AREA_OVER_MASS * cd + FlightPhysicsScript.BASE_LINEAR_DRAG * speed
				max_err = maxf(max_err, absf(a.dot((v as Vector3) / speed) + drag))
	_check(max_err < 0.001, "portanza perpendicolare a v_air (errore lungo il flusso %.5f)" % max_err)
	# Fallback a velocita' nulla: nessun NaN.
	var r0 := fp.compute_step(Vector3.ZERO, _pitched_basis(30.0), {"density_kg_m3": 1.3, "alt_km": 52.0}, 1.0, false, 0.016)
	var v0: Vector3 = r0["velocity"]
	_check(not (is_nan(v0.x) or is_nan(v0.y) or is_nan(v0.z)), "aria ferma: fallback senza NaN")
	_approx(float(r0["aoa_deg"]), 0.0, 0.0001, "aoa nullo da fermo")
	_check(not bool(r0["is_stalled_aoa"]), "nessuno stallo aerodinamico da fermo")


func _test_physics_realistic_climb() -> void:
	var r := _fly_fixed(52.0, 12.0, 1.0, 15.0)
	var vy := (r["v"] as Vector3).y
	_check(vy >= 1.5 and vy <= 11.0, "salita moderata a 12 gradi (vy=%.2f)" % vy)
	_check(not bool(r["stalled_seen"]) or vy > 0.0, "cabrata dolce senza stallo persistente")
	var r20 := _fly_fixed(52.0, 20.0, 1.0, 30.0)
	_check((r20["v"] as Vector3).y < 12.0, "nessuna salita da razzo a 20 gradi (vy=%.2f)" % (r20["v"] as Vector3).y)


func _test_physics_thrust_retune() -> void:
	var F := FlightPhysicsScript
	_check(F.THRUST_MAX_ACCEL == 4.5 and F.THRUST_DENSITY_REF == 0.45 and F.THRUST_FACTOR_MAX == 1.15, "spinta 4.5 / 0.45 / 1.15")
	_approx(F.THRUST_MAX_ACCEL * F.THRUST_FACTOR_MAX, 5.175, 0.0001, "spinta massima 5.175 m/s^2")
	var m := _model()
	var rho615 := float(m.sample(61.5)["density_kg_m3"])
	var t615 := F.THRUST_MAX_ACCEL * clampf(rho615 / F.THRUST_DENSITY_REF, F.THRUST_FACTOR_MIN, F.THRUST_FACTOR_MAX)
	var old615 := 4.2 * clampf(rho615 / 0.55, F.THRUST_FACTOR_MIN, F.THRUST_FACTOR_MAX)
	_check(t615 / old615 > 1.25, "spinta a 61.5 km +31%% (%.2f vs %.2f)" % [t615, old615])
	var rho66 := float(m.sample(66.0)["density_kg_m3"])
	_check(F.THRUST_MAX_ACCEL * clampf(rho66 / F.THRUST_DENSITY_REF, F.THRUST_FACTOR_MIN, F.THRUST_FACTOR_MAX) < F.VENUS_GRAVITY * 0.5, "a 66 km spinta < g/2")


func _test_physics_steep_climb_stalls() -> void:
	for pitch in [50.0, 60.0]:
		var r := _fly_fixed(52.0, pitch, 1.0, 12.0)
		_check(bool(r["stalled_seen"]), "stallo aerodinamico a %.0f gradi" % pitch)
		_check(float(r["vy_min"]) < 0.0, "a %.0f gradi vy diventa negativa entro 12 s (min %.2f)" % [pitch, r["vy_min"]])
		_check(float(r["airspeed"]) < 30.0, "la cabrata ripida consuma velocita' (%.1f m/s)" % r["airspeed"])


func _test_physics_glide_and_dive() -> void:
	var glide := _fly_fixed(52.0, -4.0, 0.0, 60.0)
	var vy := (glide["v"] as Vector3).y
	_check(vy >= -7.0 and vy <= -1.2, "planata a motore spento (vy=%.2f)" % vy)
	_check(float(glide["airspeed"]) / absf(vy) >= 4.0, "efficienza di planata >= 4 (%.2f)" % (float(glide["airspeed"]) / absf(vy)))
	_check(not bool(glide["stalled_seen"]), "planata senza stallo")
	var dive45 := _fly_fixed(45.0, -60.0, 0.0, 60.0)
	var dive60 := _fly_fixed(60.0, -60.0, 0.0, 60.0)
	_check(float(dive45["airspeed"]) > 30.0, "la picchiata accelera oltre la crociera")
	_check(float(dive60["airspeed"]) - float(dive45["airspeed"]) >= 12.0,
		"velocita' terminale piu' bassa nell'aria densa (45 km %.1f vs 60 km %.1f)" % [dive45["airspeed"], dive60["airspeed"]])


func _test_physics_habitats_reachable() -> void:
	var m := _model()
	for pitch in [10.0, 12.0, 14.0]:
		var fp := FlightPhysicsScript.new()
		fp.turbulence_enabled = false
		var basis := _pitched_basis(pitch)
		var y := m.altitude_km_to_world_y(52.0)
		var v := Vector3(0.0, 0.0, -30.0)
		var dt := 1.0 / 60.0
		var t := 0.0
		var max_vy := -INF
		var vy_top := 0.0
		# Habitat piu' alto dell'arcipelago espanso (62.8 km).
		var top_alt := 0.0
		for h in m.habitats:
			top_alt = maxf(top_alt, float(h["alt_km"]))
		while t < 900.0 and m.world_y_to_altitude_km(y) < top_alt:
			v = fp.compute_step(v, basis, m.sample(m.world_y_to_altitude_km(y)), 1.0, false, dt)["velocity"]
			y += v.y * dt
			t += dt
			max_vy = maxf(max_vy, v.y)
			vy_top = v.y
		_check(top_alt >= 62.8 and m.world_y_to_altitude_km(y) >= top_alt and t < 420.0, "habitat a %.1f km raggiungibile a %.0f gradi in < 7 min (t=%.1f s)" % [top_alt, pitch, t])
		# Salita lunga (scala 3x): piu' tempo per accelerare, resta sotto 14 m/s di mondo.
		_check(max_vy < 14.0, "rateo di salita mai da razzo (max %.2f)" % max_vy)
		_check(vy_top < max_vy - 0.5, "il rateo cala salendo verso l'habitat piu' alto (%.2f vs max %.2f)" % [vy_top, max_vy])


# --- Ecosistema (EcosystemModel, SuitSystems.refuel con profilo) ---------------------

func _ecosystem() -> EcosystemModelScript:
	var eco := EcosystemModelScript.new()
	_check(eco.load_from_file("res://data/venus_atmosphere.json") == OK, "ecosystem caricato dal JSON")
	return eco


func _test_ecosystem_composition() -> void:
	var eco := _ecosystem()
	var W := EcosystemModelScript.KIND_WILD_FLOATER
	var T := EcosystemModelScript.KIND_HARVESTER
	var solo_r: Array = []
	for o in eco.organisms:
		if str(o["kind"]) == W and str(o["group_id"]).is_empty():
			solo_r.append(float(o["radius_m"]))
	_check(solo_r.size() >= 3, "almeno 3 wild floaters singoli (%d)" % solo_r.size())
	_check(solo_r.min() <= 6.0 and solo_r.max() >= 20.0, "singoli da piccoli a molto grandi (%.1f..%.1f)" % [solo_r.min(), solo_r.max()])
	var flocks := 0
	var herds := 0
	for g in eco.groups:
		var radii: Array = []
		for o in eco.organisms:
			if str(o["group_id"]) == str(g["id"]):
				radii.append(float(o["radius_m"]))
		if str(g["kind"]) == W:
			flocks += 1
			_check(radii.size() >= 4 and radii.min() <= 6.0 and radii.max() >= 15.0, "branco %s: >= 4 membri di taglia mista" % g["id"])
		else:
			herds += 1
			_check(radii.size() >= 3 and radii.min() >= 10.0, "mandria %s: >= 3 harvesters grandi" % g["id"])
	_check(flocks >= 2 and herds >= 2, "almeno 2 branchi e 2 mandrie (%d, %d)" % [flocks, herds])
	_check(eco.count_kind(T) >= 6, "harvesters presenti")
	# Nessun organismo vicino ai pad degli habitat, lungo tutta l'orbita di deriva.
	var m := _model()
	var worst := INF
	for o in eco.organisms:
		for h in m.habitats:
			var xz: Vector2 = h["pos_xz"]
			var pad := Vector3(xz.x, m.altitude_km_to_world_y(float(h["alt_km"])), xz.y)
			_check((o["base_center"] as Vector3 + o["member_offset"] as Vector3).distance_to(pad) >= 35.0, "centro di %s lontano da %s" % [o["id"], h["id"]])
			# Piu' giri del corridoio del vento (0..1200 s) con ricircolo di gruppo.
			for i in range(601):
				var p := EcosystemModelScript.compute_wrapped_position(o, float(i) * 2.0)
				worst = minf(worst, p.distance_to(pad) - float(o["radius_m"]))
	_check(worst >= 35.0, "deriva lontana dai pad (margine minimo %.1f m)" % worst)
	# Nessuna collisione tra organismi (anche di gruppi diversi) su 0..1200 s.
	var min_gap := INF
	for i in range(601):
		var t := float(i) * 2.0
		var pos: Array[Vector3] = []
		for o in eco.organisms:
			pos.append(EcosystemModelScript.compute_wrapped_position(o, t))
		for a in range(pos.size()):
			for b in range(a + 1, pos.size()):
				min_gap = minf(min_gap, pos[a].distance_to(pos[b]) - float(eco.organisms[a]["radius_m"]) - float(eco.organisms[b]["radius_m"]))
	_check(min_gap > 2.0, "organismi separati (gap minimo %.1f m)" % min_gap)


## Spazio espanso: dati e varianti (harvester / floater) dell'ecosistema.
func _test_expanded_world_variants() -> void:
	var E := EcosystemModelScript
	for v in ["standard", "bathyscaphe", "siphonophore", "dredge_brig"]:
		_check(E.variant_for(E.KIND_HARVESTER, v) == v, "variante harvester %s valida" % v)
	for v in ["standard", "crowned", "lantern"]:
		_check(E.variant_for(E.KIND_WILD_FLOATER, v) == v, "variante floater %s valida" % v)
	_check(E.variant_for(E.KIND_HARVESTER, "crowned") == "standard" and E.variant_for(E.KIND_WILD_FLOATER, "bathyscaphe") == "standard",
		"variante di un altro tipo -> standard")
	_check(E.variant_for(E.KIND_HARVESTER, "") == "standard" and E.variant_for(E.KIND_WILD_FLOATER, "boh") == "standard", "variante ignota -> standard")
	var bare := E.new()
	bare.load_from_dict({"ecosystem": {"solo_floaters": [{"id": "a", "alt_km": 55.0, "pos_xz": [0.0, 0.0], "radius_m": 10.0, "variant": "lantern"},
		{"id": "b", "alt_km": 55.0, "pos_xz": [500.0, 0.0], "radius_m": 10.0}]}})
	_check(str(bare.organisms[0]["variant"]) == "lantern" and str(bare.organisms[1]["variant"]) == "standard", "variante letta dal singolo (default standard)")
	var eco := _ecosystem()
	var counts := {}
	for o in eco.organisms:
		var key := "%s:%s" % [o["kind"], o["variant"]]
		counts[key] = int(counts.get(key, 0)) + 1
	_check(int(counts.get("harvester:standard", 0)) == 16, "16 harvesters standard (%s)" % counts)
	_check(int(counts.get("harvester:bathyscaphe", 0)) == 6 and int(counts.get("harvester:dredge_brig", 0)) == 6 and int(counts.get("harvester:siphonophore", 0)) == 3,
		"6 batiscafi, 6 brigantini, 3 sifonofori (%s)" % counts)
	_check(int(counts.get("wild_floater:crowned", 0)) > 0 and int(counts.get("wild_floater:lantern", 0)) > 0, "floater crowned e lantern presenti")
	# Gruppi nuovi: famiglie di skyrunner distinte, quote 45.6-47.0 km, mandrie distanziate > 700 m.
	var centers: Array = []
	for id in ["herd_hollis_abyss", "herd_marlowe_trench", "herd_bowden_drift", "herd_dunmore_sulphur", "herd_vance_deepwatch"]:
		var found := false
		for o in eco.organisms:
			if str(o["group_id"]) == id and int(o["member_index"]) == 0:
				found = true
				var c: Vector3 = o["base_center"]
				_check(float(o["alt_km"]) >= 45.6 and float(o["alt_km"]) <= 47.0, "%s tra 45.6 e 47.0 km" % id)
				centers.append(Vector2(c.x, c.z))
		_check(found, "mandria %s presente" % id)
	for i in range(centers.size()):
		for j in range(i + 1, centers.size()):
			_check((centers[i] as Vector2).distance_to(centers[j]) > 700.0, "mandrie nuove distanziate > 700 m")
	# Celle nuove: nessuna sul pad di un habitat (anche con la copia di riserva).
	var m := _model()
	var w := _weather()
	for c: Dictionary in w.cells:
		for h in m.habitats:
			var cxz: Vector2 = c["pos_xz"] as Vector2
			var inside_alt := absf(float(h["alt_km"]) - float(c["alt_km"])) < float(c["height_km"]) * 0.5
			_check(not (inside_alt and cxz.distance_to(h["pos_xz"] as Vector2) < float(c["radius_m"]) + 20.0), "%s non copre %s" % [c["id"], h["id"]])
	# Habitat nuovi: >= 500 m tra loro e da tutti gli altri.
	var new_ids := ["sunmast_spire", "twin_gulls_catamaran", "lodestar_observatory", "marlinspike_needle", "petrel_catamaran",
		"spyglass_observatory", "foremast_tower", "albatross_catamaran"]
	for a in m.habitats:
		if not (str(a["id"]) in new_ids):
			continue
		for b in m.habitats:
			if str(a["id"]) != str(b["id"]):
				_check((a["pos_xz"] as Vector2).distance_to(b["pos_xz"] as Vector2) >= 500.0, "%s a >= 500 m da %s" % [a["id"], b["id"]])
	var styles := {}
	for h in m.habitats:
		styles[str(h["style"])] = int(styles.get(str(h["style"]), 0)) + 1
	_check(int(styles.get("charter_spire", 0)) == 3 and int(styles.get("charter_catamaran", 0)) == 3 and int(styles.get("charter_observatory", 0)) == 2,
		"3 guglie, 3 catamarani, 2 osservatori (%s)" % styles)


## I tre nuovi stili di habitat: collider, approccio al pad libero, elementi rotanti.
func _test_new_habitat_styles() -> void:
	var expect := {"charter_spire": [4, 3], "charter_catamaran": [4, 2], "charter_observatory": [3, 2]}
	for st_name: String in expect:
		var st := HabitatStation.new()
		st.configure({"id": "t_" + st_name, "name": st_name, "style": st_name, "alt_km": 60.0}, 800.0)
		root.add_child(st)
		var hull := st.get_node_or_null("HullBody") as StaticBody3D
		_check(hull != null, "%s: HullBody" % st_name)
		if hull != null:
			_check(hull.get_child_count() == int(expect[st_name][0]), "%s: %d forme di collisione (%d)" % [st_name, int(expect[st_name][0]), hull.get_child_count()])
			_check(_pad_clearance_hits(st, hull) == 0, "%s: approccio al pad libero" % st_name)
			_check(_all_unscaled(st), "%s: forme fisiche non scalate" % st_name)
			# Nessuna forma tocca il cilindro d'approccio (r 10.5, y -0.5..11).
			for box in _local_shape_aabbs(st, hull):
				var clear_r := HabitatStation.PAD_CLEAR_RADIUS
				var above := box.position.y >= HabitatStation.PAD_CLEAR_Y_MAX
				var x_clear := box.end.x < -clear_r or box.position.x > clear_r
				var z_clear := box.end.z < -clear_r or box.position.z > clear_r
				_check(above or x_clear or z_clear, "%s: collider fuori dall'approccio (%s)" % [st_name, box])
		_check(st.get_node_or_null("PadBody") != null and st.get_node_or_null("DockArea") != null, "%s: PadBody e DockArea" % st_name)
		_check((st.get("_spinners") as Array).size() >= int(expect[st_name][1]), "%s: elementi rotanti (%d)" % [st_name, (st.get("_spinners") as Array).size()])
		var beacon_ok := {"charter_spire": Color(0.55, 0.95, 0.85), "charter_catamaran": Color(1.0, 0.82, 0.45), "charter_observatory": Color(0.75, 0.72, 1.0)}
		_check((st.get("beacon_color") as Color).is_equal_approx(beacon_ok[st_name]), "%s: colore del faro" % st_name)
		# Ricchezza pre-bake (baked_*) e pochi draw call post-bake.
		_check(st.baked_metallic_part_count >= 20, "%s: parti metalliche steampunk (%d)" % [st_name, st.baked_metallic_part_count])
		_check(st.baked_part_count >= 60, "%s: geometria ricca (%d parti)" % [st_name, st.baked_part_count])
		var post_bake := st.find_children("*", "MeshInstance3D", true, false).size()
		_check(post_bake <= 25, "%s: <= 25 MeshInstance3D dopo il baking (%d)" % [st_name, post_bake])
		st.free()
	# Catamarano: due scafi gemelli a z = +-17 m.
	var cat := HabitatStation.new()
	cat.configure({"id": "t_cat", "name": "cat", "style": "charter_catamaran", "alt_km": 60.0}, 800.0)
	root.add_child(cat)
	var zs: Array = []
	for cs in cat.get_node("HullBody").get_children():
		if (cs as CollisionShape3D).shape is CapsuleShape3D:
			zs.append(snappedf((cs as CollisionShape3D).position.z, 0.01))
	zs.sort()
	_check(zs == [-17.0, 17.0], "catamarano: due scafi gemelli a z = +-17 (%s)" % [zs])
	cat.free()


## Quattro modelli di harvester: collider sotto la corona a ogni raggio, opachi, con CrownRing e reti.
func _test_harvester_variant_models() -> void:
	var E := EcosystemModelScript
	var F := FloatingOrganismScript
	_check(F.HARVESTER_BATHY_SKIN.is_equal_approx(Color(0.16, 0.27, 0.34)), "pelle del batiscafo blu-petrolio")
	_check(F.HARVESTER_SIPHON_SKIN.is_equal_approx(Color(0.32, 0.36, 0.20)) and F.HARVESTER_SIPHON_SAC.is_equal_approx(Color(0.58, 0.44, 0.22)), "colori del sifonoforo")
	_check(F.HARVESTER_BRIG_SKIN.is_equal_approx(Color(0.20, 0.32, 0.26)), "pelle del brigantino")
	for v in ["standard", "bathyscaphe", "siphonophore", "dredge_brig"]:
		for r: float in [4.0, 11.0, 14.5, 30.0]:
			var o := FloatingOrganism.new()
			o.configure({"id": "t_%s_%d" % [v, int(r)], "kind": "harvester", "radius_m": r, "variant": v, "alt_km": 46.0}, null)
			root.add_child(o)
			var label := "%s r=%.1f" % [v, r]
			_check(str(o.get("variant")) == v, "%s: variante applicata" % label)
			var hull := o.get_node_or_null("HullBody") as StaticBody3D
			_check(hull != null and hull.get_child_count() == F.harvester_hull_shape_count(v), "%s: %d forme di scafo" % [label, F.harvester_hull_shape_count(v)])
			if hull != null:
				var top_max := -INF
				for box in _local_shape_aabbs(o, hull):
					top_max = maxf(top_max, box.end.y)
				_check(top_max <= float(o.get("crown_top_y")) - F.CROWN_BODY_THICKNESS + 0.001, "%s: scafo sotto la corona (%.2f)" % [label, top_max])
				_check(_all_unscaled(o), "%s: forme fisiche non scalate" % label)
			var dome := o.get_node_or_null("Dome") as MeshInstance3D
			_check(dome != null and absf(dome.get_aabb().end.y - float(o.get("crown_top_y"))) < 0.01, "%s: cupola centrata alla corona" % label)
			_check(o.get_node_or_null("CrownRing") != null and o.get_node_or_null("CrownBody") != null and o.get_node_or_null("DockArea") != null, "%s: corona e DockArea" % label)
			_check((o.get("_tentacles") as Array).size() >= 4, "%s: reti in _tentacles" % label)
			var alpha := 0
			for pair in _mesh_materials(o):
				if (pair[1] as BaseMaterial3D).transparency != BaseMaterial3D.TRANSPARENCY_DISABLED:
					alpha += 1
			_check(alpha == 0, "%s: tutte le mesh opache (%d)" % [label, alpha])
			o.free()
	# Variante ignota -> modello standard.
	var odd := FloatingOrganism.new()
	odd.configure({"id": "t_odd", "kind": "harvester", "radius_m": 12.0, "variant": "galeone"}, null)
	root.add_child(odd)
	_check(str(odd.get("variant")) == "standard" and odd.get_node_or_null("Gondola") != null, "variante ignota -> standard")
	odd.free()
	# Geometria di riferimento dei modelli.
	var ch := F.siphonophore_chambers(14.0, 14.0 * 0.58)
	_check(ch.size() == 4 and ch[0].x < ch[1].x and ch[2].x < ch[3].x, "4 camere ordinate lungo X")
	_check(F.bathysphere_center(14.0, 8.12).y < -8.12, "batisfera sotto la gondola/ventre")
	_check(F.brig_outrigger_center(14.0, 8.12, 1.0).z > 0.0 and F.brig_outrigger_center(14.0, 8.12, -1.0).z < 0.0, "outrigger su lati opposti")
	# Eliche del batiscafo animate.
	var bathy := FloatingOrganism.new()
	bathy.configure({"id": "t_bathy", "kind": "harvester", "radius_m": 13.0, "variant": "bathyscaphe"}, null)
	root.add_child(bathy)
	var rotors: Array = bathy.get("_rotors")
	var before := (rotors[0] as Node3D).basis
	bathy.call("_process", 0.1)
	_check(rotors.size() == 2 and not (rotors[0] as Node3D).basis.is_equal_approx(before), "eliche del batiscafo ruotano")
	bathy.free()


## Varianti dei wild floater: dettagli opachi aggiuntivi, nodi attesi dai test preservati.
func _test_floater_variant_models() -> void:
	for v in ["standard", "crowned", "lantern", "boh"]:
		var o := FloatingOrganism.new()
		o.configure({"id": "f_" + v, "kind": "wild_floater", "radius_m": 14.0, "variant": v, "alt_km": 55.0}, null)
		root.add_child(o)
		var want: String = v if v in ["crowned", "lantern"] else "standard"
		_check(str(o.get("variant")) == want, "floater %s: variante %s" % [v, want])
		for n in ["Dome", "BellSkirt", "CoreSac", "CrownMembrane", "CrownBody", "HullBody", "DockArea"]:
			_check(o.get_node_or_null(n) != null, "floater %s: nodo %s" % [v, n])
		var crests := 0
		var csacs := 0
		var rims := 0
		var lobes := 0
		for c in o.get_children():
			var nm := str(c.name)
			crests += 1 if nm.begins_with("GoldCrest_") else 0
			csacs += 1 if nm.begins_with("CrestSac_") else 0
			rims += 1 if nm.begins_with("RimLantern_") else 0
			lobes += 1 if nm.begins_with("MarginLobe_") else 0
		_check(lobes >= 6 and lobes <= 8, "floater %s: corona di 6..8 lobi (%d)" % [v, lobes])
		_check(crests == (8 if want == "crowned" else 0) and csacs == (6 if want == "crowned" else 0), "floater %s: coste d'ottone (%d, %d)" % [v, crests, csacs])
		_check(rims == (12 if want == "lantern" else 0), "floater %s: lanterne sul bordo (%d)" % [v, rims])
		var alpha := 0
		for pair in _mesh_materials(o):
			if (pair[1] as BaseMaterial3D).transparency != BaseMaterial3D.TRANSPARENCY_DISABLED:
				alpha += 1
		_check(alpha == 0, "floater %s: tutte le mesh opache" % v)
		var sacs: Array = o.get("_sacs")
		for sac: Node3D in sacs:
			_check(sac is MeshInstance3D, "floater %s: sacca e' una mesh" % v)
		o.free()


func _test_ecosystem_drift() -> void:
	var eco := _ecosystem()
	var dt := 0.05
	for o in eco.organisms:
		var prev := EcosystemModelScript.compute_position(o, 0.0)
		var max_step := 0.0
		var vel_err := 0.0
		for i in range(1, 1200):
			var t := float(i) * dt
			var p := EcosystemModelScript.compute_position(o, t)
			max_step = maxf(max_step, p.distance_to(prev))
			var fd := (EcosystemModelScript.compute_position(o, t + 0.05) - EcosystemModelScript.compute_position(o, t - 0.05)) / 0.1
			vel_err = maxf(vel_err, fd.distance_to(EcosystemModelScript.compute_velocity(o, t)))
			prev = p
		var vmax := float(o["wind_vx"]) * (1.0 + EcosystemModelScript.WIND_GUST_RATIO) + float(o["drift_speed_ms"]) + 1.0
		_check(max_step <= vmax * dt, "%s: deriva continua (passo max %.3f m)" % [o["id"], max_step])
		var min_vx := INF
		for i in range(0, 1200, 3):
			min_vx = minf(min_vx, EcosystemModelScript.compute_velocity(o, float(i) * 0.5).x)
		_check(min_vx > 0.0, "%s: sempre sottovento +X (vx min %.2f)" % [o["id"], min_vx])
		# Tolleranza: le posizioni (Vector3 a 32 bit) arrivano a ~10 km, la differenza finita su 0.1 s amplifica l'arrotondamento.
		_check(vel_err < 0.03, "%s: velocita' = derivata della posizione (err %.4f)" % [o["id"], vel_err])
		_check(EcosystemModelScript.compute_position(o, 30.0).distance_to(EcosystemModelScript.compute_position(o, 0.0)) > 1.0, "%s: l'organismo si muove" % o["id"])
		for bad in [NAN, INF, -INF]:
			_check(EcosystemModelScript.compute_position(o, bad).is_finite() and EcosystemModelScript.compute_velocity(o, bad).is_finite(), "%s: t non finito gestito" % o["id"])
	# Coesione: la distanza media tra i membri di ogni gruppo resta stabile nel tempo.
	for g in eco.groups:
		var members: Array = []
		for o in eco.organisms:
			if str(o["group_id"]) == str(g["id"]):
				members.append(o)
		var d0 := _mean_pair_distance(members, 0.0)
		var spread := 0.0
		for i in range(121):
			spread = maxf(spread, absf(_mean_pair_distance(members, float(i) * 5.0) - d0))
		_check(spread < 3.0, "gruppo %s coeso anche dopo i ricircoli (scarto max %.2f m su %.1f m)" % [g["id"], spread, d0])
		# Il ricircolo sposta tutto il gruppo insieme.
		for i in range(121):
			var t := float(i) * 5.0
			var shifts := {}
			for o in members:
				shifts[snappedf((EcosystemModelScript.compute_position(o, t) - EcosystemModelScript.compute_wrapped_position(o, t)).x, 0.01)] = true
			if shifts.size() != 1:
				_check(false, "gruppo %s spezzato dal ricircolo a t=%.0f" % [g["id"], t])
				break


func _test_ecosystem_wind_drift() -> void:
	var E := EcosystemModelScript
	_check(E.WIND_DRIFT_SCALE == FlightPhysicsScript.WIND_DRIFT_SCALE, "stessa scala del vento di FlightPhysics")
	_check(E.WIND_COUPLING_FLOATER == 0.9 and E.WIND_COUPLING_HARVESTER == 0.65, "accoppiamenti 0.90 / 0.65")
	_check(E.CORRIDOR_X_MAX - E.CORRIDOR_X_MIN == E.CORRIDOR_SPAN_M and E.CORRIDOR_SPAN_M == 19200.0 and E.CORRIDOR_X_MIN == -9600.0 and E.CORRIDOR_X_MAX == 9600.0, "corridoio -9600..9600 m")
	# Campionamento del vento dagli strati.
	var layers := [{"alt_km": 55.0, "wind_speed_ms": 75.0}, {"alt_km": 50.0, "wind_speed_ms": 65.0}, {"alt_km": 60.0, "wind_speed_ms": 90.0}]
	_approx(E.sample_wind_speed_ms(layers, 52.5), 70.0, 0.0001, "vento interpolato a 52.5 km")
	_approx(E.sample_wind_speed_ms(layers, 30.0), 65.0, 0.0001, "vento clampato sotto")
	_approx(E.sample_wind_speed_ms(layers, 80.0), 90.0, 0.0001, "vento clampato sopra")
	_approx(E.sample_wind_speed_ms([], 52.0), E.DEFAULT_WIND_SPEED_MS, 0.0, "fallback senza strati")
	_approx(E.sample_wind_speed_ms(layers, NAN), E.DEFAULT_WIND_SPEED_MS, 0.0, "fallback con quota NaN")
	_approx(E.sample_wind_speed_ms([42, {"alt_km": "x"}], 52.0), E.DEFAULT_WIND_SPEED_MS, 0.0, "strati malformati")
	_approx(E.wind_drift_vx(E.KIND_WILD_FLOATER, 75.0), 75.0 * 0.12 * 0.9, 0.0001, "deriva floater")
	_approx(E.wind_drift_vx(E.KIND_HARVESTER, 75.0), 75.0 * 0.12 * 0.65, 0.0001, "deriva harvester")
	_check(E.wind_drift_vx(E.KIND_WILD_FLOATER, NAN) > 0.0 and E.wind_drift_vx(E.KIND_HARVESTER, -10.0) == 0.0, "vento non finito o negativo gestito")
	# Ricircolo.
	_approx(E.corridor_wrap_shift(0.0), 0.0, 0.0, "nessuno shift dentro il corridoio")
	_approx(E.corridor_wrap_shift(9599.0), 0.0, 0.0, "ancora dentro a 9599 m")
	_approx(E.corridor_wrap_shift(9601.0), 19200.0, 0.0, "oltre il bordo sottovento: rientra")
	_approx(E.corridor_wrap_shift(-9650.0), -19200.0, 0.0, "oltre il bordo sopravento")
	_approx(E.corridor_wrap_shift(NAN), 0.0, 0.0, "x NaN gestito")
	# Dati reali: vento per quota e tipo.
	var eco := _ecosystem()
	var by_id := {}
	for o in eco.organisms:
		by_id[str(o["id"])] = o
		_check(float(o["wind_vx"]) > 0.0, "%s: deriva positiva" % o["id"])
	var high: Dictionary = by_id.get("floater_lone_high", {})
	var low: Dictionary = by_id.get("flock_deep_sulphur_0", {})
	var herd: Dictionary = by_id.get("herd_midchannel_temperate_0", {})
	var young: Dictionary = by_id.get("floater_young_wanderer", {})
	if high.is_empty() or low.is_empty() or herd.is_empty() or young.is_empty():
		_check(false, "organismi di riferimento presenti")
		return
	_check(float(high["wind_vx"]) > float(low["wind_vx"]) + 1.0, "floater a 57.5 km piu' veloce di quello a 49.2 km (%.2f vs %.2f)" % [high["wind_vx"], low["wind_vx"]])
	_check(float(young["wind_vx"]) > float(herd["wind_vx"]) + 1.5, "floater piu' veloce dell'harvester a quota simile (%.2f vs %.2f)" % [young["wind_vx"], herd["wind_vx"]])
	for o in eco.organisms:
		var vx := float(o["wind_vx"])
		if str(o["kind"]) == E.KIND_HARVESTER:
			_check(vx >= 4.3 and vx <= 5.6, "%s: harvester 4.3-5.5 m/s (%.2f)" % [o["id"], vx])
		else:
			# Fino a ~9.8 m/s per i floater d'alta quota (vento ~90 m/s a 60 km).
			_check(vx >= 6.7 and vx <= 10.0, "%s: floater 6.8-9.8 m/s (%.2f)" % [o["id"], vx])
	# Membri dello stesso gruppo: stessa deriva.
	for g in eco.groups:
		var vxs := {}
		for o in eco.organisms:
			if str(o["group_id"]) == str(g["id"]):
				vxs[float(o["wind_vx"])] = true
		_check(vxs.size() == 1, "gruppo %s: deriva condivisa" % g["id"])
	# Spec senza wind_vx: calcolata da kind e wind_speed_ms.
	var bare := {"kind": E.KIND_HARVESTER, "wind_speed_ms": 70.0, "drift_radius_m": 50.0, "drift_speed_ms": 2.0}
	_approx(E.compute_velocity(bare, 0.0).x, E.wind_drift_vx(E.KIND_HARVESTER, 70.0) + 2.0 / 50.0 * minf(12.5, E.wind_drift_vx(E.KIND_HARVESTER, 70.0) * 0.14 / (2.0 / 50.0)), 0.0001, "deriva da kind e vento")


func _test_organism_trail_and_dock_speed() -> void:
	var F := FloatingOrganismScript
	var tr := F.wind_trail_angles(Vector2(8.0, 0.0))
	_check(tr.y < -0.25, "deriva +X: tentacoli indietro (rot_z %.3f)" % tr.y)
	_approx(tr.x, 0.0, 0.0001, "nessuna inclinazione laterale senza deriva su Z")
	_check(F.wind_trail_angles(Vector2(0.0, 6.0)).x > 0.2, "deriva +Z: inclinazione su X")
	var big := F.wind_trail_angles(Vector2(500.0, -500.0))
	_approx(big.y, -F.TENTACLE_TRAIL_MAX, 0.0001, "inclinazione clampata (Z)")
	_approx(big.x, -F.TENTACLE_TRAIL_MAX, 0.0001, "inclinazione clampata (X)")
	for bad: float in [NAN, INF, -INF]:
		var b := F.wind_trail_angles(Vector2(bad, bad))
		_check(b.is_finite() and b == Vector2.ZERO, "deriva non finita gestita")
	# Velocita' relativa d'attracco.
	var P := PlayerControllerScript
	var org: Node3D = F.new()
	var eco := _ecosystem()
	org.call("configure", eco.organisms[0])
	var drift: Vector3 = org.call("get_drift_velocity")
	var pilot_v := drift + Vector3(12.0, 0.0, 0.0)
	_approx(P.relative_approach_speed(pilot_v, org), 12.0, 0.0001, "velocita' relativa al floater in deriva")
	_check(pilot_v.length() > 12.0, "la velocita' assoluta e' maggiore")
	var habitat := Node3D.new()
	_approx(P.relative_approach_speed(Vector3(20.0, 0.0, 0.0), habitat), 20.0, 0.0001, "habitat statico: velocita' assoluta")
	_approx(P.relative_approach_speed(Vector3(3.0, 4.0, 0.0), null), 5.0, 0.0001, "senza stazione")
	_check(is_finite(P.relative_approach_speed(Vector3(NAN, 0.0, 0.0), org)), "velocita' pilota NaN gestita")
	# Ricircolo congelato con il pilota posato.
	org.call("set_pilot_docked", true)
	_check(bool(org.get("has_docked_pilot")), "set_pilot_docked(true)")
	org.free()
	habitat.free()


func _mean_pair_distance(members: Array, t: float) -> float:
	var total := 0.0
	var n := 0
	for i in range(members.size()):
		for j in range(i + 1, members.size()):
			total += EcosystemModelScript.compute_wrapped_position(members[i], t).distance_to(EcosystemModelScript.compute_wrapped_position(members[j], t))
			n += 1
	return total / float(maxi(n, 1))


func _test_ecosystem_profiles() -> void:
	var E := EcosystemModelScript
	_approx(E.crown_top_y(E.KIND_WILD_FLOATER, 10.0), 10.0 * E.DOME_HEIGHT_RATIO, 0.0001, "corona wild floater")
	_approx(E.crown_top_y(E.KIND_HARVESTER, 10.0), 10.0 * E.HARVESTER_DOME_RATIO, 0.0001, "corona harvester")
	_approx(E.crown_top_y(E.KIND_WILD_FLOATER, NAN), E.MIN_RADIUS_M * E.DOME_HEIGHT_RATIO, 0.0001, "raggio NaN clampato")
	var wf := E.refuel_profile_for_kind(E.KIND_WILD_FLOATER)
	_check(wf == {"energy": 0.0, "oxygen": 0.6, "balloon_gas": 0.45, "cooling": 0.5, "acid_repair": 0.0, "wing_repair": 0.0}, "profilo wild floater")
	var tr := E.refuel_profile_for_kind(E.KIND_HARVESTER)
	_check(tr == {"energy": 0.65, "oxygen": 0.85, "balloon_gas": 0.85, "cooling": 0.8, "acid_repair": 0.6, "wing_repair": 0.0}, "profilo harvester")
	_check(E.refuel_profile_for_kind("habitat") == {"energy": 1.0, "oxygen": 1.0, "balloon_gas": 1.0, "cooling": 1.0, "acid_repair": 1.0, "wing_repair": 1.0}, "profilo habitat")
	wf["energy"] = 9.0
	_check(float(E.refuel_profile_for_kind(E.KIND_WILD_FLOATER)["energy"]) == 0.0, "profili restituiti come copie")
	# Dati mancanti o malformati: ecosistema di riserva, nessun crash.
	var eco := E.new()
	eco.load_from_dict({})
	_check(eco.count_kind(E.KIND_WILD_FLOATER) >= 2 and eco.count_kind(E.KIND_HARVESTER) >= 3, "ecosistema di riserva senza dati")
	eco.load_from_dict({"ecosystem": {"solo_floaters": [42, {"id": "x", "alt_km": "alto", "pos_xz": [NAN, 1.0], "radius_m": 999.0}],
		"floater_flocks": [{"id": "vuoto", "members": []}], "harvester_groups": "no"}})
	_check(eco.organisms.size() == 1, "voci malformate scartate (%d)" % eco.organisms.size())
	if eco.organisms.size() == 1:
		var o: Dictionary = eco.organisms[0]
		_check(float(o["radius_m"]) == E.MAX_RADIUS_M and (o["base_center"] as Vector3).is_finite(), "valori clampati e finiti")
	_check(E.new().load_from_file("res://data/" + "non_esiste.json") == ERR_FILE_NOT_FOUND, "file mancante segnalato")


func _test_suit_refuel_profiles() -> void:
	var base := SuitSystemsScript.new()
	var same := SuitSystemsScript.new()
	for s in [base, same]:
		s.energy = 20.0
		s.oxygen = 30.0
		s.balloon_gas = 10.0
		s.suit_heat = 60.0
		s.acid_wear = 50.0
	base.refuel(0.5)
	same.refuel(0.5, 1.0, {})
	_check(base.energy == same.energy and base.oxygen == same.oxygen and base.balloon_gas == same.balloon_gas
		and base.suit_heat == same.suit_heat and base.acid_wear == same.acid_wear, "profilo vuoto = baseline")
	var wf := SuitSystemsScript.new()
	wf.energy = 20.0
	wf.oxygen = 30.0
	wf.balloon_gas = 10.0
	wf.suit_heat = 60.0
	wf.acid_wear = 50.0
	wf.refuel(0.5, 1.0, EcosystemModelScript.refuel_profile_for_kind(EcosystemModelScript.KIND_WILD_FLOATER))
	_approx(wf.energy, 20.0, 0.0001, "wild floater: nessuna ricarica energia")
	_approx(wf.acid_wear, 50.0, 0.0001, "wild floater: nessuna riparazione acido")
	_approx(wf.oxygen - 30.0, (base.oxygen - 30.0) * 0.6, 0.0001, "wild floater: O2 al 60%")
	_approx(wf.balloon_gas - 10.0, (base.balloon_gas - 10.0) * 0.45, 0.0001, "wild floater: gas al 45%")
	_approx(60.0 - wf.suit_heat, (60.0 - base.suit_heat) * 0.5, 0.0001, "wild floater: raffreddamento al 50%")
	var odd := SuitSystemsScript.new()
	odd.energy = 20.0
	odd.oxygen = 30.0
	odd.refuel(0.5, 1.0, {"energy": NAN, "oxygen": -3.0, "balloon_gas": "tanto"})
	_check(odd.energy == 20.0 and odd.oxygen == 30.0, "valori di profilo non validi -> nessun rifornimento")


# --- Fase 1: effetti, visore, strumenti, menu pausa ------------------------------------

func _test_flight_effects_unit() -> void:
	var F := FlightEffectsScript
	_approx(F.compute_trail_intensity(70.0, 1.0, 1.0, false), 0.0, 0.0001, "nessuna scia da attraccato")
	_approx(F.compute_trail_intensity(20.0, 0.0, 1.0, true), 0.0, 0.0001, "nessuna scia a bassa velocita' in volo dritto")
	var slow := F.compute_trail_intensity(30.0, 0.0, 1.0, true)
	var fast := F.compute_trail_intensity(45.0, 0.0, 1.0, true)
	var turn := F.compute_trail_intensity(45.0, 0.8, 1.0, true)
	_check(slow > 0.0 and fast > slow and turn > fast, "la scia cresce con velocita' e virata (%.2f %.2f %.2f)" % [slow, fast, turn])
	_check(F.compute_trail_intensity(30.0, 0.0, 0.3, true) < slow, "aria rarefatta: scia piu' debole")
	_approx(F.compute_trail_intensity(500.0, 5.0, 5.0, true), 1.0, 0.0001, "scia limitata a 1")
	for bad in [NAN, INF, -INF]:
		_approx(F.compute_trail_intensity(bad, 0.5, 1.0, true), 0.0, 0.0001, "velocita' non finita")
		_approx(F.compute_trail_intensity(40.0, bad, 1.0, true), 0.0, 0.0001, "virata non finita")
		_approx(F.compute_trail_intensity(40.0, 0.5, bad, true), 0.0, 0.0001, "densita' non finita")
	var fx := F.new()
	_check(fx.wing_trail_left.top_level and fx.wing_trail_right.top_level, "scie in spazio mondo (top_level)")
	_check(fx.wing_trail_left.mesh is ImmediateMesh and fx.decon_steam is CPUParticles3D, "nodi degli effetti")
	_check(fx.find_child("EnginePlume", true, false) == null, "niente particelle del motore: la scia e' il cono del modello")
	_check(fx.wing_trail_left.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF, "scie senza ombre")
	fx.update_effects(0.016, {"state": 1, "thrust": 0.8, "airspeed": 40.0})
	_check(fx.plume_active, "scia motore in volo con spinta")
	fx.update_effects(0.016, {"state": 1, "thrust": 0.02, "airspeed": 40.0})
	_check(not fx.plume_active, "nessuna scia motore senza spinta")
	fx.update_effects(0.016, {"state": 0, "thrust": 1.0, "decon_active": true})
	_check(not fx.plume_active and fx.decon_active, "attraccato: vapore di decontaminazione, motore spento")
	fx.update_effects(0.016, {"state": 0, "decon_active": false})
	_check(not fx.decon_active, "nessun vapore senza decontaminazione")
	fx.update_effects(NAN, {"state": 1, "airspeed": NAN, "thrust": INF, "roll_deg": NAN})
	_check(is_finite(fx.last_trail_intensity), "telemetria non finita gestita")
	fx.free()


func _test_visor_state() -> void:
	var V := VisorOverlayScript
	var calm := V.compute_visor_state({"state": 1, "suit_heat": 10.0, "oxygen": 90.0, "atmo": {"acid_intensity": 0.2}, "flash_intensity": 0.0}, 1.0)
	for key in ["heat_intensity", "hypoxia_intensity", "flash_intensity"]:
		_approx(float(calm[key]), 0.0, 0.0001, "condizioni normali: %s nullo" % key)
	_approx(float(V.compute_visor_state({"suit_heat": 50.0}, 0.0)["heat_intensity"]), 0.0, 0.0001, "calore 50%: nessuna vignetta")
	var h70 := float(V.compute_visor_state({"suit_heat": 70.0}, 0.0)["heat_intensity"])
	var h95 := float(V.compute_visor_state({"suit_heat": 95.0}, 0.0)["heat_intensity"])
	_check(h70 > 0.0 and h95 > h70 and h95 <= 1.0, "vignetta termica crescente (%.2f %.2f)" % [h70, h95])
	var acid_fly := V.compute_visor_state({"state": 1, "atmo": {"acid_intensity": 0.95}}, 0.0)
	_check(not acid_fly.has("acid_intensity"), "niente gocce di acido sul visore")
	for key in acid_fly.keys():
		_approx(float(acid_fly[key]), 0.0, 0.0001, "acido forte: %s nullo" % key)
	_approx(float(V.compute_visor_state({"state": 1, "oxygen": 10.0}, 0.0)["hypoxia_intensity"]), 0.5, 0.0001, "ipossia a O2 10%")
	_approx(float(V.compute_visor_state({"state": 0, "oxygen": 10.0}, 0.0)["hypoxia_intensity"]), 0.0, 0.0001, "niente ipossia da attraccato")
	_approx(float(V.compute_visor_state({"state": 1, "oxygen": 20.0}, 0.0)["hypoxia_intensity"]), 0.0, 0.0001, "O2 20%: niente ipossia")
	_approx(float(V.compute_visor_state({"flash_intensity": 0.6}, 0.0)["flash_intensity"]), 0.6, 0.0001, "lampo proporzionale")
	_approx(float(V.compute_visor_state({"flash_intensity": 7.0}, 0.0)["flash_intensity"]), 1.0, 0.0001, "lampo limitato a 1")
	var weird := V.compute_visor_state({"state": NAN, "suit_heat": INF, "oxygen": NAN, "atmo": "x", "flash_intensity": NAN}, NAN)
	for key in weird.keys():
		var v := float(weird[key])
		_check(not is_nan(v) and v >= 0.0 and v <= 1.0, "input anomali: %s in [0, 1]" % key)
	var overlay := V.new()
	overlay._ready()
	_check(overlay.overlay_rect != null and overlay.shader_material != null and overlay.shader_material.shader != null, "ColorRect con visor_effects.gdshader")
	_check(overlay.mouse_filter == Control.MOUSE_FILTER_IGNORE and overlay.overlay_rect.mouse_filter == Control.MOUSE_FILTER_IGNORE, "visore trasparente al mouse")
	overlay.update_from_telemetry({"state": 1, "suit_heat": 90.0}, 0.1)
	_check(overlay.overlay_rect.visible and float(overlay.shader_material.get_shader_parameter("heat_intensity")) > 0.0, "parametri inviati allo shader")
	overlay.update_from_telemetry({"state": 1}, 0.1)
	_check(not overlay.overlay_rect.visible, "visore nitido senza effetti")
	overlay.free()


func _test_flight_instruments_unit() -> void:
	var I := FlightInstrumentsScript
	_approx(I.normalized_vario(PlayerControllerScript.vertical_speed_ms(3.0)), 0.5, 0.0001, "variometro: planata tipica (3 m/s di mondo) a meta' scala")
	_approx(I.normalized_vario(-1000.0), -1.0, 0.0001, "variometro limitato in discesa")
	_approx(I.normalized_vario(1000.0), 1.0, 0.0001, "variometro limitato in salita")
	# Variometro in m/s di quota reale: coerente con l'altimetro (scala verticale compressa).
	var PC := PlayerControllerScript
	_approx(PC.vertical_speed_ms(1.0), 3.0, 0.0001, "1 m/s di mondo = 3 m/s di quota")
	_approx(PC.vertical_speed_ms(-2.0), -6.0, 0.0001, "discesa convertita")
	var atmo_v := AtmosphereModelScript.new()
	var dkm := atmo_v.world_y_to_altitude_km(500.0 + 3.0) - atmo_v.world_y_to_altitude_km(500.0)
	_approx(PC.vertical_speed_ms(3.0), dkm * 1000.0, 0.0001, "vario uguale alla variazione dell'altimetro in 1 s")
	_approx(I.normalized_vario(NAN), 0.0, 0.0001, "variometro NaN")
	_approx(I.normalized_vario(INF), 0.0, 0.0001, "variometro INF")
	_check(I.is_in_optimal_climb(8.0, 0.0) and I.is_in_optimal_climb(15.0, 23.9), "fascia ottimale +8..+15")
	_check(not I.is_in_optimal_climb(7.9, 0.0) and not I.is_in_optimal_climb(15.1, 0.0), "fuori fascia")
	_check(not I.is_in_optimal_climb(12.0, 24.0) and not I.is_in_optimal_climb(12.0, -25.0), "stallo AoA escluso")
	_check(not I.is_in_optimal_climb(NAN, 0.0), "NaN escluso")
	var inst := I.new()
	inst.update_from_telemetry({"state": 1, "pitch_deg": 11.0, "roll_deg": -20.0, "vertical_speed": 6.0, "aoa_deg": 21.0, "is_stalled_aoa": true})
	_check(inst.pitch_deg == 11.0 and inst.roll_deg == -20.0 and inst.vertical_speed == 6.0 and inst.aoa_deg == 21.0 and inst.is_stalled_aoa and inst.is_flying, "telemetria nello strumento")
	_check(inst.is_aoa_alarm(), "barra AoA in allarme in stallo")
	inst.update_from_telemetry({"state": 0, "pitch_deg": NAN, "aoa_deg": INF})
	_check(inst.pitch_deg == 0.0 and inst.aoa_deg == 0.0 and not inst.is_flying and not inst.is_aoa_alarm(), "valori non finiti azzerati")
	# Orizzonte: semipiano "profondita'" ritagliato nel cerchio.
	var c := Vector2(70.0, 80.0)
	var half := I.clip_circle_halfplane(c, 58.0, Vector2(0.0, 1.0), 0.0)
	_check(half.size() >= 3, "poligono dell'orizzonte valido")
	var ok := true
	for p in half:
		ok = ok and p.y >= c.y - 0.01 and p.distance_to(c) <= 58.01
	_check(ok, "profondita' solo sotto l'orizzonte e dentro il quadrante")
	_check(I.clip_circle_halfplane(c, 58.0, Vector2(0.0, 1.0), 80.0).is_empty(), "muso molto alto: nessuna profondita' visibile")
	_check(inst.custom_minimum_size == Vector2.ZERO or I.INSTRUMENT_SIZE == Vector2(200.0, 160.0), "dimensione 200x160")
	inst.free()


func _test_pause_menu_unit() -> void:
	var audio: Node = ProceduralAudioScript.new()
	audio.call("set_master_volume", 0.7)
	_approx(float(audio.get("master_volume")), 0.7, 0.0001, "set_master_volume")
	audio.call("set_master_volume", 3.0)
	_approx(float(audio.get("master_volume")), 1.0, 0.0001, "volume limitato a 1")
	audio.call("set_master_volume", -1.0)
	_approx(float(audio.get("master_volume")), 0.0, 0.0001, "volume limitato a 0")
	audio.call("set_master_volume", 0.4)
	audio.call("set_master_volume", NAN)
	_approx(float(audio.get("master_volume")), 0.4, 0.0001, "volume NaN ignorato")
	audio.call("set_muted", true)
	_check(not bool(audio.get("enabled")), "set_muted(true) spegne l'audio")
	audio.call("set_muted", false)
	_check(bool(audio.get("enabled")), "set_muted(false) riaccende l'audio")

	var menu := PauseMenuScript.new()
	_check(menu.process_mode == Node.PROCESS_MODE_ALWAYS and not menu.visible and menu.mouse_filter == Control.MOUSE_FILTER_IGNORE, "menu chiuso e attivo in pausa")
	menu.setup_audio(audio)
	_approx(menu.volume_slider.value, 0.4, 0.0001, "slider allineato al volume")
	_check(menu.volume_slider.min_value == 0.0 and menu.volume_slider.max_value == 1.0 and menu.volume_slider.step == 0.05, "slider 0..1 passo 0.05")
	menu.volume_slider.value_changed.emit(0.65)
	_approx(float(audio.get("master_volume")), 0.65, 0.0001, "slider -> master_volume")
	menu.mute_button.pressed.emit()
	_check(not bool(audio.get("enabled")) and menu.mute_button.text == "Audio: MUTED", "pulsante muto")
	menu.mute_button.pressed.emit()
	_check(bool(audio.get("enabled")) and menu.mute_button.text == "Audio: ON", "pulsante audio attivo")
	# Statistiche.
	menu.record_telemetry({"state": 0, "alt_km": 52.0, "position": Vector3(0, 480, 0)}, 0.1)
	menu.record_telemetry({"state": 1, "alt_km": 52.5, "position": Vector3(0, 480, 0)}, 0.5)
	menu.record_telemetry({"state": 1, "alt_km": 53.0, "position": Vector3(0, 480, -30)}, 0.5)
	menu.record_telemetry({"state": 1, "alt_km": 51.0, "position": Vector3(40, 480, -30)}, 0.5)
	menu.record_telemetry({"state": 1, "alt_km": 51.0, "position": Vector3(4000, 480, -30)}, 0.5)
	menu.record_telemetry({"state": 1, "alt_km": NAN, "position": Vector3(NAN, 0, 0)}, NAN)
	_approx(float(menu.stats["min_alt_km"]), 51.0, 0.0001, "quota minima")
	_approx(float(menu.stats["max_alt_km"]), 53.0, 0.0001, "quota massima")
	_approx(float(menu.stats["distance_flown_m"]), 70.0, 0.001, "distanza volata (salto di respawn escluso)")
	_approx(float(menu.stats["flight_time_s"]), 2.0, 0.0001, "tempo di volo solo in volo")
	for kind in ["habitat", "harvester", "wild_floater", "wild_floater"]:
		menu.record_landing(kind)
	_check(int(menu.stats["landings_total"]) == 4 and int(menu.stats["landings_habitat"]) == 1
		and int(menu.stats["landings_harvester"]) == 1 and int(menu.stats["landings_floater"]) == 2, "atterraggi per tipo")
	var text := menu.format_stats()
	_check(text.contains("51.00 - 53.00 km") and text.contains("0.07 km") and text.contains("00:02") and text.contains("floater 2"), "riepilogo statistiche (%s)" % text)
	menu.set_paused(true)
	_check(menu.visible and menu.is_paused_menu and menu.mouse_filter == Control.MOUSE_FILTER_STOP and menu.stats_label.text == text, "menu aperto fuori dall'albero")
	_check(not menu.toggle_paused() and not menu.visible, "toggle chiude il menu")
	menu.reset_stats()
	_check(is_inf(float(menu.stats["min_alt_km"])) and int(menu.stats["landings_total"]) == 0 and menu.format_stats().contains("--"), "reset delle statistiche")
	menu.free()
	audio.free()


# --- Integrazione scena ----------------------------------------------------------

func _test_scene_smoke() -> void:
	var habitats := _scene.get_node_or_null("Habitats")
	_check(habitats != null and habitats.get_child_count() == 20, "20 habitat istanziati in scena")
	if habitats != null:
		var styles: Array = []
		for child in habitats.get_children():
			styles.append(child.get("style"))
		_check("bio_harvester" in styles and "charter_aerostat" in styles and "frontier_aerostat" in styles,
			"stili distinti aerostato/bio-harvester")
	var player := _scene.get_node_or_null("Player")
	_check(player != null, "Player presente")
	if player != null:
		_check(int(player.get("state")) == 0, "pilota DOCKED allo spawn")
		var alt: float = player.call("get_altitude_km")
		_check(absf(alt - 52.0) < 0.2, "spawn a ~52 km su Windward Rest (alt=%.2f)" % alt)
		var station: Node = player.get("current_station")
		_check(station != null and str(station.get("display_name")) == "Windward Rest", "attraccato a Windward Rest")
		player.call("launch")
		_check(int(player.get("state")) == 1, "launch() -> FLYING")
		player.call("_die", SuitSystemsScript.Status.OVERHEAT)
		_check(int(player.get("state")) == 2 and str(player.get("death_cause")) == "OVERHEAT", "morte per OVERHEAT")
		player.call("respawn")
		_check(int(player.get("state")) == 0, "respawn -> DOCKED sull'ultimo habitat")
		var suit: Variant = player.get("suit")
		_check(suit != null and float(suit.energy) == 100.0 and float(suit.oxygen) == 100.0, "risorse al 100% dopo respawn")
	var cam := _scene.get_node_or_null("ChaseCamera")
	_check(cam is Camera3D, "ChaseCamera presente")
	var visuals := _scene.get_node_or_null("AtmosphereVisuals")
	_check(visuals != null and (visuals.get("cloud_layers") as Array).size() >= 3, "strati nuvolosi creati")


# --- Regressioni REVIEW iterazione 1 ----------------------------------------------

func _rect_inside(rect: Rect2, bounds: Rect2) -> bool:
	return rect.size.x > 0.0 and rect.size.y > 0.0 \
		and rect.position.x >= bounds.position.x - 0.5 and rect.position.y >= bounds.position.y - 0.5 \
		and rect.end.x <= bounds.end.x + 0.5 and rect.end.y <= bounds.end.y + 0.5


func _test_hud_layout() -> void:
	var hud := _scene.get_node_or_null("HUD")
	_check(hud != null, "HUD presente")
	if hud == null:
		return
	var root_ctrl := hud.get_node_or_null("HudRoot") as Control
	_check(root_ctrl != null, "HudRoot presente")
	if root_ctrl == null:
		return
	var bounds := root_ctrl.get_viewport_rect()
	_check(bounds.size.x > 0.0 and bounds.size.y > 0.0, "viewport con dimensioni valide")
	var names := ["InstrumentPanel", "CompassLabel", "AlarmLabel", "MessageLabel", "HintLabel"]
	for n in names:
		var c := root_ctrl.get_node_or_null(n) as Control
		_check(c != null, "%s presente" % n)
		if c != null:
			var r := c.get_global_rect()
			_check(_rect_inside(r, bounds), "%s dentro il viewport (rect=%s, viewport=%s)" % [n, r, bounds])
	var panel := root_ctrl.get_node_or_null("InstrumentPanel") as Control
	if panel != null:
		_check(panel.get_global_rect().position.x > bounds.size.x * 0.5, "pannello ancorato a destra")
		_check(panel.anchor_top == 0.0 and panel.anchor_bottom == 1.0 and panel.anchor_left == 1.0, "pannello a tutta altezza")
		var dash := panel.get_node_or_null("DashboardView/CockpitDashboard") as Control
		_check(dash != null and panel.get_node_or_null("RadarMinimap") != null, "cruscotto e radar dentro il pannello")
		_check(hud.get("cockpit_dashboard") == dash, "alias cockpit_dashboard sul cruscotto del pannello")
	for gone in ["TelemetryPanel", "BarsPanel", "FlightInstruments"]:
		_check(root_ctrl.get_node_or_null(gone) == null, "%s rimosso (sostituito dal cruscotto)" % gone)
	var game_over := root_ctrl.get_node_or_null("GameOver") as Control
	if game_over != null:
		_check(game_over.get_global_rect().size.is_equal_approx(bounds.size), "GameOver a schermo intero")


func _test_hud_aoa_and_stall_alarm() -> void:
	var hud := _scene.get_node_or_null("HUD")
	_check(hud != null, "HUD presente")
	if hud == null:
		return
	var base := {"state": 1, "atmo": {"zone_name": "TEMPERATE"}, "aoa_deg": 23.4, "is_stalled_aoa": true, "stalled": false}
	var dash: Control = hud.get("cockpit_dashboard")
	dash.call("update_from_telemetry", base)
	_approx(float(dash.get("aoa_deg")), 23.4, 0.0001, "angolo d'attacco sul cruscotto")
	_check(bool(dash.get("is_stalled_aoa")), "stallo AoA sul cruscotto")
	hud.call("_update_alarms", base)
	var alarm: Label = hud.get("_alarm_label")
	_check(alarm.text.contains("AERODYNAMIC STALL - lower the nose"), "allarme stallo aerodinamico")
	var rare := base.duplicate()
	rare["stalled"] = true
	hud.call("_update_alarms", rare)
	_check(not alarm.text.contains("AERODYNAMIC STALL") and alarm.text.contains("RAREFACTION STALL"), "in rarefazione solo l'allarme di rarefazione")
	var docked := base.duplicate()
	docked["state"] = 0
	hud.call("_update_alarms", docked)
	_check(not alarm.text.contains("AERODYNAMIC STALL"), "nessun allarme di stallo da attraccato")
	var calm := base.duplicate()
	calm["is_stalled_aoa"] = false
	hud.call("_update_alarms", calm)
	_check(not alarm.text.contains("AERODYNAMIC STALL"), "nessun allarme senza stallo")
	dash.call("update_from_telemetry", {"state": 1, "atmo": {}})


## L'avviso ACID RAIN compare solo dove cadono davvero le gocce (stessa regola delle particelle).
func _test_hud_acid_rain_alarm() -> void:
	var hud := _scene.get_node_or_null("HUD")
	var visuals := _scene.get_node_or_null("AtmosphereVisuals")
	_check(hud != null and visuals != null, "HUD e AtmosphereVisuals presenti")
	if hud == null or visuals == null:
		return
	var V := AtmosphereVisualsScript
	var model := _model()
	var alarm: Label = hud.get("_alarm_label")
	var rain := visuals.get("acid_rain") as CPUParticles3D
	var mismatches := 0
	var rain_seen := 0
	var dry_seen := 0
	var alt := 38.0
	while alt <= 66.0:
		var atmo := model.sample(alt)
		visuals.call("update_for_altitude", alt, atmo, Vector3.ZERO)
		hud.call("_update_alarms", {"state": 1, "alt_km": alt, "atmo": atmo})
		var shown := alarm.text.contains("ACID RAIN")
		if shown != rain.emitting:
			mismatches += 1
		if rain.emitting:
			rain_seen += 1
		else:
			dry_seen += 1
		alt += 0.25
	_check(mismatches == 0, "avviso ACID RAIN = pioggia visibile a ogni quota (%d differenze)" % mismatches)
	_check(rain_seen > 10 and dry_seen > 10, "esistono quote con e senza pioggia")
	var a42 := model.sample(42.5)
	_check(float(a42["acid_intensity"]) > 0.5, "a 42.5 km l'acido supera 0.5")
	hud.call("_update_alarms", {"state": 1, "alt_km": 42.5, "atmo": a42})
	_check(not alarm.text.contains("ACID RAIN"), "42.5 km: niente pioggia, niente avviso")
	hud.call("_update_alarms", {"state": 1, "alt_km": 53.5, "atmo": model.sample(53.5)})
	_check(not alarm.text.contains("ACID RAIN"), "cuore della fascia di quiete: niente avviso")
	hud.call("_update_alarms", {"state": 1, "alt_km": 47.0, "atmo": model.sample(47.0)})
	_check(alarm.text.contains("ACID RAIN"), "47 km: avviso")
	hud.call("_update_alarms", {"state": 0, "alt_km": 47.0, "atmo": model.sample(47.0)})
	_check(not alarm.text.contains("ACID RAIN"), "attraccato: niente avviso")
	_check(not V.acid_rain_active(NAN, 47.0) and not V.acid_rain_active(0.9, NAN) and not V.acid_rain_active(0.9, INF), "NaN/INF: niente pioggia")
	visuals.call("update_for_altitude", 50.0, model.sample(50.0), Vector3.ZERO)

func _test_hud_marker_clamp() -> void:
	var half := HudControllerScript.MARKER_SIZE * 0.5
	for vp in [Vector2(1600.0, 900.0), Vector2(1280.0, 720.0), Vector2(200.0, 60.0)]:
		var bounds := Rect2(Vector2.ZERO, vp)
		for p in [Vector2(-500.0, -500.0), Vector2(0.0, 0.0), Vector2(vp.x, vp.y), Vector2(vp.x + 900.0, vp.y * 0.5), Vector2(vp.x * 0.5, vp.y * 0.5)]:
			var c := HudControllerScript.clamp_marker_center(p, vp, 10.0)
			var r := Rect2(c - half, HudControllerScript.MARKER_SIZE)
			if vp.x >= HudControllerScript.MARKER_SIZE.x + 20.0:
				_check(_rect_inside(r, bounds), "marker %s intero nel viewport %s (rect=%s)" % [p, vp, r])
			_check(not (is_nan(c.x) or is_nan(c.y)), "marker senza NaN (viewport %s)" % vp)
	# I marker reali della scena restano interi nel viewport.
	var hud := _scene.get_node_or_null("HUD")
	var root_ctrl := hud.get_node_or_null("HudRoot") as Control if hud != null else null
	if root_ctrl != null:
		hud.call("_update_markers")
		var bounds := root_ctrl.get_viewport_rect()
		for child in root_ctrl.get_children():
			if child is Label and (child as Label).visible and str((child as Label).text).contains(" km "):
				_check(_rect_inside((child as Control).get_global_rect(), bounds), "marker habitat intero: %s" % (child as Label).text.split("\n")[0])


func _test_camera_vertical() -> void:
	for pitch_deg in [90.0, -90.0, 89.9]:
		var target := Node3D.new()
		root.add_child(target)
		target.global_position = Vector3(0.0, 500.0, 0.0)
		target.rotate_object_local(Vector3.UP, 0.7)
		var cam: Camera3D = ChaseCameraScript.new()
		cam.current = false
		root.add_child(cam)
		cam.call("set_target", target)
		target.rotate_object_local(Vector3.RIGHT, deg_to_rad(pitch_deg))
		var flat_before: Vector3 = cam.get("_flat_heading")
		for i in range(240):
			cam.call("_process", 1.0 / 60.0)
			var h: Vector3 = cam.call("get_heading")
			if absf(h.dot(Vector3.UP)) > 0.6 or is_nan(h.x):
				_check(false, "heading converge verso UP/DOWN (pitch %.1f, frame %d, h=%s)" % [pitch_deg, i, h])
				break
		var h_end: Vector3 = cam.call("get_heading")
		_check(absf(h_end.dot(Vector3.UP)) < 0.6, "heading stabile dopo 240 frame (pitch %.1f)" % pitch_deg)
		var flat_after: Vector3 = cam.get("_flat_heading")
		if absf(pitch_deg) >= 89.99:
			_check(flat_after.is_equal_approx(flat_before), "_flat_heading conservato in verticale")
		var b := cam.global_transform.basis
		_check(not (is_nan(b.x.x) or is_nan(b.y.y) or is_nan(b.z.z)), "basis camera senza NaN")
		_check(b.orthonormalized().is_equal_approx(b), "basis camera ortonormale")
		cam.queue_free()
		target.queue_free()
	# Guardia di collinearita'.
	var fallback := Basis(Vector3.RIGHT, 0.3)
	_check(ChaseCameraScript.safe_looking_basis(Vector3.UP * 5.0, fallback) == fallback, "looking_at verso UP -> fallback")
	_check(ChaseCameraScript.safe_looking_basis(Vector3.DOWN, fallback) == fallback, "looking_at verso DOWN -> fallback")
	_check(ChaseCameraScript.safe_looking_basis(Vector3.ZERO, fallback) == fallback, "direzione nulla -> fallback")
	var ok := ChaseCameraScript.safe_looking_basis(Vector3(0.0, 0.0, -1.0), fallback)
	_check(ok.is_equal_approx(Basis.IDENTITY), "direzione valida -> looking_at normale")


# --- Estensione: meteo, audio, radar, steampunk ------------------------------------

func _weather() -> WeatherSystemScript:
	var w := WeatherSystemScript.new()
	_check(w.load_from_file("res://data/venus_atmosphere.json") == OK, "weather_cells caricate dal JSON")
	return w


func _cell(w: WeatherSystemScript, id: String) -> Dictionary:
	for c in w.cells:
		if c["id"] == id:
			return c
	_check(false, "cella %s presente" % id)
	return {}


func _cell_point(c: Dictionary, frac_r: float = 0.0) -> Vector3:
	var center := WeatherSystemScript.cell_world_center(c)
	return center + Vector3(float(c["radius_m"]) * frac_r, 0.0, 0.0)


func _test_weather_cells() -> void:
	var w := _weather()
	_check(w.cells.size() >= 5, "almeno 5 celle meteo")
	var kinds := {}
	for c in w.cells:
		kinds[c["kind"]] = int(kinds.get(c["kind"], 0)) + 1
	_check(int(kinds.get("storm_vortex", 0)) >= 2 and int(kinds.get("updraft", 0)) >= 2 and int(kinds.get("downdraft", 0)) >= 1, "tutti i kind richiesti")
	var empty := WeatherSystemScript.new()
	empty.load_from_dict({})
	_check(empty.cells.size() == WeatherSystemScript.DEFAULT_CELLS.size(), "celle di riserva con dati vuoti")
	var bad := WeatherSystemScript.new()
	bad.load_from_dict({"weather_cells": [{"kind": "tornado"}, {"kind": "updraft", "vertical_ms": 999.0, "radius_m": -5.0}]})
	_check(bad.cells.size() == 1, "kind non valido scartato")
	_check(float(bad.cells[0]["vertical_ms"]) <= WeatherSystemScript.MAX_VERTICAL_FLOW_MS, "vertical_ms clampato")
	_check(float(bad.cells[0]["radius_m"]) >= 1.0, "raggio positivo")


func _test_weather_flow() -> void:
	var w := _weather()
	var up := _cell(w, "thermal_north")
	var f_up := w.sample_flow(_cell_point(up), float(up["alt_km"]), 0.0)
	_check(float(f_up["updraft_ms"]) > 5.0, "updraft > 5 m/s dentro la cella updraft (%.2f)" % float(f_up["updraft_ms"]))
	_check(f_up["active_cell_kind"] == "updraft", "cella attiva = updraft")
	var down := _cell(w, "underclouds_sink")
	var f_down := w.sample_flow(_cell_point(down), float(down["alt_km"]), 0.0)
	_check(float(f_down["updraft_ms"]) < -5.0, "downdraft < -5 m/s (%.2f)" % float(f_down["updraft_ms"]))
	var vortex := _cell(w, "kraken_maelstrom")
	var f_vort := w.sample_flow(_cell_point(vortex, 0.5), float(vortex["alt_km"]), 0.0)
	_check(float(f_vort["swirl_ms"]) > 5.0, "swirl > 5 m/s nel vortice (%.2f)" % float(f_vort["swirl_ms"]))
	_check(bool(f_vort["in_vortex"]) and bool(f_vort["in_storm"]), "in_vortex e in_storm nel vortice")
	_check(float(f_vort["storm_intensity"]) > 0.5, "tempesta intensa nel vortice")
	var f_eye := w.sample_flow(_cell_point(vortex, 0.0), float(vortex["alt_km"]), 0.0)
	var wd: Vector3 = f_eye["wind_delta"]
	_check(not (is_nan(wd.x) or is_nan(wd.y) or is_nan(wd.z)), "nessun NaN all'occhio del vortice")
	_check(float(f_eye["swirl_ms"]) < 0.001, "swirl nullo all'occhio")
	var f_far := w.sample_flow(Vector3(5000.0, 1000.0, 5000.0), 65.0, 0.0)
	_check((f_far["wind_delta"] as Vector3) == Vector3.ZERO and not bool(f_far["in_storm"]), "nessun flusso lontano dalle celle")
	var f_edge := w.sample_flow(_cell_point(up, 0.999), float(up["alt_km"]), 0.0)
	_check(absf(float(f_edge["updraft_ms"])) < 0.5, "decadimento morbido al bordo")
	var f_nan := w.sample_flow(Vector3(NAN, 0.0, 0.0), NAN, NAN)
	_check((f_nan["wind_delta"] as Vector3) == Vector3.ZERO, "input NaN gestiti")
	# Vortice: velocita' tangenziale perpendicolare al raggio.
	var swirl_v: Vector3 = f_vort["wind_delta"]
	_check(absf(Vector2(swirl_v.x, swirl_v.z).normalized().dot(Vector2.RIGHT)) < 0.05, "vento del vortice tangenziale")


func _test_weather_lightning() -> void:
	var w := _weather()
	var vortex := _cell(w, "kraken_maelstrom")
	var pos := _cell_point(vortex, 0.3)
	var strikes := 0
	var max_flash := 0.0
	var times: Array = []
	var near := 0
	var far := 0
	var t := 0.0
	for i in range(90 * 60):
		var r := w.step_lightning(1.0 / 60.0, pos, 46.0)
		t += 1.0 / 60.0
		if bool(r["struck"]):
			strikes += 1
			times.append(t)
			var d := float(r["distance_m"])
			_check(d >= 0.0 and not is_nan(d), "distanza fulmine valida")
			_check((r["strike_pos"] as Vector3).y > (r["strike_end"] as Vector3).y, "fulmine dall'alto verso il basso")
			_check(bool(r["is_near"]) == (d < WeatherSystemScript.NEAR_LIGHTNING_DIST_M), "is_near coerente con la distanza (%.0f m)" % d)
			if bool(r["is_near"]):
				near += 1
			else:
				far += 1
				_check(d >= 280.0, "fulmine lontano oltre 280 m (%.0f m)" % d)
		max_flash = maxf(max_flash, float(r["flash_intensity"]))
	_check(strikes >= 4 and strikes <= 18, "fulmini piu' rari a 46 km (%d in 90 s)" % strikes)
	_check(near > 0 and far > 0, "sia fulmini vicini (%d) sia lontani (%d)" % [near, far])
	_check(max_flash > 0.0, "flash_intensity > 0")
	# Intervalli non uniformi: niente cadenza a metronomo.
	var gaps: Array = []
	for i in range(1, times.size()):
		gaps.append(float(times[i]) - float(times[i - 1]))
	if gaps.size() >= 3:
		var gmin := 1.0e9
		var gmax := 0.0
		for g: float in gaps:
			gmin = minf(gmin, g)
			gmax = maxf(gmax, g)
		_check(gmax - gmin > 1.5 and gmax > gmin * 1.4, "intervalli irregolari (%.1f..%.1f s)" % [gmin, gmax])
	var calm := _weather()
	var calm_strikes := 0
	for i in range(60 * 60):
		if bool(calm.step_lightning(1.0 / 60.0, Vector3(0.0, 1000.0, -100.0), 65.0)["struck"]):
			calm_strikes += 1
	_check(calm_strikes == 0, "nessun fulmine a 65 km in aria calma")
	var w2 := _weather()
	var r0 := w2.step_lightning(0.0, pos, 46.0)
	var rn := w2.step_lightning(NAN, pos, 46.0)
	_check(not bool(r0["struck"]) and not bool(rn["struck"]), "dt nullo o NaN: nessun fulmine")
	_check(not is_nan(float(rn["flash_intensity"])), "dt NaN senza NaN")
	_check(WeatherSystemScript.deep_storm_intensity(60.0) == 0.0 and WeatherSystemScript.deep_storm_intensity(45.0) > 0.4, "tempeste di fondo solo in profondita'")


func _test_physics_extra_wind() -> void:
	var m := _model()
	var atmo := m.sample(50.0)
	var v0 := Vector3(0.0, 0.0, -30.0)
	var base := FlightPhysicsScript.new()
	base.turbulence_enabled = false
	var legacy: Vector3 = base.compute_step(v0, Basis.IDENTITY, atmo, 0.5, false, 0.05)["velocity"]
	var zero_wind: Vector3 = FlightPhysicsScript.new().compute_step(v0, Basis.IDENTITY, atmo, 0.5, false, 0.05, Vector3.ZERO)["velocity"]
	var fp_z := FlightPhysicsScript.new()
	fp_z.turbulence_enabled = false
	zero_wind = fp_z.compute_step(v0, Basis.IDENTITY, atmo, 0.5, false, 0.05, Vector3.ZERO)["velocity"]
	_check(legacy == zero_wind, "extra_wind = ZERO identico alla baseline")
	var vy := {}
	for label in ["none", "up", "down"]:
		var fp := FlightPhysicsScript.new()
		fp.turbulence_enabled = false
		var flow := Vector3.ZERO
		if label == "up":
			flow = Vector3(0.0, 10.0, 0.0)
		elif label == "down":
			flow = Vector3(0.0, -10.0, 0.0)
		var v := v0
		for i in range(30):
			v = fp.compute_step(v, Basis.IDENTITY, atmo, 0.5, false, 1.0 / 30.0, flow)["velocity"]
		vy[label] = v.y
	_check(float(vy["up"]) > float(vy["none"]) + 3.0, "updraft +10 solleva (%.2f vs %.2f)" % [vy["up"], vy["none"]])
	_check(float(vy["down"]) < float(vy["none"]) - 3.0, "downdraft -10 trascina in basso (%.2f vs %.2f)" % [vy["down"], vy["none"]])
	var fp_s := FlightPhysicsScript.new()
	var vs := Vector3(0.0, 0.0, -50.0)
	for i in range(60):
		var r := fp_s.compute_step(vs, Basis(Vector3.RIGHT, 0.6), m.sample(66.0), 1.0, false, 1.0 / 60.0, Vector3(0.0, 15.0, 0.0))
		_check(bool(r["is_stalled_rarefaction"]), "stallo a 66 km con updraft")
		_check((r["velocity"] as Vector3).y < vs.y, "vincolo di stallo con updraft (step %d)" % i)
		vs = r["velocity"]
	var fp_n := FlightPhysicsScript.new()
	var rn := fp_n.compute_step(v0, Basis.IDENTITY, atmo, 0.5, false, 0.05, Vector3(NAN, INF, 0.0))
	var vn: Vector3 = rn["velocity"]
	_check(not (is_nan(vn.x) or is_nan(vn.y)), "extra_wind NaN sanificato")
	_check((rn["weather_wind"] as Vector3) == Vector3.ZERO, "weather_wind sanificato nel risultato")
	# Vento del vortice al traverso (pilota rivolto a Est, flusso verso +Z): deriva laterale.
	var east := Basis(Vector3.UP, -PI * 0.5)
	var vz := {}
	for label in ["none", "swirl"]:
		var fp_w := FlightPhysicsScript.new()
		fp_w.turbulence_enabled = false
		var flow_w := Vector3(0.0, 0.0, 12.0) if label == "swirl" else Vector3.ZERO
		var vw := Vector3(20.0, 0.0, 0.0)
		for i in range(60):
			vw = fp_w.compute_step(vw, east, atmo, 0.5, false, 1.0 / 30.0, flow_w)["velocity"]
		vz[label] = vw.z
	_check(float(vz["swirl"]) > float(vz["none"]) + 1.0, "vortice trascina lateralmente (%.2f vs %.2f)" % [vz["swirl"], vz["none"]])


func _test_audio_synthesis() -> void:
	var audio: Node = ProceduralAudioScript.new()
	var n := 4096
	var quiet := {"airspeed": 0.0, "wind_speed_ms": 70.0, "turbulence": 0.0, "thrust": 0.0, "density_factor": 1.1, "docked": true, "alarm": false}
	var buf_quiet: PackedFloat32Array = audio.call("synthesize_buffer", n, quiet)
	_check(buf_quiet.size() == n, "buffer della lunghezza richiesta")
	var rms_quiet: float = ProceduralAudioScript.rms(buf_quiet)
	var states := {
		"motore": {"airspeed": 0.0, "wind_speed_ms": 70.0, "thrust": 1.0, "density_factor": 1.1, "docked": false, "alarm": false},
		"vento": {"airspeed": 70.0, "wind_speed_ms": 100.0, "turbulence": 1.5, "thrust": 0.0, "density_factor": 0.5, "docked": false, "alarm": false},
		"allarme": {"airspeed": 0.0, "wind_speed_ms": 70.0, "thrust": 0.0, "density_factor": 1.1, "docked": false, "alarm": true},
	}
	for key in states:
		var b: PackedFloat32Array = audio.call("synthesize_buffer", n, states[key])
		_check(_buffer_valid(b), "campioni finiti in [-1,1] (%s)" % key)
		_check(ProceduralAudioScript.rms(b) > rms_quiet * 2.0, "RMS %s > attraccato silenzioso (%.4f vs %.4f)" % [key, ProceduralAudioScript.rms(b), rms_quiet])
	audio.call("trigger_thunder", 1.0, 50.0)
	_check(bool(audio.call("is_thunder_active")), "tuono attivo dopo trigger_thunder")
	var b_thunder: PackedFloat32Array = audio.call("synthesize_buffer", n, quiet)
	_check(_buffer_valid(b_thunder), "campioni tuono validi")
	_check(ProceduralAudioScript.rms(b_thunder) > rms_quiet * 2.0, "RMS tuono > silenzio")
	_check(_buffer_valid(buf_quiet), "campioni silenzio validi")
	_approx(ProceduralAudioScript.thunder_attenuation(1.0, 250.0), 0.5, 0.0001, "attenuazione 1/(1+d/250)")
	_check((audio.call("synthesize_buffer", 0, quiet) as PackedFloat32Array).is_empty(), "frame_count 0 -> buffer vuoto")
	var odd: PackedFloat32Array = audio.call("synthesize_buffer", 256, {"airspeed": NAN, "thrust": INF, "density_factor": -5.0, "docked": false, "alarm": true}, NAN)
	_check(_buffer_valid(odd), "stato e mix_rate anomali gestiti")
	var loud := {"airspeed": 75.0, "wind_speed_ms": 108.0, "turbulence": 3.0, "thrust": 1.0, "density_factor": 2.2, "docked": false, "alarm": true}
	audio.set("master_volume", 5.0)
	audio.call("trigger_thunder", 1.0, 0.0)
	_check(_buffer_valid(audio.call("synthesize_buffer", n, loud)), "clamp in [-1,1] anche a volume eccessivo")
	audio.free()


func _color_dist(a: Color, b: Color) -> float:
	return Vector3(a.r - b.r, a.g - b.g, a.b - b.b).length()


func _buffer_valid(b: PackedFloat32Array) -> bool:
	for v in b:
		if is_nan(v) or is_inf(v) or v < -1.0 or v > 1.0:
			return false
	return true


func _test_radar_projection() -> void:
	var r := RadarMinimapScript.RADAR_RADIUS_PX
	var ahead := RadarMinimapScript.project_to_radar(Vector2.ZERO, 0.0, Vector2(0.0, -RadarMinimapScript.RADAR_RANGE_M * 0.5))
	_check((ahead["offset"] as Vector2).is_equal_approx(Vector2(0.0, -r * 0.5)), "davanti -> in alto (%s)" % ahead["offset"])
	_check(not bool(ahead["clamped"]), "entro portata non clampato")
	var right := RadarMinimapScript.project_to_radar(Vector2.ZERO, 0.0, Vector2(300.0, 0.0))
	_check((right["offset"] as Vector2).x > 0.0 and absf((right["offset"] as Vector2).y) < 0.001, "a destra -> +x")
	var far := RadarMinimapScript.project_to_radar(Vector2.ZERO, 0.0, Vector2(0.0, RadarMinimapScript.RADAR_RANGE_M + 600.0))
	_check(bool(far["clamped"]) and absf((far["offset"] as Vector2).length() - r) < 0.001, "oltre portata clampato sul bordo")
	_approx(float(far["distance_m"]), RadarMinimapScript.RADAR_RANGE_M + 600.0, 0.001, "distanza reale")
	# Heading 90 (Est): un bersaglio a Est e' davanti.
	var east := RadarMinimapScript.project_to_radar(Vector2(100.0, 50.0), 90.0, Vector2(500.0, 50.0))
	_check((east["offset"] as Vector2).y < 0.0 and absf((east["offset"] as Vector2).x) < 0.001, "heading-up a 90 gradi")
	var behind := RadarMinimapScript.project_to_radar(Vector2.ZERO, 180.0, Vector2(0.0, -400.0))
	_check((behind["offset"] as Vector2).y > 0.0, "dietro -> in basso")
	var zero := RadarMinimapScript.project_to_radar(Vector2.ZERO, 0.0, Vector2(10.0, 10.0), 0.0)
	_check((zero["offset"] as Vector2) == Vector2.ZERO, "range 0 gestito")
	_check(RadarMinimapScript.altitude_glyph(1.0) == "^" and RadarMinimapScript.altitude_glyph(-1.0) == "v" and RadarMinimapScript.altitude_glyph(0.1) == "=", "glifi delta quota")
	var R := RadarMinimapScript
	var bl: Array = [{"distance_m": 900.0, "clamped": false}, {"distance_m": 100.0, "clamped": false}, {"distance_m": 50.0, "clamped": true},
		{"distance_m": 400.0, "clamped": false}, {"distance_m": 1200.0, "clamped": false}]
	_check(R.label_flags(bl, 3) == [true, true, false, true, false], "etichette ai 3 piu' vicini in portata")
	_check(R.label_flags([{"distance_m": 10.0, "clamped": false}], 3) == [true] and R.label_flags([], 3).is_empty(), "meno di 3 habitat")
	_check(R.label_flags([{"distance_m": 10.0, "clamped": true}], 3) == [false], "clampato mai etichettato")
	_check(R.label_flags([{"distance_m": 20.0, "clamped": false, "offset": Vector2(3.0, 0.0)}, {"distance_m": 300.0, "clamped": false, "offset": Vector2(20.0, 0.0)}], 3) == [false, true],
		"habitat sotto l'icona del pilota senza etichetta")
	_check(R.label_origin(Vector2(30.0, 0.0), 60.0).x + 60.0 <= 30.0 - 6.0, "etichetta a sinistra dell'habitat se e' a destra del centro")
	_check(R.label_origin(Vector2(-30.0, 0.0), 60.0).x >= -30.0 + 6.0, "etichetta a destra dell'habitat se e' a sinistra del centro")
	var cells: Array = [
		{"kind": "storm_vortex", "pos_xz": Vector2(0.0, -4500.0), "radius_m": 540.0},
		{"kind": "storm_vortex", "pos_xz": Vector2(0.0, -6000.0), "radius_m": 540.0},
		{"kind": "updraft", "pos_xz": Vector2(0.0, -4500.0), "radius_m": 540.0},
	]
	var rc := R.new()
	rc.update_radar(Vector3.ZERO, 0.0, [], cells)
	var cb: Array = rc.last_cell_blips
	_check(bool(cb[0]["clamped"]) and bool(cb[0]["edge_in_range"]), "tempesta col bordo in portata segnalata sul bordo")
	_check(not bool(cb[1]["edge_in_range"]) and not bool(cb[2]["edge_in_range"]), "tempesta lontana e correnti: nessun segnale sul bordo")
	rc.free()
	_check(R.is_red(R.STORM_RING) and R.is_red(R.STORM_FILL) and R.is_red(R.CELL_COLORS["storm_vortex"]), "tempeste in rosso")
	for col: Color in [R.HAB_COLOR, R.ALT_UP_COLOR, R.ALT_DOWN_COLOR, R.CURRENT_COLOR, R.FLOATER_BLIP_COLOR, R.HARVESTER_BLIP_COLOR,
			R.CELL_COLORS["updraft"], R.CELL_COLORS["downdraft"], R.BOLT_COLOR]:
		_check(not R.is_red(col), "solo le tempeste sono rosse (%s)" % col)
	var near := Node3D.new()
	near.position = Vector3(900.0, 0.0, 0.0)
	var far_hab := Node3D.new()
	far_hab.position = Vector3(0.0, 0.0, 9000.0)
	var rr := R.new()
	rr.update_radar(Vector3.ZERO, 0.0, [near, far_hab])
	_check(bool(rr.last_blips[0]["label"]) and not bool(rr.last_blips[1]["label"]), "blip in portata etichettato, clampato no")
	rr.free()
	near.free()
	far_hab.free()


func _anchored_rect(c: Control, vp: Vector2) -> Rect2:
	var p0 := Vector2(c.anchor_left * vp.x + c.offset_left, c.anchor_top * vp.y + c.offset_top)
	var p1 := Vector2(c.anchor_right * vp.x + c.offset_right, c.anchor_bottom * vp.y + c.offset_bottom)
	return Rect2(p0, p1 - p0)


func _test_scene_weather_audio_radar() -> void:
	var audio := _scene.get_node_or_null("ProceduralAudio")
	_check(audio != null and audio.get_script() == ProceduralAudioScript, "ProceduralAudio in scena")
	var hud := _scene.get_node_or_null("HUD")
	var radar := hud.get_node_or_null("HudRoot/InstrumentPanel/RadarMinimap") as Control if hud != null else null
	_check(radar != null, "RadarMinimap nel pannello dell'HUD")
	if radar != null:
		var bounds := radar.get_viewport_rect()
		_check(_rect_inside(radar.get_global_rect(), bounds), "radar dentro il viewport reale")
		_check(_rect_inside(radar.get_global_rect(), (radar.get_parent() as Control).get_global_rect()), "radar dentro il pannello")
		_check(radar.get_global_rect().size.x > 215.0, "radar ingrandito (%.0f px)" % radar.get_global_rect().size.x)
		var panel := radar.get_parent() as Control
		for vp in [Vector2(1600.0, 900.0), Vector2(1920.0, 1080.0)]:
			var pr := _anchored_rect(panel, vp)
			var rr := Rect2(pr.position + InstrumentPanelScript.radar_position(pr.size), RadarMinimapScript.RADAR_SIZE * InstrumentPanelScript.RADAR_SCALE)
			_check(_rect_inside(rr, Rect2(Vector2.ZERO, vp)), "radar visibile a %s" % vp)
		_check((radar.get("last_blips") as Array).size() == 20, "20 habitat sul radar")
		hud.call("_update_markers")
		for child in hud.get_node("HudRoot").get_children():
			if child is Label and (child as Label).visible and str((child as Label).text).contains(" km "):
				_check(not (child as Control).get_global_rect().intersects(radar.get_global_rect()), "marker non sovrapposto al radar")
		_check((radar.get("last_cell_blips") as Array).size() >= 5, "celle meteo sul radar")
	var player := _scene.get_node_or_null("Player")
	_check(player != null and player.has_signal("lightning_struck"), "segnale lightning_struck")
	_check(player != null and player.get("weather") != null, "WeatherSystem collegato al pilota")
	if player != null:
		var captured: Array = []
		var cb := func(d: Dictionary) -> void: captured.append(d)
		player.connect("telemetry_updated", cb)
		player.call("_emit_telemetry")
		player.disconnect("telemetry_updated", cb)
		_check(not captured.is_empty(), "telemetria emessa")
		if not captured.is_empty():
			for key in ["updraft_ms", "swirl_ms", "storm_intensity", "in_storm", "in_vortex", "weather_cell_kind", "flash_intensity", "density_factor"]:
				_check((captured[0] as Dictionary).has(key), "telemetria meteo: %s" % key)
	var hud_src := (HudControllerScript as Script).source_code
	for alarm in ["ELECTRIC STORM", "VORTEX", "UPDRAFT", "DOWNDRAFT"]:
		_check(hud_src.contains(alarm), "allarme %s" % alarm)


func _test_scene_lightning_visuals() -> void:
	var visuals := _scene.get_node_or_null("AtmosphereVisuals")
	_check(visuals != null and visuals.has_method("trigger_lightning"), "trigger_lightning esposto")
	if visuals == null:
		return
	_check((visuals.get("weather_nodes") as Array).size() >= 5, "celle meteo visualizzate in 3D")
	visuals.call("trigger_lightning", Vector3(0.0, 600.0, -50.0), Vector3(10.0, 480.0, -60.0), 0.9)
	var root_l := visuals.get("lightning_root") as Node3D
	var light := visuals.get("lightning_light") as OmniLight3D
	_check(root_l != null and root_l.visible, "saetta visibile")
	_check(light != null and light.light_energy > 0.0, "luce del fulmine accesa")
	_check(float(visuals.get("flash_level")) > 0.0, "flash ambientale attivo")
	var segs: Array = visuals.get("lightning_segments")
	var visible_segs := 0
	for seg in segs:
		if (seg as Node3D).visible:
			visible_segs += 1
			var b := (seg as Node3D).global_basis
			_check(not is_nan(b.x.x), "segmento senza NaN")
	_check(visible_segs >= AtmosphereVisualsScript.BOLT_SEGMENTS, "saetta spezzata in piu' segmenti")
	visuals.call("trigger_lightning", Vector3(NAN, 0, 0), Vector3.ZERO, 1.0)
	visuals.call("trigger_lightning", Vector3.ZERO, Vector3.ZERO, 0.0)
	var pts: Array = AtmosphereVisualsScript.bolt_points(Vector3(0, 100, 0), Vector3(0, 0, 0), 8, 3)
	_check(pts.size() == 9 and (pts[0] as Vector3) == Vector3(0, 100, 0) and (pts[8] as Vector3) == Vector3.ZERO, "estremi della saetta fissi")


func _materials_in(node: Node) -> Array:
	var out: Array = []
	if node is MeshInstance3D and (node as MeshInstance3D).material_override is StandardMaterial3D:
		out.append((node as MeshInstance3D).material_override)
	for child in node.get_children():
		out.append_array(_materials_in(child))
	return out


func _count_metallic(node: Node, min_metallic: float) -> int:
	var n := 0
	for m in _materials_in(node):
		if (m as StandardMaterial3D).metallic >= min_metallic:
			n += 1
	return n


func _test_steampunk_pilot() -> void:
	var player := _scene.get_node_or_null("Player")
	if player == null:
		_check(false, "Player presente")
		return
	var engine := player.find_child("FlatpackEngine", true, false) as Node3D
	_check(engine != null, "nodo FlatpackEngine")
	if engine != null:
		var body := engine.get_node_or_null("FlatpackBody") as MeshInstance3D
		var sz: Vector3 = body.mesh.get_aabb().size if body != null else Vector3.ZERO
		_check(sz.y <= 0.28 and sz.x >= 0.7 and sz.z >= 0.85, "flatpack basso e largo (%s)" % sz)
		_check(engine.find_child("Nozzle_L", true, false) != null and engine.find_child("Nozzle_R", true, false) != null, "doppi ugelli")
	var visor := player.find_child("SilverVisor", true, false) as MeshInstance3D
	_check(visor != null, "nodo SilverVisor")
	if visor != null:
		var vm := visor.material_override as StandardMaterial3D
		_check(vm != null and vm.metallic >= 0.9 and vm.roughness <= 0.12, "visiera argentata riflettente")
		_check(vm != null and vm.albedo_color.is_equal_approx(Color(0.86, 0.90, 0.95)), "argento freddo a calore basso")
	for wing_name in ["WingLeft", "WingRight"]:
		var wing := player.find_child(wing_name, true, false) as Node3D
		_check(wing != null, "%s presente" % wing_name)
		if wing == null:
			continue
		var segs := 0
		for c in wing.get_children():
			if str(c.name).begins_with("WingSegment_"):
				segs += 1
		_check(segs >= 3, "%s con almeno 3 sezioni (%d)" % [wing_name, segs])
		_check(_count_metallic(wing, 0.6) >= 6, "%s con centine/longheroni in ottone" % wing_name)
		_check(wing.find_child("Primaries", true, false) != null, "%s con penne remiganti" % wing_name)
	_check(player.find_child("PressureSuit", true, false) != null, "tuta pressurizzata dettagliata")
	# La visiera si tinge di rosso solo con il calore.
	var suit: Variant = player.get("suit")
	suit.suit_heat = 95.0
	player.call("_update_visuals", 0.016)
	var vm2 := visor.material_override as StandardMaterial3D if visor != null else null
	_check(vm2 != null and vm2.emission_energy_multiplier > 0.5, "visiera emissiva con calore alto")
	suit.suit_heat = 0.0
	player.call("_update_visuals", 0.016)


func _test_steampunk_habitats() -> void:
	var habitats := _scene.get_node_or_null("Habitats")
	if habitats == null:
		_check(false, "Habitats presente")
		return
	var with_spinners := 0
	var bio_found := false
	for st in habitats.get_children():
		var spinners: Array = st.get("_spinners")
		if spinners.size() > 0:
			with_spinners += 1
		_check(int(st.get("baked_metallic_part_count")) >= 20, "%s con materiali metallici steampunk (%d pre-bake)" % [st.get("display_name"), int(st.get("baked_metallic_part_count"))])
		_check(int(st.get("baked_part_count")) >= 60, "%s: geometria ricca pre-bake (%d)" % [st.get("display_name"), int(st.get("baked_part_count"))])
		_check(st.find_children("*", "MeshInstance3D", true, false).size() <= 25, "%s: <= 25 MeshInstance3D dopo il baking" % st.get("display_name"))
		_check(st.get_node_or_null("DockArea") != null and st.get_node_or_null("PadDetails") != null, "%s mantiene DockArea e dettagli pad" % st.get("display_name"))
		if st.get("style") == "bio_harvester":
			bio_found = true
			var translucent := 0
			for m in _materials_in(st):
				if (m as StandardMaterial3D).transparency != BaseMaterial3D.TRANSPARENCY_DISABLED:
					translucent += 1
			_check(translucent >= 4, "bio_harvester con sacche biologiche traslucide")
	_check(with_spinners >= 3, "rotori/ingranaggi animati su almeno 3 stili (%d)" % with_spinners)
	_check(bio_found, "bio_harvester presente e distinguibile")
	# I rotori girano davvero.
	for st in habitats.get_children():
		var spinners: Array = st.get("_spinners")
		if spinners.is_empty():
			continue
		var s0 := spinners[0] as Node3D
		var before := s0.transform.basis
		var saved: Variant = st.get("lod_target")
		st.set("lod_target", null)   # LOD spento: l'animazione e' sempre attiva
		st.call("_process", 0.1)
		st.set("lod_target", saved)
		_check(not s0.transform.basis.is_equal_approx(before), "rotore animato in %s" % st.get("display_name"))


# --- Postura eretta e animazioni di salto / atterraggio -------------------------

const POSE_CHANNELS: Array = ["body_pitch", "body_y_offset", "helmet_pitch", "leg_bend", "leg_spread", "arm_pitch", "wing_fold", "wing_flare", "foot_flex"]


func _pose_finite(pose: Dictionary) -> bool:
	for key in POSE_CHANNELS:
		if not pose.has(key):
			return false
		var v := float(pose[key])
		if is_nan(v) or is_inf(v):
			return false
	return true


func _pose_peak(pose_value: int, key: String, p0: float, p1: float, use_max: bool) -> float:
	var best := -INF if use_max else INF
	for i in range(101):
		var p := lerpf(p0, p1, float(i) / 100.0)
		var v := float(PilotAnimatorScript.evaluate_pose(pose_value, p)[key])
		best = maxf(best, v) if use_max else minf(best, v)
	return best


func _test_pilot_animator_poses() -> void:
	var A := PilotAnimatorScript
	var std := A.evaluate_pose(A.Pose.STANDING, 1.0, 0.0)
	_approx(std["body_pitch"], PI * 0.5, 0.0001, "STANDING busto verticale")
	_approx(std["helmet_pitch"], -PI * 0.5, 0.0001, "STANDING visiera avanti")
	_approx(std["body_y_offset"], A.STANDING_BODY_Y, 0.0001, "STANDING stivali sul pad")
	_approx(std["leg_bend"], 0.05, 0.0001, "STANDING gambe quasi tese")
	_approx(std["leg_spread"], 0.10, 0.0001, "STANDING leggera divaricazione")
	_approx(std["wing_fold"], 1.0, 0.0001, "STANDING ali ripiegate")
	_approx(std["wing_flare"], 0.0, 0.0001, "STANDING niente flare")
	_approx(float(std.get("foot_flex", -1.0)), PI * 0.5, 0.0001, "STANDING piede piegato a 90 gradi (pianta a terra)")
	# Respiro: oscillazione di +-0.025 m attorno a 0.75.
	var breath := A.evaluate_pose(A.Pose.STANDING, 1.0, PI / (2.0 * 2.2))
	_approx(breath["body_y_offset"], A.STANDING_BODY_Y + 0.025, 0.0001, "respiro al picco")
	var fly := A.evaluate_pose(A.Pose.FLYING, 0.5)
	for key in POSE_CHANNELS:
		_approx(float(fly[key]), 0.0, 0.0001, "FLYING %s = 0" % key)

	# Salto: fase 1 accovacciamento, fase 2 slancio, fase 3 volo prono.
	_check(_pose_peak(A.Pose.LAUNCHING, "leg_bend", 0.0, 0.28, true) >= 0.55, "salto: gambe piegate >= 0.55")
	_check(_pose_peak(A.Pose.LAUNCHING, "body_y_offset", 0.0, 0.28, false) < A.STANDING_BODY_Y - 0.18, "salto: baricentro abbassato")
	_check(float(A.evaluate_pose(A.Pose.LAUNCHING, 0.28)["arm_pitch"]) < 0.0, "salto: braccia indietro in carica")
	_approx(float(A.evaluate_pose(A.Pose.LAUNCHING, 0.28)["body_pitch"]), 1.15, 0.01, "salto: busto inclinato in avanti")
	_approx(float(A.evaluate_pose(A.Pose.LAUNCHING, 0.28)["wing_fold"]), 0.65, 0.01, "salto: ali iniziano ad aprirsi")
	_check(_pose_peak(A.Pose.LAUNCHING, "body_y_offset", 0.28, 0.62, true) >= A.STANDING_BODY_Y + 0.15, "salto: picco di slancio")
	_approx(float(A.evaluate_pose(A.Pose.LAUNCHING, 0.62)["body_pitch"]), 0.25, 0.01, "salto: busto verso orizzontale")
	_check(float(A.evaluate_pose(A.Pose.LAUNCHING, 0.62)["wing_fold"]) <= 0.06, "salto: ali aperte")
	var launch_end := A.evaluate_pose(A.Pose.LAUNCHING, 1.0)
	for key in POSE_CHANNELS:
		_approx(float(launch_end[key]), float(fly[key]), 0.0001, "fine salto = FLYING (%s)" % key)
	var launch_start := A.evaluate_pose(A.Pose.LAUNCHING, 0.0)
	for key in POSE_CHANNELS:
		_approx(float(launch_start[key]), float(std[key]), 0.0001, "inizio salto = STANDING (%s)" % key)

	# Atterraggio: flare, ammortizzazione, ritorno in piedi.
	_check(_pose_peak(A.Pose.LANDING, "wing_flare", 0.0, 0.42, true) >= 0.65, "atterraggio: flare alare")
	_approx(float(A.evaluate_pose(A.Pose.LANDING, 0.42)["body_pitch"]), PI * 0.5, 0.01, "atterraggio: busto raddrizzato")
	_approx(float(A.evaluate_pose(A.Pose.LANDING, 0.42)["body_y_offset"]), A.STANDING_BODY_Y + 0.25, 0.01, "atterraggio: gambe sotto il corpo")
	_check(_pose_peak(A.Pose.LANDING, "body_y_offset", 0.42, 0.72, false) < A.STANDING_BODY_Y - 0.18, "atterraggio: crouch d'impatto")
	_check(_pose_peak(A.Pose.LANDING, "leg_bend", 0.42, 0.72, true) >= 0.60, "atterraggio: gambe ammortizzano")
	_check(float(A.evaluate_pose(A.Pose.LANDING, 0.72)["wing_flare"]) <= 0.01, "atterraggio: flare chiuso")
	_approx(float(A.evaluate_pose(A.Pose.LANDING, 0.72)["wing_fold"]), 0.8, 0.01, "atterraggio: ali si richiudono")
	var land_end := A.evaluate_pose(A.Pose.LANDING, 1.0)
	for key in POSE_CHANNELS:
		_approx(float(land_end[key]), float(std[key]), 0.0001, "fine atterraggio = STANDING (%s)" % key)
	var land_start := A.evaluate_pose(A.Pose.LANDING, 0.0)
	for key in POSE_CHANNELS:
		_approx(float(land_start[key]), float(fly[key]), 0.0001, "inizio atterraggio = FLYING (%s)" % key)

	# Contro-rotazione: la visiera resta sempre orizzontale e rivolta in avanti.
	for pose_value in [A.Pose.LAUNCHING, A.Pose.LANDING]:
		for i in range(21):
			var pz := A.evaluate_pose(pose_value, float(i) / 20.0)
			_approx(float(pz["helmet_pitch"]) + float(pz["body_pitch"]), 0.0, 0.0001, "visiera allineata all'orizzonte")

	# Continuita': nessuno scatto tra campioni a passo 1%.
	var max_jump := 0.0
	for pose_value in [A.Pose.LAUNCHING, A.Pose.LANDING]:
		var prev := A.evaluate_pose(pose_value, 0.0)
		for i in range(1, 101):
			var cur := A.evaluate_pose(pose_value, float(i) / 100.0)
			for key in POSE_CHANNELS:
				max_jump = maxf(max_jump, absf(float(cur[key]) - float(prev[key])))
			prev = cur
	_check(max_jump < 0.12, "curve continue (salto max %.3f)" % max_jump)

	# Macchina a stati: transizioni automatiche a fine durata.
	var an := A.new()
	_check(an.pose == A.Pose.STANDING and is_equal_approx(an.progress, 1.0), "stato iniziale STANDING")
	an.start_launch()
	_check(an.pose == A.Pose.LAUNCHING and an.progress == 0.0, "start_launch -> LAUNCHING")
	for i in range(6):
		an.step(0.1)
	_check(an.pose == A.Pose.LAUNCHING, "ancora LAUNCHING a 0.6 s")
	var r := an.step(0.1)
	_check(an.pose == A.Pose.FLYING and int(r["pose"]) == A.Pose.FLYING, "LAUNCHING -> FLYING dopo 0.65 s")
	an.start_landing()
	_check(an.pose == A.Pose.LANDING, "start_landing -> LANDING")
	for i in range(5):
		an.step(0.1)
	_check(an.pose == A.Pose.LANDING, "ancora LANDING a 0.5 s")
	r = an.step(0.11)
	_check(an.pose == A.Pose.STANDING and int(r["pose"]) == A.Pose.STANDING, "LANDING -> STANDING dopo 0.60 s")
	an.set_flying()
	_check(an.pose == A.Pose.FLYING, "set_flying")
	an.reset_standing()
	_check(an.pose == A.Pose.STANDING and an.progress == 1.0, "reset_standing")
	_check(A.pose_name(A.Pose.LANDING) == "LANDING", "pose_name")


func _test_pilot_animator_edge_cases() -> void:
	var A := PilotAnimatorScript
	# Clamping di p.
	for pose_value in [A.Pose.STANDING, A.Pose.LAUNCHING, A.Pose.FLYING, A.Pose.LANDING]:
		var lo := A.evaluate_pose(pose_value, -3.0)
		var hi := A.evaluate_pose(pose_value, 7.0)
		var nan_p := A.evaluate_pose(pose_value, NAN, NAN)
		_check(_pose_finite(lo) and _pose_finite(hi) and _pose_finite(nan_p), "pose finite con p anomalo (%d)" % pose_value)
		_approx(float(lo["progress"]), 0.0, 0.0, "p < 0 clampato")
		_approx(float(hi["progress"]), 1.0, 0.0, "p > 1 clampato")
		for key in POSE_CHANNELS:
			_approx(float(lo[key]), float(A.evaluate_pose(pose_value, 0.0)[key]), 0.0001, "p<0 = p=0 (%s)" % key)
			_approx(float(hi[key]), float(A.evaluate_pose(pose_value, 1.0)[key]), 0.0001, "p>1 = p=1 (%s)" % key)
	# dt anomali: stato invariato, uscita finita.
	var an := A.new()
	an.start_launch()
	an.step(0.2)
	var before_p := an.progress
	for dt in [0.0, -1.0, NAN, INF, -INF]:
		var r := an.step(dt)
		_check(_pose_finite(r), "step(%s) senza NaN" % str(dt))
		_check(an.pose == A.Pose.LAUNCHING and is_equal_approx(an.progress, before_p), "step(%s) non altera lo stato" % str(dt))
		_check(not is_nan(an.idle_time) and not is_inf(an.idle_time), "idle_time finito dopo step(%s)" % str(dt))
	# dt enorme: chiude l'animazione senza superare p = 1.
	var big := an.step(1000.0)
	_check(an.pose == A.Pose.FLYING and an.progress == 1.0 and _pose_finite(big), "dt enorme chiude il salto")
	# Interruzioni: decollo a meta' atterraggio e atterraggio a meta' salto.
	an.start_landing()
	an.step(0.25)
	an.start_launch()
	_check(an.pose == A.Pose.LAUNCHING and an.progress == 0.0, "launch a meta' LANDING -> LAUNCHING pulito")
	var first := an.step(0.0)
	var mid_landing := A.evaluate_pose(A.Pose.LANDING, 0.25 / A.LANDING_DURATION_S)
	_approx(float(first["body_pitch"]), float(mid_landing["body_pitch"]), 0.0001, "nessuno scatto all'interruzione (busto)")
	_approx(float(first["helmet_pitch"]), -float(first["body_pitch"]), 0.0001, "visiera coerente in dissolvenza")
	_approx(float(first.get("foot_flex", -1.0)), float(mid_landing.get("foot_flex", -2.0)), 0.0001, "nessuno scatto all'interruzione (piedi)")
	var finite_all := true
	for i in range(10):
		finite_all = finite_all and _pose_finite(an.step(0.1))
	_check(finite_all and an.pose == A.Pose.FLYING, "salto interrotto concluso in FLYING")
	an.start_launch()
	an.step(0.2)
	an.start_landing()
	_check(an.pose == A.Pose.LANDING and an.progress == 0.0, "atterraggio a meta' LAUNCHING -> LANDING pulito")
	finite_all = true
	for i in range(10):
		finite_all = finite_all and _pose_finite(an.step(0.1))
	_check(finite_all and an.pose == A.Pose.STANDING, "atterraggio interrotto concluso in STANDING")


func _rig_node(player: Node, node_name: String) -> Node3D:
	return player.find_child(node_name, true, false) as Node3D


## Piede in piano: la punta (+Z locale della caviglia) e' orizzontale e guarda avanti (fwd).
func _check_foot_flat(ankle_basis: Basis, fwd: Vector3, label: String) -> void:
	var toe := (ankle_basis * Vector3.BACK).normalized()
	_check(absf(toe.y) < 0.15, "%s: piede in piano (punta y %.2f)" % [label, toe.y])
	_check(toe.dot(fwd.normalized()) > 0.8, "%s: punta del piede in avanti (%.2f)" % [label, toe.dot(fwd.normalized())])


## Trasformazione di node relativa a un suo antenato (senza albero di scena).
func _xf_rel(node: Node3D, ancestor: Node) -> Transform3D:
	var xf := Transform3D.IDENTITY
	var n: Node = node
	while n != null and n != ancestor:
		if n is Node3D:
			xf = (n as Node3D).transform * xf
		n = n.get_parent()
	return xf


func _test_npc_standing_boots_flat() -> void:
	for kind in [AviatorModelScript.KIND_STEAMPUNK, AviatorModelScript.KIND_HITECH]:
		var npc: Node3D = AviatorNpcScript.new()
		npc.call("setup", {"index": 2, "group": "x", "kind": kind, "palette_index": 2, "speed": 20.0})
		npc.call("apply_state", Vector3(0, 300, 0), Vector3.ZERO, 0.0, 0.1, true, Vector3.FORWARD)
		for ankle_name in ["AnkleLeft", "AnkleRight"]:
			var ankle := npc.find_child(ankle_name, true, false) as Node3D
			if ankle == null:
				_check(false, "NPC %s: %s presente" % [kind, ankle_name])
				continue
			var xf := npc.transform * _xf_rel(ankle, npc)
			_check_foot_flat(xf.basis, -npc.transform.basis.z, "NPC %s in sosta: %s" % [kind, ankle_name])
			# La mesh dello stivale segue la caviglia: la suola sta alla quota del pilota in piedi.
			var low := INF
			for mi in ankle.find_children("*", "MeshInstance3D", true, false):
				low = minf(low, _lowest_vertex_y(mi as MeshInstance3D, npc))
			var sole_y := PilotAnimatorScript.STANDING_BODY_Y - (AviatorModelScript.HIP_Z + AviatorModelScript.THIGH_LENGTH + AviatorModelScript.SHIN_LENGTH + AviatorModelScript.ANKLE_HEIGHT)
			_approx(low, sole_y, 0.05, "NPC %s in sosta: suola dello stivale %s sul pad" % [kind, ankle_name])
		var far: ArrayMesh = npc.get("far_mesh_standing")
		var far_low := INF
		for surf in range(far.get_surface_count()):
			for v: Vector3 in far.surface_get_arrays(surf)[Mesh.ARRAY_VERTEX]:
				far_low = minf(far_low, v.y)
		_check(far_low >= -1.45, "NPC %s lontano in sosta: niente piedi nel pad (y min %.2f)" % [kind, far_low])
		npc.free()


## Quota minima dei vertici di mi nel riferimento di ancestor.
func _lowest_vertex_y(mi: MeshInstance3D, ancestor: Node) -> float:
	var xf := _xf_rel(mi, ancestor)
	var low := INF
	for surf in range(mi.mesh.get_surface_count()):
		for v: Vector3 in mi.mesh.surface_get_arrays(surf)[Mesh.ARRAY_VERTEX]:
			low = minf(low, (xf * v).y)
	return low


## AABB delle mesh sotto root, nel riferimento di root (salta i sottoalberi con nome in skip).
func _rig_bounds(root: Node3D, skip: Array = []) -> AABB:
	var out := AABB()
	var first := true
	var stack: Array = [[root, Transform3D.IDENTITY]]
	while not stack.is_empty():
		var it: Array = stack.pop_back()
		for c in (it[0] as Node).get_children():
			var n := c as Node3D
			if n == null or str(n.name) in skip:
				continue
			var xf: Transform3D = it[1] * n.transform
			if n is MeshInstance3D and (n as MeshInstance3D).mesh != null:
				var bb: AABB = xf * (n as MeshInstance3D).mesh.get_aabb()
				out = bb if first else out.merge(bb)
				first = false
			stack.append([n, xf])
	return out


func _test_aviator_base_body() -> void:
	var A := AviatorModelScript
	# Busto: spalle larghe, vita stretta.
	var widest := Vector4.ZERO
	var waist := INF
	for sec: Vector4 in A.TORSO_SECTIONS:
		if sec.y > widest.y:
			widest = sec
		if absf(sec.x) <= 0.1:
			waist = minf(waist, sec.y)
	_check(widest.x >= -0.65 and widest.x <= -0.3, "busto piu' largo alle spalle/petto (z %.2f)" % widest.x)
	_check(widest.y >= 1.25 * waist, "spalle almeno 25%% piu' larghe della vita (%.2f / %.2f)" % [widest.y, waist])
	for kind in [A.KIND_STEAMPUNK, A.KIND_HITECH]:
		var pivot := Node3D.new()
		var model := A.new(kind, A.PLAYER_PALETTE if kind == A.KIND_STEAMPUNK else A.palette_for(kind, 0))
		model.build(pivot)
		var suit := pivot.get_node_or_null("PressureSuit") as Node3D
		var torso := suit.get_node_or_null("Torso") as MeshInstance3D if suit != null else null
		_check(torso != null and torso.mesh is ArrayMesh, "%s: busto in un pezzo unico (Torso)" % kind)
		if suit != null:
			var sb := suit.transform * _rig_bounds(suit)
			_check(sb.position.x >= -0.75 and sb.end.x <= 0.75, "%s: tuta entro x +-0.75 (%s)" % [kind, sb])
		var body := _rig_bounds(pivot, ["WingLeft", "WingRight"])
		_check(body.size.z >= 3.7 and body.size.z <= 4.0, "%s: lunghezza da prono 3.7-4.0 m (%.2f)" % [kind, body.size.z])
		for ankle: Node3D in model._ankle_pivots:
			var boot := ankle.get_node_or_null("Boot") as MeshInstance3D
			_check(boot != null and boot.mesh is ArrayMesh, "%s: stivale modellato (Boot)" % kind)
			if boot != null:
				var bb := boot.transform * boot.mesh.get_aabb()
				_check(bb.end.z >= 0.35, "%s: punta dello stivale oltre la caviglia (%.2f)" % [kind, bb.end.z])
				_check(bb.size.y <= 0.32, "%s: stivale snello (%.2f)" % [kind, bb.size.y])
				_approx(bb.end.y, A.ANKLE_HEIGHT, 0.01, "%s: suola piatta a ANKLE_HEIGHT" % kind)
				# In volo (caviglia dritta) il tallone sporge sul dorso e il collo del piede resta
				# a filo dello stinco sul lato ventrale: nessuna gobba che sembri un tallone in basso.
				var in_shin := ankle.transform * bb
				_check(in_shin.position.y >= -0.10, "%s: collo del piede a filo dello stinco sul ventre (%.3f)" % [kind, in_shin.position.y])
				_check(in_shin.end.y >= 0.13, "%s: tallone sporgente sul dorso (%.3f)" % [kind, in_shin.end.y])
		var helmet := pivot.get_node_or_null("Helmet") as Node3D
		var shell := helmet.get_node_or_null("HelmetShell") as MeshInstance3D if helmet != null else null
		var visor_name := "SilverVisor" if kind == A.KIND_STEAMPUNK else "DarkVisor"
		var visor := helmet.get_node_or_null(visor_name) as MeshInstance3D if helmet != null else null
		_check(shell != null and visor != null, "%s: guscio e visiera del casco" % kind)
		if shell != null and visor != null:
			var hb := shell.transform * shell.mesh.get_aabb()
			var vb := visor.transform * visor.mesh.get_aabb()
			_check(hb.grow(0.03).encloses(vb), "%s: visiera a filo del guscio (%s in %s)" % [kind, vb, hb])
			_check(vb.get_center().z < 0.0, "%s: visiera sul lato del viso (-Z)" % kind)
			_check(hb.size.z > hb.size.x, "%s: casco a goccia (%.2f > %.2f)" % [kind, hb.size.z, hb.size.x])
			_check(visor.material_override == model._visor_material, "%s: visiera con il materiale runtime" % kind)
		pivot.free()


func _test_aviator_variant_details() -> void:
	var A := AviatorModelScript
	for kind in [A.KIND_STEAMPUNK, A.KIND_HITECH]:
		var pivot := Node3D.new()
		var model := A.new(kind, A.palette_for(kind, 3))
		model.build(pivot)
		var suit := pivot.get_node("PressureSuit") as Node3D
		var torso := suit.get_node("Torso") as MeshInstance3D
		var tb := torso.mesh.get_aabb().grow(0.08)
		var details := 0
		for c in suit.get_children():
			var mi := c as MeshInstance3D
			if mi == null or mi == torso:
				continue
			details += 1
			var centre := mi.transform * mi.mesh.get_aabb().get_center()
			_check(tb.has_point(centre), "%s: dettaglio %s aderente al busto (%s)" % [kind, mi.name, centre])
		_check(details >= 3, "%s: dettagli sul busto (%d)" % [kind, details])
		var engine := pivot.get_node("FlatpackEngine") as Node3D
		var body := engine.get_node_or_null("FlatpackBody") as MeshInstance3D
		_check(body != null and not (body.mesh is BoxMesh), "%s: motore arrotondato, non una scatola" % kind)
		if body != null:
			var bb := body.transform * body.mesh.get_aabb()
			var limit := AABB(-A.FLATPACK_SIZE * 0.5, A.FLATPACK_SIZE).grow(0.05)
			if kind == A.KIND_STEAMPUNK:
				_check(limit.encloses(bb), "%s: motore entro FLATPACK_SIZE (%s)" % [kind, bb])
			for n in ["Nozzle_L", "Nozzle_R", "PlumeOrigin"]:
				var node := engine.find_child(n, true, false) as Node3D
				_check(node != null and node.position.z >= bb.end.z - 0.06, "%s: %s in coda al motore" % [kind, n])
		pivot.free()


## Le mesh generate sono condivise tra aviatori (cambia solo il materiale): costruire un NPC costa poco.
func _test_aviator_meshes_shared() -> void:
	var A := AviatorModelScript
	_check(MeshLoftScript.loft([Vector4(0, 0.2, 0.1, 0), Vector4(1, 0.3, 0.2, 0)], 12) == MeshLoftScript.loft([Vector4(0, 0.2, 0.1, 0), Vector4(1, 0.3, 0.2, 0)], 12), "loft: stessi parametri, stessa mesh")
	_check(MeshLoftScript.loft([Vector4(0, 0.2, 0.1, 0), Vector4(1, 0.3, 0.2, 0)], 12) != MeshLoftScript.loft([Vector4(0, 0.2, 0.1, 0), Vector4(1, 0.3, 0.25, 0)], 12), "loft: parametri diversi, mesh diverse")
	for kind in [A.KIND_STEAMPUNK, A.KIND_HITECH]:
		var p1 := Node3D.new()
		var p2 := Node3D.new()
		A.new(kind, A.palette_for(kind, 0)).build(p1)
		A.new(kind, A.palette_for(kind, 5)).build(p2)
		for path in ["PressureSuit/Torso", "Helmet/HelmetShell", "WingRight/WingSegment_1/Membrane", "WingLeft/Primaries/Feather_2"]:
			var a := p1.get_node(path) as MeshInstance3D
			var b := p2.get_node(path) as MeshInstance3D
			_check(a.mesh == b.mesh, "%s: %s condivisa tra aviatori" % [kind, path])
			_check(a.material_override != b.material_override or path.ends_with("Feather_2") or path.contains("Membrane"), "%s: %s materiale per istanza" % [kind, path])
		p1.free()
		p2.free()


## Primaries solidale con WingSegment_2: stessa trasformazione relativa a riposo e in posa.
func _tip_rel(wing: Node3D) -> Transform3D:
	var seg := wing.get_node("WingSegment_2") as Node3D
	var tip := wing.get_node("Primaries") as Node3D
	return seg.transform.affine_inverse() * tip.transform


func _xf_close(a: Transform3D, b: Transform3D, tol: float) -> bool:
	return a.origin.distance_to(b.origin) <= tol and (a.basis.x - b.basis.x).length() <= tol \
		and (a.basis.y - b.basis.y).length() <= tol and (a.basis.z - b.basis.z).length() <= tol


func _test_primaries_follow_last_segment() -> void:
	# Giocatore: piega, picchiata e piena velocita' con onda di flessione.
	var p: Node3D = PlayerControllerScript.new()
	p.call("_build_visuals")
	var wings: Array = [p.find_child("WingLeft", true, false), p.find_child("WingRight", true, false)]
	var rest: Array = []
	for w: Node3D in wings:
		rest.append(_tip_rel(w))
	for cfg: Array in [[1.0, 0.0, 0.0], [0.0, 1.0, 0.0], [0.0, 0.0, 1.0], [0.5, 0.5, 0.5]]:
		p.set("_pitch_wing_closure", cfg[1])
		p.set("_wing_speed_k", cfg[2])
		p.set("_wing_flex_phase", 0.9)
		for i in range(wings.size()):
			p.call("_apply_wing_pose", wings[i], Vector3.ZERO, cfg[0], 0.0)
			var rel := _tip_rel(wings[i])
			_check(_xf_close(rel, rest[i], 0.005), "giocatore %s posa %s: remiganti solidali con l'ultimo segmento (%s vs %s)" % [(wings[i] as Node3D).name, cfg, rel, rest[i]])
	p.free()
	# NPC (anche hitech, con freccia a riposo diversa): posa in sosta con ali ripiegate.
	for kind in [AviatorModelScript.KIND_STEAMPUNK, AviatorModelScript.KIND_HITECH]:
		var npc: Node3D = AviatorNpcScript.new()
		npc.call("setup", {"index": 4, "group": "x", "kind": kind, "palette_index": 4, "speed": 20.0})
		npc.call("_set_pose_k", 0.0)
		var nw: Array = [npc.find_child("WingLeft", true, false), npc.find_child("WingRight", true, false)]
		var nrest: Array = []
		for w: Node3D in nw:
			nrest.append(_tip_rel(w))
		npc.call("_set_pose_k", 1.0)
		for i in range(nw.size()):
			_check(_xf_close(_tip_rel(nw[i]), nrest[i], 0.005), "NPC %s %s ripiegato: remiganti solidali con l'ultimo segmento" % [kind, (nw[i] as Node3D).name])
		npc.free()


## Piega e picchiata senza torsione dei segmenti attorno all'asse dell'ala (feedback 2026-12-10).
func _test_wing_folds_without_twist() -> void:
	var P := PlayerControllerScript
	for v in P.WING_DIVE_TWIST:
		_check(absf(float(v)) <= 0.05, "picchiata senza torsione (%.2f)" % float(v))
	for v in P.WING_FOLD_TWIST:
		_check(absf(float(v)) <= 0.05, "piega senza torsione (%.2f)" % float(v))


func _test_human_proportions() -> void:
	var A := AviatorModelScript
	var sole_z: float = A.HIP_Z + A.THIGH_LENGTH + A.SHIN_LENGTH + A.ANKLE_HEIGHT
	_approx(sole_z, 2.13, 0.02, "suola in piedi alla stessa quota di oggi")
	var height := sole_z - (-1.05 - 0.36)
	var leg := sole_z - A.HIP_Z
	_check(leg / height >= 0.47 and leg / height <= 0.55, "gambe circa meta' dell'altezza (%.2f)" % (leg / height))
	_approx(A.SHOULDER_Z, -0.60, 0.0001, "spalle sotto il casco")
	_approx(A.ENGINE_Z, -0.05, 0.0001, "motore sulla schiena, non sui fianchi")


func _check_standing_rig(player: Node, label: String) -> void:
	var animator: Variant = player.get("animator")
	_check(animator != null and int(animator.pose) == PilotAnimatorScript.Pose.STANDING, "%s: posa STANDING" % label)
	var rig := _rig_node(player, "BodyRig")
	var helmet := _rig_node(player, "Helmet")
	_check(rig != null and helmet != null, "%s: BodyRig e Helmet presenti" % label)
	if rig == null or helmet == null:
		return
	_approx(rig.rotation.x, PI * 0.5, 0.06, "%s: BodyRig verticale" % label)
	_check(rig.position.y >= 0.6, "%s: BodyRig sollevato sul pad (%.2f)" % [label, rig.position.y])
	_approx(helmet.rotation.x, -PI * 0.5, 0.06, "%s: casco contro-ruotato" % label)
	_check(is_equal_approx(float(player.get("last_pose").get("wing_fold", -1.0)), 1.0), "%s: ali ripiegate" % label)
	# Visiera rivolta in avanti lungo l'orizzonte del pilota.
	var visor := _rig_node(player, "SilverVisor")
	var fwd := -(player as Node3D).global_transform.basis.z
	if visor != null:
		var d := visor.global_position - helmet.global_position
		_check(d.dot(fwd) > 0.15 and absf(d.y) < 0.12, "%s: visiera guarda avanti (%s)" % [label, d])
	# Stivali appoggiati sulla superficie d'appoggio (pad o corona: punto di attracco - 1.4 m).
	var station := player.get("current_station") as Node3D
	if station != null:
		var surface_y: float = (station.call("get_dock_position") as Vector3).y - EcosystemModelScript.CROWN_DOCK_HEIGHT
		for ankle_name in ["AnkleLeft", "AnkleRight"]:
			var ankle := _rig_node(player, ankle_name)
			if ankle == null:
				_check(false, "%s: %s presente" % [label, ankle_name])
				continue
			var sole := ankle.global_transform * Vector3(0.0, AviatorModelScript.ANKLE_HEIGHT, 0.15)
			var gap := sole.y - surface_y
			_check(gap > -0.08 and gap < 0.15, "%s: suola %s sul pad (gap %.2f m)" % [label, ankle_name, gap])
			_check_foot_flat(ankle.global_transform.basis, -(player as Node3D).global_transform.basis.z, "%s: %s" % [label, ankle_name])
		# La testa sta sopra gli stivali.
		_check(helmet.global_position.y > surface_y + 2.0, "%s: casco in alto (pilota eretto)" % label)


func _test_pilot_standing_at_spawn() -> void:
	var player := _scene.get_node_or_null("Player")
	if player == null:
		_check(false, "Player presente")
		return
	for node_name in ["BodyRig", "LegLeft", "LegRight", "KneeLeft", "KneeRight", "ArmLeft", "ArmRight",
			"FlatpackEngine", "SilverVisor", "WingLeft", "WingRight", "PressureSuit", "Balloon"]:
		_check(_rig_node(player, node_name) != null, "nodo %s presente" % node_name)
	var rig := _rig_node(player, "BodyRig")
	if rig != null:
		for child_name in ["PressureSuit", "Helmet", "WingLeft", "WingRight", "FlatpackEngine"]:
			_check(rig.get_node_or_null(child_name) != null, "%s figlio di BodyRig" % child_name)
		_check(rig.get_parent().get_node_or_null("Balloon") != null, "Balloon resta figlio di Visual")
	_check_standing_rig(player, "spawn")


func _test_pilot_launch_and_landing() -> void:
	var player := _scene.get_node_or_null("Player")
	if player == null:
		_check(false, "Player presente")
		return
	var A := PilotAnimatorScript
	if int(player.get("state")) != 0:
		player.call("respawn")
	_check_standing_rig(player, "respawn")
	var station := player.get("current_station") as Node3D
	var animator: Variant = player.get("animator")
	var rig := _rig_node(player, "BodyRig")
	var helmet := _rig_node(player, "Helmet")
	var knee := _rig_node(player, "KneeLeft")
	var wing_seg := _rig_node(player, "WingLeft").get_node("WingSegment_0") as Node3D

	# Telemetria con stato e avanzamento della posa.
	var captured: Array = []
	var cb := func(d: Dictionary) -> void: captured.append(d)
	player.connect("telemetry_updated", cb)
	player.call("_emit_telemetry")
	player.disconnect("telemetry_updated", cb)
	_check(captured.size() == 1 and captured[0].has("pose_state") and captured[0].has("pose_progress"), "telemetria con pose_state/pose_progress")
	if captured.size() == 1:
		_check(int(captured[0]["pose_state"]) == A.Pose.STANDING, "telemetria: STANDING da attraccato")

	# Decollo: LAUNCHING immediato con stato di volo gia' attivo.
	player.call("launch")
	_check(int(player.get("state")) == 1 and int(animator.pose) == A.Pose.LAUNCHING, "launch() -> FLYING + LAUNCHING")
	var pose: Dictionary = animator.step(0.18)
	player.call("_apply_pose", pose)
	_check(float(pose["leg_bend"]) >= 0.45 and float(pose["body_y_offset"]) < A.STANDING_BODY_Y - 0.15, "salto: accovacciamento")
	_check(knee != null and knee.rotation.x < -0.8, "salto: ginocchio piegato nel rig (%.2f)" % (knee.rotation.x if knee else 0.0))
	_check(rig.position.y < A.STANDING_BODY_Y - 0.15, "salto: BodyRig abbassato")
	pose = animator.step(0.13)
	player.call("_apply_pose", pose)
	_check(float(pose["body_y_offset"]) > A.STANDING_BODY_Y + 0.10, "salto: slancio verso l'alto")
	for i in range(4):
		pose = animator.step(0.1)
	player.call("_apply_pose", pose)
	_check(int(animator.pose) == A.Pose.FLYING, "dopo ~0.65 s -> FLYING")
	_approx(rig.rotation.x, 0.0, 0.01, "volo: busto prono")
	_approx(helmet.rotation.x, 0.0, 0.01, "volo: casco allineato")
	_approx(float(pose["wing_fold"]), 0.0, 0.01, "volo: ali aperte")
	_approx(wing_seg.rotation.y, 0.12, 0.01, "volo: sezione alare in assetto di volo")

	# Atterraggio dal volo con la firma a un solo argomento.
	player.call("dock_at", station)
	_check(int(player.get("state")) == 0 and int(animator.pose) == A.Pose.LANDING, "dock_at(station) dal volo -> LANDING")
	pose = animator.step(0.18)
	player.call("_apply_pose", pose)
	_check(float(pose["wing_flare"]) >= 0.60, "atterraggio: flare alare (%.2f)" % float(pose["wing_flare"]))
	pose = animator.step(0.17)
	player.call("_apply_pose", pose)
	_check(float(pose["leg_bend"]) >= 0.50 and float(pose["body_y_offset"]) < A.STANDING_BODY_Y - 0.15, "atterraggio: ammortizzazione")
	for i in range(3):
		pose = animator.step(0.1)
	player.call("_apply_pose", pose)
	player.set("last_pose", pose)
	_check(int(animator.pose) == A.Pose.STANDING, "dopo ~0.60 s -> STANDING")
	_approx(rig.rotation.x, PI * 0.5, 0.01, "atterraggio concluso: busto verticale")
	_approx(float(pose["wing_fold"]), 1.0, 0.01, "atterraggio concluso: ali ripiegate")
	_check(absf(wing_seg.rotation.y - 1.45) < 0.01, "ali ripiegate dietro la schiena")

	# Decollo a meta' atterraggio: nessuno stato bloccato.
	player.call("launch")
	player.call("dock_at", station)
	animator.step(0.2)
	player.call("launch")
	_check(int(animator.pose) == A.Pose.LAUNCHING, "launch durante LANDING -> LAUNCHING")
	var ok := true
	for i in range(8):
		pose = animator.step(0.1)
		player.call("_apply_pose", pose)
		ok = ok and _pose_finite(pose) and not is_nan(rig.rotation.x)
	_check(ok and int(animator.pose) == A.Pose.FLYING, "salto interrotto concluso in volo senza NaN")

	# Respawn: subito in piedi, anche partendo dal volo.
	player.call("_die", SuitSystemsScript.Status.OVERHEAT)
	player.call("respawn")
	_check_standing_rig(player, "respawn dopo morte")


# --- Ecosistema nella scena --------------------------------------------------------

func _organisms() -> Array:
	var root := _scene.get_node_or_null("Ecosystem")
	return root.get_children() if root != null else []


func _test_ecosystem_scene_crowns() -> void:
	var root := _scene.get_node_or_null("Ecosystem")
	_check(root != null, "Main/Ecosystem presente")
	if root == null:
		return
	var eco := _ecosystem()
	var orgs := _organisms()
	_check(orgs.size() == eco.organisms.size(), "tutti gli organismi istanziati (%d/%d)" % [orgs.size(), eco.organisms.size()])
	var kinds := {}
	for org in orgs:
		var o := org as Node3D
		var kind := str(o.get("organism_kind"))
		var r := float(o.get("radius_m"))
		kinds[kind] = true
		var crown := EcosystemModelScript.crown_top_y(kind, r)
		_approx(float(o.get("crown_top_y")), crown, 0.0001, "%s: corona coerente" % o.name)
		var dock: Vector3 = o.call("get_dock_position")
		_approx(dock.y - o.global_position.y, crown + EcosystemModelScript.CROWN_DOCK_HEIGHT, 0.001, "%s: attracco sulla sommita'" % o.name)
		_check(Vector2(dock.x - o.global_position.x, dock.z - o.global_position.z).length() < 0.001, "%s: attracco sull'asse della cupola" % o.name)
		var body := o.get_node_or_null("CrownBody") as StaticBody3D
		var area := o.get_node_or_null("DockArea") as Area3D
		_check(body != null and area != null, "%s: CrownBody e DockArea presenti" % o.name)
		if body == null or area == null:
			continue
		var bshape := body.get_child(0) as CollisionShape3D
		var bcyl := bshape.shape as CylinderShape3D
		_approx(bshape.position.y + bcyl.height * 0.5, crown, 0.001, "%s: collider a filo corona" % o.name)
		_approx(bcyl.radius, clampf(r * 0.72, 3.0, 18.0), 0.001, "%s: raggio collider" % o.name)
		var ashape := area.get_child(0) as CollisionShape3D
		var acyl := ashape.shape as CylinderShape3D
		_check(ashape.position.y >= crown, "%s: DockArea centrata sulla sommita'" % o.name)
		_approx(ashape.position.y - acyl.height * 0.5, crown - 1.0, 0.001, "%s: DockArea da corona - 1 m" % o.name)
		_approx(ashape.position.y + acyl.height * 0.5, crown + FloatingOrganismScript.DOCK_ZONE_ABOVE, 0.001, "%s: DockArea fino a corona + 5 m" % o.name)
		_check(acyl.radius >= 6.5 and acyl.radius >= r * 0.85 - 0.001, "%s: DockArea comoda (%.1f m)" % [o.name, acyl.radius])
		_check(area.monitoring and not area.monitorable, "%s: DockArea monitoring" % o.name)
		_check(o.global_position.is_finite() and (o.call("get_drift_velocity") as Vector3).is_finite(), "%s: posizione e deriva finite" % o.name)
		if kind == EcosystemModelScript.KIND_HARVESTER:
			_check(o.get_node_or_null("CrownRing") != null, "%s: anello d'ottone sulla corona" % o.name)
			_check(not bool(o.get("is_safe_respawn")), "%s: harvester non e' punto di respawn" % o.name)
		else:
			_check(o.get_node_or_null("CrownMembrane") != null, "%s: membrana sulla corona" % o.name)
	_check(kinds.has("wild_floater") and kinds.has("harvester"), "wild floaters e harvesters in scena")
	# _process robusto con delta non validi.
	if not orgs.is_empty():
		var o0 := orgs[0] as Node3D
		var before := o0.position
		for bad in [NAN, INF, -1.0, 0.0]:
			o0.call("_process", bad)
		_check(o0.position == before, "delta non validi ignorati")


func _pick_organism(kind: String, want_small: bool, want_large: bool) -> Node3D:
	var best: Node3D = null
	for org in _organisms():
		var o := org as Node3D
		if str(o.get("organism_kind")) != kind:
			continue
		var r := float(o.get("radius_m"))
		if best == null or (want_small and r < float(best.get("radius_m"))) or (want_large and r > float(best.get("radius_m"))):
			best = o
	return best


func _test_organisms_wind_scene() -> void:
	var player := _scene.get_node_or_null("Player") as Node3D
	var root := _scene.get_node_or_null("Ecosystem")
	if player == null or root == null:
		_check(false, "Player ed Ecosystem presenti")
		return
	var orgs: Array = root.get_children()
	_check(orgs.size() >= 10, "organismi in scena (%d)" % orgs.size())
	var weathered := 0
	for org: Node3D in orgs:
		if org.get("_weather") != null:
			weathered += 1
	_check(weathered == orgs.size(), "celle meteo passate a tutti gli organismi (%d/%d)" % [weathered, orgs.size()])
	# Avanzano sottovento e trascinano tentacoli e reti all'indietro (LOD spento: animazione piena).
	for org: Node3D in orgs:
		org.set("lod_target", null)
		var x0 := org.position.x + float(org.get("_wrap_shift_x"))
		for i in range(20):
			org.call("_process", 0.1)
		var dx := org.position.x + float(org.get("_wrap_shift_x")) - x0
		_check(dx > 3.0 * 2.0 * 0.86, "%s avanza verso +X (%.1f m in 2 s)" % [org.name, dx])
		var tz := 0.0
		var n := 0
		for child in org.get_children():
			if str(child.name).begins_with("Tentacle_") or str(child.name).begins_with("HarvestNet_"):
				tz += (child as Node3D).rotation.z
				n += 1
		_check(n > 0 and tz / float(n) < -0.1, "%s: scia all'indietro (rot_z media %.3f)" % [org.name, tz / float(maxi(n, 1))])
		org.set("lod_target", player)
	# Ricircolo congelato con il pilota posato, ripreso dopo il decollo.
	var org: Node3D = null
	for o: Node3D in orgs:
		if str(o.get("organism_kind")) == EcosystemModelScript.KIND_WILD_FLOATER and str(o.get("group_id")).is_empty():
			org = o
			break
	if org == null:
		_check(false, "floater singolo presente")
		return
	var spec: Dictionary = org.call("get_spec")
	var t_cross := -1.0
	for i in range(1, 4000):
		var t := float(i) * 0.5
		var a := EcosystemModelScript.compute_position(spec, t)
		var b := EcosystemModelScript.compute_position(spec, t + 1.0)
		if EcosystemModelScript.corridor_wrap_shift(a.x) != EcosystemModelScript.corridor_wrap_shift(b.x):
			t_cross = t
			break
	_check(t_cross > 0.0, "il floater raggiunge il bordo del corridoio")
	if t_cross <= 0.0:
		return
	org.set("_time", t_cross)
	org.call("_process", 0.001)
	var shift0 := float(org.get("_wrap_shift_x"))
	if int(player.get("state")) != 1:
		player.call("launch")
	player.call("dock_at", org, true)
	_check(bool(org.get("has_docked_pilot")), "pilota posato: ricircolo congelato")
	var max_jump := 0.0
	var prev := player.global_position
	for i in range(30):
		org.call("_process", 0.1)
		player.call("_process_docked", 0.1)
		max_jump = maxf(max_jump, player.global_position.distance_to(prev))
		prev = player.global_position
	_approx(float(org.get("_wrap_shift_x")), shift0, 0.0, "nessun ricircolo sotto i piedi del pilota")
	_check(max_jump < 2.0, "il pilota segue la deriva senza teletrasporti (passo max %.2f m)" % max_jump)
	player.call("launch")
	_check(not bool(org.get("has_docked_pilot")), "decollo: ricircolo riattivato")
	org.call("_process", 0.1)
	_approx(absf(float(org.get("_wrap_shift_x")) - shift0), EcosystemModelScript.CORRIDOR_SPAN_M, 0.001, "dopo il decollo il gruppo rientra dal bordo sopravento")
	player.call("respawn")
	_check(not bool(org.get("has_docked_pilot")), "respawn: nessun pilota sul floater")


func _test_dock_on_organisms() -> void:
	var player := _scene.get_node_or_null("Player")
	if player == null:
		_check(false, "Player presente")
		return
	var A := PilotAnimatorScript
	if int(player.get("state")) != 0:
		player.call("respawn")
	var habitat := player.get("last_station") as Node3D
	_check(habitat != null and habitat.get("organism_kind") == null, "respawn iniziale su un habitat")
	var animator: Variant = player.get("animator")
	var suit: Variant = player.get("suit")
	var cases := [
		["small_floater", _pick_organism(EcosystemModelScript.KIND_WILD_FLOATER, true, false)],
		["large_floater", _pick_organism(EcosystemModelScript.KIND_WILD_FLOATER, false, true)],
		["harvester", _pick_organism(EcosystemModelScript.KIND_HARVESTER, false, false)],
	]
	_check(float((cases[0][1] as Node3D).get("radius_m")) <= 6.0, "floater piccolo disponibile")
	_check(float((cases[1][1] as Node3D).get("radius_m")) >= 20.0, "floater molto grande disponibile")
	for c in cases:
		var label: String = c[0]
		var org := c[1] as Node3D
		if org == null:
			_check(false, "%s presente" % label)
			continue
		var is_harvester := str(org.get("organism_kind")) == EcosystemModelScript.KIND_HARVESTER
		player.call("launch")
		_check(int(player.get("state")) == 1, "%s: in volo prima dell'attracco" % label)
		player.call("dock_at", org)
		_check(int(player.get("state")) == 0 and player.get("current_station") == org, "%s: DOCKED sulla corona" % label)
		_check(int(animator.pose) == A.Pose.LANDING, "%s: animazione LANDING" % label)
		var pose: Dictionary = {}
		for i in range(8):
			pose = animator.step(0.1)
		player.call("_apply_pose", pose)
		player.set("last_pose", pose)
		_check_standing_rig(player, label)
		_check(player.get("last_station") == habitat, "%s: last_station resta l'habitat" % label)
		# Telemetria del tipo di stazione.
		var captured: Array = []
		var cb := func(d: Dictionary) -> void: captured.append(d)
		player.connect("telemetry_updated", cb)
		player.call("_emit_telemetry")
		player.disconnect("telemetry_updated", cb)
		_check(captured.size() == 1 and str(captured[0].get("docked_kind", "")) == str(org.get("organism_kind")), "%s: docked_kind in telemetria" % label)
		# Deriva: l'organismo si muove e il pilota posato lo segue.
		suit.energy = 40.0
		suit.oxygen = 40.0
		suit.balloon_gas = 30.0
		suit.suit_heat = 60.0
		suit.acid_wear = 50.0
		var start := (player as Node3D).global_position
		org.call("_process", 3.0)
		player.call("_process_docked", 1.0)
		var dock: Vector3 = org.call("get_dock_position")
		_check((player as Node3D).global_position.distance_to(dock) < 0.001, "%s: il pilota segue la corona" % label)
		_check((player as Node3D).global_position.distance_to(start) > 0.5, "%s: deriva seguita (%.2f m)" % [label, (player as Node3D).global_position.distance_to(start)])
		_check(float(suit.oxygen) > 40.0 and float(suit.balloon_gas) > 30.0 and float(suit.suit_heat) < 60.0, "%s: O2 e gas crescono, calore cala" % label)
		if is_harvester:
			_check(float(suit.energy) > 40.0 and float(suit.acid_wear) < 50.0, "harvester: energia ricaricata e acido riparato")
		else:
			_approx(float(suit.energy), 40.0, 0.0001, "%s: energia invariata" % label)
		# Salto dalla corona: FLYING con la deriva orizzontale ereditata.
		var drift: Vector3 = org.call("get_drift_velocity")
		var fwd := -(player as Node3D).global_transform.basis.z
		player.call("launch")
		_check(int(player.get("state")) == 1 and int(animator.pose) == A.Pose.LAUNCHING, "%s: salto -> FLYING + LAUNCHING" % label)
		var v: Vector3 = player.get("velocity")
		var expected := fwd * 22.0 + Vector3.UP * 3.5 + Vector3(drift.x, 0.0, drift.z)
		_check(v.distance_to(expected) < 0.01, "%s: deriva sommata al salto (%s vs %s)" % [label, v, expected])
		player.call("dock_at", org, true)
	player.call("launch")
	player.call("respawn")
	_check(player.get("current_station") == habitat and int(player.get("state")) == 0, "respawn sull'habitat sicuro")


func _test_ecosystem_radar_hud() -> void:
	var hud := _scene.get_node_or_null("HUD")
	if hud == null:
		_check(false, "HUD presente")
		return
	var orgs := _organisms()
	_check((hud.get("organisms") as Array).size() == orgs.size(), "organismi passati all'HUD")
	_check((hud.get("_markers") as Array).size() == (hud.get("stations") as Array).size(), "marker testuali solo per gli habitat")
	var radar: Variant = hud.get("radar_minimap")
	hud.call("_update_radar", {"position": Vector3(0.0, 480.0, 0.0), "heading_deg": 0.0, "atmo": {"wind_speed_ms": 60.0}})
	var blips: Array = radar.last_organism_blips
	_check(blips.size() == orgs.size(), "un blip per organismo (%d)" % blips.size())
	var kinds := {}
	for b in blips:
		kinds[str(b["kind"])] = true
		_check(b.has("offset") and b.has("clamped") and b.has("radius_m") and b.has("delta_glyph") and b.has("color"), "blip completo")
	_check(kinds.has("wild_floater") and kinds.has("harvester"), "blip di entrambi i tipi")
	_check(RadarMinimapScript.organism_blip_px(24.0) > RadarMinimapScript.organism_blip_px(5.0), "blip proporzionale alla taglia")
	_check(not is_nan(RadarMinimapScript.organism_blip_px(NAN)), "blip con raggio NaN")
	# Radar senza organismi (firma precedente) ancora valida.
	radar.update_radar(Vector3.ZERO, 0.0, [], [], 0.0)
	_check((radar.last_organism_blips as Array).is_empty(), "firma retrocompatibile senza organismi")
	hud.call("_update_radar", {"position": Vector3(0.0, 480.0, 0.0), "heading_deg": 0.0, "atmo": {}})
	var alarm: Label = hud.get("_alarm_label")
	var base := {"state": 0, "atmo": {}, "station_name": "Leviathan Floater"}
	var wf := base.duplicate()
	wf["docked_kind"] = "wild_floater"
	hud.call("_update_alarms", wf)
	_check(alarm.text.contains("PERCHED ON Leviathan Floater (O2 + gas | no energy) [SPACE/F to jump]"), "avviso posa su wild floater")
	var tr := base.duplicate()
	tr["docked_kind"] = "harvester"
	tr["station_name"] = "Mercer Herd 1"
	hud.call("_update_alarms", tr)
	_check(alarm.text.contains("DOCKED ON HARVESTER Mercer Herd 1 (resupply) [SPACE/F to jump]"), "avviso attracco su harvester")
	var hb := base.duplicate()
	hb["docked_kind"] = "habitat"
	hb["station_name"] = "Windward Rest"
	hud.call("_update_alarms", hb)
	_check(alarm.text.contains("DOCKED - Windward Rest (resupply) [SPACE/F to take off]"), "avviso habitat invariato")
	var fly := {"state": 1, "atmo": {}, "pad_zone_name": "Sulphur Flock 1", "pad_zone_kind": "wild_floater"}
	hud.call("_update_alarms", fly)
	_check(alarm.text.contains("CROWN OF Sulphur Flock 1") and alarm.text.contains("no energy"), "avvicinamento a un wild floater")
	fly["pad_zone_kind"] = "harvester"
	hud.call("_update_alarms", fly)
	_check(alarm.text.contains("HARVESTER RING Sulphur Flock 1"), "avvicinamento a un harvester")
	fly["pad_zone_kind"] = "habitat"
	hud.call("_update_alarms", fly)
	_check(alarm.text.contains("PAD ZONE Sulphur Flock 1"), "avvicinamento a un habitat invariato")
	# Gli avvisi piu' lunghi restano dentro il viewport.
	var root_ctrl := hud.get_node_or_null("HudRoot") as Control
	if root_ctrl != null:
		var bounds := root_ctrl.get_viewport_rect()
		for n in ["AlarmLabel", "MessageLabel", "HintLabel", "TelemetryPanel", "BarsPanel"]:
			var ctl := root_ctrl.get_node_or_null(n) as Control
			if ctl != null:
				_check(_rect_inside(ctl.get_global_rect(), bounds), "%s dentro il viewport" % n)


# --- Fase 1 nella scena ------------------------------------------------------------

func _test_flight_effects_scene() -> void:
	var player := _scene.get_node_or_null("Player") as Node3D
	if player == null:
		_check(false, "Player presente")
		return
	var fx := player.get_node_or_null("FlightEffects")
	_check(fx != null, "FlightEffects figlio del pilota")
	if fx == null:
		return
	for tip in ["WingTipLeft", "WingTipRight"]:
		_check(_rig_node(player, tip) != null, "%s sulla punta dell'ala" % tip)
	_check(_rig_node(player, "PlumeOrigin") != null, "origine della scia del motore")
	if int(player.get("state")) != 0:
		player.call("respawn")
	var habitat := player.get("current_station") as Node3D
	player.call("launch")
	for i in range(20):
		player.global_position += Vector3(0.0, 0.0, -1.2)
		fx.call("update_effects", 0.016, {"state": 1, "airspeed": 60.0, "roll_input": 0.5, "density_factor": 1.0, "thrust": 1.0})
	var left: Array = fx.get("trail_points_left")
	var right: Array = fx.get("trail_points_right")
	_check(left.size() >= 10 and right.size() >= 10, "scie popolate ad alta velocita' (%d, %d)" % [left.size(), right.size()])
	_check(left.size() <= FlightEffectsScript.TRAIL_MAX_POINTS, "scia limitata a TRAIL_MAX_POINTS")
	_check(fx.plume_active, "scia del motore in volo con spinta")
	var mesh := (fx.get("wing_trail_left") as MeshInstance3D).mesh as ImmediateMesh
	_check(mesh.get_surface_count() == 1, "nastro della scia costruito")
	# Telemetria di assetto in volo.
	var basis0 := player.global_transform.basis
	player.global_transform.basis = Basis.from_euler(Vector3(deg_to_rad(10.0), 0.0, 0.0))
	player.call("_emit_telemetry")
	var tele: Dictionary = player.get("last_telemetry")
	_approx(float(tele.get("pitch_deg", 0.0)), 10.0, 0.05, "pitch_deg in telemetria")
	player.global_transform.basis = Basis.from_euler(Vector3(0.0, 0.0, deg_to_rad(-30.0)))
	player.call("_emit_telemetry")
	tele = player.get("last_telemetry")
	_approx(float(tele.get("roll_deg", 0.0)), 30.0, 0.05, "roll_deg positivo con ala destra giu'")
	_check(tele.has("roll_input") and tele.has("decon_active"), "roll_input e decon_active in telemetria")
	player.global_transform.basis = basis0
	# Attracco: scie svuotate, motore spento.
	player.call("dock_at", habitat)
	_check((fx.get("trail_points_left") as Array).is_empty() and (fx.get("trail_points_right") as Array).is_empty(), "dock_at svuota le scie")
	_check(mesh.get_surface_count() == 0, "mesh della scia ripulita")
	var suit: Variant = player.get("suit")
	suit.acid_wear = 0.8
	_check(bool(player.call("is_decon_active")), "decontaminazione su habitat con acido > 0.5")
	player.call("_emit_telemetry")
	fx.call("update_effects", 0.016, player.get("last_telemetry"))
	_check((fx.get("decon_steam") as CPUParticles3D).emitting and not fx.plume_active, "vapore su habitat, motore spento")
	suit.acid_wear = 0.0
	_check(not bool(player.call("is_decon_active")), "nessuna decontaminazione senza usura")
	var floater := _pick_organism(EcosystemModelScript.KIND_WILD_FLOATER, false, true)
	var harvester := _pick_organism(EcosystemModelScript.KIND_HARVESTER, false, false)
	if floater != null and harvester != null:
		player.call("launch")
		player.call("dock_at", floater, true)
		suit.acid_wear = 0.8
		player.call("_emit_telemetry")
		fx.call("update_effects", 0.016, player.get("last_telemetry"))
		_check(not bool(player.call("is_decon_active")) and not (fx.get("decon_steam") as CPUParticles3D).emitting, "niente vapore su wild floater")
		player.call("launch")
		player.call("dock_at", harvester, true)
		_check(bool(player.call("is_decon_active")), "vapore su harvester (acid_repair > 0)")
		suit.acid_wear = 0.0
	# Respawn: scie svuotate.
	player.call("launch")
	for i in range(8):
		player.global_position += Vector3(0.0, 0.0, -1.2)
		fx.call("update_effects", 0.016, {"state": 1, "airspeed": 60.0, "thrust": 1.0})
	player.call("respawn")
	_check((fx.get("trail_points_left") as Array).is_empty(), "respawn svuota le scie")
	_check(player.get("current_station") == habitat, "di nuovo sull'habitat")


func _hud_rect(c: Control, vp: Vector2) -> Rect2:
	var a := Vector2(c.anchor_left, c.anchor_top) * vp + Vector2(c.offset_left, c.offset_top)
	var b := Vector2(c.anchor_right, c.anchor_bottom) * vp + Vector2(c.offset_right, c.offset_bottom)
	return Rect2(a, b - a)


func _test_hud_phase1_layout() -> void:
	var hud := _scene.get_node_or_null("HUD")
	var root_ctrl := hud.get_node_or_null("HudRoot") as Control if hud != null else null
	if root_ctrl == null:
		_check(false, "HudRoot presente")
		return
	_check(root_ctrl.get_child(0).name == "VisorOverlay", "VisorOverlay primo figlio (dietro ai pannelli)")
	_check(root_ctrl.get_child(root_ctrl.get_child_count() - 1).name == "PauseMenu", "PauseMenu ultimo figlio (sopra tutto)")
	var names := ["InstrumentPanel", "CompassLabel", "TargetLabel", "AlarmLabel", "MessageLabel", "HintLabel"]
	# Stretch canvas_items con aspetto keep: l'HUD e' sempre impaginato a 1600x900 (1920x1080 come controllo).
	for vp in [Vector2(1600.0, 900.0), Vector2(1920.0, 1080.0)]:
		var rects := {}
		for n in names:
			var c := root_ctrl.get_node_or_null(n) as Control
			_check(c != null, "%s presente" % n)
			if c == null:
				continue
			rects[n] = _hud_rect(c, vp)
			_check(_rect_inside(rects[n], Rect2(Vector2.ZERO, vp)), "%s dentro %s (%s)" % [n, vp, rects[n]])
		if rects.size() == names.size():
			for i in range(names.size()):
				for j in range(i + 1, names.size()):
					_check(not (rects[names[i]] as Rect2).intersects(rects[names[j]]), "%s e %s separati a %s" % [names[i], names[j], vp])
		_check((rects.get("InstrumentPanel", Rect2()) as Rect2).size.is_equal_approx(Vector2(248.0, vp.y - 16.0)), "pannello 248 x tutta altezza a %s" % vp)
	for gone in ["TelemetryPanel", "BarsPanel", "FlightInstruments"]:
		_check(root_ctrl.get_node_or_null(gone) == null, "niente %s separato" % gone)
	var hint := root_ctrl.get_node_or_null("HintLabel") as Label
	_check(hint.text == "[H] help", "in basso solo il rimando [H] help")
	_check(hint.get_combined_minimum_size().x <= hint.offset_right - hint.offset_left, "riga di aiuto dentro la sua area (%.0f px)" % hint.get_combined_minimum_size().x)
	# Strumenti alimentati dalla telemetria reale.
	var player := _scene.get_node_or_null("Player")
	var saved_vel: Vector3 = player.get("velocity")
	player.set("velocity", Vector3(4.0, 2.0, -1.0))
	player.call("_emit_telemetry")
	player.set("velocity", saved_vel)
	var dash: Variant = hud.get("cockpit_dashboard")
	var tele: Dictionary = player.get("last_telemetry")
	_approx(float(tele["vertical_speed"]), 6.0, 0.0001, "telemetria: vario in m/s di quota reale (2 m/s di mondo x 3)")
	hud.call("on_telemetry", tele)
	_approx(float(dash.vertical_speed), float(tele["vertical_speed"]), 0.0001, "variometro dalla telemetria")
	_approx(float(dash.alt_km), float(tele["alt_km"]), 0.0001, "altimetro dalla telemetria")
	_check(dash.is_flying == (int(tele["state"]) == 1), "stato di volo nel cruscotto")


func _test_target_cycling() -> void:
	var hud := _scene.get_node_or_null("HUD")
	if hud == null:
		_check(false, "HUD presente")
		return
	var stations: Array = hud.get("stations")
	var targets: Array = hud.get("nav_targets")
	var orgs := _organisms()
	var herds := {}
	var expected := stations.size()
	for o in orgs:
		if str(o.get("organism_kind")) == "harvester":
			if not herds.has(str(o.get("group_id"))):
				herds[str(o.get("group_id"))] = true
				expected += 1
		elif str(o.get("group_id")).is_empty() or float(o.get("radius_m")) >= 15.0:
			expected += 1
	_check(targets.size() == expected, "bersagli navigabili (%d/%d)" % [targets.size(), expected])
	for i in range(stations.size()):
		_check(targets[i] == stations[i], "habitat per primi")
	var leaders := 0
	for t in targets:
		if str(t.get("organism_kind")) == "harvester":
			leaders += 1
	_check(leaders == herds.size() and leaders >= 2, "un leader per mandria (%d)" % leaders)
	_check(int(hud.get("selected_target_index")) == -1 and hud.call("get_selected_target") == null, "nessun bersaglio all'avvio")
	var tlabel: Label = hud.get("_target_label")
	var tmarker: Label = hud.get("_target_marker")
	var markers: Array = hud.get("_markers")
	var radar: Variant = hud.get("radar_minimap")
	var player := _scene.get_node_or_null("Player")
	player.call("_emit_telemetry")
	var first: Node3D = hud.call("cycle_target")
	_check(first == stations[0], "TAB: primo bersaglio = primo habitat")
	_check(tlabel.text.begins_with("TARGET: %s |" % str(first.get("display_name"))), "bersaglio sotto la bussola (%s)" % tlabel.text)
	_check(str(radar.last_selected_blip.get("name", "")) == str(first.get("display_name")), "mirino sul radar")
	_check((markers[0] as Label).text.begins_with(HudControllerScript.TARGET_PREFIX), "marker dell'habitat evidenziato")
	_check(not (markers[1] as Label).text.begins_with(HudControllerScript.TARGET_PREFIX), "altri marker normali")
	_check(not tmarker.visible, "marker dedicato nascosto per un habitat")
	var seen_organism := false
	var steps := 0
	var current: Node3D = first
	while current != null and steps < 90:
		current = hud.call("cycle_target")
		steps += 1
		if current != null and not stations.has(current):
			if not seen_organism:
				seen_organism = true
				_check(tmarker.visible and tmarker.text.begins_with(HudControllerScript.TARGET_PREFIX + str(current.get("display_name"))), "marker dedicato per un organismo")
				var vp := (hud.get_node("HudRoot") as Control).get_viewport_rect().size
				_check(_rect_inside(Rect2(tmarker.position, tmarker.size), Rect2(Vector2.ZERO, vp)), "marker del bersaglio dentro il viewport")
				_check(not Rect2(tmarker.position, tmarker.size).intersects(radar.get_global_rect()), "marker del bersaglio lontano dal radar")
	_check(seen_organism, "il ciclo raggiunge gli organismi")
	_check(steps == targets.size(), "dopo l'ultimo bersaglio torna a nessuno (%d passi)" % steps)
	_check(int(hud.get("selected_target_index")) == -1 and tlabel.text.is_empty() and (radar.last_selected_blip as Dictionary).is_empty() and not tmarker.visible, "deselezione completa")
	for m in markers:
		_check(not (m as Label).text.begins_with(HudControllerScript.TARGET_PREFIX), "nessun marker evidenziato")
	_check(HudControllerScript.clock_direction(0.0, Vector3.ZERO, Vector3(0, 0, -10)) == 12, "bersaglio davanti: ore 12")
	var tc := HudControllerScript.TARGET_COLOR
	_check(tc.r > 0.9 and tc.g < 0.3 and tc.b < 0.3, "bersaglio in rosso (%s)" % tc)
	_check(tlabel.get_theme_color("font_color") == tc, "etichetta del bersaglio in rosso")
	var H := HudControllerScript
	_check(H.altitude_delta_text(1.34, 5000.0) == "+1.3 km", "lontano: dislivello in km (%s)" % H.altitude_delta_text(1.34, 5000.0))
	_check(H.altitude_delta_text(-0.34, 1000.0) == "-0.3 km", "a 1000 m ancora in km")
	_check(H.altitude_delta_text(0.25, 800.0) == "+83 m", "entro 1000 m: dislivello in metri del mondo 3D, 333 m/km (%s)" % H.altitude_delta_text(0.25, 800.0))
	_check(H.altitude_delta_text(-0.0421, 120.0) == "-14 m", "entro 1000 m: metri negativi")
	_check(H.altitude_delta_text(0.0, 50.0) == "+0 m", "stessa quota: +0 m")
	_check(HudControllerScript.clock_direction(0.0, Vector3.ZERO, Vector3(10, 0, 0)) == 3, "bersaglio a destra: ore 3")
	_check(HudControllerScript.clock_direction(90.0, Vector3.ZERO, Vector3(10, 0, 0)) == 12, "muso a Est: bersaglio a Est davanti")
	_check(HudControllerScript.clock_direction(NAN, Vector3.ZERO, Vector3(1, 0, 0)) == 12, "heading NaN gestito")
	# Bersaglio invalidato: saltato senza errori.
	var ghost := Node3D.new()
	targets.append(ghost)
	ghost.free()
	for i in range(targets.size()):
		hud.call("cycle_target")
	_check(int(hud.get("selected_target_index")) == -1, "nodi non validi saltati")
	targets.pop_back()


func _test_pause_menu_scene() -> void:
	var hud := _scene.get_node_or_null("HUD")
	var audio := _scene.get_node_or_null("ProceduralAudio")
	if hud == null or audio == null:
		_check(false, "HUD e audio presenti")
		return
	var menu: Variant = hud.get("pause_menu")
	_check(menu != null and menu.audio_ref == audio, "menu pausa collegato a ProceduralAudio")
	_check(hud.process_mode == Node.PROCESS_MODE_ALWAYS, "HUD attivo in pausa (ESC)")
	var vol0 := float(audio.get("master_volume"))
	menu.volume_slider.value = 0.55
	_approx(float(audio.get("master_volume")), 0.55, 0.0001, "slider -> volume della scena")
	menu.mute_button.pressed.emit()
	_check(not bool(audio.get("enabled")), "muto sulla scena")
	menu.mute_button.pressed.emit()
	_check(bool(audio.get("enabled")), "audio riattivato")
	audio.call("set_master_volume", vol0)
	# Atterraggi contati dal segnale docked.
	var player := _scene.get_node_or_null("Player")
	var before := int(menu.stats["landings_total"])
	var tr_before := int(menu.stats["landings_harvester"])
	var harvester := _pick_organism(EcosystemModelScript.KIND_HARVESTER, false, false)
	player.call("launch")
	player.call("dock_at", harvester)
	_check(int(menu.stats["landings_total"]) == before + 1 and int(menu.stats["landings_harvester"]) == tr_before + 1, "atterraggio su harvester contato")
	player.call("launch")
	player.call("respawn")
	_check(int(menu.stats["landings_habitat"]) >= 1, "atterraggi su habitat contati")
	# Pausa reale dell'albero e ripresa.
	_check(menu.toggle_paused() and paused and menu.visible, "ESC: gioco in pausa")
	_check((menu.stats_label as Label).text.contains("SESSION STATISTICS"), "statistiche nel menu")
	var resumed := [false]
	var cb := func() -> void: resumed[0] = true
	menu.resume_requested.connect(cb)
	menu.resume_button.pressed.emit()
	menu.resume_requested.disconnect(cb)
	_check(not paused and not menu.visible and resumed[0], "Riprendi: gioco ripreso")
	menu.set_paused(true)
	menu.set_paused(false)
	_check(not paused, "albero non in pausa a fine test")


# --- Playtest polish: bilanciamento, audio, cruscotto, marker, pallone O2 -------------

func _test_suit_relaxed_balance() -> void:
	var S := SuitSystemsScript
	# Risorse 3 volte piu' durature per la scala verticale 3x (salite e discese piu' lunghe).
	_approx(S.IDLE_ENERGY_RATE, 0.02 / 3.0, 0.000001, "IDLE_ENERGY_RATE 0.02 / 3")
	_approx(S.THRUST_ENERGY_RATE, 0.24 / 3.0, 0.000001, "THRUST_ENERGY_RATE 0.24 / 3")
	_approx(S.OXYGEN_RATE, 0.15 / 3.0, 0.000001, "OXYGEN_RATE 0.15 / 3")
	_check(100.0 / S.OXYGEN_RATE > 1800.0, "autonomia O2 > 30 min (%.0f s)" % (100.0 / S.OXYGEN_RATE))
	var m := _model()
	# Spinta piena a 55 km (nessun carico termico): autonomia di energia > 350 s.
	var suit := S.new()
	var t := 0.0
	while suit.energy > 0.0 and t < 1000.0 and suit.status == S.Status.ALIVE:
		suit.step(0.5, m.sample(55.0), 1.0, false, false)
		t += 0.5
	_check(t > 350.0, "autonomia energia a spinta piena > 350 s (%.0f s)" % t)
	# Equilibrio termico invariato: passivo + attivo compensano fino a ~107 C.
	var cap := S.PASSIVE_COOLING + S.ACTIVE_COOLING_MAX
	_check(S.compute_heat_influx(104.0) < cap and S.compute_heat_influx(110.0) > cap, "equilibrio del raffreddamento a ~107 C")
	var deep := S.new()
	_simulate_suit(deep, m.sample(47.0), 120.0, 0.1, 0.0, false)
	_check(deep.suit_heat < 1.0, "a 47 km nessun accumulo di calore in 120 s (%.2f)" % deep.suit_heat)


func _test_audio_engine_alarm() -> void:
	var A := ProceduralAudioScript
	_approx(A.ENGINE_FREQ_MIN, 420.0, 0.0, "ENGINE_FREQ_MIN 420")
	_approx(A.ENGINE_FREQ_MAX, 1200.0, 0.0, "ENGINE_FREQ_MAX 1200")
	_approx(A.ENGINE_JET_FREQ_MIN, 240.0, 0.0, "ENGINE_JET_FREQ_MIN 240")
	_approx(A.ENGINE_JET_FREQ_MAX, 720.0, 0.0, "ENGINE_JET_FREQ_MAX 720")
	_approx(A.ENGINE_WHINE2_MAX_HZ, 1950.0, 0.0, "ENGINE_WHINE2_MAX_HZ 1950")
	_check(A.ENGINE_MAX_AMP <= 0.16, "ENGINE_MAX_AMP <= 0.16")
	_approx(A.ALARM_FREQ_MIN, 440.0, 0.0, "ALARM_FREQ_MIN 440")
	_approx(A.ALARM_FREQ_MAX, 560.0, 0.0, "ALARM_FREQ_MAX 560")
	_approx(A.ALARM_PULSE_HZ, 1.2, 0.0, "ALARM_PULSE_HZ 1.2")
	_check(A.ALARM_MAX_AMP <= 0.10, "ALARM_MAX_AMP <= 0.10")
	# Inviluppo morbido: nullo ai bordi della finestra e fuori, massimo al centro.
	_approx(A.alarm_envelope(0.0), 0.0, 0.0001, "inviluppo nullo all'attacco")
	_approx(A.alarm_envelope(A.ALARM_DUTY * 0.5), 1.0, 0.0001, "inviluppo pieno a meta' impulso")
	_approx(A.alarm_envelope(A.ALARM_DUTY - 0.0005), 0.0, 0.001, "inviluppo quasi nullo a fine impulso")
	_approx(A.alarm_envelope(0.6), 0.0, 0.0, "silenzio fuori dalla finestra")
	_approx(A.alarm_envelope(NAN), 0.0, 0.0, "inviluppo NaN gestito")
	var quiet := {"airspeed": 0.0, "wind_speed_ms": 70.0, "turbulence": 0.0, "thrust": 0.0, "density_factor": 1.1, "docked": true, "alarm": false}
	var engine := {"airspeed": 0.0, "wind_speed_ms": 70.0, "turbulence": 0.0, "thrust": 1.0, "density_factor": 1.1, "docked": false, "alarm": false}
	var a_quiet: Node = A.new()
	var rms_quiet := A.rms(a_quiet.call("synthesize_buffer", 22050, quiet))
	a_quiet.free()
	var a_eng: Node = A.new()
	_approx(float(a_eng.get("master_volume")), 0.35, 0.0, "volume di default 0.35")
	var b_eng: PackedFloat32Array = a_eng.call("synthesize_buffer", 22050, engine)
	var rms_eng := A.rms(b_eng)
	_check(_buffer_valid(b_eng), "campioni del motore finiti in [-1, 1]")
	_check(rms_eng > rms_quiet * 2.0, "motore udibile (%.4f vs %.4f)" % [rms_eng, rms_quiet])
	_check(rms_eng < 0.22, "motore contenuto a volume 0.35 (rms %.4f)" % rms_eng)
	# Turbina: contenuto acuto e turbinoso (differenze tra campioni grandi rispetto all'rms).
	var d_eng := 0.0
	for i in range(1, b_eng.size()):
		d_eng += (b_eng[i] - b_eng[i - 1]) * (b_eng[i] - b_eng[i - 1])
	var hf_eng := sqrt(d_eng / float(b_eng.size() - 1)) / maxf(rms_eng, 0.000001)
	_check(hf_eng > 0.28 and hf_eng < 0.70, "motore caldo da micro-turbina (rapporto %.3f in 0.28..0.70)" % hf_eng)
	# Piu' spinta = tono piu' alto (passaggi per lo zero al secondo).
	var zc_low := _zero_cross_rate(A, engine, 0.2)
	var zc_high := _zero_cross_rate(A, engine, 1.0)
	_check(zc_high > zc_low * 1.25, "spinta 1.0 piu' acuta di 0.2 (%.0f vs %.0f Hz)" % [zc_high, zc_low])
	# Attacco morbido: il primo blocco breve e' piu' piano del regime.
	var a_attack: Node = A.new()
	var b_attack: PackedFloat32Array = a_attack.call("synthesize_buffer", 512, engine)
	_check(A.rms(b_attack) < rms_eng, "attacco morbido della turbina")
	a_attack.free()
	a_eng.free()
	# Allarme da solo: picco limitato dall'ampiezza (nessun hard clipping).
	var a_al: Node = A.new()
	var b_al: PackedFloat32Array = a_al.call("synthesize_buffer", 22050, {"docked": true, "alarm": true})
	var peak := 0.0
	for v in b_al:
		peak = maxf(peak, absf(v))
	var limit := (A.ALARM_MAX_AMP + 0.03) * 0.35 * 2.0
	_check(peak <= limit, "allarme senza clipping (picco %.4f <= %.4f)" % [peak, limit])
	_check(A.rms(b_al) > rms_quiet, "allarme udibile")
	# Attivazione: solo emergenze vitali, mai per la sola tempesta.
	var base := {"state": 1, "atmo": {}, "suit_heat": 10.0, "oxygen": 90.0, "stalled": false, "in_storm": true, "overheat_warning": true}
	a_al.call("update_from_telemetry", base)
	_check(not bool((a_al.get("state") as Dictionary)["alarm"]), "tempesta senza emergenza: nessun allarme")
	for case: Array in [["suit_heat", 65.0], ["oxygen", 17.9], ["stalled", true]]:
		var d := base.duplicate()
		d[case[0]] = case[1]
		a_al.call("update_from_telemetry", d)
		_check(bool((a_al.get("state") as Dictionary)["alarm"]), "allarme per %s = %s" % [case[0], case[1]])
	var hot_docked := base.duplicate()
	hot_docked["suit_heat"] = 90.0
	hot_docked["state"] = 0
	a_al.call("update_from_telemetry", hot_docked)
	_check(not bool((a_al.get("state") as Dictionary)["alarm"]), "nessun allarme da attraccato")
	var below := base.duplicate()
	below["suit_heat"] = 64.9
	below["oxygen"] = 18.0
	a_al.call("update_from_telemetry", below)
	_check(not bool((a_al.get("state") as Dictionary)["alarm"]), "sotto soglia: nessun allarme")
	a_al.free()


func _test_cockpit_dashboard_unit() -> void:
	var D := CockpitDashboardScript
	_check(D.DASHBOARD_SIZE == Vector2(248.0, 492.0), "cruscotto 248x492")
	_check(InstrumentPanelScript.PANEL_WIDTH == D.DASHBOARD_SIZE.x, "pannello largo quanto il cruscotto")
	_check(D.PANEL_BG.a <= 0.5, "sfondo del pannello traslucido (alpha %.2f)" % D.PANEL_BG.a)
	_approx(D.altitude_to_ratio(40.0), 0.0, 0.0001, "40 km in fondo alla scala")
	_approx(D.altitude_to_ratio(70.0), 1.0, 0.0001, "70 km in cima alla scala")
	_approx(D.altitude_to_ratio(55.0), 0.5, 0.0001, "55 km a meta'")
	_approx(D.altitude_to_ratio(20.0), 0.0, 0.0, "sotto scala limitato")
	_approx(D.altitude_to_ratio(90.0), 1.0, 0.0, "sopra scala limitato")
	_approx(D.altitude_to_ratio(NAN), 0.0, 0.0, "quota NaN gestita")
	var expect := [[42.0, "LETHAL_HEAT"], [46.0, "UNDERCLOUDS"], [52.0, "TEMPERATE"], [61.5, "HIGH_CHARTER"], [66.0, "RAREFACTION"],
		[30.0, "LETHAL_HEAT"], [80.0, "RAREFACTION"], [44.0, "UNDERCLOUDS"], [49.0, "TEMPERATE"], [59.0, "HIGH_CHARTER"], [63.8, "RAREFACTION"]]
	for e: Array in expect:
		_check(D.zone_name_for_altitude(e[0]) == e[1], "%.1f km -> %s (%s)" % [e[0], e[1], D.zone_name_for_altitude(e[0])])
	var seen := {}
	for band: Dictionary in D.ZONE_BANDS:
		var mid := (float(band["min_km"]) + float(band["max_km"])) * 0.5
		_check(D.zone_color_for_altitude(mid) == band["color"], "colore fascia %s" % band["name"])
		seen[band["color"]] = true
	_check(seen.size() == 5, "5 fasce con colori distinti")
	var c_nan := D.zone_color_for_altitude(NAN)
	_check(not (is_nan(c_nan.r) or is_nan(c_nan.g) or is_nan(c_nan.b)), "colore con quota NaN valido")
	_check(D.ZONE_BANDS[0]["min_km"] == D.ALT_MIN_KM and D.ZONE_BANDS[4]["max_km"] == D.ALT_MAX_KM, "fasce coprono 40-70 km")
	for i in range(D.ZONE_BANDS.size() - 1):
		_check(D.ZONE_BANDS[i]["max_km"] == D.ZONE_BANDS[i + 1]["min_km"], "fasce contigue %d" % i)
	_approx(D.gauge_ratio(37.5, 0.0, 75.0), 0.5, 0.0001, "gauge a meta'")
	_approx(D.gauge_ratio(-10.0, 0.0, 75.0), 0.0, 0.0, "gauge limitato in basso")
	_approx(D.gauge_ratio(500.0, 0.0, 75.0), 1.0, 0.0, "gauge limitato in alto")
	_approx(D.gauge_ratio(NAN, 0.0, 75.0), 0.0, 0.0, "gauge NaN")
	_approx(D.gauge_ratio(5.0, 3.0, 3.0), 0.0, 0.0, "gauge con scala nulla")
	var dash: Control = D.new()
	dash._ready()
	_check(dash.mouse_filter == Control.MOUSE_FILTER_IGNORE, "cruscotto trasparente al mouse")
	dash.update_from_telemetry({"state": 1, "alt_km": 47.5, "pitch_deg": 10.0, "roll_deg": -20.0, "vertical_speed": 3.0,
		"aoa_deg": 21.0, "is_stalled_aoa": true, "airspeed": 33.0, "thrust": 0.6,
		"atmo": {"temp_c": 96.0, "wind_speed_ms": 80.0, "acid_intensity": 0.7, "pressure_bar": 1.3},
		"energy": 70.0, "oxygen": 60.0, "balloon_stored_o2": 15.0, "balloon_active": true, "suit_heat": 30.0, "acid_wear": 12.0})
	_approx(dash.alt_km, 47.5, 0.0001, "quota letta")
	_approx(dash.temp_c, 96.0, 0.0001, "temperatura letta")
	_approx(dash.balloon_stored_o2, 15.0, 0.0001, "O2 nel pallone letto")
	_check(dash.balloon_active and dash.is_stalled_aoa and dash.is_flying, "flag letti")
	dash.update_from_telemetry({"state": NAN, "alt_km": NAN, "airspeed": INF, "thrust": 9.0, "atmo": "x", "oxygen": -5.0, "balloon_stored_o2": NAN})
	_check(is_finite(dash.alt_km) and is_finite(dash.airspeed) and dash.thrust == 1.0 and dash.oxygen == 0.0 and dash.balloon_stored_o2 == 0.0,
		"telemetria anomala gestita")
	dash.free()


## Prestazioni: il cruscotto si ridisegna al massimo a 30 Hz e solo se cambia qualcosa di visibile;
## ogni ridisegno chiede un solo aggiornamento della sua texture.
func _test_dashboard_redraw_throttled() -> void:
	var D := CockpitDashboardScript
	_approx(D.REDRAW_INTERVAL_S, 1.0 / 30.0, 0.0001, "cruscotto a 30 Hz")
	var panel: Control = InstrumentPanelScript.new()
	root.add_child(panel)
	var dash: Variant = panel.get("dashboard")
	var view := panel.get_node("DashboardView") as SubViewport
	var data := {"state": 1, "alt_km": 52.0, "pitch_deg": 3.0, "roll_deg": 0.0, "airspeed": 30.0, "thrust": 0.5, "atmo": {}}
	dash.set("_next_redraw_us", 0)
	var n0 := int(dash.get("redraws_requested"))
	dash.call("update_from_telemetry", data)
	_check(int(dash.get("redraws_requested")) == n0 + 1 and view.render_target_update_mode == SubViewport.UPDATE_ONCE,
		"primo dato: ridisegno e un aggiornamento della texture")
	view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	var d2 := data.duplicate()
	d2["pitch_deg"] = 8.0
	dash.call("update_from_telemetry", d2)
	_check(int(dash.get("redraws_requested")) == n0 + 1 and view.render_target_update_mode == SubViewport.UPDATE_DISABLED,
		"subito dopo: niente ridisegno")
	_approx(float(dash.get("pitch_deg")), 8.0, 0.0001, "i valori si aggiornano comunque")
	dash.set("_next_redraw_us", 0)
	dash.call("update_from_telemetry", d2)
	_check(int(dash.get("redraws_requested")) == n0 + 2, "dopo l'intervallo: ridisegno")
	dash.set("_next_redraw_us", 0)
	var d3 := d2.duplicate()
	d3["pitch_deg"] = 8.01
	dash.call("update_from_telemetry", d3)
	_check(int(dash.get("redraws_requested")) == n0 + 2, "nessun cambiamento visibile: niente ridisegno")
	for key: String in ["alt_km", "airspeed", "thrust", "roll_deg", "vertical_speed", "aoa_deg", "energy", "oxygen", "wing_integrity"]:
		dash.set("_next_redraw_us", 0)
		var dk := d3.duplicate()
		dk[key] = float(d3.get(key, 0.0)) + 1.0
		var before := int(dash.get("redraws_requested"))
		dash.call("update_from_telemetry", dk)
		_check(int(dash.get("redraws_requested")) == before + 1, "%s cambiato di 1: ridisegno" % key)
		dash.call("update_from_telemetry", d3)
	var da := d3.duplicate()
	da["atmo"] = {"temp_c": 90.0}
	dash.set("_next_redraw_us", 0)
	var nb := int(dash.get("redraws_requested"))
	dash.call("update_from_telemetry", da)
	_check(int(dash.get("redraws_requested")) == nb + 1, "atmosfera cambiata: ridisegno")
	# Allarme stallo: la scritta lampeggia, quindi la chiave segue la fase del lampeggio.
	dash.set("is_stalled_aoa", true)
	var k_on: PackedInt32Array = dash.call("visual_key", 0.1)
	var k_off: PackedInt32Array = dash.call("visual_key", 0.35)
	_check(k_on != k_off, "in stallo la fase del lampeggio cambia la chiave")
	panel.free()


func _test_instrument_panel_unit() -> void:
	var P := InstrumentPanelScript
	var panel: Control = P.new()
	var dash := panel.get_node_or_null("DashboardView/CockpitDashboard") as Control
	var radar := panel.get_node_or_null("RadarMinimap") as Control
	_check(dash != null and radar != null, "cruscotto e radar creati con il pannello")
	_check(panel.get("dashboard") == dash and panel.get("radar") == radar, "riferimenti dashboard e radar")
	_check(panel.mouse_filter == Control.MOUSE_FILTER_IGNORE and dash.mouse_filter == Control.MOUSE_FILTER_IGNORE
		and radar.mouse_filter == Control.MOUSE_FILTER_IGNORE, "pannello trasparente al mouse")
	_check(radar.scale.is_equal_approx(Vector2(1.2, 1.2)), "radar ingrandito x1.2")
	_check(dash.position == Vector2.ZERO and dash.size == CockpitDashboardScript.DASHBOARD_SIZE, "cruscotto in alto")
	# Il cruscotto si disegna in una texture (SubViewport) aggiornata solo quando serve: nella scena
	# resta un'unica immagine invece di ~125 draw call per frame.
	var view := panel.get_node_or_null("DashboardView") as SubViewport
	var img := panel.get_node_or_null("DashboardImage") as TextureRect
	_check(view != null and img != null, "DashboardView e DashboardImage creati")
	if view != null and img != null:
		_check(view.transparent_bg and view.disable_3d and view.gui_disable_input, "viewport trasparente, solo 2D, senza input")
		_check(img.texture == view.get_texture() and img.position == Vector2.ZERO and img.size == CockpitDashboardScript.DASHBOARD_SIZE
			and img.mouse_filter == Control.MOUSE_FILTER_IGNORE, "immagine del cruscotto in alto, 248 x 492")
		var cm := img.material as CanvasItemMaterial
		_check(cm != null and cm.blend_mode == CanvasItemMaterial.BLEND_MODE_PREMULT_ALPHA, "alfa premoltiplicato: trasparenze come prima")
		panel.call("fit_dashboard_view", 2.0)
		_check(view.size == Vector2i(496, 984) and view.size_2d_override == Vector2i(248, 492) and view.size_2d_override_stretch,
			"a scala 2 la texture e' 496 x 984 (testi nitidi): %s" % view.size)
		panel.call("fit_dashboard_view", 1.0)
		_check(view.size == Vector2i(248, 492), "a scala 1 la texture e' 248 x 492")
	_check(P.radar_position(Vector2(248.0, 884.0)).is_equal_approx(Vector2(16.0, 652.0)), "radar in basso al centro (%s)" % P.radar_position(Vector2(248.0, 884.0)))
	var side := RadarMinimapScript.RADAR_SIZE * P.RADAR_SCALE
	for h: float in [884.0, 1064.0]:
		var rr := Rect2(P.radar_position(Vector2(248.0, h)), side)
		_check(Rect2(0.0, 0.0, 248.0, h).encloses(rr), "radar dentro il pannello alto %.0f" % h)
		_check(not rr.intersects(Rect2(Vector2.ZERO, CockpitDashboardScript.DASHBOARD_SIZE)), "radar sotto il cruscotto (alto %.0f)" % h)
		_approx(rr.get_center().x, 124.0, 0.001, "radar centrato in orizzontale")
	# Targa contratto/crediti tra cruscotto e radar.
	for h: float in [884.0, 1064.0]:
		var mr: Rect2 = P.mission_plaque_rect(Vector2(248.0, h))
		_check(mr.position.y >= CockpitDashboardScript.DASHBOARD_SIZE.y and mr.end.y <= P.radar_position(Vector2(248.0, h)).y - 10.0, "targa contratto tra cruscotto e radar (alto %.0f): %s" % [h, mr])
		_check(mr.size.y >= 50.0 and mr.size.y <= 64.0 and mr.position.x >= 8.0 and mr.end.x <= 240.0, "targa contratto compatta e dentro il pannello (%.0f)" % mr.size.y)
		# Fila dei badge degli upgrade: tra cruscotto e targa, larga abbastanza per tutti.
		var br: Rect2 = P.badge_row_rect(Vector2(248.0, h))
		_check(br.position.y >= CockpitDashboardScript.DASHBOARD_SIZE.y and br.end.y <= mr.position.y, "badge sopra la targa (alto %.0f): %s" % [h, br])
		var all_fit := true
		for i in range(MissionSystemScript.DEFAULT_UPGRADES.size()):
			var bc: Vector2 = P.badge_center(i, br)
			all_fit = all_fit and br.grow(-1.0).has_point(bc + Vector2(P.BADGE_RADIUS, P.BADGE_RADIUS) * 0.98) and br.grow(-1.0).has_point(bc - Vector2(P.BADGE_RADIUS, P.BADGE_RADIUS) * 0.98)
		_check(all_fit, "tutti i %d upgrade stanno in una fila" % MissionSystemScript.DEFAULT_UPGRADES.size())
	var mcred := panel.get_node_or_null("MissionCredits") as Label
	var mbody := panel.get_node_or_null("MissionBody") as Label
	_check(mcred != null and mbody != null, "etichette della targa contratto create")
	panel.call("set_mission_info", 300, "T1  Courier\nDELIVER Shadow Cove · 2.4 km · +300 CR")
	_check(mcred.text == "300 CR" and mbody.text == "T1  Courier\nDELIVER Shadow Cove · 2.4 km · +300 CR", "targa: crediti e contratto")
	_check(str(panel.call("mission_text")) == "CREDITS: 300 CR\nT1  Courier\nDELIVER Shadow Cove · 2.4 km · +300 CR", "testo completo della targa")
	_check(mbody.autowrap_mode == TextServer.AUTOWRAP_OFF and mbody.max_lines_visible == 2 and mbody.text_overrun_behavior == TextServer.OVERRUN_TRIM_ELLIPSIS,
		"al massimo due righe, troncate coi puntini")
	_check(mbody.mouse_filter == Control.MOUSE_FILTER_IGNORE, "targa trasparente al mouse")
	# Badge degli upgrade installati.
	_check(int(panel.call("badge_count")) == 0, "nessun upgrade: nessun badge")
	panel.call("set_upgrade_badges", [{"category": "engine", "illegal": false}, {"category": "weapons", "illegal": true}])
	_check(int(panel.call("badge_count")) == 2, "due upgrade: due badge")
	var bl: Array = panel.get("badges")
	_check(str(bl[0]["category"]) == "engine" and not bool(bl[0]["illegal"]) and bool(bl[1]["illegal"]), "badge: categoria e mercato")
	panel.call("set_upgrade_badges", [{"category": "engine"}, "rotto", {"illegal": true}])
	_check(int(panel.call("badge_count")) == 1, "voci senza categoria ignorate")
	panel.call("set_upgrade_badges", [])
	_check(int(panel.call("badge_count")) == 0, "badge svuotati")
	panel.size = Vector2(248.0, 1064.0)
	panel.notification(Control.NOTIFICATION_RESIZED)
	_check(mbody.position.y + mbody.size.y <= P.radar_position(panel.size).y, "targa riposizionata al ridimensionamento")
	_check(radar.position.is_equal_approx(P.radar_position(Vector2(248.0, 1064.0))), "radar riposizionato al ridimensionamento")
	panel.free()


func _test_dashboard_vsi_and_stall() -> void:
	var D := CockpitDashboardScript
	var sweep := deg_to_rad(150.0)
	_approx(D.vsi_needle_angle(0.0), PI, 0.0001, "variometro: zero a ore 9")
	_approx(D.vsi_needle_angle(150.0), PI + sweep, 0.0001, "variometro: +150 m/s a fondo scala")
	_approx(D.vsi_needle_angle(-150.0), PI - sweep, 0.0001, "variometro: -150 m/s a fondo scala")
	_approx(D.vsi_needle_angle(2000.0), D.vsi_needle_angle(150.0), 0.0001, "variometro limitato")
	for bad: float in [NAN, INF, -INF]:
		var a: float = D.vsi_needle_angle(bad)
		_check(is_finite(a) and a >= PI - sweep - 0.0001 and a <= PI + sweep + 0.0001, "variometro con %s nel settore" % str(bad))
	_check(Vector2.from_angle(D.vsi_needle_angle(5.0)).y < 0.0, "salita: ago verso l'alto")
	_check(Vector2.from_angle(D.vsi_needle_angle(-5.0)).y > 0.0, "discesa: ago verso il basso")
	var on := 0
	for i in range(1000):
		if D.stall_text_visible(float(i) / 1000.0):
			on += 1
	_check(on >= 450 and on <= 550, "lampeggio STALL acceso meta' del tempo (%d/1000)" % on)
	_check(D.stall_text_visible(NAN), "tempo non valido: scritta visibile")
	var dash: Variant = D.new()
	dash.update_from_telemetry({"aoa_deg": 12.0, "is_stalled_aoa": false})
	_check(not dash.stall_alarm(), "niente stallo a 12 gradi")
	dash.update_from_telemetry({"aoa_deg": 20.0, "is_stalled_aoa": false})
	_check(not dash.stall_alarm(), "niente stallo a 20 gradi")
	dash.update_from_telemetry({"aoa_deg": 24.0, "is_stalled_aoa": false})
	_check(dash.stall_alarm(), "stallo alla soglia 24 gradi")
	dash.update_from_telemetry({"aoa_deg": 5.0, "is_stalled_aoa": true})
	_check(dash.stall_alarm(), "stallo segnalato dalla fisica")
	# Appeso al pallone (ali retratte) lo stallo aerodinamico non ha senso: nessun avviso.
	dash.update_from_telemetry({"aoa_deg": -65.0, "is_stalled_aoa": true, "balloon_active": true})
	_check(not dash.stall_alarm(), "col pallone niente allarme di stallo")
	_check(not str(dash.aoa_segment_text(0.0)).contains("STALL"), "col pallone niente scritta STALL")
	var P := PlayerControllerScript
	_check(not P.telemetry_stall(true, true, true), "telemetria: stallo nascosto col pallone")
	_check(P.telemetry_stall(true, true, false), "telemetria: stallo in volo senza pallone")
	_check(not P.telemetry_stall(true, false, false), "telemetria: niente stallo fuori dal volo")
	dash.update_from_telemetry({"aoa_deg": 5.0, "is_stalled_aoa": true})
	var seg: Array = dash.info_line_segments()[1][0]
	_check(seg[1] == D.ALERT_RED, "AoA rosso in stallo")
	var texts := {}
	for t: float in [0.0, 0.1, 0.3, 0.6]:
		texts[str(dash.aoa_segment_text(t))] = true
	_check(texts.has("AoA 5° STALL"), "scritta STALL accesa")
	_check(texts.has("AoA 5°"), "scritta STALL spenta nel lampeggio, valore sempre visibile")
	dash.free()


func _test_suit_gauges() -> void:
	var D := CockpitDashboardScript
	var dash: Control = D.new()
	_check(not dash.has_method("_draw_suit_dial") and dash.has_method("_draw_suit_bar"), "tuta a barre (niente quadranti piccoli)")
	dash.update_from_telemetry({"energy": 70.0, "oxygen": 60.0, "balloon_stored_o2": 15.0, "suit_heat": 30.0, "acid_wear": 12.0})
	var specs: Array = dash.suit_gauge_specs()
	_check(specs.size() == 4, "4 barre della tuta")
	var ids := []
	var labels := []
	for sp: Dictionary in specs:
		ids.append(sp["id"])
		labels.append(sp["label"])
	_check(ids == ["energy", "oxygen", "suit_heat", "acid_wear"], "ordine delle barre")
	_check(labels == ["ENERGY", "OXYGEN", "SUIT HEAT", "ACID WEAR"], "etichette delle barre")
	var panel := Rect2(Vector2.ZERO, D.DASHBOARD_SIZE)
	var rects: Array[Rect2] = []
	for i in range(4):
		var sp: Dictionary = specs[i]
		_check(sp["rect"] == D.SUIT_BAR_RECTS[i], "%s: rettangolo della barra" % sp["id"])
		var r: Rect2 = (sp["rect"] as Rect2).grow_side(SIDE_TOP, 16.0)
		rects.append(r)
		_check(panel.encloses(r), "%s dentro il cruscotto" % sp["id"])
		_check(r.position.y > D.DIVIDER_SUIT_Y, "%s sotto la linea della tuta" % sp["id"])
		_check(r.end.y <= D.BALLOON_PLAQUE_RECT.position.y, "%s sopra la targa del pallone" % sp["id"])
	for a in range(4):
		for b in range(a + 1, 4):
			_check(not rects[a].intersects(rects[b]), "barre %d e %d separate" % [a, b])
	_check(panel.encloses(D.BALLOON_PLAQUE_RECT), "targa dentro il cruscotto")
	var oxy: Dictionary = specs[1]
	_approx(float(oxy["ratio"]), 0.6, 0.0001, "O2 al 60%")
	_approx(float(oxy["extra_ratio"]), 0.75, 0.0001, "tratto dorato fino al 75% (O2 nel pallone)")
	_approx(float(oxy["tick_ratio"]), 0.16, 0.0, "tacca minima O2 al 16%")
	_approx(float(specs[2]["tick_ratio"]), 0.5, 0.0, "tacca calore al 50%")
	_approx(float(specs[0]["extra_ratio"]) + float(specs[0]["tick_ratio"]), 0.0, 0.0, "energia senza tratto extra")
	dash.update_from_telemetry({"energy": 70.0, "oxygen": 95.0, "balloon_stored_o2": 15.0, "suit_heat": 30.0, "acid_wear": 12.0})
	_approx(float(dash.suit_gauge_specs()[1]["extra_ratio"]), 1.0, 0.0001, "tratto dorato limitato a 100%")
	dash.update_from_telemetry({"energy": 70.0, "oxygen": 60.0, "balloon_stored_o2": 0.0, "suit_heat": 30.0, "acid_wear": 12.0})
	_approx(float(dash.suit_gauge_specs()[1]["extra_ratio"]), 0.0, 0.0, "nessun tratto dorato a pallone chiuso")
	var cases := [
		[{"energy": 8.0}, 0, D.ALERT_RED], [{"energy": 20.0}, 0, D.AMBER], [{"energy": 60.0}, 0, D.ENERGY_BLUE],
		[{"oxygen": 15.0}, 1, D.ALERT_RED], [{"oxygen": 50.0}, 1, D.OXYGEN_GREEN],
		[{"suit_heat": 80.0}, 2, D.ALERT_RED], [{"suit_heat": 60.0}, 2, D.AMBER], [{"suit_heat": 20.0}, 2, D.OK_GREEN],
		[{"acid_wear": 90.0}, 3, D.ALERT_RED], [{"acid_wear": 40.0}, 3, D.ACID_YELLOW]]
	for c: Array in cases:
		var data := {"energy": 70.0, "oxygen": 60.0, "suit_heat": 30.0, "acid_wear": 12.0}
		data.merge(c[0], true)
		dash.update_from_telemetry(data)
		var col: Color = dash.suit_gauge_specs()[c[1]]["color"]
		_check(col == c[2], "colore %s con %s" % [specs[c[1]]["id"], c[0]])
	_check(D.balloon_status_text(60.0, 15.0) == "BALLOON: ACTIVE +15% O2", "targa: pallone attivo")
	_check(D.balloon_status_text(60.0, 0.0) == "BALLOON: READY", "targa: pronto")
	_check(D.balloon_status_text(10.0, 0.0) == "BALLOON: LOW O2", "targa: O2 scarso")
	_check(D.balloon_status_text(16.0, 0.0) == "BALLOON: READY", "targa: soglia 16%")
	_check(D.balloon_status_text(NAN, NAN) == "BALLOON: LOW O2", "targa: valori NaN")
	dash.free()


func _test_expanded_world_data() -> void:
	var m := _model()
	var w := WeatherSystemScript.new()
	_check(w.load_from_file("res://data/venus_atmosphere.json") == OK, "celle meteo caricate")
	_check(w.cells.size() == 13 and WeatherSystemScript.DEFAULT_CELLS.size() == 13, "13 celle meteo e DEFAULT_CELLS allineato")
	var json_ids: Array = []
	for c in w.cells:
		json_ids.append(str(c["id"]))
	for c in WeatherSystemScript.DEFAULT_CELLS:
		_check(str(c["id"]) in json_ids, "DEFAULT_CELLS %s nel JSON" % c["id"])
	for id in ["thermal_east", "thermal_north_west", "southern_vortex", "eastern_abyss",
			"thermal_far_east", "thermal_far_west", "south_east_maelstrom", "south_west_abyss"]:
		_check(id in json_ids, "nuova cella %s" % id)
	# Nessuna cella copre il pad di un habitat.
	for c in w.cells:
		for h in m.habitats:
			var cxz: Vector2 = c["pos_xz"] if c["pos_xz"] is Vector2 else Vector2(c["pos_xz"][0], c["pos_xz"][1])
			var d := cxz.distance_to(h["pos_xz"] as Vector2)
			var inside_alt := absf(float(h["alt_km"]) - float(c["alt_km"])) < float(c["height_km"]) * 0.5
			_check(not (inside_alt and d < float(c["radius_m"]) + 20.0), "%s non copre il pad di %s" % [c["id"], h["id"]])
	var eco := _ecosystem()
	var W := EcosystemModelScript.KIND_WILD_FLOATER
	var T := EcosystemModelScript.KIND_HARVESTER
	_check(eco.organisms.size() == 75, "75 organismi (%d)" % eco.organisms.size())
	_check(eco.count_kind(W, true) == 15, "15 floater solitari (%d)" % eco.count_kind(W, true))
	_check(eco.count_kind(T) == 31, "31 harvesters (%d)" % eco.count_kind(T))
	var flocks := 0
	var herds := 0
	for g in eco.groups:
		if str(g["kind"]) == T:
			herds += 1
		else:
			flocks += 1
	_check(flocks == 7 and herds == 10, "7 branchi e 10 mandrie (%d, %d)" % [flocks, herds])
	for o in eco.organisms:
		var z := float((o["base_center"] as Vector3).z + (o["member_offset"] as Vector3).z)
		_check(absf(z) <= 7800.0, "%s: Z entro il settore +-7500 m (%.0f)" % [o["id"], z])
		var x := float((o["base_center"] as Vector3).x + (o["member_offset"] as Vector3).x)
		_check(x >= EcosystemModelScript.CORRIDOR_X_MIN and x < EcosystemModelScript.CORRIDOR_X_MAX, "%s nel corridoio" % o["id"])
	# Strati di vento di riserva: senza "layers" il vento segue comunque la quota.
	var bare := EcosystemModelScript.new()
	bare.load_from_dict({"ecosystem": {"solo_floaters": [{"id": "hi", "alt_km": 60.0, "pos_xz": [0.0, 0.0], "radius_m": 10.0}]}})
	_approx(float(bare.organisms[0]["wind_speed_ms"]), 90.0, 0.001, "DEFAULT_LAYERS: 90 m/s a 60 km")
	_check(EcosystemModelScript.DEFAULT_LAYERS.size() == 15, "DEFAULT_LAYERS con 15 strati (0..70 km, come il JSON)")


func _test_impact_shake_flash_unit() -> void:
	var cam := ChaseCameraScript.new()
	_approx(cam.get_impact_shake(), 0.0, 0.0, "camera ferma senza urti")
	cam.add_impact_shake(1.0)
	_approx(cam.get_impact_shake(), ChaseCameraScript.IMPACT_SHAKE_MAX, 0.0001, "picco 0.65 con severita' 1")
	cam.add_impact_shake(0.2)
	_approx(cam.get_impact_shake(), 0.65, 0.0001, "un colpo lieve non riduce la scossa in corso")
	cam.add_impact_shake(NAN)
	cam.add_impact_shake(-1.0)
	_approx(cam.get_impact_shake(), 0.65, 0.0001, "severita' NaN o negativa ignorata")
	cam._process(0.1)
	_approx(cam.get_impact_shake(), 0.65 * exp(-6.5 * 0.1), 0.0001, "decadimento esponenziale")
	for i in range(120):
		cam._process(1.0 / 60.0)
	_approx(cam.get_impact_shake(), 0.0, 0.0, "la scossa si esaurisce")
	var cam2 := ChaseCameraScript.new()
	cam2.add_impact_shake(5.0)
	_approx(cam2.get_impact_shake(), 0.65, 0.0001, "severita' clampata a 1")
	cam.free()
	cam2.free()
	var visor := VisorOverlayScript.new()
	visor._build()
	var data := {"state": 1, "suit_heat": 0.0, "oxygen": 100.0, "atmo": {"acid_intensity": 0.0}}
	var before := VisorOverlayScript.compute_visor_state(data, 0.0)
	visor.trigger_impact_flash(0.18)
	_check(visor.get_impact_flash() > 0.3 and visor.overlay_rect.visible, "flash visibile anche per un contatto lieve (%.2f)" % visor.get_impact_flash())
	visor.trigger_impact_flash(1.0)
	_approx(visor.get_impact_flash(), VisorOverlayScript.IMPACT_FLASH_MAX, 0.0001, "flash massimo con severita' 1")
	_approx(float(visor.shader_material.get_shader_parameter("flash_intensity")), 0.85, 0.0001, "flash inviato allo shader")
	_check(VisorOverlayScript.compute_visor_state(data, 0.0) == before, "compute_visor_state invariato")
	visor.update_from_telemetry(data, 0.1)
	_check(visor.get_impact_flash() < 0.85 and visor.get_impact_flash() > 0.0, "il flash decade")
	for i in range(120):
		visor.update_from_telemetry(data, 1.0 / 60.0)
	_check(visor.get_impact_flash() == 0.0 and not visor.overlay_rect.visible, "flash esaurito, visore pulito")
	visor.trigger_impact_flash(NAN)
	_check(visor.get_impact_flash() == 0.0, "flash NaN ignorato")
	visor.free()


## Impronta del pilota (rig di AviatorModel + scia azzurra del motore): cambia solo di proposito.
const SNAPSHOT_MESH_COUNT: int = 123
const SNAPSHOT_GEO: float = 430.008
const SNAPSHOT_NAMES: Array = ["AnkleLeft", "AnkleRight", "Arm", "Arm", "ArmLeft", "ArmRight", "Balloon", "BodyRig", "Boot", "Boot", "BootCuff", "BootCuff", "Bracer", "Bracer", "Feather_0", "Feather_0", "Feather_1", "Feather_1", "Feather_2", "Feather_2", "Feather_3", "Feather_3", "Feather_4", "Feather_4", "FlatpackBody", "FlatpackEngine", "Glove", "Glove", "Helmet", "HelmetShell", "KneeLeft", "KneeRight", "LegLeft", "LegRight", "Membrane", "Membrane", "Membrane", "Membrane", "Membrane", "Membrane", "Nozzle_L", "Nozzle_R", "Pauldron", "Pauldron", "Plume", "PlumeOrigin", "PressureGauge", "PressureSuit", "Primaries", "Primaries", "Shaft_0", "Shaft_0", "Shaft_1", "Shaft_1", "Shaft_2", "Shaft_2", "Shaft_3", "Shaft_3", "Shaft_4", "Shaft_4", "Shin", "Shin", "SilverVisor", "Thigh", "Thigh", "Torso", "Visual", "WingLeft", "WingRight", "WingSegment_0", "WingSegment_0", "WingSegment_1", "WingSegment_1", "WingSegment_2", "WingSegment_2", "WingTipLeft", "WingTipRight"]
const SNAPSHOT_COLORS: Array = ["0.140,0.120,0.130", "0.220,0.210,0.220", "0.300,0.600,0.900", "0.450,0.800,1.000", "0.465,0.420,0.345", "0.620,0.560,0.460", "0.658,0.604,0.514", "0.720,0.380,0.200", "0.780,0.580,0.260", "0.835,0.685,0.445", "0.860,0.900,0.950", "0.950,0.920,0.800"]


## Impronta del rig visivo del pilota: numero di mesh, nomi dei nodi e colori dei materiali.
static func model_fingerprint(visual: Node) -> Dictionary:
	var names: Array = []
	var colors: Dictionary = {}
	var meshes := 0
	var geo := 0.0
	var stack: Array = [visual]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		# Il pallone (BalloonModel) ha i suoi test: lo snapshot copre solo il pilota.
		if str(n.name) != "Balloon":
			for c in n.get_children():
				stack.append(c)
		if not str(n.name).begins_with("@"):
			names.append(str(n.name))
		if n is MeshInstance3D:
			meshes += 1
			var mi := n as MeshInstance3D
			geo += mi.position.length() + mi.rotation.length() + mi.scale.length() + mi.mesh.get_aabb().size.length()
			var m := (n as MeshInstance3D).material_override as StandardMaterial3D
			if m != null:
				var c3 := m.albedo_color
				colors["%.3f,%.3f,%.3f" % [c3.r, c3.g, c3.b]] = true
	names.sort()
	var color_list: Array = colors.keys()
	color_list.sort()
	return {"meshes": meshes, "names": names, "colors": color_list, "geo": snappedf(geo, 0.001)}


func _traffic_habitats() -> Array:
	var m := _model()
	var out: Array = []
	for h in m.habitats:
		var xz: Vector2 = h["pos_xz"]
		out.append({"id": str(h["id"]), "alt_km": float(h["alt_km"]),
			"dock_pos": Vector3(xz.x, m.altitude_km_to_world_y(float(h["alt_km"])) + 4.0, xz.y),
			"dock_fwd": Vector3.RIGHT})
	return out


func _test_aviator_traffic_model() -> void:
	var T := AviatorTrafficScript
	var habs := _traffic_habitats()
	var classes: Dictionary = T.classify(habs)
	_check((classes["high"] as Array).size() == 14 and (classes["low"] as Array).size() == 6, "14 habitat alti e 6 bassi")
	var low_ids: Array = []
	for h in classes["low"]:
		low_ids.append(h["id"])
	_check("lowgale" in low_ids and "windward_rest" in low_ids and "shadow_cove" in low_ids, "lowgale, shadow_cove e windward_rest sono bassi")
	var pop: Array = T.make_population(classes, 12, 5, 2)
	_check(pop.size() == 19, "19 NPC")
	var groups := {"high": 0, "deep": 0, "mixed": 0}
	for r in pop:
		groups[r["group"]] += 1
		var want := AviatorModelScript.KIND_HITECH if r["group"] == "high" else AviatorModelScript.KIND_STEAMPUNK
		_check(r["kind"] == want, "NPC %d (%s): tipo %s" % [r["index"], r["group"], want])
		_check(float(r["speed"]) >= T.CRUISE_SPEED_MIN and float(r["speed"]) <= T.CRUISE_SPEED_MAX, "velocita' di crociera nei limiti")
	_check(groups == {"high": 12, "deep": 5, "mixed": 2}, "gruppi 12/5/2: %s" % str(groups))
	for r in pop:
		var prev_to := ""
		for leg in range(50):
			var ends: Array = T.leg_endpoints(r["group"], classes, int(r["index"]), leg)
			var from: Dictionary = ends[0]
			var to: Dictionary = ends[1]
			_check(from["id"] != to["id"], "NPC %d tappa %d: partenza diversa dall'arrivo" % [r["index"], leg])
			if leg > 0:
				_check(from["id"] == prev_to, "NPC %d tappa %d: parte dove era arrivato" % [r["index"], leg])
			prev_to = to["id"]
			var hi_from := float(from["alt_km"]) >= T.HIGH_ALT_KM
			var hi_to := float(to["alt_km"]) >= T.HIGH_ALT_KM
			match str(r["group"]):
				"high":
					_check(hi_from and hi_to, "alta quota: entrambi gli estremi alti")
				"deep":
					_check(not hi_from and not hi_to, "profondita': entrambi gli estremi bassi")
				"mixed":
					_check(hi_from != hi_to, "rotta mista: attraversa la soglia")
	var a := Vector3(0, 100, 0)
	var b := Vector3(800, 300, -400)
	_check(T.leg_point(a, Vector3.RIGHT, b, Vector3.LEFT, 0.0, 40.0).is_equal_approx(a), "leg_point s=0 -> partenza")
	_check(T.leg_point(a, Vector3.RIGHT, b, Vector3.LEFT, 1.0, 40.0).is_equal_approx(b), "leg_point s=1 -> arrivo")
	_check(T.leg_point(Vector3(NAN, 0, 0), Vector3.RIGHT, b, Vector3.LEFT, 0.5, 0.0).is_finite(), "leg_point con input non finito resta finito")
	_check(T.leg_length(a, Vector3.RIGHT, b, Vector3.LEFT, 0.0) >= a.distance_to(b), "lunghezza >= distanza in linea d'aria")
	# Determinismo e cinematica lungo una giornata di gioco.
	var docks := {}
	for h in habs:
		docks[h["id"]] = h["dock_pos"]
	for r in pop:
		var r2: Dictionary = r.duplicate(true)
		var flying_seen := false
		var resting_seen := false
		var t := 0.0
		while t < 900.0:
			var st: Dictionary = T.state_at(r, classes, t)
			var st2: Dictionary = T.state_at(r2, classes, t)
			_check((st["pos"] as Vector3).is_equal_approx(st2["pos"]), "NPC %d: stato deterministico a t=%.0f" % [r["index"], t])
			_check((st["pos"] as Vector3).is_finite(), "posizione finita")
			if bool(st["resting"]):
				resting_seen = true
				var near := INF
				for id in docks:
					near = minf(near, (st["pos"] as Vector3).distance_to(docks[id]))
				_check(near >= 4.0, "NPC %d in sosta a >= 4 m dal punto d'attracco (%.1f)" % [r["index"], near])
			else:
				flying_seen = true
				var spd := (st["vel"] as Vector3).length()
				_check(spd >= 4.0 and spd <= 30.0, "NPC %d: velocita' in volo %.1f m/s" % [r["index"], spd])
			t += 7.3
		_check(flying_seen and resting_seen, "NPC %d: vola e sosta" % r["index"])
	var stn: Dictionary = T.state_at(pop[0], classes, NAN)
	_check((stn["pos"] as Vector3).is_finite(), "t NaN -> posizione finita")
	# Gruppo con un solo habitat: nessuna tappa di lunghezza zero, nessun NaN.
	var lone := {"high": [habs[3]], "low": []}
	var lone_rec: Dictionary = T.make_population(lone, 1, 0, 0)[0]
	var st_l: Dictionary = T.state_at(lone_rec, lone, 30.0)
	_check((st_l["pos"] as Vector3).is_finite(), "gruppo con un habitat: posizione finita")


func _test_aviator_dodge() -> void:
	var T := AviatorTrafficScript
	var head_on: Vector3 = T.dodge_target(Vector3.ZERO, Vector3(0, 0, 20), Vector3(0, 0, 60), Vector3(0, 0, -20))
	_check(head_on.length() > 1.0, "frontale: schivata attivata")
	_approx(head_on.length(), T.DODGE_CLEARANCE_M, 0.001, "ampiezza della schivata")
	_check(T.dodge_target(Vector3.ZERO, Vector3(0, 0, 20), Vector3(40, 0, 0), Vector3(0, 0, 20)) == Vector3.ZERO, "passaggio parallelo a 40 m: nessuna schivata")
	_check(T.dodge_target(Vector3.ZERO, Vector3(0, 0, 20), Vector3(0, 0, 200), Vector3(0, 0, -20)) == Vector3.ZERO, "giocatore oltre l'orizzonte di 3 s: nessuna schivata")
	_check(T.dodge_target(Vector3.ZERO, Vector3(0, 0, 20), Vector3(0, 0, -60), Vector3(0, 0, -20)) == Vector3.ZERO, "giocatore che si allontana: nessuna schivata")
	var away: Vector3 = T.dodge_target(Vector3(3, 0, 0), Vector3(0, 0, 20), Vector3(0, 0, 40), Vector3(0, 0, -20))
	_check(away.x > 0.0, "schiva dalla parte opposta al giocatore")
	_check(T.dodge_target(Vector3(NAN, 0, 0), Vector3.ZERO, Vector3.ZERO, Vector3.ZERO) == Vector3.ZERO, "input NaN: nessuna schivata")
	var kick: Vector3 = T.stagger_kick(Vector3(0, 0, 20), Vector3(0, 0, -20))
	_approx(kick.length(), T.STAGGER_PUSH_MS, 0.001, "spinta d'urto")
	_check(kick.z > 0.0, "spinta nel verso del moto relativo del giocatore")
	_check(T.stagger_kick(Vector3.ZERO, Vector3.ZERO).is_equal_approx(Vector3.UP * T.STAGGER_PUSH_MS), "spinta di riserva verso l'alto")
	_approx(T.STAGGER_S, 2.0, 0.0001, "barcollamento di 2 s")


func _test_aviator_npc_balloon() -> void:
	var rec := {"index": 5, "group": "deep", "kind": AviatorModelScript.KIND_STEAMPUNK, "palette_index": 1, "speed": 20.0}
	var npc: Node3D = AviatorNpcScript.new()
	npc.call("setup", rec)
	_check(npc.get_node_or_null("Balloon") == null, "nessun pallone costruito prima dell'uso")
	var att := _pilot_attitude(30.0, 20.0, 40.0)
	var step := func() -> void:
		npc.call("apply_flight", Vector3(5, 300, -8), Vector3(0, 2, -10), att, 0.1, false, Vector3.FORWARD, 0.0)
	step.call()
	_check(npc.get_node_or_null("Balloon") == null, "ancora niente pallone senza modalita' pallone")
	npc.call("set_balloon_active", true)
	for i in range(12):
		step.call()
	var b := npc.get_node_or_null("Balloon") as Node3D
	_check(b is BalloonModelScript, "pallone BalloonModel sull'NPC")
	if b == null:
		npc.free()
		return
	_check(b.visible and float(b.get("inflation")) >= 0.999, "pallone gonfio dopo 1.2 s")
	var env: MeshInstance3D = b.get("envelope")
	var world_b: Basis = npc.basis * b.basis
	_check(world_b.y.normalized().dot(Vector3.UP) > 0.9999, "pallone dell'NPC verticale")
	var e: Vector3 = npc.transform * (b.transform * env.position)
	_check(absf(e.x - 5.0) < 0.05 and absf(e.z + 8.0) < 0.05 and e.y > 303.5, "involucro sopra l'NPC (%s)" % e)
	var tl: Array = b.get("tie_line_ends")
	var harness_w: Vector3 = npc.transform * PlayerControllerScript.BALLOON_HARNESS_LOCAL
	var low: Vector3 = npc.transform * (b.transform * (tl[0][0] as Vector3))
	_check(low.distance_to(harness_w) < 0.02, "tiranti all'imbragatura dell'NPC (%.3f)" % low.distance_to(harness_w))
	npc.call("set_lod", false)
	_check(not (b.get("net") as Node3D).visible and b.visible, "NPC lontano: pallone senza rete")
	npc.call("set_lod", true)
	_check((b.get("net") as Node3D).visible, "NPC vicino: rete visibile")
	npc.call("set_balloon_active", false)
	for i in range(12):
		step.call()
	_check(not b.visible, "pallone sgonfiato e nascosto")
	# Traffico: pallone solo in volo in modalita' pallone.
	var T := AviatorTrafficScript
	var pilot := NpcPilotScript.new(null, null)
	pilot.balloon = true
	pilot.mode = NpcPilotScript.Mode.BALLOON
	_check(T.npc_balloon_on(pilot), "pilota in modalita' pallone: pallone aperto")
	pilot.mode = NpcPilotScript.Mode.RESTING
	_check(not T.npc_balloon_on(pilot), "in sosta: pallone chiuso")
	pilot.mode = NpcPilotScript.Mode.LOST
	_check(not T.npc_balloon_on(pilot), "perso: pallone chiuso")
	pilot.mode = NpcPilotScript.Mode.CRUISE
	pilot.balloon = false
	_check(not T.npc_balloon_on(pilot), "senza pallone: chiuso")
	npc.free()


func _test_aviator_npc_unit() -> void:
	var rec := {"index": 3, "group": "high", "kind": AviatorModelScript.KIND_HITECH, "palette_index": 3, "speed": 20.0}
	var npc: Node3D = AviatorNpcScript.new()
	npc.call("setup", rec)
	_check(bool(npc.call("is_aviator")), "is_aviator")
	_check(str(npc.get("display_name")) == "aviator", "nome HUD 'aviator'")
	_check(not npc.has_method("get_dock_position"), "un NPC non e' attraccabile")
	_check(str(npc.get("model_kind")) == AviatorModelScript.KIND_HITECH, "NPC alta quota con modello hi-tech")
	var merged := npc.find_children("MergedParts", "MeshInstance3D", true, false)
	_check(merged.size() == 12 and npc.get_node("Visual").find_children("*", "MeshInstance3D", true, false).size() == 13, "rig fuso in 12 mesh (+ scia del motore): corpo, casco, 2 stivali, 4 parti per ala (%d)" % merged.size())
	npc.call("apply_state", Vector3(10, 20, 30), Vector3(0, 0, -20), 0.3, 1.0 / 60.0, false, Vector3.RIGHT)
	_check((npc.call("get_drift_velocity") as Vector3).is_equal_approx(Vector3(0, 0, -20)), "velocita' esposta all'urto")
	_check(npc.position.is_equal_approx(Vector3(10, 20, 30)), "posizione applicata")
	_check((-npc.basis.z).dot(Vector3(0, 0, -1)) > 0.9, "NPC orientato lungo la velocita'")
	npc.call("notify_struck", Vector3(0, 0, 20))
	_approx(float(npc.get("stagger_s")), AviatorTrafficScript.STAGGER_S, 0.001, "barcollamento dopo l'urto")
	_check((npc.get("pending_kick") as Vector3).length() > 0.0, "spinta in attesa per il traffico")
	npc.call("set_collision_active", false)
	var shapes := npc.find_children("*", "CollisionShape3D", true, false)
	_check(shapes.size() == 2, "corpo e ali con collider (%d)" % shapes.size())
	var all_off := true
	for sh in shapes:
		all_off = all_off and (sh as CollisionShape3D).disabled
	_check(all_off and (npc as CollisionObject3D).collision_layer == 0, "collisioni disattivate")
	npc.call("set_collision_active", true)
	_check(not (shapes[0] as CollisionShape3D).disabled and (npc as CollisionObject3D).collision_layer == 1, "collisioni attive")
	var col_child: Node = shapes[0]
	_check(PlayerControllerScript._collision_station(col_child) == npc, "il pilota riconosce l'NPC come ostacolo")
	npc.call("apply_state", Vector3(0, 5, 0), Vector3.ZERO, 0.0, 1.0 / 60.0, true, Vector3.RIGHT)
	var rig := npc.find_child("BodyRig", true, false) as Node3D
	_check(rig.rotation.x > 0.0 and rig.rotation.x < PI * 0.5, "atterraggio: posa che passa gradualmente a in piedi (%.2f)" % rig.rotation.x)
	for i in range(90):
		npc.call("apply_state", Vector3(0, 5, 0), Vector3.ZERO, 0.0, 1.0 / 60.0, true, Vector3.RIGHT)
	_approx(rig.rotation.x, PI * 0.5, 0.01, "in sosta: NPC in piedi")
	var seg0 := npc.find_child("WingLeft", true, false).get_node("WingSegment_0") as Node3D
	_check(seg0.rotation.is_equal_approx(PlayerControllerScript.compute_wing_segment_rotations(-1.0, 1.0, 0.0)[0]), "in sosta: ali ripiegate come il pilota")
	for i in range(90):
		npc.call("apply_state", Vector3(0, 5, 0), Vector3(0, 0, -20), 0.0, 1.0 / 60.0, false, Vector3.RIGHT)
	_approx(rig.rotation.x, 0.0, 0.01, "in volo: NPC prono")
	_check(absf(seg0.rotation.y - 0.08) < 0.05, "in volo: ala hi-tech riaperta con la sua freccia, piu' flessione (%.3f)" % seg0.rotation.y)
	npc.free()
	var deep: Node3D = AviatorNpcScript.new()
	deep.call("setup", {"index": 14, "group": "deep", "kind": AviatorModelScript.KIND_STEAMPUNK, "palette_index": 14, "speed": 20.0})
	_check(str(deep.get("model_kind")) == AviatorModelScript.KIND_STEAMPUNK, "NPC di profondita' con modello steampunk")
	deep.free()


func _test_scene_aviators() -> void:
	var traffic := _scene.get_node_or_null("AviatorTraffic")
	var player := _scene.get_node_or_null("Player") as Node3D
	_check(traffic != null and player != null, "AviatorTraffic in scena")
	if traffic == null or player == null:
		return
	var records: Array = traffic.get("records")
	_check(records.size() == 19, "19 aviatori (%d)" % records.size())
	if int(player.get("state")) != 0:
		player.call("respawn")
	traffic.call("step", 1.0 / 60.0)
	var expected := 0
	for r in records:
		if (r["_pos"] as Vector3).distance_to(player.global_position) < AviatorTrafficScript.MODEL_SPAWN_M:
			expected += 1
	_check(int(traffic.call("model_count")) == expected, "modelli solo entro 1500 m (%d attesi, %d)" % [expected, int(traffic.call("model_count"))])
	var any_active := false
	for npc in traffic.get_children():
		any_active = any_active or (npc as CollisionObject3D).collision_layer != 0
	_check(not any_active, "pilota attraccato: nessun NPC solido")
	var dock: Vector3 = player.global_position
	for i in range(240):
		traffic.call("step", 0.5)
		for r in records:
			if bool(r["_resting"]):
				_check((r["_pos"] as Vector3).distance_to(dock) >= 4.0, "nessun NPC in sosta sul punto d'attracco del pilota")
	# Allontanamento: oltre 1800 m tutti i modelli vengono liberati.
	var saved := player.global_position
	player.global_position = saved + Vector3(0, 0, 50000)
	traffic.call("step", 1.0 / 60.0)
	_check(int(traffic.call("model_count")) == 0, "lontano da tutti: nessun modello (%d)" % int(traffic.call("model_count")))
	player.global_position = saved
	traffic.call("step", 1.0 / 60.0)
	# Urto in volo contro un aviatore.
	var npc: Node3D = AviatorNpcScript.new()
	npc.call("setup", {"index": 0, "group": "deep", "kind": AviatorModelScript.KIND_STEAMPUNK, "palette_index": 0, "speed": 20.0})
	_scene.add_child(npc)
	var spot := saved + Vector3(0, 400, 0)
	var surface := spot + Vector3.BACK * AviatorNpcScript.BODY_RADIUS
	npc.call("apply_state", spot, Vector3(0, 0, 20), 0.0, 1.0 / 60.0, false, Vector3.RIGHT)
	npc.call("set_collision_active", true)
	npc.force_update_transform()
	var captured: Array = []
	var cb := func(sp: float, sev: float, nm: String) -> void: captured.append([sp, sev, nm])
	player.connect("collided", cb)
	_fly_into(player, surface, Vector3.BACK, 22.0, Vector3.ZERO, captured)
	player.disconnect("collided", cb)
	_check(captured.size() == 1, "urto contro l'aviatore rilevato (%d)" % captured.size())
	if captured.size() == 1:
		_check(str(captured[0][2]) == "aviator", "ostacolo: %s" % captured[0][2])
		_check(float(captured[0][0]) > 30.0, "velocita' di avvicinamento ~42 m/s (%.1f)" % captured[0][0])
	_check(float(npc.get("stagger_s")) > 0.0, "l'aviatore barcolla dopo l'urto")
	_check(int(player.get("state")) == 2, "frontale a ~42 m/s: pilota morto")
	_scene.remove_child(npc)
	npc.free()
	player.call("respawn")


func _test_aviator_review_unit() -> void:
	var T := AviatorTrafficScript
	var habs := _traffic_habitats()
	var classes: Dictionary = T.classify(habs)
	# Costo per frame: dentro la stessa tappa state_at non ricostruisce le tabelle della curva.
	var rec: Dictionary = T.make_population(classes, 1, 0, 0)[0]
	T.state_at(rec, classes, 1.0)
	var calls0 := int(T.leg_info_calls)
	for i in range(100):
		T.state_at(rec, classes, 1.0 + i * 0.01)
	_check(int(T.leg_info_calls) == calls0, "state_at nella stessa tappa: nessun leg_info (%d)" % (int(T.leg_info_calls) - calls0))
	# Posti di sosta: 19 NPC nello stesso habitat non si sovrappongono e restano sul pad.
	var hab: Dictionary = habs[0]
	var spots: Array = []
	for i in range(19):
		var sp: Vector3 = T.rest_spot(hab, i)
		var d: Vector3 = sp - (hab["dock_pos"] as Vector3)
		_check(d.length() >= 4.0, "posto %d lontano dal punto d'attracco (%.1f)" % [i, d.length()])
		_check(Vector2(d.x, d.z).length() <= 9.5, "posto %d sul pad (%.1f)" % [i, Vector2(d.x, d.z).length()])
		for prev: Vector3 in spots:
			_check(prev.distance_to(sp) >= 1.4, "posto %d distinto dagli altri (%.2f)" % [i, prev.distance_to(sp)])
		spots.append(sp)


func _test_scene_aviators_review() -> void:
	var player := _scene.get_node_or_null("Player") as Node3D
	var habitats := _scene.get_node_or_null("Habitats")
	if player == null or habitats == null:
		_check(false, "scena pronta")
		return
	if int(player.get("state")) != 0:
		player.call("respawn")
	var stations: Array = habitats.get_children()
	var tr: Node3D = AviatorTrafficScript.new()
	_scene.add_child(tr)
	tr.set_process(false)
	tr.call("setup", stations, player)
	# Niente scatti in volo: tutti i modelli (~16 ms l'uno) si costruiscono al caricamento, nascosti.
	var n_rec := (tr.get("records") as Array).size()
	_check(tr.get_child_count() == n_rec and int(tr.call("model_count")) == 0,
		"modelli costruiti al caricamento e nascosti (%d/%d)" % [tr.get_child_count(), n_rec])
	var spawn_check := 0
	for c in tr.get_children():
		if (c as CollisionObject3D).collision_layer != 0:
			spawn_check += 1
	_check(spawn_check == 0, "modelli nascosti senza collisione")
	tr.call("step", 1.0 / 60.0)
	_check(tr.get_child_count() == n_rec, "in volo nessun modello nuovo (%d)" % tr.get_child_count())
	var near := 0
	for r in tr.get("records"):
		if (r["_pos"] as Vector3).distance_to(player.global_position) < AviatorTrafficScript.MODEL_SPAWN_M:
			near += 1
	_check(int(tr.call("model_count")) == near, "modelli vicini tutti presenti (%d/%d)" % [int(tr.call("model_count")), near])
	var built := tr.get_child_count()
	var saved := player.global_position
	player.global_position = saved + Vector3(0, 0, 50000)
	tr.call("step", 1.0 / 60.0)
	_check(int(tr.call("model_count")) == 0 and tr.get_child_count() == built, "lontano: modelli nascosti, non distrutti")
	player.global_position = saved
	tr.call("step", 1.0 / 60.0)
	_check(int(tr.call("model_count")) == near, "ritorno: modelli subito visibili senza ricostruirli (%d/%d)" % [int(tr.call("model_count")), near])
	# Pad che ondeggia: l'NPC in sosta segue il punto d'attracco attuale dell'habitat.
	var records: Array = tr.get("records")
	var resting_rec: Dictionary = {}
	for k in range(600):
		tr.call("step", 0.5)
		for r in records:
			if bool(r["_resting"]):
				resting_rec = r
				break
		if not resting_rec.is_empty():
			break
	_check(not resting_rec.is_empty(), "un NPC in sosta trovato")
	if not resting_rec.is_empty():
		var info: Dictionary = resting_rec["_info"]
		var node: Node3D = (info["to"] as Dictionary)["node"]
		node.position.y += 1.0
		tr.call("step", 1.0 / 60.0)
		var expect: Vector3 = AviatorTrafficScript.rest_spot(info["to"], int(resting_rec["index"])) + (node.call("get_dock_position") as Vector3) - ((info["to"] as Dictionary)["dock_pos"] as Vector3)
		_check(bool(resting_rec["_resting"]) and (resting_rec["_pos"] as Vector3).distance_to(expect) < 0.05,
			"NPC in sosta segue il pad (scarto %.2f m)" % (resting_rec["_pos"] as Vector3).distance_to(expect))
		node.position.y -= 1.0
	_scene.remove_child(tr)
	tr.free()


func _test_aviator_minor_fixes() -> void:
	var T := AviatorTrafficScript
	var habs := _traffic_habitats()
	var classes: Dictionary = T.classify(habs)
	# 2) Piazzamento iniziale (state_at): velocita' che cresce e cala lungo i primi/ultimi metri.
	var rec: Dictionary = T.make_population(classes, 1, 0, 0)[0]
	var info: Dictionary = T.leg_info(rec, classes, 1)
	var fs := float(info["flight_s"])
	var v0 := T.leg_distance(info, 0.1) / 0.1
	var vmid := (T.leg_distance(info, fs * 0.5 + 0.5) - T.leg_distance(info, fs * 0.5 - 0.5))
	var vend := (T.leg_distance(info, fs) - T.leg_distance(info, fs - 0.1)) / 0.1
	_check(v0 <= T.EASE_V0_MS + 1.0, "decollo lento (%.1f m/s)" % v0)
	_check(vend <= T.EASE_V0_MS + 1.0, "atterraggio lento (%.1f m/s)" % vend)
	_approx(vmid, float(info["speed"]), 0.2, "crociera a velocita' piena")
	_approx(T.leg_distance(info, fs), float(info["length"]), 0.01, "a fine tappa percorsa tutta la curva")
	var prev_d := 0.0
	var mono := true
	for k in range(1, 200):
		var d := T.leg_distance(info, fs * float(k) / 199.0)
		mono = mono and d >= prev_d - 1e-4
		prev_d = d
	_check(mono, "distanza percorsa monotona")
	var short := {"length": 30.0, "speed": 20.0}
	short["flight_s"] = T.leg_flight_time(30.0, 20.0)
	_approx(T.leg_distance(short, float(short["flight_s"])), 30.0, 0.01, "tappa corta: rampe accorciate")
	# 3) e 8) Collisione: spenta vicino ai pad e se l'NPC si accende addosso al pilota.
	# Argomenti: pilota in volo, NPC in sosta, distanza, secondi dal decollo, distanza dal pad d'arrivo, gia' acceso.
	_check(not T.collision_wanted(true, false, 50.0, 1.0, 500.0, false), "decollo: NPC non solido nei primi secondi")
	_check(not T.collision_wanted(true, false, 50.0, 30.0, 20.0, false), "atterraggio: NPC non solido a meno di 40 m dal pad")
	_check(T.collision_wanted(true, false, 50.0, 30.0, 500.0, false), "in crociera vicino: solido")
	_check(not T.collision_wanted(true, false, 2.0, 30.0, 500.0, false), "non si accende sovrapposto al pilota")
	_check(T.collision_wanted(true, false, 2.0, 30.0, 500.0, true), "gia' acceso resta acceso (l'urto conta)")
	_check(not T.collision_wanted(false, false, 50.0, 30.0, 500.0, true), "pilota non in volo: mai solido")
	_check(not T.collision_wanted(true, true, 50.0, 30.0, 500.0, true), "in sosta: mai solido")
	_check(not T.collision_wanted(true, false, 400.0, 30.0, 500.0, true), "oltre 300 m: non solido")
	# 4) Nessun habitat caricato: nessun NPC, nessun errore.
	var empty_tr: Node3D = AviatorTrafficScript.new()
	empty_tr.call("setup", [], null)
	_check((empty_tr.get("records") as Array).is_empty(), "senza habitat: nessun aviatore")
	empty_tr.call("step", 0.1)
	empty_tr.free()
	# 5) Stato di volo dal tipo enumerato del pilota.
	_check(T.PLAYER_FLYING_STATE == PlayerControllerScript.FlightState.FLYING, "stato FLYING dall'enum del pilota")
	# 6) Nessuna luce motore negli NPC.
	var n6: Node3D = AviatorNpcScript.new()
	n6.call("setup", {"index": 1, "group": "high", "kind": AviatorModelScript.KIND_HITECH, "palette_index": 1, "speed": 20.0})
	_check(n6.find_children("*", "OmniLight3D", true, false).is_empty(), "NPC senza OmniLight3D")
	n6.free()
	# 7) Chiamata a freddo a tempo avanzato: costo lineare nelle tappe.
	var cold: Dictionary = T.make_population(classes, 1, 0, 0)[0]
	var t0 := Time.get_ticks_usec()
	var st_cold: Dictionary = T.state_at(cold, classes, 250000.0)
	var ms := float(Time.get_ticks_usec() - t0) / 1000.0
	_check((st_cold["pos"] as Vector3).is_finite() and int(st_cold["leg"]) > 400, "a freddo dopo %d tappe: posizione finita" % int(st_cold["leg"]))
	_check(ms < 2500.0, "a freddo: tempo lineare (%.0f ms)" % ms)
	var warm: Dictionary = T.make_population(classes, 1, 0, 0)[0]
	var tt := 0.0
	while tt < 6000.0:
		T.state_at(warm, classes, tt)
		tt += 50.0
	var st_w: Dictionary = T.state_at(warm, classes, 6000.0)
	var st_c: Dictionary = T.state_at(T.make_population(classes, 1, 0, 0)[0], classes, 6000.0)
	_check((st_w["pos"] as Vector3).is_equal_approx(st_c["pos"]), "cache delle destinazioni coerente col calcolo a freddo")


func _test_stricter_docking() -> void:
	_check(is_equal_approx(PlayerControllerScript.DOCK_MAX_SPEED, 8.0), "attracco sotto 8 m/s")
	_check(is_equal_approx(HabitatStation.DOCK_ZONE_RADIUS, 9.0) and is_equal_approx(HabitatStation.DOCK_ZONE_HEIGHT, 5.0), "zona habitat 9 m x 5 m")
	_check(is_equal_approx(FloatingOrganismScript.DOCK_ZONE_ABOVE, 5.0), "zona organismi 5 m sopra la corona")
	var player := _scene.get_node_or_null("Player") as Node3D
	var station: Node3D = null
	for st in _scene.get_node("Habitats").get_children():
		if str(st.get("habitat_id")) == "windward_rest":
			station = st
	if player == null or station == null:
		_check(false, "pilota e Windward Rest presenti")
		return
	var cases := [[Vector3(0, 0, -12), false, "12 m/s: niente attracco"], [Vector3(0, -2, -5.5), true, "6 m/s in discesa: attracco"],
		[Vector3(0, 3, -5), true, "cabrata di frenata (sale a 3 m/s, 5.8 m/s): attracco"], [Vector3(0, 0, -11.5), false, "52 km, 11.5 m/s (soglia 11): niente attracco"]]
	for c in cases:
		if int(player.get("state")) != 1:
			if int(player.get("state")) == 2:
				player.call("respawn")
			player.call("launch")
		player.set("_dock_cooldown", 0.0)
		player.global_position = (station.call("get_dock_position") as Vector3) + Vector3(0, 2, 0)
		player.set("velocity", c[0] + FlightPhysicsScript.air_drift(player.get("last_atmo"), Vector3.ZERO))
		player.call("on_pad_entered", station, player)
		_check((int(player.get("state")) == 0) == bool(c[1]), str(c[2]))
		player.call("on_pad_exited", station, player)
	# In alta quota l'aria rarefatta frena meno: soglia piu' alta (Sextant, 62.8 km).
	var high: Node3D = null
	for st in _scene.get_node("Habitats").get_children():
		if str(st.get("habitat_id")) == "sextant_observatory":
			high = st
	_check(high != null, "Sextant Observatory presente")
	if high != null:
		for c in [[Vector3(0, -3, -15), true, "62.8 km, 15 m/s: attracco"], [Vector3(0, 0, -32), false, "62.8 km, 32 m/s: niente attracco"]]:
			if int(player.get("state")) != 1:
				if int(player.get("state")) == 2:
					player.call("respawn")
				player.call("launch")
			player.set("_dock_cooldown", 0.0)
			player.global_position = (high.call("get_dock_position") as Vector3) + Vector3(0, 2, 0)
			player.set("velocity", c[0] + FlightPhysicsScript.air_drift(player.get("last_atmo"), Vector3.ZERO))
			player.call("on_pad_entered", high, player)
			_check((int(player.get("state")) == 0) == bool(c[1]), str(c[2]))
			player.call("on_pad_exited", high, player)
	if int(player.get("state")) != 0:
		player.call("respawn")


func _test_aviator_far_lod() -> void:
	var a: Node3D = AviatorNpcScript.new()
	a.call("setup", {"index": 2, "group": "high", "kind": AviatorModelScript.KIND_HITECH, "palette_index": 2, "speed": 20.0})
	var b: Node3D = AviatorNpcScript.new()
	b.call("setup", {"index": 9, "group": "deep", "kind": AviatorModelScript.KIND_STEAMPUNK, "palette_index": 9, "speed": 20.0})
	for npc in [a, b]:
		var far := npc.get_node_or_null("FarModel") as MeshInstance3D
		_check(far != null, "FarModel presente")
		if far == null:
			continue
		_check(far.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF, "FarModel senza ombre")
		for key in ["far_mesh_flying", "far_mesh_standing"]:
			var m: ArrayMesh = npc.get(key)
			_check(m != null and m.get_surface_count() >= 1 and m.get_surface_count() <= 2, "%s: 1-2 superfici" % key)
		npc.call("set_lod", false)
		_check(not (npc.get_node("Visual") as Node3D).visible and far.visible, "lontano: solo FarModel visibile")
		npc.call("apply_state", Vector3.ZERO, Vector3(0, 0, -20), 0.0, 1.0 / 60.0, false, Vector3.RIGHT)
		_check(far.mesh == npc.get("far_mesh_flying"), "lontano in volo: mesh prona")
		npc.call("apply_state", Vector3.ZERO, Vector3.ZERO, 0.0, 1.0 / 60.0, true, Vector3.RIGHT)
		_check(far.mesh == npc.get("far_mesh_standing"), "lontano in sosta: mesh in piedi")
		npc.call("set_lod", true)
		_check((npc.get_node("Visual") as Node3D).visible and not far.visible, "vicino: modello articolato")
	var ma: Material = (a.get("far_mesh_flying") as ArrayMesh).surface_get_material(0)
	var mb: Material = (b.get("far_mesh_flying") as ArrayMesh).surface_get_material(0)
	_check(ma != null and ma == mb, "materiali del modello lontano condivisi tra NPC")
	a.free()
	b.free()


func _test_scene_aviator_lod() -> void:
	var traffic := _scene.get_node_or_null("AviatorTraffic")
	var player := _scene.get_node_or_null("Player") as Node3D
	if traffic == null or player == null:
		_check(false, "traffico presente")
		return
	for i in range(30):
		traffic.call("step", 1.0 / 60.0)
	var far_ok := true
	var near_ok := true
	var seen := 0
	for npc in traffic.get_children():
		if not (npc as Node3D).visible:
			continue
		seen += 1
		var d := (npc as Node3D).global_position.distance_to(player.global_position)
		var is_near := bool(npc.get("is_near"))
		if d > AviatorTrafficScript.LOD_FAR_M and is_near:
			far_ok = false
		if d < AviatorTrafficScript.LOD_NEAR_M and not is_near:
			near_ok = false
	_check(seen > 0, "NPC visibili dallo spawn (%d)" % seen)
	_check(far_ok, "oltre 130 m: modello lontano")
	_check(near_ok, "sotto 110 m: modello articolato")


func _test_aviator_engine_flex() -> void:
	var T := AviatorTrafficScript
	for kind in [AviatorModelScript.KIND_STEAMPUNK, AviatorModelScript.KIND_HITECH]:
		var npc: Node3D = AviatorNpcScript.new()
		npc.call("setup", {"index": 5, "group": "x", "kind": kind, "palette_index": 5, "speed": 20.0})
		npc.call("set_lod", true)
		var plume := npc.find_child("Plume", true, false) as MeshInstance3D
		_check(plume != null, "%s: scia del motore" % kind)
		npc.call("apply_state", Vector3.ZERO, Vector3(0, 4, -20), 0.0, 1.0 / 60.0, false, Vector3.RIGHT, 1.0)
		var em: StandardMaterial3D = npc.get("_engine_mat")
		_check(em != null and em.emission_energy_multiplier >= 3.0, "%s: ugelli accesi in salita" % kind)
		_check(plume != null and plume.visible, "%s: scia visibile con spinta" % kind)
		npc.call("apply_state", Vector3.ZERO, Vector3(0, 0, -20), 0.0, 1.0 / 60.0, false, Vector3.RIGHT, 0.0)
		_check(plume != null and not plume.visible and em.emission_energy_multiplier < 0.5, "%s: motore spento in planata" % kind)
		# Flessione delle ali segmento per segmento (come il pilota).
		var seg0 := npc.find_child("WingLeft", true, false).get_node("WingSegment_0") as Node3D
		var open_y: float = AviatorModelScript.HITECH_WING_SEGMENTS[0][3] if kind == AviatorModelScript.KIND_HITECH else float(PlayerControllerScript.WING_OPEN_SWEEPS[0])
		var r1 := seg0.rotation
		var sum_y := 0.0
		var changed := false
		for i in range(120):
			npc.call("apply_state", Vector3.ZERO, Vector3(0, 0, -20), 0.0, 1.0 / 60.0, false, Vector3.RIGHT, 0.0)
			changed = changed or not seg0.rotation.is_equal_approx(r1)
			sum_y += seg0.rotation.y
		_check(changed, "%s: ali che si flettono in volo" % kind)
		_approx(sum_y / 120.0, open_y, 0.06, "%s: freccia media dell'ala conservata" % kind)
		npc.free()


func _test_aviator_review2_minors() -> void:
	# M1: il traffico non avanza piu' del pilota in un blocco lungo (8 tick di fisica).
	var T := AviatorTrafficScript
	_approx(T.frame_dt(1.0), 8.0 / 60.0, 0.0001, "blocco di 1 s: traffico limitato a 8 tick")
	_approx(T.frame_dt(1.0 / 60.0), 1.0 / 60.0, 0.0001, "frame normale invariato")
	_approx(T.frame_dt(NAN), 0.0, 0.0001, "delta non finito: fermo")
	for kind in [AviatorModelScript.KIND_STEAMPUNK, AviatorModelScript.KIND_HITECH]:
		var npc: Node3D = AviatorNpcScript.new()
		npc.call("setup", {"index": 3, "group": "x", "kind": kind, "palette_index": 3, "speed": 20.0})
		npc.call("set_lod", true)
		var wing := npc.find_child("WingLeft", true, false) as Node3D
		var open: Array = (npc.get("_wing_open") as Dictionary)[wing]
		# Punto di giunzione di ogni segmento nel riferimento del precedente (posa aperta).
		var joints: Array = []
		for n in range(1, open.size()):
			var xp: Transform3D = (open[n - 1] as Array)[1]
			var xn: Transform3D = (open[n] as Array)[1]
			joints.append(xp.affine_inverse() * xn.origin)
		var worst := 0.0
		for i in range(90):
			npc.call("apply_state", Vector3.ZERO, Vector3(0, 0, -30), 0.0, 1.0 / 60.0, false, Vector3.RIGHT, 0.0)
			for n in range(1, open.size()):
				var sp := (open[n - 1] as Array)[0] as Node3D
				var sn := (open[n] as Array)[0] as Node3D
				worst = maxf(worst, (sp.transform * (joints[n - 1] as Vector3)).distance_to(sn.position))
		_check(worst < 0.002, "%s: ali flesse senza fessure alle giunzioni (%.4f m)" % [kind, worst])
		# M3: l'inizio dell'atterraggio parte dalla posa flessa, senza scatto.
		var before: Array = []
		for pair: Array in open:
			before.append(((pair as Array)[0] as Node3D).basis)
		# Passo minuscolo: misura il salto, non l'avanzamento normale della piega.
		npc.call("apply_state", Vector3.ZERO, Vector3.ZERO, 0.0, 1.0 / 600.0, true, Vector3.RIGHT, 0.0)
		var jump := 0.0
		for n in range(open.size()):
			var b0: Basis = before[n]
			var b1 := ((open[n] as Array)[0] as Node3D).basis
			jump = maxf(jump, b0.get_rotation_quaternion().angle_to(b1.get_rotation_quaternion()))
		_check(jump < 0.03, "%s: inizio atterraggio senza scatto delle ali (%.3f rad)" % [kind, jump])
		npc.free()


func _test_aviator_far_transparency() -> void:
	var npc: Node3D = AviatorNpcScript.new()
	npc.call("setup", {"index": 4, "group": "x", "kind": AviatorModelScript.KIND_HITECH, "palette_index": 4, "speed": 20.0})
	# Visore in vetro aggiunto al rig: nel modello lontano deve restare trasparente.
	var glass := StandardMaterial3D.new()
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.albedo_color = Color(0.3, 0.6, 0.9, 0.4)
	var box := BoxMesh.new()
	box.material = glass
	var mi := MeshInstance3D.new()
	mi.mesh = box
	(npc.get_node("Visual") as Node3D).add_child(mi)
	var baked: ArrayMesh = npc.call("_bake_far")
	var found := false
	var plume_free := true
	for si in range(baked.get_surface_count()):
		var m := baked.surface_get_material(si) as BaseMaterial3D
		var cols: PackedColorArray = baked.surface_get_arrays(si)[Mesh.ARRAY_COLOR]
		if m != null and m.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED:
			found = cols.size() == 24 and is_equal_approx(cols[0].a, 0.4)
		else:
			for c in cols:
				if c.a < 0.999:
					plume_free = false
	_check(found, "parte trasparente in una superficie trasparente, alfa conservato")
	_check(plume_free, "nessuna parte trasparente (scia inclusa) nelle superfici opache")
	_check(baked.get_surface_count() <= 3, "al massimo 3 superfici")
	var other: Node3D = AviatorNpcScript.new()
	other.call("setup", {"index": 5, "group": "x", "kind": AviatorModelScript.KIND_STEAMPUNK, "palette_index": 5, "speed": 20.0})
	(other.get_node("Visual") as Node3D).add_child(mi.duplicate())
	var baked2: ArrayMesh = other.call("_bake_far")
	var shared := false
	for si in range(baked.get_surface_count()):
		for sj in range(baked2.get_surface_count()):
			var a := baked.surface_get_material(si) as BaseMaterial3D
			if a != null and a.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED and a == baked2.surface_get_material(sj):
				shared = true
	_check(shared, "materiale trasparente condiviso tra NPC")
	npc.free()
	other.free()


func _test_dock_relative_to_air() -> void:
	var FP := FlightPhysicsScript
	var atmo := {"wind_speed_ms": 80.0}
	_check(FP.air_drift(atmo, Vector3.ZERO).is_equal_approx(Vector3(80.0 * FP.WIND_DRIFT_SCALE, 0.0, 0.0)), "deriva dell'aria dal vento medio")
	_check(FP.air_drift(atmo, Vector3(1.0, 5.0, 2.0)).is_equal_approx(Vector3(80.0 * FP.WIND_DRIFT_SCALE + 1.0, 0.0, 2.0)), "piu' il vento meteo orizzontale")
	_check(FP.air_drift({}, Vector3(NAN, 0.0, 0.0)) == Vector3.ZERO, "input non validi: nessuna deriva")
	var P := PlayerControllerScript
	var habitat := Node3D.new()
	var air := Vector3(10.0, 0.0, 0.0)
	_approx(P.relative_approach_speed(air + Vector3(0.0, -3.0, -4.0), habitat, air), 5.0, 0.0001, "habitat: velocita' rispetto all'aria")
	_approx(P.relative_approach_speed(Vector3(20.0, 0.0, 0.0), habitat), 20.0, 0.0001, "senza aria: velocita' assoluta")
	var org: Node3D = FloatingOrganismScript.new()
	org.call("configure", _ecosystem().organisms[0])
	var drift: Vector3 = org.call("get_drift_velocity")
	_approx(P.relative_approach_speed(drift + Vector3(3.0, 0.0, 0.0), org, air), 3.0, 0.0001, "organismo: sempre rispetto alla sua deriva")
	habitat.free()
	org.free()


## Da ogni direzione d'arrivo (sopravento, sottovento, traverso) deve esistere una frenata reale
## (fisica vera, senza turbolenza) che porta sotto la soglia d'attracco a ogni habitat e organismo:
## col pallone (in alto si resta fermi nell'aria) o con una richiamata (in basso l'aria e' densa).
func _test_dock_reachable_balloon() -> void:
	var m := _model()
	var targets: Array = []
	for h in m.habitats:
		targets.append([str(h.get("id", "?")), float(h["alt_km"]), null])
	for spec in _ecosystem().organisms:
		var org: Node3D = FloatingOrganismScript.new()
		org.call("configure", spec)
		targets.append([str(spec.get("id", "?")), float(org.get("alt_km")), org])
	# [pallone, beccheggio finale in gradi, motore]
	var plans := [[true, 30.0, 0.0], [false, 50.0, 0.0], [false, 70.0, 1.0], [false, 130.0, 1.0]]
	for t in targets:
		var atmo := m.sample(float(t[1]))
		var air: Vector3 = FlightPhysicsScript.air_drift(atmo, Vector3.ZERO)
		var worst := 0.0
		for d: Vector3 in [Vector3.LEFT, Vector3.RIGHT, Vector3.FORWARD]:
			var best := INF
			for plan: Array in plans:
				var fp := FlightPhysicsScript.new()
				fp.turbulence_enabled = false
				var b := Basis.looking_at(d, Vector3.UP)
				var target := deg_to_rad(float(plan[1]))
				var pitched := 0.0
				var v: Vector3 = air + d * 30.0
				for i in range(600):
					var dt := 1.0 / 60.0
					if pitched < target:
						var step := minf(1.15 * dt, target - pitched)
						b = (b * Basis(Vector3.RIGHT, step)).orthonormalized()
						pitched += step
					v = fp.compute_step(v, b, atmo, float(plan[2]), bool(plan[0]), dt)["velocity"]
					if i > 30:
						best = minf(best, PlayerControllerScript.relative_approach_speed(v, t[2], air))
			worst = maxf(worst, best)
		var lim: float = PlayerControllerScript.dock_speed_limit(float(t[1]))
		_check(worst < lim, "%s (%.1f km): attracco raggiungibile da ogni direzione sotto %.1f m/s (%.2f)" % [t[0], t[1], lim, worst])
		if t[2] != null:
			(t[2] as Node).free()


func _test_dock_limit_by_altitude() -> void:
	var P := PlayerControllerScript
	_approx(P.dock_speed_limit(46.0), 8.0, 0.0001, "in basso: 8 m/s")
	_approx(P.dock_speed_limit(49.0), 8.0, 0.0001, "fino a 49 km: 8 m/s")
	_approx(P.dock_speed_limit(50.0), 9.5, 0.0001, "50 km: 9.5 m/s")
	_approx(P.dock_speed_limit(52.0), 11.0, 0.0001, "52 km: 11 m/s")
	_approx(P.dock_speed_limit(61.5), 24.25, 0.0001, "interpolazione tra 61 e 62 km")
	_approx(P.dock_speed_limit(70.0), 30.0, 0.0001, "tetto 30 m/s")
	_approx(P.dock_speed_limit(NAN), 8.0, 0.0001, "quota non valida: 8 m/s")
	var prev := 0.0
	var mono := true
	for i in range(0, 200):
		var l: float = P.dock_speed_limit(45.0 + i * 0.1)
		mono = mono and l >= prev
		prev = l
	_check(mono, "soglia che non cala mai salendo")
	var hab := Node3D.new()
	hab.set_meta("unused", true)
	_approx(P.station_dock_limit(null, 60.0), P.dock_speed_limit(60.0), 0.0001, "senza stazione: quota del pilota")
	var h: Node3D = HabitatStationScript.new()
	h.set("alt_km", 61.0)
	_approx(P.station_dock_limit(h, 50.0), P.dock_speed_limit(61.0), 0.0001, "con stazione: quota della stazione")
	h.free()
	hab.free()


## Senza pallone: una richiamata reale (fisica vera) deve portare sotto la soglia della quota
## a ogni habitat e organismo, arrivando col vento al traverso.
func _test_dock_reachable_flare() -> void:
	var m := _model()
	var targets: Array = []
	for h in m.habitats:
		targets.append([str(h.get("id", "?")), float(h["alt_km"]), null])
	for spec in _ecosystem().organisms:
		var org: Node3D = FloatingOrganismScript.new()
		org.call("configure", spec)
		targets.append([str(spec.get("id", "?")), float(org.get("alt_km")), org])
	for t in targets:
		var atmo := m.sample(float(t[1]))
		var air: Vector3 = FlightPhysicsScript.air_drift(atmo, Vector3.ZERO)
		var best := INF
		for v0: float in [30.0, 45.0]:
			for deg: float in [40.0, 50.0, 70.0, 130.0]:
				for th: float in [0.0, 1.0]:
					var fp := FlightPhysicsScript.new()
					fp.turbulence_enabled = false
					var b := Basis.looking_at(Vector3.FORWARD, Vector3.UP)
					var target := deg_to_rad(deg)
					var pitched := 0.0
					var v: Vector3 = air + Vector3.FORWARD * v0
					for i in range(480):
						var dt := 1.0 / 60.0
						if pitched < target:
							var step := minf(1.15 * dt, target - pitched)
							b = (b * Basis(Vector3.RIGHT, step)).orthonormalized()
							pitched += step
						v = fp.compute_step(v, b, atmo, th, false, dt)["velocity"]
						best = minf(best, PlayerControllerScript.relative_approach_speed(v, t[2], air))
		var lim: float = PlayerControllerScript.dock_speed_limit(float(t[1]))
		_check(best < lim - 1.0, "%s (%.1f km): richiamata sotto %.1f m/s con margine (%.2f)" % [t[0], t[1], lim, best])
		if t[2] != null:
			(t[2] as Node).free()


func _test_engine_feedback_shared() -> void:
	var A := AviatorModelScript
	var azure: Color = A.ENGINE_GLOW_COLOR
	_check(azure.b >= 0.9 and azure.b > azure.r + 0.3 and azure.g > azure.r, "colore del motore azzurro (%s)" % azure)
	_check(A.PLUME_COLOR.b > A.PLUME_COLOR.r + 0.3 and A.PLUME_COLOR.a < 1.0, "scia azzurra e trasparente")
	for kind in [A.KIND_STEAMPUNK, A.KIND_HITECH]:
		var root := Node3D.new()
		var m: RefCounted = A.new(kind, A.palette_for(kind, 2))
		m.call("build", root)
		var mat: StandardMaterial3D = m.get("_engine_material")
		_check(mat.emission == azure, "%s: ugelli azzurri" % kind)
		_check((m.get("_engine_light") as OmniLight3D).light_color == azure, "%s: luce del motore azzurra" % kind)
		root.free()
	var origin := Node3D.new()
	var plume: MeshInstance3D = A.build_plume(origin)
	_check(plume != null and plume.name == "Plume" and plume.get_parent() == origin, "scia creata sotto l'origine")
	_check(not plume.visible and (plume.material_override as StandardMaterial3D).albedo_color == A.PLUME_COLOR, "scia spenta e azzurra")
	var em := StandardMaterial3D.new()
	A.apply_engine_thrust(1.0, em, plume)
	_check(plume.visible and is_equal_approx(plume.scale.y, 1.0), "spinta piena: scia lunga")
	_approx(em.emission_energy_multiplier, 4.2, 0.0001, "spinta piena: ugelli accesi")
	A.apply_engine_thrust(0.0, em, plume)
	_check(not plume.visible, "motore spento: niente scia")
	_approx(em.emission_energy_multiplier, 0.2, 0.0001, "motore spento: brace")
	A.apply_engine_thrust(NAN, em, plume)
	_check(not plume.visible, "spinta NaN: spento")
	A.apply_engine_thrust(0.5, null, null)
	origin.free()


## Pilota: stessa scia degli NPC, accesa solo in volo con spinta.
func _test_engine_feedback_player() -> void:
	var A := AviatorModelScript
	var player := _scene.get_node_or_null("Player")
	if player == null:
		_check(false, "pilota presente")
		return
	var pp := _rig_node(player, "Plume") as MeshInstance3D
	_check(pp != null and pp.get_parent().name == "PlumeOrigin", "pilota: scia sotto PlumeOrigin")
	if pp == null:
		return
	var npc: Node3D = AviatorNpcScript.new()
	npc.call("setup", {"index": 1, "group": "x", "kind": A.KIND_HITECH, "palette_index": 1, "speed": 20.0})
	var np := npc.find_child("Plume", true, false) as MeshInstance3D
	_check(np != null and np.material_override == pp.material_override and np.mesh.get_aabb().size.is_equal_approx(pp.mesh.get_aabb().size), "pilota e NPC: stessa scia")
	npc.free()
	if int(player.get("state")) != 1:
		if int(player.get("state")) == 2:
			player.call("respawn")
		player.call("launch")
	player.set("thrust_ratio", 1.0)
	player.call("_update_visuals", 0.016)
	_check(pp.visible, "pilota in volo con spinta: scia accesa")
	player.set("thrust_ratio", 0.0)
	player.call("_update_visuals", 0.016)
	_check(not pp.visible, "pilota senza spinta: scia spenta")


func _test_aviator_palettes() -> void:
	var A := AviatorModelScript
	for kind in [A.KIND_HITECH, A.KIND_STEAMPUNK]:
		var a: Dictionary = A.palette_for(kind, 7)
		var b: Dictionary = A.palette_for(kind, 7)
		_check(a == b, "%s: palette deterministica" % kind)
		var suits := {}
		for i in range(12):
			var pal: Dictionary = A.palette_for(kind, i)
			for key in ["suit", "membrane", "accent"]:
				_check(pal.get(key) is Color, "%s %d: colore %s" % [kind, i, key])
			suits[str(pal["suit"])] = true
			if kind == A.KIND_HITECH:
				_check((pal["suit"] as Color).v >= 0.7, "hitech %d: tuta chiara (v=%.2f)" % [i, (pal["suit"] as Color).v])
				_check(not bool(pal["worn"]), "hitech %d: tuta nuova" % i)
			else:
				_check(bool(pal["worn"]), "steampunk %d: tuta usurata" % i)
		_check(suits.size() >= 6, "%s: almeno 6 tute diverse su 12 NPC (%d)" % [kind, suits.size()])
	_check(A.HITECH_PALETTES.size() == 6 and A.STEAMPUNK_PALETTES.size() == 6, "6 palette per tipo")


func _model_materials(root: Node) -> Array:
	var out: Array = []
	var stack: Array = [root]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		for c in n.get_children():
			stack.append(c)
		if n is MeshInstance3D and (n as MeshInstance3D).material_override is StandardMaterial3D:
			out.append((n as MeshInstance3D).material_override)
	return out


func _test_aviator_hitech_model() -> void:
	var A := AviatorModelScript
	var required := ["PressureSuit", "Helmet", "ArmLeft", "ArmRight", "LegLeft", "LegRight", "KneeLeft", "KneeRight",
		"AnkleLeft", "AnkleRight", "WingLeft", "WingRight", "WingSegment_0", "WingSegment_1", "WingSegment_2",
		"Primaries", "WingTipLeft", "WingTipRight", "FlatpackEngine", "Nozzle_L", "Nozzle_R"]
	var pivots := {}
	for kind in [A.KIND_STEAMPUNK, A.KIND_HITECH]:
		var pivot := Node3D.new()
		var m: RefCounted = A.new(kind, A.palette_for(kind, 2))
		m.call("build", pivot)
		pivots[kind] = pivot
		for n in required:
			_check(pivot.find_child(n, true, false) != null, "%s: nodo %s" % [kind, n])
		var wl: Node3D = m.get("wing_left")
		_check(wl != null and wl.has_meta("spans") and wl.has_meta("sweeps") and wl.has_meta("side"), "%s: meta ala" % kind)
		_check(m.get("_helmet_root") != null and m.get("_visor_material") != null and m.get("_engine_material") != null,
			"%s: riferimenti per l'animazione" % kind)
		_check((m.get("_arm_pivots") as Array).size() == 2 and (m.get("_leg_pivots") as Array).size() == 2, "%s: arti" % kind)
	var hitech: Node3D = pivots[A.KIND_HITECH]
	var steam: Node3D = pivots[A.KIND_STEAMPUNK]
	_check(hitech.find_child("DarkVisor", true, false) != null, "hitech: visiera scura")
	var brassy := 0
	var emissive_edge := false
	for mat in _model_materials(hitech):
		var c: Color = (mat as StandardMaterial3D).albedo_color
		if c.is_equal_approx(A.BRASS_COLOR) or c.is_equal_approx(A.COPPER_COLOR):
			brassy += 1
		if (mat as StandardMaterial3D).emission_enabled and mat != hitech.find_child("Nozzle_L", true, false).material_override:
			emissive_edge = true
	_check(brassy == 0, "hitech: niente ottone o rame (%d)" % brassy)
	_check(emissive_edge, "hitech: bordo d'attacco luminoso")
	var span_h := 0.0
	var span_s := 0.0
	for v in (hitech.find_child("WingLeft", true, false).get_meta("spans") as Array):
		span_h += float(v)
	for v in (steam.find_child("WingLeft", true, false).get_meta("spans") as Array):
		span_s += float(v)
	_check(span_h > span_s, "hitech: apertura alare maggiore (%.2f > %.2f)" % [span_h, span_s])
	# Tuta usurata: materiali opachi.
	var worn_suit: StandardMaterial3D = steam.find_child("ArmLeft", true, false).get_child(0).material_override
	_check(worn_suit.roughness >= 0.85, "steampunk NPC: tuta opaca (%.2f)" % worn_suit.roughness)
	for p in pivots.values():
		(p as Node3D).free()


func _test_player_model_snapshot() -> void:
	var p: Node3D = PlayerControllerScript.new()
	p.call("_build_visuals")
	var visual := p.get_node_or_null("Visual")
	_check(visual != null, "rig Visual costruito")
	if visual != null:
		var fp := model_fingerprint(visual)
		_check(int(fp["meshes"]) == SNAPSHOT_MESH_COUNT, "mesh del pilota invariate (%d)" % int(fp["meshes"]))
		_check(fp["names"] == SNAPSHOT_NAMES, "nomi dei nodi del rig invariati")
		_check(fp["colors"] == SNAPSHOT_COLORS, "colori dei materiali invariati: %s" % str(fp["colors"]))
		_approx(float(fp["geo"]), SNAPSHOT_GEO, 0.002, "geometria del rig invariata")
	p.free()


func _test_player_roll_rate() -> void:
	# Virate piu' dolci: rollio rallentato del 33% (2.2 -> 1.47 rad/s), senza limite di inclinazione.
	var p: Node = PlayerControllerScript.new()
	_approx(float(p.roll_rate), 1.47, 0.0001, "roll_rate 1.47 rad/s (-33%)")
	p.free()


func _test_wing_pitch_closure() -> void:
	var P := PlayerControllerScript
	_check(P.WING_PITCH_DIVE_FULL_DEG == -75.0 and P.WING_PITCH_OPEN_HIGH_DEG == 45.0 and P.WING_PITCH_CLIMB_FULL_DEG == 85.0, "soglie -75 / 45 / 85")
	for p in [0.0, 10.0, 30.0, 45.0]:
		_approx(P.pitch_wing_closure(p), 0.0, 0.0, "ali aperte a %.0f gradi" % p)
	_check(P.pitch_wing_closure(-30.0) > 0.25 and P.pitch_wing_closure(-60.0) > 0.75, "picchiata: -30 > 0.25, -60 > 0.75")
	for p in [-75.0, -80.0, -90.0]:
		_approx(P.pitch_wing_closure(p), 1.0, 0.0001, "chiuse a %.0f gradi" % p)
	_approx(P.pitch_wing_closure(65.0), 0.5, 0.0001, "meta' chiusura a +65 gradi")
	for p in [85.0, 88.0, 90.0]:
		_approx(P.pitch_wing_closure(p), 1.0, 0.0001, "chiuse a +%.0f gradi" % p)
	for v in [NAN, INF, -INF]:
		_approx(P.pitch_wing_closure(v), 0.0, 0.0, "valore non finito -> 0")
	# Monotonia: crescente scendendo da 0 a -90 e salendo da 45 a 90; continua.
	var prev := 0.0
	for i in range(1, 91):
		var c := P.pitch_wing_closure(-float(i))
		_check(c >= prev - 1e-9 and c - prev < 0.05, "picchiata monotona e continua a -%d" % i)
		prev = c
	prev = 0.0
	for i in range(46, 91):
		var c := P.pitch_wing_closure(float(i))
		_check(c >= prev - 1e-9 and c - prev < 0.06, "cabrata monotona e continua a +%d" % i)
		prev = c


func _test_wing_segment_rotations() -> void:
	var P := PlayerControllerScript
	var open_r := P.compute_wing_segment_rotations(1.0, 0.0, 0.0)
	var open_l := P.compute_wing_segment_rotations(-1.0, 0.0, 0.0)
	_check(open_r.size() == 3 and open_l.size() == 3, "3 porzioni alari")
	_approx(open_l[0].y, 0.12, 1e-6, "ala sinistra aperta: WingSegment_0 a 0.12 rad")
	_approx(open_r[0].y, -0.12, 1e-6, "ala destra aperta: freccia speculare")
	for i in range(3):
		var wave := sin(-float(i) * 0.45) * 0.05 * (0.5 + 0.5 * float(i))
		_check(open_r[i].is_equal_approx(Vector3(float(P.WING_OPEN_TWIST[i]), -float(P.WING_OPEN_SWEEPS[i]), float(P.WING_OPEN_ARCH[i]) + wave)),
			"porzione %d aperta: twist/freccia/arco (+onda)" % i)
		var fold_r := P.compute_wing_segment_rotations(1.0, 1.0, 0.3)[i]
		_check(fold_r.is_equal_approx(Vector3(float(P.WING_FOLD_TWIST[i]), -float(P.WING_FOLD_SWEEPS[i]), float(P.WING_FOLD_ARCH[i]))),
			"porzione %d piegata (pallone/pad)" % i)
		var dive_r := P.compute_wing_segment_rotations(1.0, 0.0, 1.0, 0.8, 1.3)[i]
		_check(dive_r.is_equal_approx(Vector3(float(P.WING_DIVE_TWIST[i]), -float(P.WING_DIVE_SWEEPS[i]), float(P.WING_DIVE_ARCH[i]))),
			"porzione %d in picchiata (senza onda ne' freccia da velocita')" % i)
	# Simmetria e chiusura monotona verso dietro (mai in avanti) al crescere di pitch_closure.
	for wave in [0.0, 1.1, 2.7]:
		for k in range(11):
			var c := float(k) / 10.0
			var r := P.compute_wing_segment_rotations(1.0, 0.0, c, 0.5, wave)
			var l := P.compute_wing_segment_rotations(-1.0, 0.0, c, 0.5, wave)
			for i in range(3):
				_check(l[i].is_equal_approx(Vector3(r[i].x, -r[i].y, -r[i].z)), "simmetria porzione %d (c %.1f)" % [i, c])
				_check(-r[i].y > 0.0, "porzione %d sempre verso dietro (c %.1f)" % [i, c])
	var prev: Array = [-INF, -INF, -INF]
	for k in range(11):
		var r := P.compute_wing_segment_rotations(1.0, 0.0, float(k) / 10.0, 0.3)
		for i in range(3):
			_check(-r[i].y >= float(prev[i]) - 1e-6, "freccia porzione %d monotona con la chiusura" % i)
			prev[i] = -r[i].y
	# Onda elastica: muove l'arco in volo, sparisce da chiuse.
	var w1 := P.compute_wing_segment_rotations(1.0, 0.0, 0.0, 0.0, 0.0)
	var w2 := P.compute_wing_segment_rotations(1.0, 0.0, 0.0, 0.0, 1.5)
	_check(absf(w1[2].z - w2[2].z) > 0.01 and is_equal_approx(w1[0].y, w2[0].y), "onda elastica sull'arco, freccia invariata")
	var bad := P.compute_wing_segment_rotations(NAN, NAN, INF, NAN, INF)
	var finite := true
	for v in bad:
		finite = finite and (v as Vector3).is_finite()
	_check(bad.size() == 3 and finite, "ingressi non finiti gestiti")


func _test_wing_no_spoilers_scene() -> void:
	var player := _scene.get_node_or_null("Player")
	if player == null:
		_check(false, "Player presente")
		return
	for wing_name in ["WingLeft", "WingRight"]:
		var tip := player.find_child(wing_name, true, false).get_node_or_null("Primaries") as Node3D
		if tip == null:
			_check(false, "%s/Primaries presente" % wing_name)
			continue
		var names: Array = []
		var boxes := 0
		for c in tip.get_children():
			names.append(str(c.name))
			if c is MeshInstance3D and (c as MeshInstance3D).mesh is BoxMesh:
				boxes += 1
		names.sort()
		var marker := "WingTipLeft" if wing_name == "WingLeft" else "WingTipRight"
		var expected: Array = [marker]
		for f in range(AviatorModelScript.PRIMARY_COUNT):
			expected.append("Feather_%d" % f)
			expected.append("Shaft_%d" % f)
		expected.sort()
		_check(names == expected, "%s/Primaries: solo penne, steli e %s (%s)" % [wing_name, marker, names])
		_check(boxes == 0, "%s: nessuno spoiler verticale" % wing_name)
		for f in range(AviatorModelScript.PRIMARY_COUNT):
			var fm := tip.get_node_or_null("Feather_%d" % f) as MeshInstance3D
			_check(fm != null and fm.mesh is ArrayMesh, "%s Feather_%d e' una penna modellata" % [wing_name, f])


## Origine di ogni porzione (e di Primaries) = estremita' 3D della porzione precedente.
func _wing_joint_gap(wing: Node3D) -> float:
	var side: float = wing.get_meta("side", 1.0)
	var spans: Array = wing.get_meta("spans", [])
	var worst := 0.0
	var expected := Vector3.ZERO
	for i in range(spans.size()):
		var seg := wing.get_node("WingSegment_%d" % i) as Node3D
		worst = maxf(worst, seg.position.distance_to(expected))
		expected = seg.position + seg.basis * Vector3(side * float(spans[i]) * 0.95, 0.0, 0.0)
	worst = maxf(worst, (wing.get_node("Primaries") as Node3D).position.distance_to(expected))
	return worst


func _wing_pose_points(wing: Node3D, rig: Node3D) -> Array:
	var pts: Array = []
	for i in range(3):
		pts.append(rig.global_transform.affine_inverse() * (wing.get_node("WingSegment_%d" % i) as Node3D).global_position)
	var tip := wing.get_node("Primaries") as Node3D
	pts.append(rig.global_transform.affine_inverse() * tip.global_position)
	for f in range(5):
		pts.append(rig.global_transform.affine_inverse() * (tip.get_node("Feather_%d" % f) as Node3D).global_position)
	return pts


func _test_wing_articulation_scene() -> void:
	var player := _scene.get_node_or_null("Player") as Node3D
	if player == null:
		_check(false, "Player presente")
		return
	var rig := player.find_child("BodyRig", true, false) as Node3D
	var wl := player.find_child("WingLeft", true, false) as Node3D
	var wr := player.find_child("WingRight", true, false) as Node3D
	if int(player.get("state")) != 0:
		player.call("respawn")
	player.call("launch")
	player.set_physics_process(false)
	var animator: Variant = player.get("animator")
	for i in range(10):
		animator.step(0.1)
	player.set("last_pose", animator.step(0.0))
	var configs := [["aperto", 0.0, false], ["picchiata -60", -60.0, false], ["cabrata +80", 80.0, false], ["pallone", 0.0, true]]
	var open_seg0 := Vector3.ZERO
	var open_tip_z := 0.0
	for cfg in configs:
		player.velocity = Vector3.ZERO
		player.global_basis = Basis.from_euler(Vector3(deg_to_rad(float(cfg[1])), 0.0, 0.0))
		player.set("balloon_active", bool(cfg[2]))
		player.set("_wing_flex_phase", 0.9)
		for i in range(90):
			player.call("_update_visuals", 1.0 / 60.0)
		var label: String = cfg[0]
		var c := float(player.get("_pitch_wing_closure"))
		var r := float(player.get("_balloon_retract"))
		if label == "aperto":
			_check(c == 0.0 and r == 0.0, "aperto: nessuna chiusura")
			open_seg0 = (wr.get_node("WingSegment_0") as Node3D).rotation
			open_tip_z = (wr.get_node("Primaries") as Node3D).position.z
		elif label == "pallone":
			_approx(r, 1.0, 0.0001, "pallone: ali completamente retratte")
		else:
			_check(c > 0.75, "%s: chiusura col beccheggio (%.2f)" % [label, c])
		for w in [wl, wr]:
			_check(_wing_joint_gap(w) < 0.001, "%s %s: giunzioni unite (%.5f m)" % [label, w.name, _wing_joint_gap(w)])
			for i in range(3):
				var rot := (w.get_node("WingSegment_%d" % i) as Node3D).rotation
				_check(absf(rot.z) > 0.005 or absf(rot.x) > 0.005, "%s %s porzione %d: flessione 3D (%s)" % [label, w.name, i, rot])
		# Simmetria: punti dell'ala sinistra = specchio su X di quelli dell'ala destra (riferimento BodyRig).
		var pl := _wing_pose_points(wl, rig)
		var pr := _wing_pose_points(wr, rig)
		var asym := 0.0
		for k in range(pl.size()):
			asym = maxf(asym, (pl[k] as Vector3).distance_to(Vector3(-(pr[k] as Vector3).x, (pr[k] as Vector3).y, (pr[k] as Vector3).z)))
		_check(asym < 0.001, "%s: ali simmetriche su X, Y, Z (scarto %.5f m)" % [label, asym])
		# In chiusura la punta va indietro rispetto all'ala aperta.
		if label != "aperto":
			var tip_r := wr.get_node("Primaries") as Node3D
			_check(tip_r.position.z > open_tip_z + 0.2, "%s: punta raccolta verso dietro (z %.2f > %.2f)" % [label, tip_r.position.z, open_tip_z])
	_approx(open_seg0.y, -0.12, 0.01, "aperto: freccia di spalla 0.12 rad")
	_check(open_seg0.z > 0.1, "aperto: spalla sollevata ad arco (%.2f)" % open_seg0.z)
	player.set("balloon_active", false)
	player.global_basis = Basis.IDENTITY
	player.set_physics_process(true)
	player.call("respawn")


func _test_wing_balloon_retract_scene() -> void:
	var player := _scene.get_node_or_null("Player") as Node3D
	if player == null:
		_check(false, "Player presente")
		return
	var wc := player.get_node_or_null("WingCollider") as CollisionShape3D
	var wr := player.find_child("WingRight", true, false) as Node3D
	if int(player.get("state")) != 0:
		player.call("respawn")
	player.call("launch")
	player.set_physics_process(false)
	var animator: Variant = player.get("animator")
	for i in range(10):
		animator.step(0.1)
	player.set("last_pose", animator.step(0.0))
	player.velocity = Vector3.ZERO
	player.global_basis = Basis.IDENTITY
	var suit: Variant = player.get("suit")
	suit.reset()
	_check(not wc.disabled, "ali aperte in volo: WingCollider attivo")
	player.call("_toggle_balloon")
	_check(bool(player.get("balloon_active")) and wc.disabled, "pallone aperto: WingCollider disattivo")
	var prev := float(player.get("_balloon_retract"))
	var rising := true
	for i in range(20):
		player.call("_update_visuals", 1.0 / 60.0)
		var r := float(player.get("_balloon_retract"))
		rising = rising and r >= prev
		prev = r
	_check(rising and prev > 0.5 and prev < 1.0, "ritrazione graduale in sincronia col pallone (%.2f)" % prev)
	for i in range(60):
		player.call("_update_visuals", 1.0 / 60.0)
	_approx(float(player.get("_balloon_retract")), 1.0, 0.0001, "ali retratte del tutto")
	var seg1 := wr.get_node("WingSegment_1") as Node3D
	_check(seg1.rotation.is_equal_approx(Vector3(PlayerControllerScript.WING_FOLD_TWIST[1], -PlayerControllerScript.WING_FOLD_SWEEPS[1], PlayerControllerScript.WING_FOLD_ARCH[1])),
		"porzione centrale nella piega compatta (%s)" % seg1.rotation)
	player.call("_toggle_balloon")
	_check(not bool(player.get("balloon_active")) and not wc.disabled, "pallone chiuso in volo: WingCollider di nuovo attivo")
	prev = float(player.get("_balloon_retract"))
	var falling := true
	for i in range(90):
		player.call("_update_visuals", 1.0 / 60.0)
		var r := float(player.get("_balloon_retract"))
		falling = falling and r <= prev
		prev = r
	_check(falling and prev == 0.0, "ali riaperte automaticamente")
	_approx((wr.get_node("WingSegment_0") as Node3D).rotation.y, -0.12, 0.01, "assetto di volo ripristinato")
	player.set_physics_process(true)
	player.call("respawn")


## Tutti i vertici della prima superficie sono finiti.
func _mesh_vertices_finite(m: ArrayMesh) -> bool:
	if m.get_surface_count() == 0:
		return false
	for v: Vector3 in m.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
		if not (is_finite(v.x) and is_finite(v.y) and is_finite(v.z)):
			return false
	return true


## Le normali della prima superficie puntano in media lontano da centre (mesh chiusa e convessa).
func _normals_outward(m: ArrayMesh, centre: Vector3) -> bool:
	if m.get_surface_count() == 0:
		return false
	var arr := m.surface_get_arrays(0)
	var verts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var norms: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
	if norms.size() != verts.size():
		return false
	var bad := 0
	for i in range(verts.size()):
		if norms[i].dot(verts[i] - centre) < 0.0:
			bad += 1
	return bad <= verts.size() / 20


func _test_mesh_loft() -> void:
	var m: ArrayMesh = MeshLoftScript.loft([Vector4(0, 0.2, 0.1, 0), Vector4(1, 0.4, 0.3, 0.05)], 12)
	_check(m.get_surface_count() == 1, "loft: una superficie")
	var bb := m.get_aabb()
	_approx(bb.size.x, 0.8, 0.01, "loft: larghezza = 2 * raggio max")
	_approx(bb.size.z, 1.0, 0.01, "loft: lunghezza = z1 - z0")
	_approx(bb.end.y, 0.35, 0.01, "loft: y_offset + semi-altezza")
	_check(_mesh_vertices_finite(m), "loft: vertici finiti")
	_check(_normals_outward(m, Vector3(0, 0.05, 0.5)), "loft: normali verso l'esterno")
	var boxy: ArrayMesh = MeshLoftScript.loft([Vector4(0, 0.2, 0.2, 0), Vector4(1, 0.2, 0.2, 0)], 16, 4.0)
	_approx(boxy.get_aabb().size.x, 0.4, 0.01, "loft superellisse: stessa larghezza")
	_check(MeshLoftScript.loft([Vector4(0, 0.2, 0.1, 0)]).get_surface_count() == 0, "loft: 1 sezione -> vuota")
	_check(MeshLoftScript.loft([Vector4(0, NAN, 0.1, 0), Vector4(1, 0.2, 0.1, 0)]).get_surface_count() == 0, "loft: NaN -> vuota")
	_check(MeshLoftScript.loft([Vector4(0, 0, 0, 0), Vector4(1, 0, 0, 0)]).get_surface_count() == 0, "loft: raggi nulli -> vuota")
	# Sezioni intermedie morbide: passano per gli originali, raggi mai negativi.
	var base := [Vector4(0, 0.02, 0.02, 0), Vector4(0.3, 0.3, 0.25, 0.01), Vector4(0.6, 0.02, 0.02, 0)]
	var smooth: Array = MeshLoftScript.smooth_sections(base, 3)
	_check(smooth.size() == 3 + 2 * 3, "sezioni morbide: %d" % smooth.size())
	_check(smooth[0] == base[0] and smooth[4] == base[1] and smooth[8] == base[2], "sezioni morbide: passano per gli originali")
	var ok_r := true
	var ok_z := true
	for i in range(smooth.size()):
		var sec: Vector4 = smooth[i]
		ok_r = ok_r and sec.y >= 0.0 and sec.z >= 0.0
		if i > 0:
			ok_z = ok_z and sec.x > (smooth[i - 1] as Vector4).x
	_check(ok_r and ok_z, "sezioni morbide: raggi >= 0 e z crescente")
	_check(MeshLoftScript.smooth_sections(base, 0) == base, "sezioni morbide: 0 passi = invariato")
	# Fascia aperta su un arco: solo meta' superiore (angoli 0..PI), nessun tappo.
	var patch: ArrayMesh = MeshLoftScript.loft_patch([Vector4(0, 0.3, 0.2, 0), Vector4(1, 0.3, 0.2, 0)], 16, 2.0, 0.0, PI)
	_check(patch.get_surface_count() == 1, "fascia: una superficie")
	_check(patch.get_aabb().position.y >= -0.001, "fascia: solo l'arco richiesto (y min %.3f)" % patch.get_aabb().position.y)
	_approx(patch.get_aabb().end.y, 0.2, 0.001, "fascia: arriva alla semi-altezza")
	_approx(patch.get_aabb().size.x, 0.6, 0.001, "fascia: estremi dell'arco inclusi")
	_check(_normals_outward(patch, Vector3(0, 0, 0.5)), "fascia: normali verso l'esterno")
	_check(MeshLoftScript.loft_patch([Vector4(0, 0.3, 0.2, 0), Vector4(1, 0.3, 0.2, 0)], 16, 2.0, 1.0, 1.0).get_surface_count() == 0, "fascia: arco nullo -> vuota")


func _test_mesh_membrane() -> void:
	var mem: ArrayMesh = MeshLoftScript.membrane(PackedVector2Array([Vector2(0, 0), Vector2(2, 0), Vector2(2, 1), Vector2(0, 1.5)]), 0.04)
	_check(mem.get_surface_count() == 1, "membrana: una superficie")
	_approx(mem.get_aabb().size.x, 2.0, 0.001, "membrana: apertura")
	_approx(mem.get_aabb().size.y, 0.04, 0.001, "membrana: spessore")
	_approx(mem.get_aabb().size.z, 1.5, 0.001, "membrana: corda")
	_check(_mesh_vertices_finite(mem), "membrana: vertici finiti")
	_check(_normals_outward(mem, Vector3(1, 0, 0.6)), "membrana: normali verso l'esterno")
	var bow := PackedVector2Array([Vector2(0, 0), Vector2(1, 1), Vector2(1, 0), Vector2(0, 1)])
	_check(MeshLoftScript.membrane(bow, 0.04).get_surface_count() == 0, "membrana a farfalla -> vuota")
	_check(MeshLoftScript.membrane(PackedVector2Array([Vector2(0, 0), Vector2(1, 0)]), 0.04).get_surface_count() == 0, "membrana: 2 punti -> vuota")


## Direzione della penna f-esima (asse +X locale della mesh) nel riferimento dell'ala.
func _primary_dir(side: float, f: int) -> Vector3:
	return Basis.from_euler(PlayerControllerScript.primary_feather_rotation(side, f)) * Vector3.RIGHT


func _test_primary_feathers_unit() -> void:
	var P := PlayerControllerScript
	_check(P.PRIMARY_COUNT >= 4 and P.PRIMARY_COUNT <= 5, "4-5 penne remiganti")
	for side: float in [-1.0, 1.0]:
		var prev_z := -INF
		for f in range(P.PRIMARY_COUNT):
			var d := _primary_dir(side, f)
			_check(signf(d.x) == side and absf(d.x) > 0.5, "penna %d lato %+.0f in fuori (%s)" % [f, side, d])
			_check(d.z > 0.3, "penna %d lato %+.0f all'indietro (%s)" % [f, side, d])
			_check(absf(d.y) < 0.01, "penna %d lato %+.0f nel piano alare" % [f, side])
			_check(d.z > prev_z, "ventaglio che si apre verso dietro (penna %d)" % f)
			prev_z = d.z
	for f in range(P.PRIMARY_COUNT):
		var r := _primary_dir(1.0, f)
		var l := _primary_dir(-1.0, f)
		_check(l.distance_to(Vector3(-r.x, r.y, r.z)) < 1e-4, "penna %d simmetrica" % f)


func _test_primary_feathers_scene() -> void:
	var player := _scene.get_node_or_null("Player") as Node3D
	if player == null:
		_check(false, "Player presente")
		return
	for wing_name in ["WingLeft", "WingRight"]:
		var wing := player.find_child(wing_name, true, false) as Node3D
		var tip := wing.get_node_or_null("Primaries") as Node3D if wing != null else null
		if tip == null:
			_check(false, "%s/Primaries presente" % wing_name)
			continue
		var side := float(wing.get_meta("side", 1.0))
		var last := Vector3(side * cos(0.42), 0.0, sin(0.42))
		_check(tip.get_node_or_null("WingTip%s" % ("Right" if side > 0.0 else "Left")) != null, "%s marker della punta" % wing_name)
		var n := 0
		for f in range(AviatorModelScript.PRIMARY_COUNT):
			var feather := tip.get_node_or_null("Feather_%d" % f) as MeshInstance3D
			if feather == null:
				_check(false, "%s Feather_%d presente" % [wing_name, f])
				continue
			n += 1
			var d := (feather.transform.basis * Vector3.RIGHT).normalized()
			_check(d.dot(last) > 0.6 and d.z > 0.0, "%s Feather_%d segue la freccia (dot %.2f, z %.2f)" % [wing_name, f, d.dot(last), d.z])
		_check(n == AviatorModelScript.PRIMARY_COUNT, "%s con tutte le penne" % wing_name)


## True se node e tutti i suoi antenati fino a stop sono visibili.
func _visible_up_to(node: Node, stop: Node) -> bool:
	var n: Node = node
	while n != null and n != stop:
		if n is Node3D and not (n as Node3D).visible:
			return false
		n = n.get_parent()
	return true


func _test_wing_membranes() -> void:
	var A := AviatorModelScript
	var expected_span := {A.KIND_STEAMPUNK: 9.37, A.KIND_HITECH: 10.65}
	for kind in [A.KIND_STEAMPUNK, A.KIND_HITECH]:
		var pivot := Node3D.new()
		var model := A.new(kind, A.palette_for(kind, 1))
		model.build(pivot)
		var all := _rig_bounds(pivot)
		_approx(all.size.x, float(expected_span[kind]), 0.10, "%s: apertura alare invariata" % kind)
		for wing: Node3D in [model.wing_left, model.wing_right]:
			for i in range(3):
				var seg := wing.get_node("WingSegment_%d" % i)
				var mem := seg.get_node_or_null("Membrane") as MeshInstance3D
				_check(mem != null and mem.mesh is ArrayMesh and mem.mesh.get_surface_count() == 1, "%s: membrana liscia nel segmento %d" % [kind, i])
			var tip := wing.get_node("Primaries") as Node3D
			var tip_chord: float = (A.HITECH_WING_SEGMENTS if kind == A.KIND_HITECH else A.STEAMPUNK_WING_SEGMENTS)[2][2]
			var f0 := tip.get_node_or_null("Feather_0") as MeshInstance3D
			var f1 := tip.get_node_or_null("Feather_1") as MeshInstance3D
			_check(f0 != null and f1 != null, "%s: penne presenti" % kind)
			if f0 != null and f1 != null:
				var width := f0.mesh.get_aabb().size.z
				_check(width >= tip_chord - 0.05 and width <= tip_chord + 0.12, "%s: penna larga quanto la punta dell'ala (%.2f vs %.2f)" % [kind, width, tip_chord])
				_check(f0.position.distance_to(f1.position) < 0.7 * width, "%s: penne sovrapposte" % kind)
			# Danno: senza segmenti esterni e remiganti non resta nulla oltre il segmento 0.
			var seg0 := wing.get_node("WingSegment_0") as Node3D
			var seg0_x := absf((seg0.transform * _rig_bounds(seg0)).get_center().x) + (seg0.transform * _rig_bounds(seg0)).size.x * 0.5
			for n in ["WingSegment_1", "WingSegment_2", "Primaries"]:
				(wing.get_node(n) as Node3D).visible = false
			var far_x := 0.0
			for mi in wing.find_children("*", "MeshInstance3D", true, false):
				if _visible_up_to(mi, wing):
					var bb := _xf_rel(mi as Node3D, wing) * (mi as MeshInstance3D).mesh.get_aabb()
					far_x = maxf(far_x, maxf(absf(bb.position.x), absf(bb.end.x)))
			_check(far_x <= seg0_x + 0.1, "%s: ala danneggiata senza pezzi sospesi (%.2f <= %.2f)" % [kind, far_x, seg0_x + 0.1])
		pivot.free()


func _mesh_materials(root: Node) -> Array:
	var out: Array = []
	for n in root.find_children("*", "MeshInstance3D", true, false):
		var mat := (n as MeshInstance3D).material_override as BaseMaterial3D
		if mat != null:
			out.append([n, mat])
	return out


func _test_opaque_organisms_scene() -> void:
	var eco := _scene.get_node_or_null("Ecosystem")
	var habitats := _scene.get_node_or_null("Habitats")
	if eco == null or habitats == null:
		_check(false, "Ecosystem e Habitats presenti")
		return
	_check(eco.get_child_count() == 75, "75 organismi in scena (%d)" % eco.get_child_count())
	var n_float := 0
	var n_harvest := 0
	var seen_variants := {}
	for org: Node3D in eco.get_children():
		# Geometria a dettaglio pieno: gli organismi lontani mostrano il proxy (nodi top_level congelati).
		org.call("_set_far_proxy", false)
		var alpha := 0
		for pair in _mesh_materials(org):
			if (pair[1] as BaseMaterial3D).transparency == BaseMaterial3D.TRANSPARENCY_ALPHA:
				alpha += 1
		_check(alpha == 0, "%s: nessuna mesh in TRANSPARENCY_ALPHA (%d)" % [org.name, alpha])
		var dome := org.get_node_or_null("Dome") as MeshInstance3D
		_check(dome != null and (dome.material_override as BaseMaterial3D).transparency == BaseMaterial3D.TRANSPARENCY_DISABLED,
			"%s: cupola opaca" % org.name)
		var top := dome.get_aabb().end.y if dome != null else 0.0
		_approx(top, float(org.get("crown_top_y")), 0.01, "%s: sommita' della cupola a crown_top_y" % org.name)
		var bodies: Array = []
		var sacs: Array = org.get("_sacs")
		bodies.append_array(sacs)
		if str(org.get("organism_kind")) == EcosystemModelScript.KIND_HARVESTER:
			n_harvest += 1
			var vname := str(org.get("variant"))
			seen_variants[vname] = true
			_check(org.get_node_or_null("CrownRing") != null, "%s: CrownRing (%s)" % [org.name, vname])
			var nets := 0
			var cages := 0
			for c in org.get_children():
				if str(c.name).begins_with("HarvestNet_"):
					nets += 1
					if c.get_node_or_null("Cage") != null:
						cages += 1
			match vname:
				"bathyscaphe":
					bodies.append(org.get_node_or_null("ArmoredHull"))
					var bathy := org.get_node_or_null("Bathysphere") as Node3D
					_check(bathy != null and bathy.position.y < -float(org.get("crown_top_y")), "%s: batisfera sotto lo scafo" % org.name)
					var lit := 0
					if bathy != null:
						for c in bathy.get_children():
							if str(c.name).begins_with("Porthole_") and ((c as MeshInstance3D).material_override as BaseMaterial3D).emission_enabled:
								lit += 1
					_check(lit == 6, "%s: 6 oblo' illuminati sulla batisfera (%d)" % [org.name, lit])
					_check((org.get("_rotors") as Array).size() == 2, "%s: doppie eliche laterali" % org.name)
					_check(nets == 4 and cages == 2, "%s: 4 reti con gabbie pesanti (%d, %d)" % [org.name, nets, cages])
				"siphonophore":
					for i in range(4):
						bodies.append(org.get_node_or_null("Chamber_%d" % i))
					_check(sacs.size() == 4, "%s: 4 camere assiali (%d)" % [org.name, sacs.size()])
					var fins := 0
					for c in org.get_children():
						if str(c.name).begins_with("SideFin_"):
							fins += 1
							bodies.append(c)
					_check(fins == 6, "%s: pinne membranose laterali (%d)" % [org.name, fins])
					_check(nets == 8, "%s: 8 reti-tentacolo (%d)" % [org.name, nets])
				"dredge_brig":
					bodies.append(org.get_node_or_null("BrigHull"))
					bodies.append(org.get_node_or_null("DeflectorSail"))
					_check(sacs.size() == 2 and org.get_node_or_null("Outrigger_0") != null and org.get_node_or_null("Outrigger_1") != null, "%s: 2 sacche outrigger" % org.name)
					var sail := org.get_node_or_null("DeflectorSail") as Node3D
					_check(sail != null and sail.position.x < -float(org.get("radius_m")), "%s: vela dorsale a poppa, fuori dalla corona" % org.name)
					_check(nets == 4, "%s: 4 reti (%d)" % [org.name, nets])
				_:
					for i in range(3):
						bodies.append(org.get_node_or_null("HullBulge_%d" % i))
					_check(sacs.size() == FloatingOrganismScript.HARVESTER_LOBE_COUNT, "%s: 4 lobi laterali" % org.name)
					var gondola := org.get_node_or_null("Gondola") as Node3D
					_check(gondola != null and gondola.position.y < -float(org.get("crown_top_y")), "%s: gondola sotto il ventre" % org.name)
					var ports := 0
					if gondola != null:
						for c in gondola.get_children():
							if str(c.name).begins_with("Porthole_"):
								var pm := (c as MeshInstance3D).material_override as BaseMaterial3D
								if pm.emission_enabled and is_equal_approx(pm.emission_energy_multiplier, 2.2) and pm.emission.is_equal_approx(Color(1.0, 0.78, 0.36)):
									ports += 1
					_check(ports >= 6, "%s: oblo' caldi emissivi (%d)" % [org.name, ports])
					_check(nets == 6, "%s: 6 reti da strascico" % org.name)
					_check(org.get_node_or_null("TailFin") != null, "%s: pinna di coda" % org.name)
					_check(org.get_node_or_null("CopperTank_0") != null and org.get_node_or_null("CopperTank_1") != null, "%s: 2 cisterne di rame" % org.name)
		else:
			n_float += 1
			bodies.append(org.get_node_or_null("BellSkirt"))
			var lobes := 0
			for sac: Node3D in sacs:
				if str(sac.name).begins_with("MarginLobe_"):
					lobes += 1
					_check(Vector2(sac.position.x, sac.position.z).length() > float(org.get("radius_m")) * 0.7, "%s: lobo sul bordo della campana" % org.name)
			_check(lobes >= 6 and lobes <= 8, "%s: corona di 6..8 lobi (%d)" % [org.name, lobes])
			_check(org.get_node_or_null("CoreSac") != null, "%s: sacco viscerale" % org.name)
			var two_seg := 0
			for c in org.get_children():
				if str(c.name).begins_with("Tentacle_") and c.get_node_or_null("Knee") != null:
					two_seg += 1
			_check(two_seg >= 4, "%s: tentacoli bi-segmentati (%d)" % [org.name, two_seg])
		for b in bodies:
			var mi := b as MeshInstance3D
			_check(mi != null and (mi.material_override as BaseMaterial3D).transparency == BaseMaterial3D.TRANSPARENCY_DISABLED,
				"%s: massa portante opaca (%s)" % [org.name, mi.name if mi != null else "?"])
	_check(n_float == 44 and n_harvest == 31, "44 floaters e 31 harvesters (%d, %d)" % [n_float, n_harvest])
	for v in ["standard", "bathyscaphe", "siphonophore", "dredge_brig"]:
		_check(seen_variants.has(v), "harvester %s in scena" % v)
	# Habitat: le sacche traslucide scrivono nel depth buffer (nessun TRANSPARENCY_ALPHA puro).
	for st: Node3D in habitats.get_children():
		if str(st.get("style")) != "bio_harvester":
			continue
		var alpha := 0
		var prepass := 0
		for pair in _mesh_materials(st):
			var t := (pair[1] as BaseMaterial3D).transparency
			alpha += 1 if t == BaseMaterial3D.TRANSPARENCY_ALPHA else 0
			prepass += 1 if t == BaseMaterial3D.TRANSPARENCY_ALPHA_DEPTH_PRE_PASS else 0
		_check(alpha == 0, "%s: nessun TRANSPARENCY_ALPHA (%d)" % [st.name, alpha])
		if str(st.get("style")) == "bio_harvester":
			_check(prepass > 0, "%s: sacche traslucide con depth pre-pass (%d)" % [st.name, prepass])
	var cam := _scene.get_node_or_null("ChaseCamera") as Camera3D
	_check(cam != null and cam.far >= 8500.0, "camera visibile fino a 8500 m")


func _body_xform(body: CollisionObject3D) -> Transform3D:
	return PhysicsServer3D.body_get_state(body.get_rid(), PhysicsServer3D.BODY_STATE_TRANSFORM)


func _test_physics_sync_scene() -> void:
	var eco := _scene.get_node_or_null("Ecosystem")
	var habitats := _scene.get_node_or_null("Habitats")
	if eco == null or habitats == null:
		_check(false, "Ecosystem e Habitats presenti")
		return
	var org := eco.get_child(0) as Node3D
	# Senza lod_target la sincronizzazione e' sempre attiva (il LOD e' testato a parte).
	org.set("lod_target", null)
	org.call("_process", 0.5)
	for nm in ["HullBody", "CrownBody"]:
		var body := org.get_node_or_null(nm) as StaticBody3D
		_check(body != null and _body_xform(body).origin.is_equal_approx(body.global_transform.origin)
			and body.global_position.is_equal_approx(org.global_position), "%s/%s sincronizzato subito col physics server" % [org.name, nm])
	var st := habitats.get_child(0) as Node3D
	st.set("lod_target", null)
	st.call("_process", 0.7)
	for nm in ["HullBody", "PadBody"]:
		var body := st.get_node_or_null(nm) as StaticBody3D
		_check(body != null and _body_xform(body).is_equal_approx(body.global_transform), "%s/%s sincronizzato subito col physics server" % [st.name, nm])
	var lod_player := _scene.get_node_or_null("Player")
	org.set("lod_target", lod_player)
	st.set("lod_target", lod_player)


func _test_wing_collider_scene() -> void:
	var player := _scene.get_node_or_null("Player") as CharacterBody3D
	if player == null:
		_check(false, "Player presente")
		return
	var wc := player.get_node_or_null("WingCollider") as CollisionShape3D
	_check(wc != null, "WingCollider presente")
	if wc == null:
		return
	var cap := wc.shape as CapsuleShape3D
	_check(cap != null and is_equal_approx(cap.radius, 0.42) and is_equal_approx(cap.height, 5.4), "capsula 0.42 x 5.4")
	_check(wc.scale == Vector3.ONE and _all_unscaled(player), "collider del pilota non scalati")
	_check(wc.position.is_equal_approx(Vector3(0.0, 0.25, 0.15)) and is_equal_approx(wc.rotation.z, PI * 0.5), "capsula orizzontale lungo X")
	_check((wc.global_transform.basis * Vector3.UP).normalized().dot(player.global_transform.basis.x.normalized()) > 0.99 or
		(wc.global_transform.basis * Vector3.UP).normalized().dot(player.global_transform.basis.x.normalized()) < -0.99, "asse della capsula lungo l'apertura alare")
	# Attraccato/morto: disattivo. In volo: attivo.
	if int(player.get("state")) == 2:
		player.call("respawn")
	if int(player.get("state")) == 1:
		player.call("respawn")
	_check(int(player.get("state")) == 0 and wc.disabled, "WingCollider disattivo da attraccato")
	player.call("launch")
	_check(int(player.get("state")) == 1 and not wc.disabled, "WingCollider attivo in volo")
	player.call("_die", SuitSystemsScript.Status.IMPACT)
	_check(wc.disabled, "WingCollider disattivo da morto")
	player.call("respawn")
	player.call("launch")
	# Contatto laterale: un palo a 2.3 m di lato manca il busto (sfera 1.2 m) ma non l'ala.
	var pole := StaticBody3D.new()
	pole.name = "TestPole"
	var ps := CollisionShape3D.new()
	var pbox := BoxShape3D.new()
	pbox.size = Vector3(0.4, 30.0, 0.4)
	ps.shape = pbox
	pole.add_child(ps)
	_scene.add_child(pole)
	var captured: Array = []
	var cb := func(sp: float, sev: float, nm: String) -> void: captured.append([sp, sev, nm])
	player.connect("collided", cb)
	var suit: Variant = player.get("suit")
	var origin := Vector3(6000.0, 1500.0, 6000.0)
	var results: Array = []
	for enabled in [true, false]:
		suit.reset()
		captured.clear()
		player.global_transform = Transform3D(Basis.IDENTITY, origin)
		player.force_update_transform()
		pole.global_position = origin + Vector3(2.3, 0.0, -5.0)
		pole.force_update_transform()
		wc.disabled = not enabled
		player.set("_impact_cooldown", 0.0)
		var hit := false
		for i in range(1200):
			var pre := Vector3(0.0, 0.0, -4.0)
			player.velocity = pre
			player.move_and_slide()
			if player.get_slide_collision_count() > 0:
				hit = true
				player.call("_resolve_collisions", pre)
				break
		results.append([hit, player.velocity, captured.duplicate(), float(suit.acid_wear)])
	wc.disabled = int(player.get("state")) != 1
	player.disconnect("collided", cb)
	pole.queue_free()
	var on: Array = results[0]
	var off: Array = results[1]
	_check(bool(on[0]), "l'ala tocca il palo laterale")
	_check(not bool(off[0]), "senza WingCollider il busto passa accanto al palo")
	_check((on[1] as Vector3).z > 0.0, "rimbalzo all'indietro dopo il contatto alare (vz %.2f)" % (on[1] as Vector3).z)
	var cap_events: Array = on[2]
	_check(cap_events.size() == 1 and is_equal_approx(float(cap_events[0][1]), PlayerControllerScript.CONTACT_FEEDBACK_SEVERITY)
		and float(cap_events[0][0]) >= 2.5 and float(cap_events[0][0]) < 6.0, "contatto lieve: collided con severita' 0.18 (%s)" % [cap_events])
	_approx(float(on[3]), 0.0, 0.0001, "contatto lieve senza danni alla tuta")
	_check(SuitSystemsScript.IMPACT_SAFE_SPEED_MS == 6.0 and PlayerControllerScript.CONTACT_FEEDBACK_SPEED_MS == 2.5, "soglie 2.5 / 6.0 m/s")
	player.call("respawn")


func _test_collided_wiring_scene() -> void:
	var player := _scene.get_node_or_null("Player")
	var cam := _scene.get_node_or_null("ChaseCamera")
	var hud := _scene.get_node_or_null("HUD")
	var visor: Variant = hud.get("visor_overlay") if hud != null else null
	if player == null or cam == null or not (visor is Object):
		_check(false, "Player, ChaseCamera e VisorOverlay presenti")
		return
	var audio := _scene.get_node_or_null("ProceduralAudio")
	player.emit_signal("collided", 3.0, 0.18, "Test")
	_check(float(cam.call("get_impact_shake")) > 0.1, "player.collided -> scossa della camera")
	_check(float((visor as Object).call("get_impact_flash")) > 0.2, "player.collided -> flash del visore")
	_check(audio != null and bool(audio.call("is_impact_active")), "player.collided -> colpo audio")


func _test_collision_rebound() -> void:
	var P := PlayerControllerScript
	var n := Vector3(0.0, 0.0, 1.0)
	var rigid: Dictionary = P.compute_collision_rebound(Vector3(0.0, 0.0, -20.0), Vector3.ZERO, n, false)
	_approx(float(rigid["closing_speed"]), 20.0, 0.0001, "velocita' di chiusura frontale")
	_approx(float(rigid["effective_speed"]), 20.0, 0.0001, "struttura rigida: velocita' piena")
	_approx((rigid["velocity"] as Vector3).z, 20.0 * P.RESTITUTION_RIGID, 0.0001, "rimbalzo secco lungo la normale")
	var bio: Dictionary = P.compute_collision_rebound(Vector3(0.0, 0.0, -20.0), Vector3.ZERO, n, true)
	_approx(float(bio["effective_speed"]), 13.0, 0.0001, "membrana: -35% di velocita' effettiva")
	_check((bio["velocity"] as Vector3).z > (rigid["velocity"] as Vector3).z, "membrana piu' elastica")
	var slow: Dictionary = P.compute_collision_rebound(Vector3(0.0, 0.0, -2.0), Vector3.ZERO, n, false)
	_approx((slow["velocity"] as Vector3).z, P.IMPACT_MIN_PUSH_MS, 0.0001, "spinta minima di distacco")
	var oblique: Dictionary = P.compute_collision_rebound(Vector3(10.0, 0.0, -10.0), Vector3.ZERO, n, false)
	_approx((oblique["velocity"] as Vector3).x, 10.0 * P.TANGENT_RETENTION, 0.0001, "componente tangenziale smorzata")
	_approx(float(oblique["closing_speed"]), 10.0, 0.0001, "solo la componente normale conta")
	var away: Dictionary = P.compute_collision_rebound(Vector3(0.0, 0.0, 5.0), Vector3.ZERO, n, false)
	_check(float(away["closing_speed"]) == 0.0 and away["velocity"] == Vector3(0.0, 0.0, 5.0), "nessun urto se ci si allontana")
	var moving: Dictionary = P.compute_collision_rebound(Vector3(8.0, 0.0, 0.0), Vector3(8.0, 0.0, 0.0), Vector3(-1.0, 0.0, 0.0), true)
	_approx(float(moving["closing_speed"]), 0.0, 0.0001, "stessa deriva dell'organismo: nessun urto")
	var unnorm: Dictionary = P.compute_collision_rebound(Vector3(0.0, -10.0, 0.0), Vector3.ZERO, Vector3(0.0, 5.0, 0.0), false)
	_approx(float(unnorm["closing_speed"]), 10.0, 0.0001, "normale non unitaria normalizzata")
	for bad: Vector3 in [Vector3(NAN, 0.0, 0.0), Vector3(INF, INF, INF)]:
		var r: Dictionary = P.compute_collision_rebound(bad, bad, bad, true)
		_check((r["velocity"] as Vector3).is_finite() and is_finite(float(r["effective_speed"])), "vettori non finiti gestiti")


## Usura da acido al 100%: ustioni profonde e morte (ACID_BURNS). Avviso dal 75%.
func _test_suit_acid_burns() -> void:
	var S := SuitSystemsScript
	_check(S.Status.ACID_BURNS == 4 and S.status_name(S.Status.ACID_BURNS) == "ACID_BURNS", "stato ACID_BURNS")
	_check(str(HudControllerScript.DEATH_TEXT.get("ACID_BURNS", "")).begins_with("ACID BURNS"), "testo di morte per acido")
	var atmo := _model().sample(52.0)
	atmo["acid_intensity"] = 1.0
	var suit := S.new()
	var t := 0.0
	while suit.status == S.Status.ALIVE and t < 3000.0:
		suit.step(1.0, atmo, 0.0, false, false)
		t += 1.0
	_check(suit.status == S.Status.ACID_BURNS, "acido pieno: morte per ustioni (%s)" % S.status_name(suit.status))
	_approx(t, 100.0 / S.ACID_WEAR_RATE, 2.0, "morte quando l'usura arriva al 100%% (%.0f s)" % t)
	_check(suit.oxygen > 0.0 and suit.suit_heat < 100.0, "non per ossigeno o calore")
	# Usura piena senza acido nell'aria: nessuna ustione nuova.
	var clean := S.new()
	clean.acid_wear = 100.0
	var dry := atmo.duplicate()
	dry["acid_intensity"] = 0.0
	clean.step(1.0, dry, 0.0, false, false)
	_check(clean.status == S.Status.ALIVE, "usura piena ma aria senza acido: vivo")
	clean.step(1.0, atmo, 0.0, false, false)
	_check(clean.status == S.Status.ACID_BURNS, "usura piena e acido: morte")
	# Da attraccati nessuna ustione (l'habitat ripara).
	var docked := S.new()
	docked.acid_wear = 100.0
	docked.step(1.0, atmo, 0.0, false, true)
	_check(docked.status == S.Status.ALIVE, "attraccato: nessuna ustione")
	var k := S.new()
	k.kill(S.Status.ACID_BURNS)
	_check(k.status == S.Status.ACID_BURNS and k.acid_wear == 100.0, "kill(ACID_BURNS): usura piena")


## Avviso d'usura da acido nell'HUD dal 75% (in volo).
func _test_hud_acid_wear_alarm() -> void:
	var hud := _scene.get_node_or_null("HUD")
	_check(hud != null, "HUD presente")
	if hud != null:
		var alarm: Label = hud.get("_alarm_label")
		hud.call("_update_alarms", {"state": 1, "alt_km": 60.0, "atmo": {}, "acid_wear": 70.0})
		_check(not alarm.text.contains("ACID WEAR"), "usura 70%: nessun avviso")
		hud.call("_update_alarms", {"state": 1, "alt_km": 60.0, "atmo": {}, "acid_wear": 82.0})
		_check(alarm.text.contains("ACID WEAR 82%"), "usura 82%: avviso (%s)" % alarm.text.replace("\n", " | "))
		hud.call("_update_alarms", {"state": 0, "alt_km": 60.0, "atmo": {}, "acid_wear": 82.0, "station_name": "X"})
		_check(not alarm.text.contains("ACID WEAR"), "attraccato: nessun avviso d'usura")

func _test_suit_apply_impact() -> void:
	var S := SuitSystemsScript
	_check(S.Status.IMPACT == 3 and S.status_name(S.Status.IMPACT) == "IMPACT", "stato IMPACT")
	_check(S.IMPACT_SAFE_SPEED_MS == 6.0 and S.IMPACT_LETHAL_SPEED_MS == 38.0, "soglie 6 / 38 m/s")
	var suit := S.new()
	var r := suit.apply_impact(5.0)
	_check(not bool(r["damaged"]) and suit.acid_wear == 0.0 and suit.oxygen == 100.0 and suit.energy == 100.0, "urto lieve: nessun danno")
	r = suit.apply_impact(NAN)
	_check(not bool(r["damaged"]), "velocita' NaN ignorata")
	r = suit.apply_impact(20.0)
	var sev := (20.0 - 6.0) / 32.0
	_check(bool(r["damaged"]) and not bool(r["lethal"]) and suit.status == S.Status.ALIVE, "urto medio: danno, ancora vivo")
	_approx(float(r["severity"]), sev, 0.0001, "severita' proporzionale")
	_approx(suit.acid_wear, lerpf(8.0, 55.0, sev), 0.0001, "usura strutturale")
	_approx(suit.oxygen, 100.0 - lerpf(3.0, 22.0, sev), 0.0001, "perdita d'urto di O2")
	_approx(suit.energy, 100.0 - lerpf(2.0, 15.0, sev), 0.0001, "perdita d'urto di energia")
	suit.reset()
	r = suit.apply_impact(38.0)
	_check(bool(r["lethal"]) and suit.status == S.Status.IMPACT and suit.acid_wear == 100.0, "schianto a 38 m/s: IMPACT")
	_check(not bool(suit.apply_impact(50.0)["damaged"]), "nessun danno dopo la morte")
	suit.reset()
	# Membrana: 40 m/s di chiusura -> 26 m/s effettivi, non letale.
	var bio: Dictionary = PlayerControllerScript.compute_collision_rebound(Vector3(0.0, 0.0, -40.0), Vector3.ZERO, Vector3.BACK, true)
	r = suit.apply_impact(float(bio["effective_speed"]))
	_check(bool(r["damaged"]) and not bool(r["lethal"]), "membrana biologica attutisce lo schianto")
	suit.reset()
	suit.acid_wear = 90.0
	r = suit.apply_impact(30.0)
	_check(suit.status == S.Status.IMPACT and bool(r["lethal"]), "tuta gia' usurata: cedimento su urto forte")
	suit.reset()
	suit.oxygen = 4.0
	suit.apply_impact(12.0)
	_check(suit.status == S.Status.HYPOXIA, "O2 esaurito dall'urto: ipossia")
	suit.reset()
	suit.kill(S.Status.IMPACT)
	_check(suit.status == S.Status.IMPACT and suit.acid_wear == 100.0, "kill(IMPACT)")
	var hud_text: String = HudControllerScript.DEATH_TEXT.get("IMPACT", "")
	_check(hud_text.begins_with("STRUCTURAL IMPACT"), "testo di morte IMPACT")


func _test_audio_impact() -> void:
	var A := ProceduralAudioScript
	_check(A.IMPACT_DURATION_S == 0.22 and A.IMPACT_MAX_AMP == 0.28, "costanti del colpo")
	var audio: Node = A.new()
	var quiet := {"airspeed": 0.0, "wind_speed_ms": 0.0, "thrust": 0.0, "density_factor": 1.0, "docked": true, "alarm": false}
	var b_quiet: PackedFloat32Array = audio.call("synthesize_buffer", 2048, quiet)
	audio.call("trigger_impact", NAN)
	audio.call("trigger_impact", 0.0)
	audio.call("trigger_impact", -1.0)
	_check(not bool(audio.call("is_impact_active")), "severita' non valida ignorata")
	audio.call("trigger_impact", 1.0)
	_check(bool(audio.call("is_impact_active")), "colpo attivo")
	var b: PackedFloat32Array = audio.call("synthesize_buffer", int(A.MIX_RATE * 0.3), quiet)
	_check(_buffer_valid(b), "campioni del colpo in [-1, 1]")
	_check(A.rms(b) > A.rms(b_quiet) * 3.0, "colpo udibile (%.4f vs %.4f)" % [A.rms(b), A.rms(b_quiet)])
	var peak := 0.0
	var d := 0.0
	for i in range(b.size()):
		peak = maxf(peak, absf(b[i]))
		if i > 0:
			d += (b[i] - b[i - 1]) * (b[i] - b[i - 1])
	_check(peak < 0.9, "nessun clipping (picco %.3f)" % peak)
	_check(sqrt(d / float(b.size() - 1)) / maxf(A.rms(b), 0.000001) < 0.16, "colpo sordo, senza alte frequenze")
	_check(not bool(audio.call("is_impact_active")), "colpo finito dopo 0.22 s")
	audio.call("trigger_impact", 0.01)
	_approx(float(audio.get("_impact_level")), 0.15, 0.0001, "severita' minima 0.15")
	audio.free()
	_approx(A.impact_envelope(0.5), 0.0, 0.0, "inviluppo nullo dopo la durata")
	_approx(A.impact_envelope(NAN), 0.0, 0.0, "inviluppo con NaN")


## AABB di ogni CollisionShape3D di `body` nello spazio locale di `owner_node`.
func _local_shape_aabbs(owner_node: Node3D, body: Node3D) -> Array[AABB]:
	var out: Array[AABB] = []
	var inv := owner_node.global_transform.affine_inverse()
	for cs in body.get_children():
		if cs is CollisionShape3D and (cs as CollisionShape3D).shape != null:
			var mesh := (cs as CollisionShape3D).shape.get_debug_mesh()
			out.append((inv * (cs as CollisionShape3D).global_transform) * mesh.get_aabb())
	return out


## Punto dentro una primitiva (coordinate locali della CollisionShape3D).
func _point_in_shape(shape: Shape3D, p: Vector3) -> bool:
	if shape is SphereShape3D:
		return p.length() <= (shape as SphereShape3D).radius
	if shape is BoxShape3D:
		var h := (shape as BoxShape3D).size * 0.5
		return absf(p.x) <= h.x and absf(p.y) <= h.y and absf(p.z) <= h.z
	if shape is CylinderShape3D:
		var c := shape as CylinderShape3D
		return Vector2(p.x, p.z).length() <= c.radius and absf(p.y) <= c.height * 0.5
	if shape is CapsuleShape3D:
		var k := shape as CapsuleShape3D
		var seg := maxf(k.height * 0.5 - k.radius, 0.0)
		return Vector3(p.x, p.y - clampf(p.y, -seg, seg), p.z).length() <= k.radius
	return false


## Punti del cilindro d'approccio sopra il pad che cadono dentro una forma di HullBody.
func _pad_clearance_hits(st: Node3D, hull: StaticBody3D) -> int:
	var C := HabitatStation
	var hits := 0
	var shapes: Array = []
	for cs in hull.get_children():
		if cs is CollisionShape3D:
			shapes.append([(cs as CollisionShape3D).shape, ((st.global_transform.affine_inverse() * (cs as CollisionShape3D).global_transform)).affine_inverse()])
	for iy in range(12):
		var y := lerpf(C.PAD_CLEAR_Y_MIN, C.PAD_CLEAR_Y_MAX, float(iy) / 11.0)
		for ir in range(8):
			var rr := C.PAD_CLEAR_RADIUS * float(ir) / 7.0
			for ia in range(32):
				var a := TAU * float(ia) / 32.0
				var p := Vector3(cos(a) * rr, y, sin(a) * rr)
				for sh: Array in shapes:
					if _point_in_shape(sh[0], (sh[1] as Transform3D) * p):
						hits += 1
	return hits


func _all_unscaled(root: Node) -> bool:
	for n in root.find_children("*", "", true, false):
		if (n is StaticBody3D or n is CollisionShape3D) and not (n as Node3D).scale.is_equal_approx(Vector3.ONE):
			return false
	return true


func _test_hull_colliders_scene() -> void:
	var habitats := _scene.get_node_or_null("Habitats")
	var eco := _scene.get_node_or_null("Ecosystem")
	if habitats == null or eco == null:
		_check(false, "Habitats ed Ecosystem presenti")
		return
	var styles := {}
	for st: Node3D in habitats.get_children():
		var hull := st.get_node_or_null("HullBody") as StaticBody3D
		_check(hull != null, "%s: HullBody presente" % st.name)
		if hull == null:
			continue
		styles[str(st.get("style"))] = true
		var aabbs := _local_shape_aabbs(st, hull)
		_check(aabbs.size() >= 2, "%s: collider strutturali (%d)" % [st.name, aabbs.size()])
		_check(_all_unscaled(st), "%s: corpi e forme fisiche non scalati" % st.name)
		_check(st.get_node_or_null("PadBody") != null, "%s: PadBody mantenuto" % st.name)
		var hits := _pad_clearance_hits(st, hull)
		_check(hits == 0, "%s: approccio al pad libero (%d punti invasi)" % [st.name, hits])
	_check(styles.size() == 9, "collider in tutti e 9 gli stili (%s)" % [styles.keys()])
	var n_org := 0
	for org: Node3D in eco.get_children():
		var hull := org.get_node_or_null("HullBody") as StaticBody3D
		_check(hull != null, "%s: HullBody presente" % org.name)
		if hull == null:
			continue
		n_org += 1
		_check(_all_unscaled(org), "%s: corpi e forme fisiche non scalati" % org.name)
		var aabbs := _local_shape_aabbs(org, hull)
		var expected := 2
		if str(org.get("organism_kind")) == EcosystemModelScript.KIND_HARVESTER:
			expected = FloatingOrganismScript.harvester_hull_shape_count(str(org.get("variant")))
		_check(aabbs.size() == expected, "%s: %d forme (%d)" % [org.name, expected, aabbs.size()])
		var top_max := -INF
		for box in aabbs:
			top_max = maxf(top_max, box.end.y)
		var limit := float(org.get("crown_top_y")) - FloatingOrganismScript.CROWN_BODY_THICKNESS
		_check(top_max <= limit + 0.001, "%s: corpo sotto la corona (%.2f <= %.2f)" % [org.name, top_max, limit])
	_check(n_org == eco.get_child_count() and n_org >= 10, "HullBody su tutti gli organismi (%d)" % n_org)


## Porta il pilota in volo a `gap` metri (oltre il raggio del suo collider) dal punto `surface`
## lungo la normale `n`, con velocita' `speed` verso la superficie (+ `carry`), e avanza fino all'urto.
## Esegue un frame minimo su habitat e organismi (il LOD fisico segue la nuova posizione del pilota).
func _wake_obstacles(player: Node3D) -> void:
	for group in ["Habitats", "Ecosystem"]:
		var holder := _scene.get_node_or_null(group)
		if holder == null:
			continue
		for n in holder.get_children():
			n.call("_process", 0.0001)
	_check(player != null, "pilota presente per il LOD fisico")


func _fly_into(player: Node3D, surface: Vector3, n: Vector3, speed: float, carry: Vector3, captured: Array) -> void:
	var suit: Variant = player.get("suit")
	if int(player.get("state")) == 2:
		player.call("respawn")
	if int(player.get("state")) == 0:
		player.call("launch")
	suit.reset()
	player.set("pad_zone_station", null)
	player.set("_dock_cooldown", 5.0)
	player.set("_impact_cooldown", 0.0)
	player.set("balloon_active", false)
	player.global_transform = Transform3D(Basis.looking_at(-n, Vector3.UP if absf(n.y) < 0.9 else Vector3.FORWARD), surface + n * 1.5)
	# Come in gioco, gli ostacoli vicini riattivano la fisica al frame successivo al teletrasporto.
	_wake_obstacles(player)
	player.set("velocity", -n * speed + carry)
	var before := captured.size()
	for i in range(30):
		if captured.size() > before or int(player.get("state")) != 1:
			break
		player.set("pad_zone_station", null)
		player.call("_process_flying", 1.0 / 60.0, float(player.call("get_altitude_km")))


func _test_collisions_scene() -> void:
	var player := _scene.get_node_or_null("Player") as Node3D
	var audio := _scene.get_node_or_null("ProceduralAudio")
	var habitats := _scene.get_node_or_null("Habitats")
	var eco := _scene.get_node_or_null("Ecosystem")
	if player == null or audio == null or habitats == null or eco == null:
		_check(false, "nodi della scena presenti")
		return
	var captured: Array = []
	var cb := func(sp: float, sev: float, nm: String) -> void: captured.append([sp, sev, nm])
	player.connect("collided", cb)
	var suit: Variant = player.get("suit")
	# 1) Decollo dal pad: nessun falso impatto.
	if int(player.get("state")) == 2:
		player.call("respawn")
	if int(player.get("state")) != 0:
		player.call("respawn")
	player.call("launch")
	for i in range(20):
		player.call("_process_flying", 1.0 / 60.0, float(player.call("get_altitude_km")))
	_check(captured.is_empty() and float(suit.acid_wear) < 1.0, "decollo senza falsi impatti")
	# 2) Scafo metallico di Windward Rest (involucro frontier) a 20 m/s.
	var frontier: Node3D = null
	for st: Node3D in habitats.get_children():
		if str(st.get("style")) == "frontier_aerostat":
			frontier = st
	if frontier == null:
		_check(false, "habitat frontier presente")
		player.disconnect("collided", cb)
		return
	var surface := frontier.to_global(Vector3(-24.0, 26.0, 13.0))
	_fly_into(player, surface, Vector3.BACK, 20.0, Vector3.ZERO, captured)
	_check(captured.size() == 1, "urto contro lo scafo rilevato da move_and_slide (%d)" % captured.size())
	if captured.size() == 1:
		_check(str(captured[0][2]) == str(frontier.get("display_name")), "ostacolo: %s" % captured[0][2])
		_check(float(captured[0][0]) > 15.0 and float(captured[0][0]) < 25.0, "velocita' d'urto ~20 m/s (%.1f)" % captured[0][0])
	_check((player.get("velocity") as Vector3).z > 0.0, "rimbalzo all'indietro dallo scafo")
	_check(float(suit.acid_wear) > 20.0 and float(suit.oxygen) < 100.0 and float(suit.energy) < 100.0, "danno alla tuta (usura %.1f)" % suit.acid_wear)
	_check(int(player.get("state")) == 1 and suit.status == SuitSystemsScript.Status.ALIVE, "urto medio: ancora in volo")
	_check(bool(audio.call("is_impact_active")), "colpo sordo nel casco (Main -> ProceduralAudio)")
	# 3) Membrana di un grande wild floater: urto attutito.
	var floater: Node3D = null
	for org: Node3D in eco.get_children():
		if str(org.get("organism_kind")) == EcosystemModelScript.KIND_WILD_FLOATER and float(org.get("radius_m")) >= 20.0:
			floater = org
	if floater != null:
		var r := float(floater.get("radius_m"))
		var ct := float(floater.get("crown_top_y"))
		var band_h := maxf(ct * 1.05, 0.8)
		var yc := ct - FloatingOrganismScript.CROWN_BODY_THICKNESS - 0.05 - band_h * 0.5
		# Il floater e' stato spostato piu' volte in questo frame: allinea subito il server fisico.
		floater.force_update_transform()
		for body in floater.find_children("*", "CollisionObject3D", true, false):
			(body as Node3D).force_update_transform()
		var fsurf := floater.to_global(Vector3(0.0, yc, r * 0.9))
		var drift: Vector3 = floater.call("get_drift_velocity")
		var n0 := captured.size()
		_fly_into(player, fsurf, Vector3.BACK, 20.0, Vector3(drift.x, 0.0, 0.0), captured)
		_check(captured.size() == n0 + 1, "urto contro la cupola del floater rilevato")
		if captured.size() == n0 + 1:
			_check(str(captured[n0][2]) == str(floater.get("display_name")), "ostacolo biologico: %s" % captured[n0][2])
			_check(float(captured[n0][0]) < 20.0 * 0.7, "membrana: velocita' effettiva ridotta (%.1f)" % captured[n0][0])
		_check((player.get("velocity") as Vector3).z - drift.z > 0.0, "rimbalzo elastico dalla membrana")
		_check(suit.status == SuitSystemsScript.Status.ALIVE, "membrana: pilota vivo")
	else:
		_check(false, "floater grande presente")
	# 4) Schianto violento: morte per cedimento strutturale.
	_fly_into(player, surface, Vector3.BACK, 45.0, Vector3.ZERO, captured)
	_check(int(player.get("state")) == 2, "schianto a 45 m/s: pilota morto")
	_check(str(player.get("death_cause")) == "IMPACT", "causa di morte IMPACT (%s)" % player.get("death_cause"))
	player.disconnect("collided", cb)
	player.call("respawn")
	_check(int(player.get("state")) == 0 and suit.status == SuitSystemsScript.Status.ALIVE, "rinascita dopo lo schianto")


func _test_marker_alpha_unit() -> void:
	var H := HudControllerScript
	_check(H.MARKER_SIZE == Vector2(180.0, 30.0), "MARKER_SIZE 180x30")
	_approx(H.compute_marker_alpha(100.0, false, true), 0.92, 0.0001, "selezionato davanti")
	_approx(H.compute_marker_alpha(100.0, true, true), 0.65, 0.0001, "selezionato alle spalle")
	_approx(H.compute_marker_alpha(100.0, true, false), 0.22, 0.0001, "alle spalle: molto discreto")
	_approx(H.compute_marker_alpha(150.0, false, false), 0.55, 0.0001, "vicino: 0.55")
	_approx(H.compute_marker_alpha(750.0, false, false), 0.34, 0.0001, "lontano: 0.34")
	_approx(H.compute_marker_alpha(450.0, false, false), 0.445, 0.0001, "a meta' strada")
	_check(H.compute_marker_alpha(5000.0, false, false) >= 0.34, "molto lontano limitato a 0.34")
	var prev := 1.0
	for d: float in [0.0, 200.0, 400.0, 600.0, 800.0]:
		var a := H.compute_marker_alpha(d, false, false)
		_check(a <= 0.55 and a <= prev, "opacita' non crescente con la distanza (%.0f m: %.3f)" % [d, a])
		prev = a
	for bad: float in [NAN, INF, -INF]:
		var a := H.compute_marker_alpha(bad, false, false)
		_check(not is_nan(a) and a >= 0.0 and a <= 0.55, "distanza non finita gestita")


## Prestazioni: il radar si aggiorna e ridisegna a 20 Hz dalla telemetria (costava ~10 ms a
## frame); TAB e cambi di bersaglio lo aggiornano subito.
func _test_radar_throttled() -> void:
	var hud := _scene.get_node_or_null("HUD")
	var player := _scene.get_node_or_null("Player")
	if hud == null or player == null:
		_check(false, "HUD e Player presenti")
		return
	_approx(HudControllerScript.RADAR_INTERVAL_S, 0.05, 0.0, "radar a 20 Hz")
	var radar: Variant = hud.get("radar_minimap")
	player.call("_emit_telemetry")
	var base: Dictionary = (player.get("last_telemetry") as Dictionary).duplicate()
	hud.set("_radar_next_us", 0)
	base["heading_deg"] = 10.0
	hud.call("on_telemetry", base)
	_approx(float(radar.get("_heading_deg")), 10.0, 0.001, "primo aggiornamento del radar")
	var d2 := base.duplicate()
	d2["heading_deg"] = 50.0
	hud.call("on_telemetry", d2)
	_approx(float(radar.get("_heading_deg")), 10.0, 0.001, "subito dopo: radar invariato")
	hud.set("_radar_next_us", 0)
	hud.call("on_telemetry", d2)
	_approx(float(radar.get("_heading_deg")), 50.0, 0.001, "dopo l'intervallo: radar aggiornato")


## Prestazioni: la telemetria (HUD, radar, cruscotto, cielo, audio) parte una volta per frame
## disegnato, non a ogni passo di fisica: con frame lenti i passi si accumulano e ogni ridisegno
## in piu' rallentava ancora (spirale verso 15 FPS).
func _test_telemetry_once_per_frame() -> void:
	var player := _scene.get_node_or_null("Player")
	if player == null:
		_check(false, "Player presente")
		return
	var count := [0]
	var cb := func(_d: Dictionary) -> void: count[0] += 1
	player.connect("telemetry_updated", cb)
	for i in 3:
		player.call("_physics_process", 1.0 / 60.0)
	_check(count[0] == 0, "nessuna telemetria dai passi di fisica (%d)" % count[0])
	player.call("_process", 1.0 / 20.0)
	_check(count[0] == 1, "una telemetria per frame (%d)" % count[0])
	player.disconnect("telemetry_updated", cb)


## Prestazioni: i testi dei marker (distanza, quota) si rifanno a MARKER_TEXT_INTERVAL_S, la
## posizione a ogni frame. Riscrivere 20 testi a frame costava piu' di tutto il resto dell'HUD.
func _test_hud_marker_text_throttled() -> void:
	var hud := _scene.get_node_or_null("HUD")
	var player := _scene.get_node_or_null("Player") as Node3D
	if hud == null or player == null:
		_check(false, "HUD e Player presenti")
		return
	_approx(HudControllerScript.MARKER_TEXT_INTERVAL_S, 0.1, 0.0, "testi dei marker a 10 Hz")
	var start := player.global_transform
	hud.call("_update_markers")
	var m: Label = (hud.get("_markers") as Array)[0]
	var text0 := m.text
	player.global_position += Vector3(120.0, 0.0, 0.0)
	hud.call("_process", 0.016)
	_check(m.text == text0, "dopo un frame il testo non cambia")
	hud.call("_process", 0.1)
	_check(m.text != text0, "dopo 0.1 s il testo segue la distanza")
	player.global_transform = start
	hud.call("_update_markers")


func _test_hud_discreet_markers() -> void:
	var hud := _scene.get_node_or_null("HUD")
	var root_ctrl := hud.get_node_or_null("HudRoot") as Control if hud != null else null
	if root_ctrl == null:
		_check(false, "HudRoot presente")
		return
	while hud.get("selected_target_index") != -1:
		hud.call("cycle_target")
	hud.call("_update_markers")
	var markers: Array = hud.get("_markers")
	_check(markers.size() == 20, "20 marker habitat")
	var panel := root_ctrl.get_node("InstrumentPanel") as Control
	var bounds := root_ctrl.get_viewport_rect()
	for m: Label in markers:
		if not m.visible:
			continue
		_check(m.get_theme_font_size("font_size") == 11, "font 11 per marker non selezionato")
		_check(m.get_theme_constant("outline_size") == 2, "outline leggero 2 px")
		_check(m.modulate.a <= 0.55 + 0.0001, "marker non selezionato discreto (alpha %.2f)" % m.modulate.a)
		var r := m.get_global_rect()
		_check(r.size.y <= HudControllerScript.MARKER_SIZE.y + 0.5, "marker alto al massimo 30 px (%.0f)" % r.size.y)
		_check(_rect_inside(r, bounds), "marker nel viewport")
		_check(not r.intersects(panel.get_global_rect()), "marker lontano dal pannello strumenti")
	# Marker spinto contro il bordo destro: finisce a sinistra del pannello, dentro lo schermo.
	var pr := panel.get_global_rect()
	for y: float in [20.0, bounds.size.y * 0.5, bounds.size.y - 40.0]:
		var p: Vector2 = HudControllerScript.avoid_panel(Vector2(bounds.size.x - 100.0, y), pr, 10.0)
		var mr := Rect2(p, HudControllerScript.MARKER_SIZE)
		_check(not mr.intersects(pr) and _rect_inside(mr, bounds), "marker al bordo destro spostato a sinistra del pannello (%s)" % mr)
	var left: Vector2 = HudControllerScript.avoid_panel(Vector2(100.0, 300.0), pr, 10.0)
	_check(left == Vector2(100.0, 300.0), "marker lontano dal pannello non si sposta")
	# Il primo bersaglio TAB e' un habitat: marker evidenziato e piu' opaco.
	hud.call("cycle_target")
	var sel: Node3D = hud.call("get_selected_target")
	var idx := (hud.get("stations") as Array).find(sel)
	_check(idx >= 0, "primo bersaglio = habitat")
	if idx >= 0:
		hud.call("_update_markers")
		var m: Label = markers[idx]
		_check(m.text.begins_with(HudControllerScript.TARGET_PREFIX), "prefisso del bersaglio")
		_check(m.get_theme_font_size("font_size") == 12, "font 12 per il bersaglio")
		_check(m.modulate.a >= 0.65 - 0.0001, "bersaglio ben visibile (alpha %.2f)" % m.modulate.a)
		_check(not m.get_global_rect().intersects(panel.get_global_rect()), "bersaglio lontano dal pannello strumenti")
	while hud.get("selected_target_index") != -1:
		hud.call("cycle_target")


func _test_balloon_closed_loop_scene() -> void:
	var player := _scene.get_node_or_null("Player")
	var hud := _scene.get_node_or_null("HUD")
	if player == null or hud == null:
		_check(false, "Player e HUD presenti")
		return
	var S := SuitSystemsScript
	var suit: Variant = player.get("suit")
	var home: Node3D = player.get("last_station")
	suit.reset()
	player.call("launch")
	var o2_start := float(suit.oxygen)
	player.call("_toggle_balloon")
	_check(bool(player.get("balloon_active")), "B: pallone dispiegato")
	_approx(float(suit.oxygen), o2_start - S.BALLOON_O2_COST, 0.0001, "15% di O2 nel pallone")
	player.call("_emit_telemetry")
	var tele: Dictionary = player.get("last_telemetry")
	_approx(float(tele.get("balloon_stored_o2", -1.0)), S.BALLOON_O2_COST, 0.0001, "telemetria balloon_stored_o2")
	hud.call("on_telemetry", tele)
	_approx(float((hud.get("cockpit_dashboard") as Control).get("balloon_stored_o2")), S.BALLOON_O2_COST, 0.0001, "cruscotto mostra l'O2 nel pallone")
	# Volo con pallone aperto: nessun ritiro automatico, gas invariato.
	var gas := float(suit.balloon_gas)
	for i in range(120):
		player.call("_process_flying", 1.0 / 60.0, float(player.call("get_altitude_km")))
	_check(bool(player.get("balloon_active")), "il pallone non si chiude da solo")
	_approx(float(suit.balloon_gas), gas, 0.0001, "gas del pallone invariato in volo")
	# Ritiro con B: O2 restituito.
	var o2_before := float(suit.oxygen)
	player.call("_toggle_balloon")
	_check(not bool(player.get("balloon_active")), "B: pallone ritirato")
	_approx(float(suit.oxygen), o2_before + S.BALLOON_O2_COST, 0.0001, "O2 restituito alle bombole")
	_approx(float(suit.balloon_stored_o2), 0.0, 0.0, "pallone vuoto")
	# Attracco con pallone aperto: O2 recuperato automaticamente.
	player.call("_toggle_balloon")
	var o2_open := float(suit.oxygen)
	player.call("dock_at", home, true)
	_check(not bool(player.get("balloon_active")), "attracco chiude il pallone")
	_approx(float(suit.oxygen), minf(o2_open + S.BALLOON_O2_COST, 100.0), 0.0001, "attracco: O2 tornato nelle bombole")
	_approx(float(suit.balloon_stored_o2), 0.0, 0.0, "attracco: pallone vuoto")
	# O2 insufficiente: rifiuto.
	player.call("launch")
	suit.oxygen = 10.0
	player.call("_toggle_balloon")
	_check(not bool(player.get("balloon_active")), "pallone rifiutato con O2 < 16%")
	_approx(float(suit.oxygen), 10.0, 0.0001, "O2 intatto dopo il rifiuto")
	player.call("dock_at", home, true)
	suit.reset()


# --- Pallone d'emergenza sempre verticale -------------------------------------------

func _pilot_attitude(yaw_deg: float, pitch_deg: float, roll_deg: float) -> Basis:
	return Basis(Vector3.UP, deg_to_rad(yaw_deg)) * Basis(Vector3.RIGHT, deg_to_rad(pitch_deg)) * Basis(Vector3.FORWARD, deg_to_rad(roll_deg))


func _basis_ok(b: Basis) -> bool:
	for v: Vector3 in [b.x, b.y, b.z]:
		if not v.is_finite() or absf(v.length() - 1.0) > 0.0001:
			return false
	return absf(b.x.dot(b.y)) < 0.0001 and absf(b.y.dot(b.z)) < 0.0001 and absf(b.z.dot(b.x)) < 0.0001 and absf(b.determinant() - 1.0) < 0.0001


func _test_balloon_model_unit() -> void:
	# Tubo a lunghezza zero (pallone chiuso): niente superficie vuota (errore "No vertices").
	var closed_b := BalloonModelScript.new()
	closed_b.set_detail(true)
	closed_b.set_inflation(0.0)
	closed_b.update_rig(Vector3(0.0, 0.1, -0.15), Vector3(0.3, 0.15, 0.6))
	var cm: ImmediateMesh = closed_b.get("_imesh")
	_check(cm.get_surface_count() == 1, "pallone chiuso: solo la superficie dei tiranti (%d)" % cm.get_surface_count())
	closed_b.free()
	var B := BalloonModelScript
	var m: Node3D = B.new()
	_check(m.name == "Balloon", "nodo chiamato Balloon")
	var env: MeshInstance3D = m.get("envelope")
	_check(env != null and env.get_parent() == m and env.mesh is SphereMesh, "involucro SphereMesh figlio diretto")
	if env != null and env.mesh is SphereMesh:
		_check(is_equal_approx((env.mesh as SphereMesh).radius, 2.4) and is_equal_approx((env.mesh as SphereMesh).height, 3.4), "forma dell'involucro invariata")
	var net: MeshInstance3D = m.get("net")
	_check(net != null and net.mesh is ArrayMesh, "rete in una sola mesh")
	if net != null and net.mesh is ArrayMesh:
		_check(net.mesh.get_surface_count() == 2, "rete + anello della bocca nella stessa mesh")
	var rigging: MeshInstance3D = m.get("rigging")
	_check(rigging != null and rigging.mesh is ImmediateMesh, "tiranti e tubo in una sola mesh dinamica")
	_check(m.find_children("*", "MeshInstance3D", true, false).size() == 3, "3 mesh per pallone (involucro, rete, sartiame)")
	_check(B.TIE_LINE_COUNT == 6, "6 tiranti")
	var harness := Vector3(0.0, -0.1, 0.05)
	var pack := Vector3(0.2, 0.05, 0.4)
	# Chiuso: niente di visibile.
	m.call("set_inflation", 0.0)
	m.call("update_rig", harness, pack)
	_check(not m.visible, "gonfiaggio 0: pallone nascosto")
	# Aperto: involucro in quota, tiranti dall'anello all'imbragatura, tubo dallo zaino alla bocca.
	m.call("set_inflation", 1.0)
	m.call("update_rig", harness, pack)
	_check(m.visible, "gonfiaggio 1: visibile")
	_approx(env.position.y, B.ENVELOPE_CENTER_Y, 0.001, "centro dell'involucro a quota piena")
	_check(env.scale.is_equal_approx(Vector3.ONE), "involucro a grandezza piena")
	var lines: Array = m.get("tie_line_ends")
	var hose: PackedVector3Array = m.get("hose_points")
	_check(lines.size() == 6 and hose.size() >= 5, "6 tiranti e tubo a punti (%d)" % hose.size())
	_check((rigging.mesh as ImmediateMesh).get_surface_count() == 2, "sartiame: tiranti + tubo")
	for i in range(lines.size()):
		var seg: Array = lines[i]
		var top: Vector3 = m.call("ring_point", i)
		_check(seg[1].distance_to(top) < 0.01 and seg[0].distance_to(harness) < 0.01,
			"tirante %d: imbragatura -> anello (%s .. %s)" % [i, seg[0], seg[1]])
	_check((m.call("ring_point", 0) as Vector3).y < env.position.y - 1.7, "anello sotto l'involucro")
	_check(hose[0].distance_to(pack) < 0.01, "tubo parte dallo zaino")
	_check(hose[hose.size() - 1].distance_to(m.call("mouth_center")) < 0.01, "tubo arriva alla bocca")
	# Meta' gonfiaggio: involucro piu' piccolo e piu' basso, tiranti sempre agganciati.
	m.call("set_inflation", 0.5)
	m.call("update_rig", harness, pack)
	_check(env.scale.x < 1.0 and env.position.y < B.ENVELOPE_CENTER_Y, "a meta' gonfiaggio piu' piccolo e piu' basso")
	_check(((m.get("tie_line_ends") as Array)[0][1] as Vector3).distance_to(m.call("ring_point", 0)) < 0.01, "tiranti agganciati anche a meta'")
	# Dettaglio lontano: niente rete ne' tubo.
	m.call("set_detail", false)
	m.call("update_rig", harness, pack)
	_check(not net.visible and rigging.visible and (rigging.mesh as ImmediateMesh).get_surface_count() == 1, "lontano: involucro e tiranti, niente rete ne' tubo")
	m.call("set_detail", true)
	m.call("update_rig", harness, pack)
	_check(net.visible and (rigging.mesh as ImmediateMesh).get_surface_count() == 2, "vicino: rete e tubo")
	# Punti non validi: nessun NaN.
	m.call("update_rig", Vector3(NAN, 0.0, 0.0), Vector3(INF, 0.0, 0.0))
	var ok := true
	for seg: Array in m.get("tie_line_ends"):
		ok = ok and (seg[0] as Vector3).is_finite() and (seg[1] as Vector3).is_finite()
	for q: Vector3 in m.get("hose_points"):
		ok = ok and q.is_finite()
	_check(ok, "punti non validi: geometria finita")
	m.free()


func _test_balloon_upright_basis() -> void:
	var P := PlayerControllerScript
	_check(P.BALLOON_ANCHOR_LOCAL == Vector3(0.0, 0.35, 0.0), "ancoraggio del pallone a (0, 0.35, 0)")
	var bad := 0
	var cases := 0
	for yaw: float in [0.0, 37.0, -110.0, 180.0]:
		for pitch: float in [0.0, 45.0, -45.0, 89.0, -89.0, 90.0, -90.0]:
			for roll: float in [0.0, 60.0, -60.0, 180.0]:
				cases += 1
				var pb := _pilot_attitude(yaw, pitch, roll)
				var b: Basis = P.upright_balloon_basis(pb, Vector3(0.6, 0.0, -0.8))
				if not (_basis_ok(b) and b.y.is_equal_approx(Vector3.UP)):
					bad += 1
	_check(bad == 0, "base verticale e ortonormale per tutti gli assetti (%d/%d errati)" % [bad, cases])
	# Segue la sola rotta orizzontale.
	var b37: Basis = P.upright_balloon_basis(_pilot_attitude(37.0, 30.0, 60.0))
	var want := -Basis(Vector3.UP, deg_to_rad(37.0)).z
	_check((-b37.z).distance_to(want) < 0.0001, "il pallone segue lo yaw del pilota")
	# Muso in verticale: usa la rotta di riserva.
	var b90: Basis = P.upright_balloon_basis(_pilot_attitude(0.0, 90.0, 0.0), Vector3(1.0, 0.3, 0.0))
	_check((-b90.z).distance_to(Vector3.RIGHT) < 0.0001, "a 90 gradi usa la rotta di riserva")
	var b_nan: Basis = P.upright_balloon_basis(Basis(Vector3(NAN, 0, 0), Vector3(0, NAN, 0), Vector3(0, 0, NAN)), Vector3(NAN, 0.0, NAN))
	_check(_basis_ok(b_nan) and b_nan.y.is_equal_approx(Vector3.UP), "base non finita gestita senza NaN")
	var b_zero: Basis = P.upright_balloon_basis(_pilot_attitude(0.0, -90.0, 0.0), Vector3.UP)
	_check(_basis_ok(b_zero) and b_zero.y.is_equal_approx(Vector3.UP), "riserva verticale -> FORWARD")


func _test_balloon_upright_scene() -> void:
	var player := _scene.get_node_or_null("Player") as Node3D
	if player == null:
		_check(false, "Player presente")
		return
	var balloon := _rig_node(player, "Balloon")
	var rig := _rig_node(player, "BodyRig")
	_check(balloon is BalloonModelScript, "pallone del giocatore = BalloonModel")
	var visual := player.get_node_or_null("Visual")
	_check(balloon != null and visual != null and balloon.get_parent() == visual, "Balloon resta figlio di Visual")
	if balloon == null or rig == null:
		return
	var envelope: MeshInstance3D = null
	for child in balloon.get_children():
		if child is MeshInstance3D and (child as MeshInstance3D).mesh is SphereMesh:
			envelope = child
	_check(envelope != null, "involucro del pallone presente")
	if envelope == null:
		return
	var home: Node3D = player.get("last_station")
	var suit: Variant = player.get("suit")
	suit.reset()
	player.call("launch")
	player.call("_toggle_balloon")
	_check(bool(player.get("balloon_active")), "pallone aperto")
	player.set("_balloon_scale", 1.0)
	var start := player.global_transform
	var rig_local_up: Vector3 = Vector3.ZERO
	for att: Vector3 in [Vector3(0, 0, 0), Vector3(20, 45, 0), Vector3(0, -60, 0), Vector3(-75, 90, 0),
			Vector3(0, 0, 60), Vector3(110, 0, -90), Vector3(0, 0, 180), Vector3(30, 45, 180)]:
		var label := "yaw %.0f pitch %.0f roll %.0f" % [att.x, att.y, att.z]
		player.global_transform = Transform3D(_pilot_attitude(att.x, att.y, att.z), start.origin)
		player.call("_update_visuals", 0.0)
		var bb := balloon.global_transform.basis
		_check(bb.y.normalized().dot(Vector3.UP) > 0.9999, "%s: pallone verticale" % label)
		_check(bb.x.is_finite() and bb.y.is_finite() and bb.z.is_finite(), "%s: nessun NaN" % label)
		var e := envelope.global_position
		var p := player.global_position
		_check(absf(e.x - p.x) < 0.05 and absf(e.z - p.z) < 0.05, "%s: involucro sulla verticale del pilota (%.3f, %.3f)" % [label, e.x - p.x, e.z - p.z])
		_check(e.y > p.y + 3.5, "%s: involucro sopra il pilota (%.2f m)" % [label, e.y - p.y])
		# Tiranti all'imbragatura e tubo allo zaino, solidali al pilota anche quando si inclina.
		var harness_w: Vector3 = player.global_transform * PlayerControllerScript.BALLOON_HARNESS_LOCAL
		var pack_w: Vector3 = player.global_transform * PlayerControllerScript.BALLOON_BACKPACK_LOCAL
		var tl: Array = balloon.get("tie_line_ends")
		var hs: PackedVector3Array = balloon.get("hose_points")
		if tl.size() > 0 and hs.size() > 0:
			_check((balloon.global_transform * (tl[0][0] as Vector3)).distance_to(harness_w) < 0.02, "%s: tirante all'imbragatura" % label)
			_check((balloon.global_transform * hs[0]).distance_to(pack_w) < 0.02, "%s: tubo dallo zaino" % label)
		# L'attacco del tubo sta sul fianco dello zaino-motore (che il restyling ha spostato).
		var engine := rig.find_child("FlatpackEngine", true, false) as Node3D
		if engine != null:
			var lp := engine.global_transform.affine_inverse() * pack_w
			var half := AviatorModelScript.FLATPACK_SIZE * 0.5
			_check(absf(lp.x) > half.x - 0.08 and absf(lp.x) < half.x + 0.05 and absf(lp.y) < half.y + 0.05 and absf(lp.z) < half.z + 0.05,
				"%s: tubo attaccato al fianco dello zaino (%.2f, %.2f, %.2f)" % [label, lp.x, lp.y, lp.z])
		# Il pilota ruota sotto il pallone: BodyRig resta solidale al Player.
		var local_up: Vector3 = (player.global_transform.basis.inverse() * rig.global_transform.basis.y).normalized()
		if rig_local_up == Vector3.ZERO:
			rig_local_up = local_up
		_check(local_up.distance_to(rig_local_up) < 0.001, "%s: BodyRig ruota col pilota" % label)
		if absf(att.y) >= 60.0 or absf(att.z) >= 90.0:
			_check(rig.global_transform.basis.y.normalized().dot(Vector3.UP) < 0.9, "%s: BodyRig non resta verticale" % label)
	player.global_transform = start
	player.call("_toggle_balloon")
	player.call("_update_visuals", 0.0)
	player.call("dock_at", home, true)
	suit.reset()


# --- Tuoni realistici, fascia di quiete, nuvole 3D -----------------------------------

func _test_lightning_thresholds() -> void:
	var W := WeatherSystemScript
	_approx(W.BASE_LIGHTNING_RATE, 0.08, 0.0, "BASE_LIGHTNING_RATE 0.08")
	_approx(W.LIGHTNING_CELL_RATE_SCALE, 0.35, 0.0, "LIGHTNING_CELL_RATE_SCALE 0.35")
	_approx(W.NEAR_LIGHTNING_DIST_M, 220.0, 0.0, "NEAR_LIGHTNING_DIST_M 220")
	var distinct := {}
	for i in range(64):
		var th := W.strike_threshold(i)
		_check(th >= 1.15 and th <= 2.85, "soglia %d in [1.15, 2.85] (%.3f)" % [i, th])
		_approx(th, W.strike_threshold(i), 0.0, "soglia deterministica")
		if i < 8:
			distinct[snappedf(th, 0.001)] = true
	_check(distinct.size() >= 5, "almeno 5 soglie distinte nei primi 8 fulmini (%d)" % distinct.size())
	_approx(W.strike_threshold(-5), W.strike_threshold(0), 0.0, "indice negativo come 0")
	var near := 0
	for i in range(100):
		if W.is_near_strike_index(i):
			near += 1
	_check(near >= 30 and near <= 50, "circa 40%% di fulmini vicini (%d/100)" % near)
	# Cella fuori portata: il tasso di fondo e' l'unico contributo.
	var w := _weather()
	var vortex := _cell(w, "kraken_maelstrom")
	var center := WeatherSystemScript.cell_world_center(vortex)
	# Cella isolata: le correnti raddoppiate vicine (portata 2.5 x raggio) non devono contribuire.
	w.cells = [vortex]
	var full := w.lightning_rate_at(center, float(vortex["alt_km"]), 1.0)
	_approx(full, W.BASE_LIGHTNING_RATE + float(vortex["lightning_rate"]) * W.LIGHTNING_CELL_RATE_SCALE, 0.0001, "tasso al centro cella scalato del 35%")


func _test_thunder_envelope() -> void:
	var A := ProceduralAudioScript
	_approx(A.THUNDER_FREQ_MIN, 24.0, 0.0, "THUNDER_FREQ_MIN 24")
	_approx(A.THUNDER_FREQ_MAX, 58.0, 0.0, "THUNDER_FREQ_MAX 58")
	_approx(A.THUNDER_DISTANCE_REF_M, 250.0, 0.0, "THUNDER_DISTANCE_REF_M 250")
	_approx(A.thunder_near_factor(30.0), 1.0, 0.0, "30 m: vicino")
	_approx(A.thunder_near_factor(210.0), 0.5, 0.0001, "210 m: a meta'")
	_approx(A.thunder_near_factor(500.0), 0.0, 0.0, "500 m: lontano")
	_approx(A.thunder_near_factor(NAN), 0.0, 0.0, "NaN: lontano")
	# Lontano: nessuno schiocco, crescita graduale fino al climax, poi coda.
	var far_s := []
	for t: float in [0.0, 0.10, 0.35, 1.05, 2.5, 5.0]:
		var e: Dictionary = A.thunder_envelope(t, 0.0)
		_approx(float(e["crack"]), 0.0, 0.0, "lontano: niente schiocco a %.2f s" % t)
		far_s.append(float(e["swell"]))
	_approx(float(far_s[0]), 0.0, 0.0001, "lontano: parte da 0")
	_check(far_s[3] > far_s[2] and far_s[2] > far_s[1], "lontano: crescita graduale (%.2f < %.2f < %.2f)" % [far_s[1], far_s[2], far_s[3]])
	_approx(float(far_s[3]), 1.0, 0.0001, "lontano: climax a 1.05 s")
	_check(far_s[4] < far_s[3] and far_s[5] > 0.0, "lontano: coda lunga")
	_approx(float(A.thunder_envelope(6.3, 0.0)["total"]), 0.0, 0.0, "lontano: finito dopo ~6.2 s")
	# Vicino: schiocco forte subito, climax rapido a 0.30 s.
	var crack_max := 0.0
	for t: float in [0.005, 0.015, 0.03, 0.05]:
		crack_max = maxf(crack_max, float(A.thunder_envelope(t, 1.0)["crack"]))
	_check(crack_max > 0.5, "vicino: schiocco > 0.5 nei primi 0.05 s (%.2f)" % crack_max)
	_approx(float(A.thunder_envelope(0.30, 1.0)["swell"]), 1.0, 0.0001, "vicino: climax a 0.30 s")
	_approx(float(A.thunder_envelope(0.5, 1.0)["crack"]), 0.0, 0.0, "schiocco finito dopo 0.24 s")
	_approx(float(A.thunder_envelope(4.3, 1.0)["total"]), 0.0, 0.0, "vicino: finito dopo ~4.2 s")
	for bad: float in [NAN, -1.0]:
		var e: Dictionary = A.thunder_envelope(bad, 0.5)
		_approx(float(e["total"]), 0.0, 0.0, "eta' anomala gestita")
	var weird: Dictionary = A.thunder_envelope(0.4, NAN)
	_check(not is_nan(float(weird["total"])) and float(weird["total"]) <= 1.0, "near_factor NaN gestito")


func _thunder_profile(distance_m: float) -> Dictionary:
	var a: Node = ProceduralAudioScript.new()
	var silent := {"airspeed": 0.0, "wind_speed_ms": 0.0, "thrust": 0.0, "density_factor": 1.0, "docked": true, "alarm": false}
	a.call("trigger_thunder", 1.0, distance_m)
	var buf: PackedFloat32Array = a.call("synthesize_buffer", 22050 * 3, silent)
	var win := 2205
	var peak_t := 0.0
	var peak := 0.0
	for i in range(buf.size() / win):
		var acc := 0.0
		for j in range(win):
			acc += buf[i * win + j] * buf[i * win + j]
		var r := sqrt(acc / float(win))
		if r > peak:
			peak = r
			peak_t = float(i) * 0.1
	var first := 0.0
	for j in range(5512):
		first += buf[j] * buf[j]
	var hf := 0.0
	var lf := 0.0
	for j in range(1, buf.size()):
		var d := buf[j] - buf[j - 1]
		hf += d * d
		lf += buf[j] * buf[j]
	var valid := _buffer_valid(buf)
	a.free()
	return {"peak_t": peak_t, "first_rms": sqrt(first / 5512.0), "hf_ratio": hf / maxf(lf, 1e-9), "valid": valid}


func _test_thunder_synthesis() -> void:
	var near := _thunder_profile(100.0)
	var far := _thunder_profile(500.0)
	_check(bool(near["valid"]) and bool(far["valid"]), "campioni finiti in [-1, 1]")
	_check(float(near["first_rms"]) > float(far["first_rms"]) * 4.0, "vicino: piu' energia nei primi 0.25 s (%.4f vs %.4f)" % [near["first_rms"], far["first_rms"]])
	_check(float(near["hf_ratio"]) > float(far["hf_ratio"]) * 20.0, "vicino: piu' contenuto medio-alto (schiocco) (%.4f vs %.5f)" % [near["hf_ratio"], far["hf_ratio"]])
	_check(float(far["peak_t"]) > 0.6, "lontano: picco di RMS dopo 0.6 s (%.1f s)" % far["peak_t"])
	_check(float(near["peak_t"]) < 0.6, "vicino: climax rapido (%.1f s)" % near["peak_t"])
	# Il tuono finisce: dopo la coda non e' piu' attivo.
	var a: Node = ProceduralAudioScript.new()
	a.call("trigger_thunder", 1.0, 500.0)
	_check(bool(a.call("is_thunder_active")), "tuono attivo")
	a.call("synthesize_buffer", 22050 * 7, {"docked": true})
	_check(not bool(a.call("is_thunder_active")), "tuono esaurito dopo ~6.2 s")
	a.call("trigger_thunder", NAN, 100.0)
	_check(not bool(a.call("is_thunder_active")), "intensita' NaN ignorata")
	a.free()


func _test_thunder_delay() -> void:
	_approx(MainScript.MAX_THUNDER_DELAY_S, 2.6, 0.0, "MAX_THUNDER_DELAY_S 2.6")
	_approx(MainScript.thunder_delay_for_distance(0.0), 0.0, 0.0, "0 m: sincrono")
	_approx(MainScript.thunder_delay_for_distance(40.0), 0.0, 0.0, "40 m: sincrono")
	_check(MainScript.thunder_delay_for_distance(100.0) > 0.0, "100 m: piccolo ritardo")
	_check(MainScript.thunder_delay_for_distance(219.0) < 0.55, "vicino: < 0.55 s")
	_check(MainScript.thunder_delay_for_distance(600.0) > 1.5, "lontano: ritardo naturale")
	_approx(MainScript.thunder_delay_for_distance(5000.0), 2.6, 0.0, "limite 2.6 s")
	_approx(MainScript.thunder_delay_for_distance(NAN), 0.0, 0.0, "NaN gestito")


## Passaggi per lo zero al secondo (~ frequenza dominante) del motore a una data spinta.
func _zero_cross_rate(A: GDScript, base: Dictionary, thrust: float) -> float:
	var data := base.duplicate()
	data["thrust"] = thrust
	var a: Node = A.new()
	var b := PackedFloat32Array()
	for k in range(3):
		b = a.call("synthesize_buffer", 22050, data)
	a.free()
	var crossings := 0
	for i in range(1, b.size()):
		if (b[i - 1] < 0.0) != (b[i] < 0.0):
			crossings += 1
	return float(crossings) * 0.5 * 22050.0 / float(b.size())


## Filtro passa-banda a variabili di stato: guadagno 1 sul centro, forte attenuazione lontano.
func _test_audio_svf_bandpass() -> void:
	var A := ProceduralAudioScript
	var c: Vector4 = A.svf_bp_coeffs(2000.0, 15.0, 22050.0)
	var g := tan(PI * 2000.0 / 22050.0)
	_approx(c.w, 1.0 / 15.0, 0.000001, "k = 1/Q")
	_approx(c.x, 1.0 / (1.0 + g * (g + c.w)), 0.000001, "a1 ZDF")
	_approx(c.y, g * c.x, 0.000001, "a2 = g*a1")
	_approx(c.z, g * c.y, 0.000001, "a3 = g*a2")
	# Frequenza oltre Nyquist o Q assurdo: coefficienti comunque finiti.
	for args: Array in [[1.0e9, 15.0], [-50.0, 15.0], [2000.0, 0.0], [2000.0, -3.0]]:
		var cc: Vector4 = A.svf_bp_coeffs(args[0], args[1], 22050.0)
		_check(is_finite(cc.x) and is_finite(cc.y) and is_finite(cc.z) and is_finite(cc.w) and cc.x > 0.0, "coefficienti finiti per fc=%s q=%s" % [args[0], args[1]])
	var gains := {}
	for f: float in [2000.0, 6000.0, 600.0]:
		var a: Node = A.new()
		var peak := 0.0
		for i in range(8000):
			var y: float = a.call("_svf_step", sin(TAU * f * float(i) / 22050.0), c, 1)
			if i > 4000:
				peak = maxf(peak, absf(y))
		a.free()
		gains[f] = peak
	_check(gains[2000.0] > 0.85 and gains[2000.0] < 1.15, "guadagno ~1 sulla frequenza centrale (%.3f)" % gains[2000.0])
	_check(gains[6000.0] < 0.15 and gains[600.0] < 0.15, "banda stretta: fuori centro < 0.15 (%.3f, %.3f)" % [gains[6000.0], gains[600.0]])


## Sibilo del vento sui toni alti, ad alta risonanza.
func _test_audio_helmet_wind() -> void:
	var A := ProceduralAudioScript
	_check(A.WIND_WHISTLE1_MIN_HZ == 1100.0 and A.WIND_WHISTLE1_MAX_HZ == 2400.0 and A.WIND_WHISTLE1_Q == 7.5, "primo sibilo 1100..2400 Hz, Q 7.5")
	_check(A.WIND_WHISTLE2_MIN_HZ == 1850.0 and A.WIND_WHISTLE2_MAX_HZ == 3600.0 and A.WIND_WHISTLE2_Q == 10.0, "secondo sibilo 1850..3600 Hz, Q 10")
	_check(A.WIND_WHISTLE1_Q < 12.0 and A.WIND_WHISTLE2_Q < 12.0, "risonanza ariosa, niente fischietto")
	_check(A.WIND_WHISTLE_SPEED_REF_MS == 65.0, "riferimento velocita' del sibilo 65 m/s")
	_check(A.WIND_CUTOFF_MIN_HZ == 110.0 and A.WIND_CUTOFF_MAX_HZ == 340.0, "corpo del vento scuro e basso")
	# Niente LFO ciclico da sirena: le raffiche sono rumore filtrato.
	var src := FileAccess.get_file_as_string("res://src/procedural_audio.gd")
	_check(not src.contains("_whistle_lfo"), "nessun LFO ciclico del sibilo")
	_check(src.contains("_wind_gust_lp"), "raffiche aperiodiche da rumore passa-basso")
	var quiet := {"airspeed": 0.0, "wind_speed_ms": 70.0, "turbulence": 0.0, "thrust": 0.0, "density_factor": 1.1, "docked": true, "alarm": false}
	var cases := {"quiet": quiet}
	for sp: float in [5.0, 25.0, 70.0]:
		cases["air%d" % int(sp)] = {"airspeed": sp, "wind_speed_ms": 80.0, "turbulence": 1.5, "thrust": 0.0, "density_factor": 0.5, "docked": false, "alarm": false}
	var res := {}
	for key: String in cases:
		var a: Node = A.new()
		a.set("master_volume", 0.35)
		var b := PackedFloat32Array()
		for k in range(4):
			b = a.call("synthesize_buffer", 8192, cases[key])
		_check(_buffer_valid(b), "campioni vento validi (%s)" % key)
		var d := 0.0
		for i in range(1, b.size()):
			d += (b[i] - b[i - 1]) * (b[i] - b[i - 1])
		var r := A.rms(b)
		res[key] = Vector2(r, sqrt(d / float(b.size() - 1)) / maxf(r, 0.000001))
		a.free()
	var w: Vector2 = res["air70"]
	var q: Vector2 = res["quiet"]
	var slow: Vector2 = res["air5"]
	var mid: Vector2 = res["air25"]
	_check(w.x > q.x * 2.0, "vento udibile in volo veloce (%.4f vs %.4f)" % [w.x, q.x])
	_check(w.x < 0.14, "vento contenuto (rms %.4f < 0.14)" % w.x)
	_check(w.y > 0.35, "sibilo risonante ad alta velocita' (rapporto %.3f)" % w.y)
	_check(slow.y < 0.16, "da fermi niente fischio nonostante il vento zonale (rapporto %.3f)" % slow.y)
	_check(w.x > mid.x * 1.8, "il sibilo cresce con la velocita' (%.4f vs %.4f)" % [w.x, mid.x])
	_check(mid.y > slow.y and w.y > mid.y, "il tono si schiarisce con la velocita'")


func _test_calm_band_factor() -> void:
	var V := AtmosphereVisualsScript
	_check(V.CALM_BAND_MIN_KM == 51.0 and V.CALM_BAND_MAX_KM == 56.5, "canyon di quiete 51-56.5 km")
	_check(V.CALM_RAMP_OUT_KM == 1.0 and V.CALM_RAMP_IN_KM == 0.5, "raccordo netto 1.0 / 0.5 km")
	_check(V.CALM_FOG_MULTIPLIER == 0.22, "nebbia del canyon al 22%")
	for alt: float in [51.5, 53.0, 54.0, 55.0, 56.0]:
		_approx(V.calm_band_factor(alt), 1.0, 0.0001, "quiete piena a %.1f km" % alt)
	for alt: float in [40.0, 47.0, 49.5, 50.0, 57.5, 58.5, 62.0, 70.0]:
		_approx(V.calm_band_factor(alt), 0.0, 0.0001, "nessuna quiete a %.1f km" % alt)
	var mid_lo := V.calm_band_factor(50.75)
	var mid_hi := V.calm_band_factor(56.75)
	_approx(mid_lo, 0.5, 0.0001, "raccordo inferiore a meta' (50.75 km)")
	_approx(mid_hi, 0.5, 0.0001, "raccordo superiore a meta' (56.75 km)")
	var prev := 0.0
	for i in range(21):
		var a := 49.9 + float(i) * 0.1
		var f := V.calm_band_factor(a)
		_check(f >= prev - 0.0001, "raccordo monotono (%.1f km)" % a)
		prev = f
	for bad: float in [NAN, INF, -INF]:
		_approx(V.calm_band_factor(bad), 0.0, 0.0, "quota non finita gestita")
	_approx(V.CLOUD_SNAP_STEP_M, V.CLOUD_MESH_SIZE_M / float(V.CLOUD_SUBDIVISIONS + 1), 0.0001, "snap = passo dei vertici")
	var lower := 0
	var upper := 0
	for deck: Dictionary in V.CLOUD_DECKS:
		if float(deck["alt_km"]) <= 50.2:
			lower += 1
		elif float(deck["alt_km"]) >= 56.8:
			upper += 1
		_check(float(deck["relief_m"]) > 0.0 and float(deck["relief_m"]) <= 72.0, "rilievo 3D fino a 72 m")
	_check(lower == 2 and upper == 2, "due strati fino a 50.2 km e due da 56.8 km")
	var sea: Dictionary = V.CLOUD_DECKS[1]
	var vault: Dictionary = V.CLOUD_DECKS[2]
	_check(float(sea["alt_km"]) == 50.2 and float(sea["relief_m"]) == 72.0 and float(sea["coverage"]) == 0.92 and float(sea["opacity"]) == 0.96,
		"oceano inferiore denso e scolpito a 50.2 km")
	_check(float(vault["alt_km"]) == 56.8 and float(vault["relief_m"]) == 65.0 and float(vault["coverage"]) == 0.84 and float(vault["opacity"]) == 0.92,
		"volta superiore a 56.8 km")
	# Il canyon sta tutto tra i due bordi: quiete piena solo sopra il mare e sotto la volta.
	_check(V.calm_band_factor(float(sea["alt_km"])) < 0.1 and V.calm_band_factor(float(vault["alt_km"])) < 0.5, "bordi del canyon fuori dalla quiete piena")


func _test_cloud_decks_scene() -> void:
	var visuals := _scene.get_node_or_null("AtmosphereVisuals")
	if visuals == null:
		_check(false, "AtmosphereVisuals presente")
		return
	var V := AtmosphereVisualsScript
	var layers: Array = visuals.get("cloud_layers")
	_check(layers.size() == 4, "4 strati nuvolosi")
	for layer: MeshInstance3D in layers:
		var plane := layer.mesh as PlaneMesh
		_check(plane != null and plane.subdivide_width == 128 and plane.subdivide_depth == 128, "%s suddiviso 128x128" % layer.name)
		var verts: PackedVector3Array = plane.get_mesh_arrays()[Mesh.ARRAY_VERTEX]
		var xs := {}
		for v in verts:
			xs[snappedf(v.x, 0.001)] = true
		var keys: Array = xs.keys()
		keys.sort()
		_approx(float(keys[1]) - float(keys[0]), V.CLOUD_SNAP_STEP_M, 0.001, "passo dei vertici = snap 87.5 m")
		var mat := layer.material_override as ShaderMaterial
		_check(float(mat.get_shader_parameter("relief_height")) > 0.0, "rilievo 3D attivo su %s" % layer.name)
		_check(mat.get_shader_parameter("sun_dir") is Vector3, "direzione del sole passata allo shader")
		_check(fposmod(layer.position.x, V.CLOUD_SNAP_STEP_M) < 0.001 or fposmod(layer.position.x, V.CLOUD_SNAP_STEP_M) > V.CLOUD_SNAP_STEP_M - 0.001, "strato agganciato al passo di 87.5 m")
	_check(V.CLOUD_PLANE_SIZE == 16800.0 and V.CLOUD_SNAP_STEP_M == 131.0, "piano nuvole 16800 m, passo 131 m")
	# Niente cumuli 3D isolati (sferoidi gialli): si confondevano con i floater.
	_check(visuals.get_node_or_null("CloudBillows") == null and visuals.get("cloud_billows") == null, "nessun cumulo 3D isolato")
	var spheres := 0
	for n in visuals.find_children("*", "MeshInstance3D", true, false):
		if (n as MeshInstance3D).mesh is SphereMesh:
			spheres += 1
	_check(spheres == 0, "nessuna sfera nelle nuvole (%d)" % spheres)

func _test_calm_band_visuals() -> void:
	var visuals := _scene.get_node_or_null("AtmosphereVisuals")
	var player := _scene.get_node_or_null("Player")
	if visuals == null or player == null:
		_check(false, "AtmosphereVisuals e Player presenti")
		return
	var V := AtmosphereVisualsScript
	var model := _model()
	var env := visuals.get("environment") as Environment
	var atmo54 := model.sample(54.0)
	visuals.call("update_for_altitude", 54.0, atmo54, Vector3.ZERO)
	var base54 := float(atmo54["fog_density"]) * V.FOG_DENSITY_SCALE
	_approx(env.fog_density, base54 * 0.22, 0.000001, "nebbia ridotta al 22% a 54 km")
	var t54 := clampf((54.0 - AtmosphereModelScript.ALTITUDE_MIN_KM) / (AtmosphereModelScript.ALTITUDE_MAX_KM - AtmosphereModelScript.ALTITUDE_MIN_KM), 0.0, 1.0)
	var plain_top := Color(0.45, 0.16, 0.05).lerp(Color(0.86, 0.88, 0.95), t54)
	var sky := visuals.get("sky_material") as ProceduralSkyMaterial
	var top54: Color = visuals.get("_base_sky_top")
	_check(_color_dist(top54, plain_top.lerp(V.CALM_SKY_TOP, 0.55)) < 0.001, "zenit del canyon verso CALM_SKY_TOP (55%)")
	_check(_color_dist(top54, V.CALM_SKY_TOP) < _color_dist(plain_top, V.CALM_SKY_TOP), "zenit piu' vicino alla tinta del canyon")
	var plain_hor: Color = (atmo54["fog_color"] as Color).lightened(0.1)
	_check(_color_dist(sky.sky_horizon_color, plain_hor.lerp(V.CALM_SKY_HORIZON, 0.5)) < 0.001, "orizzonte avorio-dorato nel canyon (50%)")
	_check(env.fog_density < base54, "aria piu' limpida nella fascia di quiete")
	_approx(float(visuals.get("last_calm_factor")), 1.0, 0.0001, "fattore di quiete 1 a 54 km")
	var acid_atmo := atmo54.duplicate()
	acid_atmo["acid_intensity"] = 0.9
	visuals.call("update_for_altitude", 54.0, acid_atmo, Vector3.ZERO)
	_check(not (visuals.get("acid_rain") as CPUParticles3D).emitting, "niente pioggia acida nel cuore della quiete")
	var sun := visuals.get("sun") as DirectionalLight3D
	var sun54 := sun.light_energy
	var atmo47 := model.sample(47.0)
	visuals.call("update_for_altitude", 47.0, atmo47, Vector3.ZERO)
	_approx(env.fog_density, float(atmo47["fog_density"]) * V.FOG_DENSITY_SCALE, 0.000001, "nebbia piena a 47 km")
	var t47 := clampf((47.0 - AtmosphereModelScript.ALTITUDE_MIN_KM) / (AtmosphereModelScript.ALTITUDE_MAX_KM - AtmosphereModelScript.ALTITUDE_MIN_KM), 0.0, 1.0)
	_check(_color_dist(visuals.get("_base_sky_top"), Color(0.45, 0.16, 0.05).lerp(Color(0.86, 0.88, 0.95), t47)) < 0.001, "cielo normale fuori dal canyon")
	var atmo60 := model.sample(60.0)
	visuals.call("update_for_altitude", 60.0, atmo60, Vector3.ZERO)
	_approx(env.fog_density, float(atmo60["fog_density"]) * V.FOG_DENSITY_SCALE, 0.000001, "nebbia piena a 60 km")
	visuals.call("update_for_altitude", 47.0, atmo47, Vector3.ZERO)
	var rain47 := atmo47.duplicate()
	rain47["acid_intensity"] = 0.9
	visuals.call("update_for_altitude", 47.0, rain47, Vector3.ZERO)
	_check((visuals.get("acid_rain") as CPUParticles3D).emitting, "pioggia acida sotto la fascia di quiete")
	_check(sun54 > sun.light_energy, "sole piu' forte nella fascia di quiete")
	# Ripristino per la quota reale del pilota.
	var alt: float = player.call("get_altitude_km")
	visuals.call("update_for_altitude", alt, model.sample(alt), Vector3.ZERO)


func _key(keycode: int, physical: int = 0, unicode: int = 0) -> InputEventKey:
	var k := InputEventKey.new()
	k.keycode = keycode as Key
	k.physical_keycode = physical as Key
	k.unicode = unicode
	k.pressed = true
	return k


func _test_throttle_keys() -> void:
	var P := PlayerControllerScript
	var tops := [KEY_1, KEY_2, KEY_3, KEY_4, KEY_5, KEY_6, KEY_7, KEY_8, KEY_9]
	var pads := [KEY_KP_1, KEY_KP_2, KEY_KP_3, KEY_KP_4, KEY_KP_5, KEY_KP_6, KEY_KP_7, KEY_KP_8, KEY_KP_9]
	for i in range(9):
		var want := float(i + 1) * 0.1
		_approx(P.throttle_preset_from_key(tops[i]), want, 0.0001, "tasto %d -> %.1f" % [i + 1, want])
		_approx(P.throttle_preset_from_key(pads[i]), want, 0.0001, "tastierino %d -> %.1f" % [i + 1, want])
		_approx(P.throttle_preset_from_key(0, tops[i]), want, 0.0001, "physical %d -> %.1f" % [i + 1, want])
	_approx(P.throttle_preset_from_key(KEY_0), 1.0, 0.0, "tasto 0 -> 100%")
	_approx(P.throttle_preset_from_key(KEY_KP_0), 1.0, 0.0, "tastierino 0 -> 100%")
	_approx(P.throttle_preset_from_key(KEY_BACKSLASH), 0.0, 0.0, "KEY_BACKSLASH -> spento")
	_approx(P.throttle_preset_from_key(0, KEY_BACKSLASH), 0.0, 0.0, "physical BACKSLASH -> spento")
	_approx(P.throttle_preset_from_key(KEY_NONE, KEY_QUOTELEFT, 92), 0.0, 0.0, "layout italiano: unicode 92 -> spento")
	for other in [KEY_A, KEY_W, KEY_SHIFT, KEY_SPACE, KEY_TAB, KEY_ESCAPE, KEY_B, KEY_KP_ADD]:
		_approx(P.throttle_preset_from_key(other), -1.0, 0.0, "tasto %d ignorato" % other)
	# Shift = impulso 100% sopra il preset; senza energia sempre zero.
	_approx(P.effective_thrust_ratio(0.3, 1.0, true), 1.0, 0.0, "Shift con preset 30% -> 100%")
	_approx(P.effective_thrust_ratio(0.3, 0.0, true), 0.3, 0.0001, "rilascio Shift -> preset 30%")
	_approx(P.effective_thrust_ratio(0.0, 0.0, true), 0.0, 0.0, "motore spento")
	_approx(P.effective_thrust_ratio(0.8, 1.0, false), 0.0, 0.0, "energia esaurita: zero con Shift")
	_approx(P.effective_thrust_ratio(0.8, 0.0, false), 0.0, 0.0, "energia esaurita: zero con preset")
	_approx(P.effective_thrust_ratio(NAN, INF, true), 0.0, 0.0, "valori non finiti -> 0")
	_approx(P.effective_thrust_ratio(2.0, -1.0, true), 1.0, 0.0, "preset limitato a 1")


func _test_doubled_drafts() -> void:
	# Raggi x3 rispetto alle celle raddoppiate (mondo orizzontale x3).
	var want := {"thermal_north": 540.0, "thermal_west": 480.0, "underclouds_sink": 600.0,
		"thermal_east": 660.0, "thermal_north_west": 660.0, "eastern_abyss": 660.0,
		"kraken_maelstrom": 450.0, "squall_cyclone": 390.0, "southern_vortex": 480.0,
		"thermal_far_east": 720.0, "thermal_far_west": 720.0, "south_east_maelstrom": 540.0, "south_west_abyss": 660.0}
	var from_json := _weather()
	var fallback := WeatherSystemScript.new()
	for w: WeatherSystemScript in [from_json, fallback]:
		_check(w.cells.size() == 13, "13 celle")
		for c: Dictionary in w.cells:
			_approx(float(c["radius_m"]), float(want[c["id"]]), 0.0, "%s raggio %.0f" % [c["id"], want[c["id"]]])
	# Il flusso verticale copre il nuovo raggio: a 1.5x il vecchio raggio dall'asse c'e' ancora corrente.
	var up := _cell(from_json, "thermal_north")
	var center := WeatherSystemScript.cell_world_center(up)
	var probe := center + Vector3(405.0, 0.0, 0.0)
	var flow: Dictionary = from_json.sample_flow(probe, float(up["alt_km"]))
	_check((flow["wind_delta"] as Vector3).y > 0.5, "corrente ascensionale attiva a 405 m dall'asse (%.2f)" % (flow["wind_delta"] as Vector3).y)
	# Radar: raggio in pixel proporzionale al raggio raddoppiato.
	var radar := RadarMinimapScript.new()
	radar.call("update_radar", Vector3.ZERO, 0.0, [], from_json.cells)
	var blips: Array = radar.get("last_cell_blips")
	var px_up := 0.0
	for b: Dictionary in blips:
		if b["kind"] == "updraft":
			px_up = maxf(px_up, float(b["radius_px"]))
	_approx(px_up, 720.0 * RadarMinimapScript.RADAR_RADIUS_PX / RadarMinimapScript.RADAR_RANGE_M, 0.0001, "radar: raggio massimo updraft 720 m")
	radar.free()


func _test_flight_gauges_integrated() -> void:
	var D := CockpitDashboardScript
	var dash: Variant = D.new()
	dash.update_from_telemetry({"alt_km": 51.3, "airspeed": 40.0, "thrust": 0.3, "aoa_deg": 12.0, "wing_integrity": 42.0,
		"atmo": {"temp_c": 90.0, "wind_speed_ms": 70.0, "acid_intensity": 0.4, "pressure_bar": 0.8}})
	var specs: Array = dash.flight_gauge_specs()
	var ids := []
	var labels := []
	var kinds := []
	for sp: Dictionary in specs:
		ids.append(sp["id"])
		labels.append(sp["label"])
		kinds.append(sp["kind"])
	_check(ids == ["attitude", "altitude", "airspeed", "vertical", "thrust", "temp"], "6 quadranti grandi in ordine")
	_check(labels == ["ATTITUDE", "ALT km", "AIR m/s", "TREND", "THRUST %", "TEMP °C"], "etichette dei quadranti")
	# Variometro senza numeri: solo la tendenza (sali / scendi), mai un valore in m/s.
	for spec: Dictionary in dash.flight_gauge_specs():
		if str(spec["id"]) == "vertical":
			_check(str(spec["value_text"]) == "", "variometro senza valore numerico")
	for tw: Dictionary in dash.text_fit_report():
		_check(not str(tw["id"]).contains("VERT") and not str(tw["id"]).contains("variometro"), "nessun testo del variometro in m/s (%s)" % tw["id"])
	_check(kinds == ["horizon", "arc", "arc", "vsi", "arc", "arc"], "tipi dei quadranti")
	var centers := [Vector2(62, 50), Vector2(186, 50), Vector2(62, 148), Vector2(186, 148), Vector2(62, 246), Vector2(186, 246)]
	var panel := Rect2(Vector2.ZERO, D.DASHBOARD_SIZE)
	var rects: Array[Rect2] = []
	for i in range(6):
		var sp: Dictionary = specs[i]
		_check(sp["center"] == centers[i] and float(sp["radius"]) == 36.0, "%s: centro e raggio" % sp["id"])
		var c: Vector2 = sp["center"]
		var outer := float(sp["radius"]) + 3.0
		var r := Rect2(c - Vector2(outer, outer), Vector2(outer * 2.0, c.y + float(sp["radius"]) + 20.0 - (c.y - outer)))
		rects.append(r)
		_check(panel.encloses(r), "%s dentro il cruscotto" % sp["id"])
		_check(r.end.y < float(D.INFO_LINE_YS[0]) - 12.0, "%s sopra le righe di testo" % sp["id"])
	for a in range(6):
		for b in range(a + 1, 6):
			_check(not rects[a].intersects(rects[b]), "quadranti %d e %d separati" % [a, b])
	var thr: Dictionary = specs[4]
	_approx(float(thr["ratio"]), 0.3, 0.0001, "THRUST ratio 0.3")
	_check(thr["value_text"] == "30%" and thr["color"] == D.AMBER, "THRUST 30% ambra")
	_check(specs[5]["color"] == D.AMBER, "TEMP 90 C ambra")
	var alt: Dictionary = specs[1]
	_approx(float(alt["ratio"]), D.altitude_to_ratio(51.3), 0.0001, "quota sulla scala 40-70 km")
	_check(alt["value_text"] == "51.3" and alt["color"] == D.zone_color_for_altitude(51.3).lightened(0.45), "quota 51.3 col colore della fascia")
	_check((alt["zones"] as Array).size() == D.ZONE_BANDS.size(), "fasce di quota sul quadrante")
	_approx(float((alt["zones"] as Array)[0][1]), D.altitude_to_ratio(float(D.ZONE_BANDS[0]["max_km"])), 0.0001, "prima fascia fino a 44 km")
	var lines: Array = dash.info_line_segments()
	_check(lines.size() == 3, "tre righe di testo")
	_check(lines[0] == [["WIND 70 m/s", D.TEXT], ["ACID 40%", D.ACID_YELLOW]], "riga vento/acido (%s)" % str(lines[0]))
	_check(lines[1] == [["AoA 12°", D.TEXT], ["P 0.80 bar", D.TEXT]], "riga AoA/pressione (%s)" % str(lines[1]))
	_check(lines[2] == [["WINGS 42%", D.AMBER], ["ENGINE 100%", D.OK_GREEN]], "riga ali/motore (%s)" % str(lines[2]))
	# I testi piu' lunghi stanno nel cruscotto stretto (font di riserva, come in gioco).
	dash.update_from_telemetry({"aoa_deg": 25.0, "is_stalled_aoa": true, "wing_integrity": 100.0, "atmo": {"wind_speed_ms": 115.0, "acid_intensity": 1.0, "pressure_bar": 3.55}})
	var worst: Array = dash.info_line_segments()
	worst[1][0][0] = "AoA 25° STALL"
	for li in range(worst.size()):
		var w: float = D.info_line_width(worst[li])
		_check(w <= D.DASHBOARD_SIZE.x - 16.0, "riga %d larga %.0f px <= %.0f" % [li, w, D.DASHBOARD_SIZE.x - 16.0])
	for tw: Dictionary in dash.text_fit_report():
		_check(float(tw["width"]) <= float(tw["room"]), "%s: %.0f px <= %.0f" % [tw["id"], float(tw["width"]), float(tw["room"])])
	dash.update_from_telemetry({"atmo": {"acid_intensity": 0.8}})
	_check(dash.info_line_segments()[0][1][1] == D.ALERT_RED, "ACID oltre 70% rosso")
	dash.update_from_telemetry({"atmo": {"acid_intensity": 0.1}})
	_check(dash.info_line_segments()[0][1][1] == D.TEXT, "ACID basso neutro")
	dash.update_from_telemetry({"thrust": 5.0, "atmo": {"acid_intensity": NAN}})
	_approx(float(dash.flight_gauge_specs()[4]["ratio"]), 1.0, 0.0, "THRUST limitato a 100%")
	_check(dash.info_line_segments()[0][1][0] == "ACID 0%", "ACID NaN -> 0")
	dash.free()


func _test_storm_funnel_geometry() -> void:
	var V := AtmosphereVisualsScript
	_approx(V.storm_funnel_radius(0.0), 0.25, 0.0001, "imbuto stretto in basso (0.25 R)")
	_approx(V.storm_funnel_radius(1.0), 1.8, 0.0001, "cappello largo in cima (1.8 R)")
	var prev := -1.0
	var rising := true
	for i in range(101):
		var r: float = V.storm_funnel_radius(float(i) / 100.0)
		rising = rising and r >= prev - 0.00001
		prev = r
	_check(rising, "raggio dell'imbuto non decresce salendo")
	_approx(V.storm_funnel_radius(NAN), 0.25, 0.0001, "NaN: raggio di base")
	var mesh: ArrayMesh = V.storm_funnel_mesh(100.0, 200.0)
	if mesh.get_surface_count() == 0:
		_check(false, "imbuto: mesh non vuota")
		return
	var arr := mesh.surface_get_arrays(0)
	var verts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var uvs: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV]
	_check(verts.size() == (V.STORM_FUNNEL_RINGS + 1) * (V.STORM_FUNNEL_SEGMENTS + 1), "imbuto: %d vertici" % verts.size())
	_check(V.STORM_FUNNEL_RINGS == 24 and V.STORM_FUNNEL_SEGMENTS == 48, "imbuto 48 x 24")
	var bottom_ok := true
	var top_ok := true
	for i in range(verts.size()):
		if uvs[i].y < 0.001:
			bottom_ok = bottom_ok and absf(verts[i].y + 100.0) < 0.01
		if uvs[i].y > 0.999:
			top_ok = top_ok and absf(verts[i].y - 100.0) < 0.01
	_check(bottom_ok and top_ok, "UV v: 0 in fondo, 1 in cima")
	var aabb := mesh.get_aabb()
	_approx(aabb.size.y, 200.0, 0.01, "imbuto alto quanto la colonna")
	_approx(maxf(aabb.size.x, aabb.size.z) * 0.5, 180.0, 0.5, "cappello largo 1.8 R")
	_check(V.storm_funnel_mesh(NAN, 200.0).get_surface_count() == 0, "raggio NaN: mesh vuota")
	_check(V.storm_funnel_mesh(100.0, 0.0).get_surface_count() == 0, "altezza nulla: mesh vuota")


func _test_storm_haze_factor() -> void:
	var V := AtmosphereVisualsScript
	var W := WeatherSystemScript
	var storm := {"kind": "storm_vortex", "pos_xz": Vector2(100.0, -200.0), "alt_km": 46.5, "radius_m": 150.0, "height_km": 6.0}
	var up := {"kind": "updraft", "pos_xz": Vector2(0.0, 0.0), "alt_km": 46.5, "radius_m": 150.0, "height_km": 6.0}
	var c := W.cell_world_center(storm)
	var cells := [storm, up]
	_approx(V.storm_haze_factor(c, cells), 1.0, 0.0001, "foschia piena al centro del vortice")
	_approx(V.storm_haze_factor(c + Vector3(149.0, 0.0, 0.0), cells), 1.0, 0.0001, "foschia piena entro il raggio")
	_approx(V.storm_haze_factor(c + Vector3(450.0, 0.0, 0.0), cells), 0.0, 0.0001, "nessuna foschia a 3 R")
	var mid: float = V.storm_haze_factor(c + Vector3(300.0, 0.0, 0.0), cells)
	_check(mid > 0.0 and mid < 1.0, "foschia graduale tra R e 3 R (%.2f)" % mid)
	var half_h := 6.0 * W.WORLD_Y_PER_KM * 0.5
	_approx(V.storm_haze_factor(c + Vector3(0.0, half_h * 2.0, 0.0), cells), 0.0, 0.0001, "nessuna foschia sopra il vortice")
	_approx(V.storm_haze_factor(W.cell_world_center(up), [up]), 0.0, 0.0001, "le correnti non fanno foschia")
	_approx(V.storm_haze_factor(Vector3(NAN, 0.0, 0.0), cells), 0.0, 0.0, "NaN: niente foschia")
	_approx(V.storm_haze_factor(c, []), 0.0, 0.0, "nessuna cella: niente foschia")


func _test_drafts_scene() -> void:
	var V := AtmosphereVisualsScript
	# Spirale: tre filamenti, ognuno da -h/2 a +h/2 sul raggio della colonna.
	var pts: PackedVector3Array = V.spiral_strand_points(100.0, 300.0, 120.0, 0.0, 60)
	_check(pts.size() == 61, "filamento con 60 segmenti")
	_approx(pts[0].y, -150.0, 0.001, "filamento parte dal fondo della colonna")
	_approx(pts[pts.size() - 1].y, 150.0, 0.001, "filamento arriva in cima")
	var on_radius := true
	for p in pts:
		on_radius = on_radius and absf(Vector2(p.x, p.z).length() - 100.0) < 0.01
	_check(on_radius, "filamento sul raggio della spirale")
	# Un passo verticale = un giro completo.
	var q: PackedVector3Array = V.spiral_strand_points(100.0, 120.0, 120.0, 0.0, 4)
	_check(q[0].distance_to(Vector3(100.0, -60.0, 0.0)) < 0.01, "fase 0: parte da +X")
	_check(q[2].distance_to(Vector3(-100.0, 0.0, 0.0)) < 0.01, "mezzo passo = mezzo giro")
	_check(q[4].distance_to(Vector3(100.0, 60.0, 0.0)) < 0.01, "un passo = un giro")
	# Flusso: il nastro sta fermo, le celle voronoi scorrono lungo il filo. La loro velocita'
	# verticale e' SPIRAL_FLOW (30%) di quella della corrente, cosi' non superano mai il pilota
	# che sale nella stessa corrente. Positiva = verso la cima del filo (u crescente).
	_approx(V.SPIRAL_FLOW, 0.3, 0.0, "flusso al 30% della corrente")
	var turn_len := sqrt(pow(TAU * 100.0, 2.0) + 120.0 * 120.0)
	for vms in [10.5, -10.0, 3.0]:
		var along: float = V.spiral_flow_speed(vms, 100.0, 120.0)
		# Un giro di filo (turn_len metri) sale di un passo (120 m).
		_approx(along * 120.0 / turn_len, vms * 0.3, 0.0001, "celle salgono a %.2f m/s (30%% di %.1f)" % [vms * 0.3, vms])
		_check(signf(along) == signf(vms), "verso del flusso = verso della corrente (%.1f)" % vms)
	# Nastro: una striscia continua per filamento, 3 vertici in larghezza (bordo, centro, bordo),
	# vertici condivisi (mesh indicizzata), nessuna posizione duplicata.
	var rib: ArrayMesh = V.spiral_ribbon_mesh(100.0, 300.0, 120.0, 12.0)
	var arr: Array = rib.surface_get_arrays(0) if rib.get_surface_count() > 0 else []
	if arr.is_empty():
		_check(false, "nastro: mesh non vuota")
	else:
		var verts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var cols: PackedColorArray = arr[Mesh.ARRAY_COLOR]
		var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
		var segs := int(ceil(300.0 / 120.0 * float(V.SPIRAL_SEGMENTS_PER_TURN)))
		_check(V.SPIRAL_STRANDS == 2, "due nastri per colonna")
		_check(verts.size() == 2 * (segs + 1) * 3, "nastro: %d vertici (attesi %d)" % [verts.size(), 2 * (segs + 1) * 3])
		_check(idx.size() == 2 * segs * 4 * 3, "nastro: 4 triangoli per segmento (%d indici)" % idx.size())
		var seen := {}
		for v in verts:
			seen[Vector3i(roundi(v.x * 100.0), roundi(v.y * 100.0), roundi(v.z * 100.0))] = true
		_check(seen.size() == verts.size(), "nastro: nessun vertice sovrapposto (%d/%d)" % [seen.size(), verts.size()])
		# Vertici del primo filamento: riga i = [bordo, centro, bordo].
		var mid := (segs / 2) * 3
		_approx(cols[mid + 1].a, 1.0, 0.0001, "centro del nastro pieno a meta' altezza")
		_approx(cols[mid].a, 0.0, 0.0001, "bordo del nastro trasparente")
		_approx(cols[mid + 2].a, 0.0, 0.0001, "altro bordo trasparente")
		_approx(cols[1].a, 0.0, 0.0001, "nastro svanisce in fondo")
		_approx(cols[segs * 3 + 1].a, 0.0, 0.0001, "nastro svanisce in cima")
		_approx(verts[mid].distance_to(verts[mid + 1]), 6.0, 0.05, "meta' larghezza 6 m")
		_approx(Vector2(verts[mid].x, verts[mid].z).length(), 100.0, 0.01, "bordo sulla superficie del cilindro")
		var tidy := true
		for i in idx:
			tidy = tidy and i >= 0 and i < verts.size()
		_check(tidy, "indici validi")
		# UV in metri: u = lunghezza percorsa lungo il filo, v = distanza dal centro del nastro.
		# Servono al rumore voronoi, che cosi' gira con il nastro e mostra salita e discesa.
		var uvs = arr[Mesh.ARRAY_TEX_UV]
		if uvs == null or (uvs as PackedVector2Array).size() != verts.size():
			_check(false, "nastro: UV per ogni vertice")
		else:
			var full := 300.0 / 120.0 * sqrt(pow(TAU * 100.0, 2.0) + 120.0 * 120.0)
			_approx(uvs[1].x, 0.0, 0.0001, "u parte da 0 in fondo")
			_approx(uvs[segs * 3 + 1].x, full, full * 0.01, "u in cima = lunghezza del filo (%.0f m)" % full)
			var grows := true
			for i in range(segs):
				grows = grows and uvs[(i + 1) * 3 + 1].x > uvs[i * 3 + 1].x
			_check(grows, "u cresce lungo il filo")
			_approx(uvs[mid].y, -6.0, 0.0001, "v bordo = -meta' larghezza")
			_approx(uvs[mid + 1].y, 0.0, 0.0001, "v centro = 0")
			_approx(uvs[mid + 2].y, 6.0, 0.0001, "v altro bordo = +meta' larghezza")
	_check(V.spiral_ribbon_mesh(NAN, 300.0, 120.0, 12.0).get_surface_count() == 0, "raggio NaN: mesh vuota")
	_check(V.spiral_ribbon_mesh(100.0, 300.0, 0.0, 12.0).get_surface_count() == 0, "passo nullo: mesh vuota")

	_approx(V.spiral_flow_speed(NAN, 100.0, 120.0), 0.0, 0.0, "NaN: celle ferme")
	_approx(V.spiral_flow_speed(5.0, 100.0, 0.0), 0.0, 0.0, "passo nullo: celle ferme")
	_approx(V.spiral_flow_speed(5.0, INF, 120.0), 0.0, 0.0, "raggio infinito: celle ferme")
	# In scena: una sola mesh a spirale per colonna, nessun anello.
	var visuals := _scene.get_node_or_null("AtmosphereVisuals")
	var cell_node := visuals.find_child("WeatherCell_ThermalNorth", true, false) as Node3D if visuals != null else null
	if cell_node == null:
		_check(false, "colonna termica nord presente")
		return
	var spin := cell_node.get_node("Spin") as Node3D
	_check(spin.get_child_count() == 1 and spin.get_child(0).name == "Spiral", "termica: una sola mesh Spiral")
	var mi := spin.get_child(0) as MeshInstance3D
	var aabb := mi.mesh.get_aabb()
	var r_max := maxf(aabb.size.x, aabb.size.z) * 0.5
	_check(r_max > 0.75 * 540.0 and r_max <= 0.9 * 540.0, "spirale scalata sul raggio 540 m (%.1f)" % r_max)
	_check(aabb.size.y >= float(cell_node.get_meta("height")) * 0.99, "spirale alta quanto la colonna")
	_check(mi.mesh.surface_get_arrays(0)[Mesh.ARRAY_INDEX] != null, "termica: mesh a nastro indicizzata")
	var up_mat := mi.material_override as ShaderMaterial
	_check(up_mat != null and up_mat.shader != null and up_mat.shader.resource_path == "res://shaders/draft_spiral.gdshader", "nastro con shader e nebbia propria")
	if up_mat == null:
		return
	_approx(float(up_mat.get_shader_parameter("near_fade_min")), 15.0, 0.0, "invisibile sotto 15 m")
	_approx(float(up_mat.get_shader_parameter("near_fade_max")), 60.0, 0.0, "pieno da 60 m")
	_approx(float(up_mat.get_shader_parameter("noise_cell_m")), 540.0 * V.SPIRAL_RIBBON_WIDTH_RATIO * V.SPIRAL_NOISE_CELL_RATIO, 0.01, "celle voronoi in proporzione alla larghezza del nastro")
	_check(V.SPIRAL_RIBBON_WIDTH_RATIO >= 0.34, "nastro largo (%.2f del raggio)" % V.SPIRAL_RIBBON_WIDTH_RATIO)
	# I due fili distano mezzo passo: il nastro resta piu' stretto, con uno spazio tra i giri.
	_check(V.SPIRAL_RIBBON_WIDTH_RATIO <= V.SPIRAL_PITCH_RATIO * 0.5 * 0.7, "spazio tra i giri dei nastri")
	_check(V.SPIRAL_NOISE_CELL_RATIO >= 0.75 and V.SPIRAL_NOISE_CELL_RATIO <= 1.0, "celle grandi, non piu' del nastro")
	# Il nastro non ruota: si muovono solo le celle, nel verso della corrente.
	_approx(float(up_mat.get_shader_parameter("flow_ms")), V.spiral_flow_speed(21.0, 540.0 * V.SPIRAL_RADIUS_RATIO, 540.0 * V.SPIRAL_PITCH_RATIO), 0.001, "termica: celle alla velocita' del flusso")
	# Nubi: i nastri si disegnano dopo i banchi (ordine fisso, non per distanza) e lo shader
	# attenua la parte che sta dall'altra parte di un banco rispetto alla camera.
	var decks: Array = visuals.get("cloud_layers")
	var dy: Vector4 = up_mat.get_shader_parameter("deck_y")
	var dblock: Vector4 = up_mat.get_shader_parameter("deck_block")
	for i in range(mini(decks.size(), 4)):
		var deck_mi := decks[i] as MeshInstance3D
		_check(up_mat.render_priority > (deck_mi.material_override as Material).render_priority, "nastro dopo il banco %d" % i)
		_approx(dy[i], deck_mi.position.y, 0.01, "quota del banco %d nello shader" % i)
		var deck_def: Dictionary = V.CLOUD_DECKS[i]
		_approx(dblock[i], float(deck_def["opacity"]) * float(deck_def["coverage"]), 0.0001, "banco %d copre il nastro dietro (%.2f)" % [i, dblock[i]])
	var cu: Color = up_mat.get_shader_parameter("ribbon_color")
	_check(cu.a > 0.0 and cu.a <= 0.451, "nastro semitrasparente (%.2f)" % cu.a)
	# Nebbia propria piu' leggera di quella della scena: le correnti, larghe piu' di un km,
	# si leggono da lontano come i vortici (a 50 km la nebbia della scena chiude in ~450 m).
	var model := _model()
	visuals.call("update_for_altitude", 50.5, model.sample(50.5), Vector3.ZERO)
	var env := visuals.get("environment") as Environment
	var fd := float(up_mat.get_shader_parameter("fog_density"))
	_approx(fd, env.fog_density, 0.000001, "nebbia del nastro = nebbia della scena")
	var reach := float(up_mat.get_shader_parameter("fog_reach"))
	_approx(reach, V.SPIRAL_FOG_REACH, 0.0, "fog_reach del nastro")
	_check(exp(-fd * reach * 1400.0) > 0.3, "a 1400 m resta visibile almeno il 30%% (%.2f)" % exp(-fd * reach * 1400.0))
	_check(exp(-env.fog_density * 1400.0) < 0.1, "con la sola nebbia della scena sparirebbe")
	var sink := visuals.find_child("WeatherCell_UndercloudsSink", true, false) as Node3D
	_check(sink != null and sink.get_node("Spin").get_child(0).name == "Spiral", "discendente: spirale")
	if sink != null:
		var down_mat := (sink.get_node("Spin").get_child(0) as MeshInstance3D).material_override as ShaderMaterial
		_check(down_mat != null and down_mat.shader == up_mat.shader, "discendente: stesso shader")
		var cd: Color = down_mat.get_shader_parameter("ribbon_color")
		_check(Vector3(cu.r - cd.r, cu.g - cd.g, cu.b - cd.b).length() > 0.5, "colori diversi per salita e discesa")
		_check(cd.a <= 0.451, "discendente semitrasparente (%.2f)" % cd.a)
		_approx(float(down_mat.get_shader_parameter("fog_density")), env.fog_density, 0.000001, "nebbia del discendente aggiornata")
		_check(float(down_mat.get_shader_parameter("flow_ms")) < 0.0, "discendente: celle verso il basso")
		_check(down_mat.render_priority == up_mat.render_priority, "discendente: stesso ordine sulle nubi")
	# Il nastro resta fermo tra un frame e l'altro.
	var before := spin.rotation.y
	visuals.call("_process", 0.1)
	_approx(spin.rotation.y, before, 0.0, "termica nord: nastro fermo")


## Bagliori dalla superficie: spenti sopra 42 km, pieni sotto 32 km, raccordo smoothstep.
func _test_surface_glow_factor() -> void:
	var V := AtmosphereVisualsScript
	_approx(V.SURFACE_GLOW_START_KM, 46.0, 0.0, "bagliori da 46 km (sotto l'habitat piu' basso)")
	_approx(V.SURFACE_GLOW_FULL_KM, 41.0, 0.0, "pieni a 41 km")
	_approx(V.surface_glow_factor(50.0), 0.0, 0.0, "50 km: spenti")
	_approx(V.surface_glow_factor(46.0), 0.0, 0.0, "46 km: spenti")
	_check(V.surface_glow_factor(44.0) > 0.25, "44 km, una breve picchiata: gia' ben visibili")
	_approx(V.surface_glow_factor(41.0), 1.0, 0.0, "41 km: pieni")
	_approx(V.surface_glow_factor(20.0), 1.0, 0.0, "20 km: pieni")
	_approx(V.surface_glow_factor(43.5), 0.5, 0.001, "43.5 km: meta'")
	var prev := -1.0
	var mono := true
	for i in range(0, 101):
		var f: float = V.surface_glow_factor(46.0 - 0.1 * i)
		mono = mono and f >= prev
		prev = f
	_check(mono, "crescono scendendo")
	_approx(V.surface_glow_factor(NAN), 0.0, 0.0, "NaN: spenti")
	_approx(V.surface_glow_factor(INF), 0.0, 0.0, "INF: spenti")
	var palette: Array = V.SURFACE_GLOW_COLORS
	_check(palette.size() == 2, "due colori: fucsia e arancio")
	if palette.size() == 2:
		var f2: Color = palette[0]
		var o: Color = palette[1]
		_check(f2.r > f2.g * 3.0 and f2.b > f2.g * 2.0, "fucsia")
		_check(o.r > o.g and o.g > o.b and o.g < o.r * 0.6, "arancio, non giallo")
	for i in range(60):
		var c: Color = V.surface_glow_color(0.5 * i)
		_check(c.g < c.r * 0.6, "mai verde o giallo (t %.1f)" % (0.5 * i))
	# Scariche: inviluppo del lampo, nullo fuori dalla durata.
	_approx(V.surface_bolt_envelope(-0.1), 0.0, 0.0, "scarica non iniziata: buio")
	_approx(V.surface_bolt_envelope(V.SURFACE_BOLT_DURATION_S), 0.0, 0.0, "scarica finita: buio")
	_approx(V.surface_bolt_envelope(NAN), 0.0, 0.0, "NaN: buio")
	_check(V.surface_bolt_envelope(0.0) > 0.9, "scarica: picco all'inizio")
	var env_ok := true
	for i in range(50):
		var e: float = V.surface_bolt_envelope(V.SURFACE_BOLT_DURATION_S * i / 50.0)
		env_ok = env_ok and e >= 0.0 and e <= 1.0
	_check(env_ok, "inviluppo in [0, 1]")
	_check(V.SURFACE_BOLT_SLOTS >= 2 and V.SURFACE_BOLT_BRANCHES >= 2, "piu' scariche insieme, ramificate")


## Sotto 46 km: piano luminoso SURFACE_GLOW_DEPTH_M sotto il pilota, luce dal basso e foschia tinta.
## Sopra: tutto spento e nascosto (costo zero).
func _test_surface_glow_scene() -> void:
	var visuals := _scene.get_node_or_null("AtmosphereVisuals")
	if visuals == null:
		_check(false, "AtmosphereVisuals presente")
		return
	var V := AtmosphereVisualsScript
	var model := _model()
	var glow := visuals.get_node_or_null("SurfaceGlow") as MeshInstance3D
	var light := visuals.get_node_or_null("SurfaceGlowLight") as DirectionalLight3D
	_check(glow != null and light != null, "SurfaceGlow e SurfaceGlowLight presenti")
	if glow == null or light == null:
		return
	var mat := glow.material_override as ShaderMaterial
	_check(mat != null and mat.shader != null and mat.shader.resource_path == "res://shaders/surface_glow.gdshader", "shader surface_glow")
	_check(light.global_transform.basis.z.y < -0.99 and not light.shadow_enabled, "luce dal basso verso l'alto, senza ombre")
	var env := visuals.get("environment") as Environment
	visuals.call("update_for_altitude", 50.0, model.sample(50.0), Vector3.ZERO)
	_check(not glow.visible and not light.visible, "a 50 km: bagliori e luce nascosti")
	var a35 := model.sample(43.5)
	visuals.call("update_for_altitude", 43.5, a35, Vector3.ZERO)
	var k: float = V.surface_glow_factor(43.5)
	_check(glow.visible and light.visible, "a 43.5 km: bagliori e luce visibili")
	_approx(float(mat.get_shader_parameter("glow")), k, 0.0001, "intensita' dello shader = rampa")
	_approx(light.light_energy, k * V.SURFACE_GLOW_LIGHT_ENERGY, 0.0001, "energia della luce = rampa")
	var base_fog: Color = a35["fog_color"]
	_check(not env.fog_light_color.is_equal_approx(base_fog), "foschia tinta dai bagliori")
	_check(env.fog_light_color.r <= maxf(base_fog.r, 1.0) and float(mat.get_shader_parameter("fog_density")) > 0.0, "nebbia propria dello shader")
	# Il piano segue il pilota in XZ e resta SURFACE_GLOW_DEPTH_M sotto di lui.
	var target: Variant = visuals.get("follow_target")
	_check(target is Node3D, "follow_target presente")
	if target is Node3D:
		visuals.call("_process", 0.016)
		var p := (target as Node3D).global_position
		_check(absf(glow.position.x - p.x) < 1.0 and absf(glow.position.z - p.z) < 1.0, "il piano segue il pilota in XZ")
		_approx(glow.position.y, p.y - V.SURFACE_GLOW_DEPTH_M, 0.5, "piano %.0f m sotto il pilota" % V.SURFACE_GLOW_DEPTH_M)
	_check(V.SURFACE_GLOW_DEPTH_M >= 800.0 and V.SURFACE_GLOW_DEPTH_M <= 2500.0, "profondita' del piano entro la portata della nebbia")
	# Il colore della luce ruota tra i tre toni.
	var c0 := light.light_color
	for i in range(240):
		visuals.call("_update_surface_glow", 0.05)
	_check(not light.light_color.is_equal_approx(c0), "il colore della luce cambia nel tempo")
	# Scariche elettromagnetiche di profondita': nascono solo con i bagliori accesi e fanno
	# lampeggiare la luce dal basso.
	visuals.call("update_for_altitude", 41.0, model.sample(41.0), Vector3.ZERO)
	var k41: float = V.surface_glow_factor(41.0)
	var seen_bolt := false
	var max_flash := 0.0
	var bolt_in_shader := false
	for i in range(600):
		visuals.call("_update_surface_glow", 0.05)
		var bolts: Array = visuals.get("surface_bolts")
		if i == 0:
			_check(bolts.size() == V.SURFACE_BOLT_SLOTS, "slot delle scariche")
		for b: Dictionary in bolts:
			if float(b["age"]) >= 0.0:
				seen_bolt = true
				var ab: float = (b["b"] as Vector2).distance_to(b["a"])
				if i % 50 == 0:
					_check(ab >= V.SURFACE_BOLT_LEN_M.x - 1.0 and ab <= V.SURFACE_BOLT_LEN_M.y + 1.0, "lunghezza della scarica (%.0f m)" % ab)
		var flash: float = visuals.call("surface_bolt_flash")
		max_flash = maxf(max_flash, flash)
		if flash > 0.0:
			if i % 25 == 0:
				_approx(light.light_energy, k41 * (V.SURFACE_GLOW_LIGHT_ENERGY + flash * V.SURFACE_BOLT_FLASH_ENERGY), 0.0001, "lampo sulla luce dal basso")
			var ages: Variant = mat.get_shader_parameter("bolt_age")
			if ages is PackedFloat32Array or ages is Array:
				for a in ages:
					bolt_in_shader = bolt_in_shader or float(a) >= 0.0
	_check(seen_bolt, "in 30 s sotto 41 km almeno una scarica")
	_check(max_flash > 0.5, "lampo visibile (%.2f)" % max_flash)
	_check(bolt_in_shader, "le scariche arrivano allo shader")
	visuals.call("update_for_altitude", 52.0, model.sample(52.0), Vector3.ZERO)
	_check(not glow.visible and not light.visible, "risalendo: di nuovo spenti")
	var any_left := false
	for b: Dictionary in visuals.get("surface_bolts"):
		any_left = any_left or float(b["age"]) >= 0.0
	_check(not any_left and float(visuals.call("surface_bolt_flash")) == 0.0, "sopra 46 km nessuna scarica")


func _test_storm_funnels_scene() -> void:
	var V := AtmosphereVisualsScript
	var visuals := _scene.get_node_or_null("AtmosphereVisuals")
	var vortex := visuals.find_child("WeatherCell_KrakenMaelstrom", true, false) as Node3D if visuals != null else null
	if vortex == null:
		_check(false, "vortice Kraken presente")
		return
	var spin := vortex.get_node("Spin") as Node3D
	_check(spin.get_child_count() == V.STORM_FUNNEL_SHELLS and V.STORM_FUNNEL_SHELLS == 4, "vortice: 4 gusci (%d)" % spin.get_child_count())
	var prev_swirl := -INF
	var inward := true
	var shaders_ok := true
	for i in range(spin.get_child_count()):
		var mi := spin.get_child(i) as MeshInstance3D
		_check(mi != null and mi.name == "Funnel_%d" % i, "guscio Funnel_%d" % i)
		if mi == null:
			return
		var mat := mi.material_override as ShaderMaterial
		shaders_ok = shaders_ok and mat != null and mat.shader != null and mat.shader.resource_path == "res://shaders/storm_funnel.gdshader"
		if mat == null:
			continue
		var sw := float(mat.get_shader_parameter("swirl_speed"))
		inward = inward and sw > prev_swirl
		prev_swirl = sw
	_check(shaders_ok, "gusci con lo shader dell'imbuto")
	_check(inward, "i gusci interni girano piu' veloci")
	_check(prev_swirl > 0.0, "il vortice gira")
	# Foschia: vicino al vortice la nebbia e' STORM_FOG_MULTIPLIER volte piu' fitta, e piu' cupa.
	var cell: Dictionary = {}
	for c in visuals.get("_weather_cells"):
		if str(c.get("id", "")) == "kraken_maelstrom":
			cell = c
	var center := WeatherSystemScript.cell_world_center(cell)
	var env := visuals.get("environment") as Environment
	var atmo := {"fog_density": 0.01, "fog_color": Color(0.8, 0.5, 0.2)}
	visuals.call("update_for_altitude", 46.5, atmo, center + Vector3(3000.0, 0.0, 0.0))
	var far_density := env.fog_density
	var far_color := env.fog_light_color
	visuals.call("update_for_altitude", 46.5, atmo, center)
	_approx(env.fog_density / far_density, V.STORM_FOG_MULTIPLIER, 0.001, "foschia x%.1f dentro il vortice" % V.STORM_FOG_MULTIPLIER)
	_check(V.STORM_FOG_MULTIPLIER == 3.0, "foschia tripla")
	_check(env.fog_light_color.v < far_color.v, "foschia piu' cupa nel vortice")
	# L'imbuto ha una nebbia propria, piu' leggera, che segue quella della scena.
	var fm0 := (spin.get_child(0) as MeshInstance3D).material_override as ShaderMaterial
	_approx(float(fm0.get_shader_parameter("fog_density")), env.fog_density, 0.000001, "nebbia dell'imbuto aggiornata")
	_check((fm0.get_shader_parameter("fog_color") as Color).is_equal_approx(env.fog_light_color), "colore nebbia dell'imbuto aggiornato")
	_approx(float(fm0.get_shader_parameter("fog_reach")), 0.35, 0.0001, "imbuto: nebbia al 35%")
	# Il fulmine illumina l'imbuto.
	visuals.call("trigger_lightning", center + Vector3(0.0, 80.0, 0.0), center, 1.0)
	var fm := (spin.get_child(0) as MeshInstance3D).material_override as ShaderMaterial
	_check(float(fm.get_shader_parameter("flash")) > 0.5, "lampo sull'imbuto")
	visuals.call("update_for_altitude", 46.5, atmo, center + Vector3(3000.0, 0.0, 0.0))


func _test_throttle_scene() -> void:
	var player := _scene.get_node_or_null("Player")
	if player == null:
		_check(false, "Player presente")
		return
	player.call("respawn")
	player.call("launch")
	_check(int(player.get("state")) == 1, "in volo")
	_approx(float(player.get("throttle_preset")), 0.0, 0.0, "launch: preset azzerato")
	var suit: SuitSystemsScript = player.get("suit")
	var alt: float = player.call("get_altitude_km")
	player.set("last_atmo", (player.get("atmosphere") as AtmosphereModelScript).sample(alt))
	player.call("_unhandled_input", _key(KEY_3))
	_approx(float(player.get("throttle_preset")), 0.3, 0.0001, "tasto 3 -> preset 30%")
	player.call("_process_flying", 0.016, alt)
	_approx(float(player.get("thrust_ratio")), 0.3, 0.0001, "spinta 30% persistente senza tasti")
	Input.action_press("thrust")
	player.call("_process_flying", 0.016, alt)
	_approx(float(player.get("thrust_ratio")), 1.0, 0.0001, "Shift premuto: 100%")
	Input.action_release("thrust")
	player.call("_process_flying", 0.016, alt)
	_approx(float(player.get("thrust_ratio")), 0.3, 0.0001, "Shift rilasciato: torna al 30%")
	player.call("_unhandled_input", _key(KEY_0))
	_approx(float(player.get("throttle_preset")), 1.0, 0.0, "tasto 0 -> 100%")
	player.call("_unhandled_input", _key(KEY_NONE, KEY_QUOTELEFT, 92))
	_approx(float(player.get("throttle_preset")), 0.0, 0.0, "'\\' -> motore spento")
	player.call("_unhandled_input", _key(KEY_KP_7))
	_approx(float(player.get("throttle_preset")), 0.7, 0.0001, "tastierino 7 -> 70%")
	var saved_energy := suit.energy
	suit.energy = 0.0
	Input.action_press("thrust")
	player.call("_process_flying", 0.016, alt)
	_approx(float(player.get("thrust_ratio")), 0.0, 0.0, "energia esaurita: zero anche con preset e Shift")
	Input.action_release("thrust")
	suit.energy = saved_energy
	# Reset del preset su dock / die / respawn.
	var station: Node3D = player.get("last_station")
	player.call("dock_at", station, true)
	_approx(float(player.get("throttle_preset")), 0.0, 0.0, "dock_at: preset azzerato")
	_check(int(player.get("state")) == 0, "attraccato")
	player.call("_unhandled_input", _key(KEY_5))
	_approx(float(player.get("throttle_preset")), 0.0, 0.0, "da attraccato i tasti motore sono ignorati")
	player.call("launch")
	player.call("_unhandled_input", _key(KEY_5))
	_approx(float(player.get("throttle_preset")), 0.5, 0.0001, "tasto 5 in volo")
	player.call("_die", SuitSystemsScript.Status.OVERHEAT)
	_approx(float(player.get("throttle_preset")), 0.0, 0.0, "_die: preset azzerato")
	player.set("throttle_preset", 0.6)
	player.call("respawn")
	_approx(float(player.get("throttle_preset")), 0.0, 0.0, "respawn: preset azzerato")
	var hud := _scene.get_node_or_null("HUD")
	var hint := hud.get_node_or_null("HudRoot/HintLabel") as Label if hud != null else null
	var ctext := ControlsHelpScript.controls_text()
	_check(hint != null and hint.text == "[H] help", "riga comandi sostituita da [H] help")
	_check(ctext.contains("1 - 9, 0") and ctext.contains("Throttle 10% - 100%") and ctext.contains("Throttle off") and ctext.contains("SHIFT / J"), "aiuto [H] con preset motore, \\ e SHIFT")


## Simula n tick di volo; ritorna il numero di tick con contatti fisici.
func _fly_ticks(player: Node, n: int) -> int:
	var hit_ticks := 0
	for i in range(n):
		player.call("_physics_process", 1.0 / 60.0)
		if (player as CharacterBody3D).get_slide_collision_count() > 0:
			hit_ticks += 1
		if int(player.get("state")) != 1:
			break
	return hit_ticks


func _test_launch_outward_scene() -> void:
	var player := _scene.get_node_or_null("Player") as CharacterBody3D
	var habitats := _scene.get_node_or_null("Habitats")
	if player == null or habitats == null:
		_check(false, "Player e Habitats presenti")
		return
	var stations := habitats.get_children()
	_check(stations.size() == 20, "20 habitat in scena")
	var collided_count := [0]
	var on_collided := func(_s: float, _sev: float, _o: String) -> void: collided_count[0] += 1
	player.connect("collided", on_collided)
	var suit: SuitSystemsScript = player.get("suit")
	var spawn: Node3D = null
	for st: Node3D in stations:
		if str(st.get("habitat_id")) == "windward_rest":
			spawn = st
	for st: Node3D in stations:
		var sname := str(st.get("display_name"))
		var out: Vector3 = st.call("get_dock_forward")
		_check(absf(out.y) < 0.00001 and absf(out.length() - 1.0) < 0.0001, "%s: dock_forward orizzontale e unitario" % sname)
		var to_hull := st.to_global(Vector3(-26.0, 0.0, 0.0)) - st.global_position
		to_hull.y = 0.0
		_check(out.dot(to_hull.normalized()) < -0.5, "%s: dock_forward opposto allo scafo" % sname)
		# Serbatoi sul fianco -Z: nessun collider dello scafo nel corridoio +X davanti al pad.
		var hull := st.get_node_or_null("HullBody") as StaticBody3D
		var tank_ok := false
		if hull != null:
			for cs in hull.get_children():
				var box := (cs as CollisionShape3D).shape as BoxShape3D if cs is CollisionShape3D else null
				if box != null and box.size.is_equal_approx(Vector3(8.4, 3.6, 2.2)):
					var p := (cs as CollisionShape3D).position
					tank_ok = p.z < -HabitatStationScript.PAD_RADIUS and absf(p.x) < 0.001
		_check(tank_ok, "%s: blocco serbatoi sul fianco -Z" % sname)
		_check(hull != null and _pad_clearance_hits(st, hull) == 0, "%s: pad ancora sgombro" % sname)
		for pitch_down in [0.0, 0.35]:
			for mode in ["instant", "landing"]:
				player.call("respawn")
				player.call("dock_at", st, true)
				if mode == "landing":
					# Arrivo in volo con la prua verso lo scafo (-X): l'attracco deve girare il pilota.
					player.call("launch")
					player.global_position = st.call("get_dock_position") + Vector3(0.0, 2.0, 0.0)
					player.look_at(player.global_position - out, Vector3.UP)
					player.call("dock_at", st)
				var fwd := -player.global_transform.basis.z
				_check(fwd.dot(out) > 0.99, "%s (%s): muso verso l'esterno (%.3f)" % [sname, mode, fwd.dot(out)])
				collided_count[0] = 0
				player.call("launch")
				if pitch_down > 0.0:
					Input.action_press("pitch_down", pitch_down)
				var hits := _fly_ticks(player, 120)
				Input.action_release("pitch_down")
				_check(hits == 0 and collided_count[0] == 0, "%s (%s, picchiata %.2f): decollo senza contatti (%d tick, %d urti)" % [sname, mode, pitch_down, hits, collided_count[0]])
				_check(suit.status == SuitSystemsScript.Status.ALIVE, "%s (%s): pilota vivo" % [sname, mode])
		# Respawn dopo aver puntato lo scafo: di nuovo rivolto all'esterno.
		player.call("respawn")
		player.call("dock_at", st, true)
		player.set("last_station", st)
		player.call("launch")
		player.look_at(player.global_position - out, Vector3.UP)
		player.call("respawn")
		_check((-player.global_transform.basis.z).dot(out) > 0.99, "%s: respawn rivolto all'esterno" % sname)
	player.disconnect("collided", on_collided)
	# Spawn iniziale: Windward Rest, muso verso +X della stazione.
	if spawn != null:
		player.set("last_station", spawn)
		player.call("respawn")
		_check((-player.global_transform.basis.z).dot(spawn.call("get_dock_forward")) > 0.99, "spawn Windward Rest rivolto all'esterno")


func _is_orthonormal(b: Basis, tol: float = 0.001) -> bool:
	if not b.is_finite():
		return false
	var ok := absf(b.x.length() - 1.0) < tol and absf(b.y.length() - 1.0) < tol and absf(b.z.length() - 1.0) < tol
	ok = ok and absf(b.x.dot(b.y)) < tol and absf(b.y.dot(b.z)) < tol and absf(b.x.dot(b.z)) < tol
	return ok and b.determinant() > 0.0


func _test_first_person_units() -> void:
	var C := ChaseCameraScript
	_check(C.CameraMode.THIRD_PERSON == 0 and C.CameraMode.FIRST_PERSON == 1, "modi camera 0/1")
	_approx(C.FIRST_PERSON_SHAKE_ANGLE, 0.014, 0.0, "scossa angolare 0.014 rad")
	var eyes := [Basis.IDENTITY, Basis.from_euler(Vector3(PI * 0.5, 0.0, 0.0)), Basis.from_euler(Vector3(-PI * 0.5, 0.3, 0.0)),
		Basis.from_euler(Vector3(0.2, 1.0, PI)), Basis.from_euler(Vector3(0.0, 0.0, PI * 0.5)), Basis.IDENTITY.scaled(Vector3(2.0, 0.5, 3.0))]
	for i in range(eyes.size()):
		var e: Basis = eyes[i]
		var b0: Basis = C.first_person_basis(e, 0.0, 0.7, -0.4)
		_check(_is_orthonormal(b0), "basis %d ortonormale senza scossa" % i)
		_check((-b0.z).dot(-e.orthonormalized().z) > 0.9999, "basis %d: senza scossa guarda come gli occhi" % i)
		var b1: Basis = C.first_person_basis(e, 0.02, 1.5, -1.2)
		_check(_is_orthonormal(b1), "basis %d ortonormale con scossa" % i)
		var dev := (-b1.z).angle_to(-e.orthonormalized().z)
		_check(dev > 0.0 and dev < 0.06, "basis %d: scossa piccola (%.4f rad)" % [i, dev])
	_check(_is_orthonormal(C.first_person_basis(Basis(), NAN, INF, NAN)), "NaN/INF: basis valida")
	_check(C.first_person_basis(Basis(Vector3.ZERO, Vector3.ZERO, Vector3.ZERO), 0.01, 1.0, 1.0).is_finite(), "basis degenere: fallback finito")
	var bad := Basis(Vector3(NAN, 0, 0), Vector3.UP, Vector3.BACK)
	_check(_is_orthonormal(C.first_person_basis(bad, 0.01, 1.0, 1.0)), "basis NaN: fallback ortonormale")
	var V := VisorOverlayScript
	for p in [-90.0, -60.0, -10.0, 0.0, 20.0, 75.0, 90.0]:
		for alt in [40.0, 44.0, 52.0, 62.0, 70.0]:
			var g: float = V.compute_sun_glint(p, alt)
			_check(g >= 0.0 and g <= 1.0, "glint in [0,1] (%.0f deg, %.0f km)" % [p, alt])
			_approx(g, V.compute_sun_glint(p, alt), 0.0, "glint deterministico")
	_check(V.compute_sun_glint(30.0, 62.0) > V.compute_sun_glint(30.0, 46.0), "glint piu' forte in quota")
	_check(V.compute_sun_glint(40.0, 55.0) > V.compute_sun_glint(-40.0, 55.0), "glint piu' forte col muso in su")
	var gn: float = V.compute_sun_glint(NAN, INF)
	_approx(gn, V.compute_sun_glint(0.0, 52.0), 0.000001, "NaN/INF -> valori di default")
	_approx(V.compute_sun_glint(0.0, 52.0), clampf((52.0 - 44.0) / 18.0, 0.2, 1.0) * 0.45, 0.000001, "glint a 0 deg e 52 km")


func _test_helmet_visor_overlay() -> void:
	var v := VisorOverlayScript.new()
	v.call("_build")
	var calm := {"state": 1, "suit_heat": 10.0, "oxygen": 90.0, "atmo": {"acid_intensity": 0.1}, "pitch_deg": 20.0, "roll_deg": -30.0, "alt_km": 58.0}
	v.update_from_telemetry(calm, 0.016)
	_check(not v.overlay_rect.visible, "3a persona calma: overlay nascosto")
	_approx(float(v.shader_material.get_shader_parameter("helmet_visor")), 0.0, 0.0, "3a persona: helmet_visor 0")
	v.set_first_person_mode(true)
	_check(v.first_person_mode and v.overlay_rect.visible, "1a persona: overlay visibile")
	_approx(float(v.shader_material.get_shader_parameter("helmet_visor")), 1.0, 0.0, "1a persona: helmet_visor 1")
	v.update_from_telemetry(calm, 0.016)
	_approx(float(v.shader_material.get_shader_parameter("helmet_pitch_rad")), deg_to_rad(20.0), 0.0001, "pitch al visore")
	_approx(float(v.shader_material.get_shader_parameter("helmet_roll_rad")), deg_to_rad(-30.0), 0.0001, "roll al visore")
	_approx(float(v.shader_material.get_shader_parameter("sun_glint")), VisorOverlayScript.compute_sun_glint(20.0, 58.0), 0.0001, "sun_glint al visore")
	_check(v.last_state.keys().size() == 3 and not v.last_state.has("acid_intensity"), "compute_visor_state: sempre 3 chiavi, niente acido")
	v.update_from_telemetry({"pitch_deg": NAN, "roll_deg": INF, "alt_km": NAN}, 0.016)
	_check(is_finite(v.helmet_pitch_rad) and is_finite(v.helmet_roll_rad) and is_finite(v.sun_glint), "telemetria NaN: riflessi finiti")
	v.set_first_person_mode(false)
	v.update_from_telemetry(calm, 0.016)
	_check(not v.overlay_rect.visible, "ritorno in 3a persona: overlay nascosto")
	v.free()


func _test_first_person_scene() -> void:
	var cam := _scene.get_node_or_null("ChaseCamera") as Camera3D
	var player := _scene.get_node_or_null("Player") as Node3D
	var hud := _scene.get_node_or_null("HUD")
	var visor: Variant = hud.get("visor_overlay") if hud != null else null
	if cam == null or player == null or not (visor is Object):
		_check(false, "ChaseCamera, Player e VisorOverlay presenti")
		return
	var helmet := player.find_child("Helmet", true, false) as Node3D
	_check(InputMap.has_action("toggle_camera"), "azione toggle_camera")
	var has_v := false
	for ev in InputMap.action_get_events("toggle_camera"):
		if ev is InputEventKey and ((ev as InputEventKey).physical_keycode == KEY_V or (ev as InputEventKey).keycode == KEY_V):
			has_v = true
	_check(has_v, "toggle_camera sul tasto V")
	player.call("respawn")
	var st: Node3D = player.get("last_station")
	_check(int(cam.get("camera_mode")) == 0, "default: terza persona")
	_check(helmet != null and helmet.visible, "default: casco visibile")
	_check(not bool((visor as Object).get("first_person_mode")), "default: visore in 3a persona")
	# Tasto V -> prima persona.
	cam.call("_unhandled_input", _key(KEY_V, KEY_V))
	_check(int(cam.get("camera_mode")) == 1 and bool(cam.call("is_first_person")), "V: prima persona")
	_check(not helmet.visible and bool(player.get("is_first_person_active")), "1a persona: casco nascosto")
	_check(bool((visor as Object).get("first_person_mode")), "1a persona: visore del casco attivo")
	_check(((visor as Object).get("overlay_rect") as ColorRect).visible, "1a persona: overlay del visore visibile")
	var f0: float = cam.call("target_fov_for_speed", 0.0)
	var f1: float = cam.call("target_fov_for_speed", 500.0)
	_approx(f0, 76.0, 0.0001, "FOV 1a persona da fermo 76")
	_approx(f1, 98.0, 0.0001, "FOV 1a persona veloce 98")
	var fp: Transform3D = player.call("get_first_person_transform")
	_check(cam.global_position.distance_to(fp.origin) < 0.001, "camera sugli occhi del pilota")
	# Il pilota (con wing-kit) e' alto ~3.3 m: gli occhi stanno ~1.8 m sopra il punto di attracco.
	var eye_h := fp.origin.y - player.global_position.y
	_check(eye_h > 1.5 and eye_h < 2.3, "in piedi: occhi a ~1.8 m sopra l'attracco (%.2f m)" % eye_h)
	_check(fp.origin.y > st.global_position.y + 2.5, "in piedi: occhi ben sopra il pad")
	var out: Vector3 = st.call("get_dock_forward")
	_check((-cam.global_transform.basis.z).dot(out) > 0.9, "in piedi: sguardo verso l'esterno")
	for i in range(5):
		cam.call("_process", 0.016)
	fp = player.call("get_first_person_transform")
	_check(cam.global_position.distance_to(fp.origin) < 0.001, "camera agganciata al casco durante _process")
	# Assetti estremi in volo: nessun gimbal lock, sempre allineata alla vista.
	player.call("launch")
	for e in [Vector3(PI * 0.5, 0, 0), Vector3(-PI * 0.5, 0, 0), Vector3(0, 0, PI * 0.5), Vector3(0, 0, -PI * 0.5), Vector3(0.3, 1.2, PI), Vector3(PI * 0.5, 0.7, PI * 0.5)]:
		player.global_transform.basis = Basis.from_euler(e)
		cam.call("_process", 0.016)
		var b := cam.global_transform.basis
		fp = player.call("get_first_person_transform")
		_check(_is_orthonormal(b, 0.01), "assetto %s: basis ortonormale" % e)
		_check((-b.z).dot(-fp.basis.z) > 0.99, "assetto %s: allineata agli occhi (%.4f)" % [e, (-b.z).dot(-fp.basis.z)])
		_check(cam.global_position.distance_to(fp.origin) < 0.001, "assetto %s: posizione sugli occhi" % e)
	# Urto in prima persona: scossa e flash restano attivi.
	player.emit_signal("collided", 4.0, 0.4, "Test")
	_check(float(cam.call("get_impact_shake")) > 0.1, "1a persona: scossa da urto")
	_check(float((visor as Object).call("get_impact_flash")) > 0.2, "1a persona: flash sul visore")
	var fp2: Transform3D = player.call("get_first_person_transform")
	cam.call("_process", 0.016)
	_check(cam.global_transform.basis.is_finite(), "scossa: basis finita")
	# Di nuovo V -> terza persona dietro al pilota.
	cam.call("_unhandled_input", _key(KEY_V, KEY_V))
	_check(int(cam.get("camera_mode")) == 0, "V di nuovo: terza persona")
	_check(helmet.visible and not bool(player.get("is_first_person_active")), "3a persona: casco visibile")
	_check(not bool((visor as Object).get("first_person_mode")), "3a persona: visore normale")
	_check(cam.global_position.distance_to(player.global_position) > 5.0, "3a persona: camera dietro al pilota")
	_approx(float(cam.call("target_fov_for_speed", 0.0)), 68.0, 0.0001, "FOV 3a persona invariato")
	var hint := hud.get_node_or_null("HudRoot/HintLabel") as Label
	_check(hint != null and hint.text == "[H] help", "in basso solo [H] help")
	_check(ControlsHelpScript.controls_text().contains("Third / first person view"), "aiuto [H] con V")
	player.call("respawn")


func _test_acid_wear_halved() -> void:
	var S := SuitSystemsScript
	_approx(S.ACID_WEAR_RATE, 0.25 / 3.0, 0.000001, "ACID_WEAR_RATE 0.25/3 (scala verticale 3x)")
	var suit := S.new()
	var atmo := _model().sample(52.0)
	atmo["acid_intensity"] = 1.0
	for i in range(100):
		suit.step(1.0, atmo, 0.0, false, false)
	_approx(suit.acid_wear, 25.0 / 3.0, 0.001, "100 s con acido pieno -> 8.3%% (%.3f)" % suit.acid_wear)


func _test_wing_damage_suit() -> void:
	var S := SuitSystemsScript
	_check(S.WING_DAMAGE_MIN == 12.0 and S.WING_DAMAGE_MAX == 70.0 and S.WING_HIT_MULTIPLIER == 1.35 and S.WING_REPAIR_RATE == 30.0, "costanti ali")
	var suit := S.new()
	_approx(suit.wing_integrity, 100.0, 0.0, "ali integre all'inizio")
	_check(not suit.is_wings_broken() and suit.wing_health_ratio() == 1.0, "ali sane")
	var soft: Dictionary = suit.apply_impact(5.9)
	_check(not bool(soft["damaged"]) and float(soft["wing_damage"]) == 0.0 and not bool(soft["wings_broken"]), "sotto 6 m/s nessun danno alle ali")
	_approx(suit.wing_integrity, 100.0, 0.0, "ali intatte dopo contatto lieve")
	var sev := (20.0 - 6.0) / (38.0 - 6.0)
	var r: Dictionary = suit.apply_impact(20.0)
	var want := lerpf(12.0, 70.0, sev)
	_approx(float(r["wing_damage"]), want, 0.0001, "urto 20 m/s: danno ali %.1f" % want)
	_approx(suit.wing_integrity, 100.0 - want, 0.0001, "integrita' ridotta")
	var hit := S.new()
	var rw: Dictionary = hit.apply_impact(20.0, true)
	_approx(float(rw["wing_damage"]), want * 1.35, 0.0001, "colpo sull'ala x1.35")
	var weak := S.new()
	_approx(float(weak.apply_impact(6.0)["wing_damage"]), 12.0, 0.0001, "urto minimo: 12 punti")
	var rep := S.new()
	var n := 0
	while not rep.is_wings_broken() and n < 20 and rep.status == S.Status.ALIVE:
		rep.oxygen = 100.0
		rep.acid_wear = 0.0
		rep.apply_impact(25.0, true)
		n += 1
	_check(rep.is_wings_broken() and rep.wing_integrity == 0.0, "urti ripetuti: ali spezzate (%d urti)" % n)
	_check(rep.status == S.Status.ALIVE, "ali spezzate ma pilota vivo")
	var dead := S.new()
	var rl: Dictionary = dead.apply_impact(38.0)
	_check(bool(rl["lethal"]) and bool(rl["wings_broken"]) and dead.wing_integrity == 0.0, "urto letale: ali a 0")
	_approx(float(rl["wing_damage"]), 100.0, 0.0, "urto letale: danno pieno")
	dead.reset()
	_approx(dead.wing_integrity, 100.0, 0.0, "reset: ali a 100")
	# Riparazione solo sugli habitat.
	var E := EcosystemModelScript
	for kind in ["wild_floater", "harvester"]:
		var s2 := S.new()
		s2.wing_integrity = 30.0
		s2.energy = 50.0
		s2.oxygen = 50.0
		s2.acid_wear = 40.0
		s2.refuel(2.0, 1.0, E.refuel_profile_for_kind(kind))
		_approx(s2.wing_integrity, 30.0, 0.0, "%s: ali non riparate" % kind)
		_check(s2.oxygen > 50.0, "%s: O2 ricaricato" % kind)
	var tr := S.new()
	tr.acid_wear = 40.0
	tr.energy = 50.0
	tr.refuel(2.0, 1.0, E.refuel_profile_for_kind("harvester"))
	_check(tr.acid_wear < 40.0 and tr.energy > 50.0, "harvester: energia e acido si ricaricano")
	var hb := S.new()
	hb.wing_integrity = 10.0
	hb.refuel(1.0, 1.0, E.refuel_profile_for_kind("habitat"))
	_approx(hb.wing_integrity, 40.0, 0.0001, "habitat: +30%/s")
	hb.refuel(5.0, 1.0, E.refuel_profile_for_kind("habitat"))
	_approx(hb.wing_integrity, 100.0, 0.0, "habitat: fino a 100")
	var base := S.new()
	base.wing_integrity = 0.0
	base.refuel(1.0)
	_approx(base.wing_integrity, 30.0, 0.0001, "profilo vuoto = habitat")


func _test_wing_lift_physics() -> void:
	var F := FlightPhysicsScript
	_approx(F.BROKEN_WING_SIDE_DRAG_FACTOR, 0.25, 0.0, "smorzamento laterale residuo 0.25")
	_approx(F.wing_lift_scale(0.5), 0.5, 0.0, "scala 0.5")
	_approx(F.wing_lift_scale(-1.0), 0.0, 0.0, "scala limitata a 0")
	_approx(F.wing_lift_scale(3.0), 1.0, 0.0, "scala limitata a 1")
	_approx(F.wing_lift_scale(NAN), 1.0, 0.0, "NaN -> 1")
	_approx(F.wing_lift_scale(INF), 1.0, 0.0, "INF -> 1")
	var phys := F.new()
	phys.turbulence_enabled = false
	var atmo := _model().sample(52.0)
	var b := Basis.from_euler(Vector3(deg_to_rad(5.0), 0.0, 0.0))
	var v := Vector3(0.0, -2.0, -40.0)
	var full: Dictionary = phys.compute_step(v, b, atmo, 0.0, false, 0.016)
	var full2: Dictionary = phys.compute_step(v, b, atmo, 0.0, false, 0.016, Vector3.ZERO, 1.0)
	_approx(float(full["lift_force"]), float(full2["lift_force"]), 0.0, "default = ali sane")
	_approx(float(full["wing_lift_scale"]), 1.0, 0.0, "wing_lift_scale nel risultato")
	var half: Dictionary = phys.compute_step(v, b, atmo, 0.0, false, 0.016, Vector3.ZERO, 0.5)
	_approx(float(half["lift_force"]), float(full["lift_force"]) * 0.5, 0.0001, "portanza dimezzata a 50%")
	var broken: Dictionary = phys.compute_step(v, b, atmo, 0.0, false, 0.016, Vector3.ZERO, 0.0)
	_approx(float(broken["lift_force"]), 0.0, 0.0, "ali spezzate: portanza zero")
	_check((broken["velocity"] as Vector3).y < (full["velocity"] as Vector3).y, "ali spezzate: si cade di piu'")
	var steep := Vector3(0.0, -30.0, -10.0)
	var st_full: Dictionary = phys.compute_step(steep, Basis.IDENTITY, atmo, 0.0, false, 0.016)
	var st_broken: Dictionary = phys.compute_step(steep, Basis.IDENTITY, atmo, 0.0, false, 0.016, Vector3.ZERO, 0.0)
	_check(bool(st_full["is_stalled_aoa"]) and not bool(st_broken["is_stalled_aoa"]), "senza ali nessuno stallo alare")
	var side := Vector3(15.0, 0.0, -30.0)
	var sd_full: Dictionary = phys.compute_step(side, Basis.IDENTITY, atmo, 0.0, false, 0.05)
	var sd_broken: Dictionary = phys.compute_step(side, Basis.IDENTITY, atmo, 0.0, false, 0.05, Vector3.ZERO, 0.0)
	_check((sd_broken["velocity"] as Vector3).x > (sd_full["velocity"] as Vector3).x, "ali spezzate: meno smorzamento laterale")


func _test_wing_damage_ui() -> void:
	var D := CockpitDashboardScript
	_check(D.wing_status_color(100.0) == D.OK_GREEN and D.wing_status_color(75.0) == D.OK_GREEN, "WINGS verde >= 75")
	_check(D.wing_status_color(60.0) == D.AMBER and D.wing_status_color(40.0) == D.AMBER, "WINGS ambra >= 40")
	_check(D.wing_status_color(39.0) == D.ALERT_RED and D.wing_status_color(0.0) == D.ALERT_RED, "WINGS rosso sotto 40")
	var dash: Variant = D.new()
	dash.update_from_telemetry({"wing_integrity": 42.0})
	_approx(float(dash.wing_integrity), 42.0, 0.0, "cruscotto: integrita' ali dalla telemetria")
	dash.update_from_telemetry({"wing_integrity": NAN})
	_approx(float(dash.wing_integrity), 100.0, 0.0, "cruscotto: NaN -> 100")
	_check(dash.flight_gauge_specs().size() == 6 and dash.suit_gauge_specs().size() == 4, "6 quadranti e 4 barre")
	dash.free()
	var fx := FlightEffectsScript.new()
	fx.update_effects(0.016, {"state": 1, "airspeed": 60.0, "roll_deg": 40.0, "density_factor": 1.0})
	_check(fx.last_trail_intensity > 0.0, "scie con ali sane in virata")
	fx.update_effects(0.016, {"state": 1, "airspeed": 60.0, "roll_deg": 40.0, "density_factor": 1.0, "wings_broken": true})
	_approx(fx.last_trail_intensity, 0.0, 0.0, "ali spezzate: nessuna scia")
	_check(fx.trail_points_left.is_empty() and fx.trail_points_right.is_empty(), "ali spezzate: scie cancellate")
	fx.free()


func _test_lightning_hit_scene() -> void:
	var player := _scene.get_node("Player")
	_check(player.has_signal("lightning_hit"), "segnale lightning_hit")
	if not player.has_signal("lightning_hit"):
		return
	if int(player.get("state")) == 2:
		player.call("respawn")
	if int(player.get("state")) == 0:
		player.call("launch")
	var suit: SuitSystemsScript = player.get("suit")
	suit.reset()
	var weather: WeatherSystemScript = player.get("weather")
	var cell := _cell(weather, "kraken_maelstrom")
	var c: Vector2 = cell["pos_xz"]
	var alt := float(cell["alt_km"])
	var hits: Array = []
	var cb := func(res: Dictionary) -> void: hits.append(res)
	player.connect("lightning_hit", cb)
	var saved_pos: Vector3 = player.global_position
	player.global_position = Vector3(c.x, (alt - 40.0) * AtmosphereModelScript.WORLD_Y_PER_KM, c.y)
	for k in 1200:
		player.call("_update_weather", 0.1, alt)
		if not hits.is_empty() and bool((hits[0] as Dictionary).get("hit", false)):
			break
	_check(not hits.is_empty() and bool((hits[0] as Dictionary).get("hit", false)), "in volo al centro della tempesta il pilota viene colpito")
	_check(is_equal_approx(suit.engine_integrity, 85.0) and suit.wing_integrity < 100.0 and suit.status == SuitSystemsScript.Status.ALIVE, "colpo: motore 85, ali danneggiate, vivo")
	player.set("throttle_preset", 1.0)
	player.call("_physics_process", 0.016)
	_check(is_equal_approx(float(player.get("thrust_ratio")), 0.0), "durante lo spegnimento nessuna spinta")
	var tele: Array = []
	var tcb := func(d: Dictionary) -> void: tele.append(d)
	player.connect("telemetry_updated", tcb)
	player.call("_emit_telemetry")
	player.disconnect("telemetry_updated", tcb)
	_check(not tele.is_empty() and is_equal_approx(float(tele[0].get("engine_integrity", -1.0)), 85.0) and float(tele[0].get("engine_flameout_s", 0.0)) > 0.0
		and tele[0].has("engine_dead"), "telemetria del motore")
	suit.engine_flameout_s = 0.0
	player.set("throttle_preset", 1.0)
	player.call("_physics_process", 0.016)
	_approx(float(player.get("thrust_ratio")), 0.85, 0.001, "spinta scalata dall'integrita' del motore")
	# Chaff: almeno una deviazione segnalata.
	player.call("apply_upgrade_modifiers", {"defense_installed": true})
	hits.clear()
	for k in 3000:
		player.call("_update_weather", 0.1, alt)
		var deflect := false
		for h: Dictionary in hits:
			deflect = deflect or bool(h.get("deflected", false))
		if deflect:
			break
	var seen := false
	for h: Dictionary in hits:
		seen = seen or bool(h.get("deflected", false))
	_check(seen, "col chaff il segnale riporta le deviazioni")
	player.call("apply_upgrade_modifiers", {})
	# Da attraccati mai colpiti.
	player.call("dock_at", _habitat_by_id("windward_rest"), true)
	var before := suit.engine_integrity
	hits.clear()
	player.global_position = Vector3(c.x, (alt - 40.0) * AtmosphereModelScript.WORLD_Y_PER_KM, c.y)
	for k in 1200:
		player.call("_update_weather", 0.1, alt)
	var any_hit := false
	for h: Dictionary in hits:
		any_hit = any_hit or bool(h.get("hit", false))
	_check(not any_hit, "da attraccati mai colpiti")
	player.call("_process_docked", 1.0)
	_check(suit.engine_integrity > before, "all'habitat il motore si ripara")
	player.disconnect("lightning_hit", cb)
	suit.reset()
	player.global_position = saved_pos
	player.call("launch")


func _test_lightning_hit_hud() -> void:
	var hud := _scene.get_node("HUD")
	var alarm: Label = hud.get("_alarm_label")
	var base := {"state": 1, "atmo": {"zone_name": "TEMPERATE"}, "engine_integrity": 85.0, "engine_flameout_s": 3.2, "engine_dead": false}
	hud.call("_update_alarms", base)
	_check(alarm.text.contains("LIGHTNING STRIKE - ENGINE FLAMEOUT 4s"), "allarme spegnimento con conto alla rovescia")
	var damaged := base.duplicate()
	damaged["engine_flameout_s"] = 0.0
	hud.call("_update_alarms", damaged)
	_check(alarm.text.contains("ENGINE 85% - repair at a habitat") and not alarm.text.contains("FLAMEOUT"), "allarme motore danneggiato")
	var dead := base.duplicate()
	dead["engine_integrity"] = 0.0
	dead["engine_dead"] = true
	hud.call("_update_alarms", dead)
	_check(alarm.text.contains("ENGINE DEAD - glide or balloon [B] to a habitat") and not alarm.text.contains("FLAMEOUT"), "allarme motore morto")
	var healthy := {"state": 1, "atmo": {"zone_name": "TEMPERATE"}, "engine_integrity": 100.0, "engine_flameout_s": 0.0, "engine_dead": false}
	hud.call("_update_alarms", healthy)
	_check(not alarm.text.contains("ENGINE"), "nessun allarme col motore integro")
	var perched := {"state": 0, "atmo": {"zone_name": "TEMPERATE"}, "docked_kind": "wild_floater", "station_name": "Lone Floater", "engine_integrity": 40.0}
	hud.call("_update_alarms", perched)
	_check(alarm.text.contains("ENGINE 40% - repair only at a habitat"), "su un floater: il motore non si ripara qui")
	perched["docked_kind"] = ""
	hud.call("_update_alarms", perched)
	_check(not alarm.text.contains("ENGINE 40%"), "all'habitat nessun avviso (si sta riparando)")
	var dash: Control = hud.get("cockpit_dashboard")
	dash.call("update_from_telemetry", damaged)
	_approx(float(dash.get("engine_integrity")), 85.0, 0.001, "ENGINE sul cruscotto")
	dash.call("update_from_telemetry", {"state": 1, "atmo": {}})
	_approx(float(dash.get("engine_integrity")), 100.0, 0.001, "ENGINE di default 100")
	var msg: Label = hud.get("_message_label")
	_scene.call("_on_lightning_hit", {"deflected": true})
	_check(msg.text == "CHAFF DEFLECTED A LIGHTNING STRIKE", "messaggio del chaff")
	_scene.call("_on_lightning_hit", {"hit": true, "wing_damage": 24.4, "engine_damage": 15.0})
	_check(msg.text.contains("STRUCK BY LIGHTNING") and msg.text.contains("wings -24%") and msg.text.contains("engine -15%"), "messaggio del colpo")


func _test_wing_damage_scene() -> void:
	var player := _scene.get_node_or_null("Player")
	var hud := _scene.get_node_or_null("HUD")
	if player == null or hud == null:
		_check(false, "Player e HUD presenti")
		return
	var suit: SuitSystemsScript = player.get("suit")
	var P := PlayerControllerScript
	_check(P.BROKEN_WING_CONTROL_SCALE == 0.35 and P.WING_DAMAGE_PRIMARIES_PCT == 75.0 and P.WING_DAMAGE_OUTER_PCT == 40.0, "costanti danno ali")
	player.call("respawn")
	var habitat: Node3D = player.get("last_station")
	var wl := player.get("_wing_left") as Node3D
	var wr := player.get("_wing_right") as Node3D
	var collider := player.get("_wing_collider") as CollisionShape3D
	player.call("launch")
	player.call("_sync_wing_collider")
	_check(not collider.disabled, "in volo: collider ali attivo")
	var stages := [[100.0, true, true, true], [74.0, true, true, false], [39.0, true, false, false], [0.0, false, false, false]]
	for st: Array in stages:
		suit.wing_integrity = float(st[0])
		player.call("_update_wing_damage_visuals")
		for w: Node3D in [wl, wr]:
			_check(w.visible == bool(st[1]) and (w.get_node("WingSegment_0") as Node3D).visible == bool(st[1]), "%s a %.0f%%: ala %s" % [w.name, st[0], st[1]])
			_check((w.get_node("WingSegment_1") as Node3D).visible == bool(st[2]) and (w.get_node("WingSegment_2") as Node3D).visible == bool(st[2]), "%s a %.0f%%: sezioni esterne %s" % [w.name, st[0], st[2]])
			_check((w.get_node("Primaries") as Node3D).visible == bool(st[3]), "%s a %.0f%%: remiganti %s" % [w.name, st[0], st[3]])
	# Ali spezzate in volo: niente portanza, comandi al 35%, collider spento, allarme.
	suit.wing_integrity = 0.0
	player.call("_sync_wing_collider")
	_check(collider.disabled, "ali spezzate: collider disattivato")
	var alt: float = player.call("get_altitude_km")
	player.set("last_atmo", (player.get("atmosphere") as AtmosphereModelScript).sample(alt))
	Input.action_press("pitch_up")
	player.call("_process_flying", 0.016, alt)
	Input.action_release("pitch_up")
	_approx(float(player.get("_pitch_input")), 0.35, 0.0001, "ali spezzate: beccheggio al 35%")
	var lf: Dictionary = player.get("last_flight")
	_approx(float(lf["lift_force"]), 0.0, 0.0, "ali spezzate: portanza zero in volo")
	player.call("_emit_telemetry")
	var tele: Dictionary = player.get("last_telemetry")
	_check(float(tele["wing_integrity"]) == 0.0 and bool(tele["wings_broken"]), "telemetria ali")
	hud.call("on_telemetry", tele)
	var alarm := hud.get("_alarm_label") as Label
	_check(alarm.text.contains("WINGS BROKEN - deploy balloon [B] & dock at habitat"), "allarme WINGS BROKEN")
	var dash: Variant = hud.get("cockpit_dashboard")
	_approx(float(dash.wing_integrity), 0.0, 0.0, "cruscotto: WINGS 0%")
	# Il pallone resta disponibile.
	player.call("_toggle_balloon")
	_check(bool(player.get("balloon_active")), "ali spezzate: il pallone si apre")
	player.call("_toggle_balloon")
	# Ali danneggiate ma non spezzate: allarme WING DAMAGE.
	suit.wing_integrity = 50.0
	player.call("_emit_telemetry")
	hud.call("on_telemetry", player.get("last_telemetry"))
	_check(alarm.text.contains("WING DAMAGE (50%) - repair at habitat"), "allarme WING DAMAGE")
	# Floater e harvester non riparano le ali.
	for kind in [EcosystemModelScript.KIND_WILD_FLOATER, EcosystemModelScript.KIND_HARVESTER]:
		var org := _pick_organism(kind, false, false)
		if org == null:
			_check(false, "organismo %s presente" % kind)
			continue
		suit.wing_integrity = 20.0
		suit.oxygen = 50.0
		player.call("dock_at", org, true)
		for i in range(30):
			player.call("_process_docked", 0.1)
		_approx(suit.wing_integrity, 20.0, 0.0, "%s: ali non riparate" % kind)
		_check(suit.oxygen > 50.0, "%s: O2 ricaricato" % kind)
		player.call("_emit_telemetry")
		hud.call("on_telemetry", player.get("last_telemetry"))
		_check(alarm.text.contains("repair only at a habitat"), "%s: avviso riparazione solo su habitat" % kind)
		player.call("launch")
	# Habitat: riparazione a 30%/s fino a 100, ali visibili e collider attivo al decollo.
	suit.wing_integrity = 0.0
	player.call("dock_at", habitat, true)
	player.call("_process_docked", 1.0)
	_approx(suit.wing_integrity, 30.0, 0.001, "habitat: +30% in 1 s")
	for i in range(30):
		player.call("_process_docked", 0.1)
	_approx(suit.wing_integrity, 100.0, 0.0, "habitat: ali riparate al 100%")
	player.call("_update_wing_damage_visuals")
	_check(wl.visible and wr.visible and (wl.get_node("Primaries") as Node3D).visible, "ali di nuovo visibili")
	player.call("launch")
	_check(not collider.disabled, "decollo: collider ali riattivato")
	player.call("respawn")


# --- Ottimizzazione FPS: batching statico, materiali condivisi, luci e LOD ---------------

## I proxy lontani degli organismi (FarBody, FarDetails) duplicano geometria che non e' mai
## visibile insieme al dettaglio pieno: non sono carico aggiuntivo e restano fuori dal conteggio.
func _count_render_load(node: Node, acc: Dictionary) -> void:
	if node is MeshInstance3D and String(node.name) in ["FarBody", "FarDetails"]:
		return
	if node is MeshInstance3D:
		acc["meshes"] = int(acc["meshes"]) + 1
		var mo := (node as MeshInstance3D).material_override
		if mo != null:
			(acc["materials"] as Dictionary)[mo] = true
	for c in node.get_children():
		_count_render_load(c, acc)


## Spec #8: la scena istanziata passa da 6887 MeshInstance3D / 2901 materiali unici (baseline misurata)
## a un budget molto piu' basso. Habitat + ecosistema (i soli sottoalberi ottimizzati) restano entro
## 85 materiali; Player e AtmosphereVisuals (373 mesh, 63 materiali) non fanno parte dello scope.
func _test_scene_performance_budget() -> void:
	var total := {"meshes": 0, "materials": {}}
	_count_render_load(_scene, total)
	var world := {"meshes": 0, "materials": {}}
	for group in ["Habitats", "Ecosystem"]:
		_count_render_load(_scene.get_node(group), world)
	_check(int(total["meshes"]) <= 3100, "MeshInstance3D in scena <= 3100 (baseline 6887): %d" % int(total["meshes"]))
	_check((total["materials"] as Dictionary).size() <= 170, "materiali unici in scena <= 170 (baseline 2901): %d" % (total["materials"] as Dictionary).size())
	_check((world["materials"] as Dictionary).size() <= 95, "materiali unici di habitat + ecosistema <= 95: %d" % (world["materials"] as Dictionary).size())
	_check(int(world["meshes"]) <= 2600, "mesh di habitat + ecosistema <= 2600: %d" % int(world["meshes"]))
	var player := _scene.get_node("Player")
	for st: Node3D in _scene.get_node("Habitats").get_children():
		var n := st.find_children("*", "MeshInstance3D", true, false).size()
		_check(n <= 25, "%s: <= 25 MeshInstance3D dopo il baking (%d)" % [st.name, n])
		_check(int(st.get("baked_part_count")) >= 60 and int(st.get("baked_metallic_part_count")) >= 20,
			"%s: ricchezza pre-bake (%d parti, %d metalliche)" % [st.name, int(st.get("baked_part_count")), int(st.get("baked_metallic_part_count"))])
		_check(st.get("lod_target") == player, "%s: lod_target = pilota" % st.name)
		var baked := st.find_children("BakedMesh_*", "MeshInstance3D", true, false)
		_check(not baked.is_empty(), "%s: ha mesh fuse BakedMesh_*" % st.name)
		for b: MeshInstance3D in baked:
			# Zero pop-in: le mesh fuse restano visibili fino a far (8500 m).
			_check(b.visibility_range_end == 0.0 and b.material_override != null and b.mesh.get_surface_count() >= 1,
				"%s/%s: sempre visibile, un materiale" % [st.name, b.name])
	for org: Node3D in _scene.get_node("Ecosystem").get_children():
		_check(org.get("lod_target") == player, "%s: lod_target = pilota" % org.name)
		var dome := org.get_node_or_null("Dome") as MeshInstance3D
		_check(dome != null and dome.visibility_range_end == 0.0, "%s: Dome sempre visibile (niente pop-in)" % org.name)
		_check(org.get_node_or_null("HullBody") != null and org.get_node_or_null("CrownBody") != null and org.get_node_or_null("DockArea") != null,
			"%s: CrownBody, HullBody e DockArea intatti" % org.name)


func _lod_target_at(pos: Vector3) -> Node3D:
	var t := Node3D.new()
	root.add_child(t)
	t.global_position = pos
	return t


func _test_habitat_lod() -> void:
	var st := HabitatStation.new()
	st.configure({"id": "lod_hab", "name": "Lod Hab", "style": "charter_relay", "alt_km": 60.0, "pos_xz": Vector2(40000.0, 40000.0)}, 800.0)
	root.add_child(st)
	_check(st.lod_target == null and not st.get("_physics_sleeping"), "senza lod_target: tutto attivo")
	var pad := st.get_node("PadBody") as StaticBody3D
	var hull := st.get_node("HullBody") as StaticBody3D
	var spinner := (st.get("_spinners") as Array)[0] as Node3D
	var base: Vector3 = st.get("_base_position")
	st.call("_process", 0.1)
	_check(pad.collision_layer == 1 and hull.collision_layer == 1, "lod_target null: collision_layer = 1")
	var before := spinner.transform.basis
	st.call("_process", 0.1)
	_check(not spinner.transform.basis.is_equal_approx(before), "lod_target null: spinner animati")
	# Lontano (1500 m): niente fisica e niente animazioni CPU.
	var target := _lod_target_at(base + Vector3(1500.0, 0.0, 0.0))
	st.lod_target = target
	var light := st.get("_beacon_light") as OmniLight3D
	light.light_energy = 7.0
	before = spinner.transform.basis
	st.call("_process", 0.1)
	_check(pad.collision_layer == 0 and hull.collision_layer == 0, "oltre 280 m: collision_layer = 0")
	_check(bool(st.get("_physics_sleeping")), "_physics_sleeping attivo")
	_check(spinner.transform.basis.is_equal_approx(before) and is_equal_approx(light.light_energy, 7.0), "oltre 900 m: spinner e faro sospesi")
	# Fascia 280..900 m: fisica spenta, animazioni attive.
	target.global_position = base + Vector3(500.0, 0.0, 0.0)
	st.call("_process", 0.1)
	_check(pad.collision_layer == 0 and hull.collision_layer == 0, "a 500 m: fisica ancora spenta")
	_check(not spinner.transform.basis.is_equal_approx(before) and not is_equal_approx(light.light_energy, 7.0), "a 500 m: spinner e faro animati")
	# Entro 280 m la fisica torna subito.
	target.global_position = base + Vector3(120.0, 0.0, 0.0)
	st.call("_process", 0.1)
	_check(pad.collision_layer == 1 and hull.collision_layer == 1 and not bool(st.get("_physics_sleeping")), "entro 280 m: collision_layer torna 1")
	# Target liberato: tutto attivo.
	target.global_position = base + Vector3(3000.0, 0.0, 0.0)
	st.call("_process", 0.1)
	_check(pad.collision_layer == 0, "di nuovo lontano: fisica spenta")
	target.free()
	st.call("_process", 0.1)
	_check(pad.collision_layer == 1 and hull.collision_layer == 1, "target non valido: tutto attivo")
	st.free()


func _test_organism_lod() -> void:
	var eco := _scene.get_node("Ecosystem")
	var spec: Dictionary = (eco.get_child(0) as Node).call("get_spec").duplicate()
	spec["id"] = "lod_org"
	var org := FloatingOrganismScript.new()
	org.configure(spec, _scene.get("weather"))
	root.add_child(org)
	org.call("_process", 0.01)
	var crown := org.get_node("CrownBody") as StaticBody3D
	var hull := org.get_node("HullBody") as StaticBody3D
	var tent := (org.get("_tentacles") as Array)[0] as Node3D
	var sac := (org.get("_sacs") as Array)[0] as Node3D
	_check(org.lod_target == null and crown.collision_layer == 1, "senza lod_target: tutto attivo")
	var pos0 := org.position
	# Lontano (1500 m): niente fisica, niente animazioni; la deriva resta fluida.
	var target := _lod_target_at(org.position + Vector3(0.0, 0.0, 1500.0))
	org.lod_target = target
	var rot0 := tent.rotation
	var scale0 := sac.scale
	var last := org.position
	var max_step := 0.0
	var min_step := INF
	for i in range(30):
		org.call("_process", 1.0 / 30.0)
		var step := org.position.distance_to(last)
		max_step = maxf(max_step, step)
		min_step = minf(min_step, step)
		last = org.position
		target.global_position = org.position + Vector3(0.0, 0.0, 1500.0)
	_check(crown.collision_layer == 0 and hull.collision_layer == 0, "oltre 280 m: collision_layer = 0")
	_check(tent.rotation.is_equal_approx(rot0) and sac.scale.is_equal_approx(scale0), "oltre 1100 m: tentacoli e sacche sospesi")
	_check(org.position.distance_to(pos0) > 1.0 and min_step > 0.0, "oltre 1100 m: la deriva avanza ad ogni frame (%.3f m min/frame)" % min_step)
	_check(max_step < 2.0 * min_step + 0.01, "deriva liscia, senza scatti (%.3f / %.3f)" % [min_step, max_step])
	# Fascia media (700 m): animazioni a ~15 Hz, deriva ad ogni frame.
	target.global_position = org.position + Vector3(0.0, 0.0, 700.0)
	org.set("_anim_accum", 0.0)
	rot0 = tent.rotation
	var p1 := org.position
	org.call("_process", 0.02)
	_check(tent.rotation.is_equal_approx(rot0), "a 700 m: nessuna animazione prima di ANIM_MID_INTERVAL_S")
	_check(not org.position.is_equal_approx(p1), "a 700 m: la deriva si aggiorna comunque ad ogni frame")
	for i in range(3):
		org.call("_process", 0.02)
	_check(not tent.rotation.is_equal_approx(rot0), "a 700 m: animazione dopo ~0.066 s")
	_check(crown.collision_layer == 0, "a 700 m: fisica spenta")
	# Vicino (100 m): fisica attiva e animazione ad ogni frame.
	target.global_position = org.position + Vector3(0.0, 0.0, 100.0)
	rot0 = tent.rotation
	org.call("_process", 0.01)
	_check(crown.collision_layer == 1 and hull.collision_layer == 1 and not bool(org.get("_physics_sleeping")), "entro 280 m: collision_layer torna 1")
	_check(not tent.rotation.is_equal_approx(rot0), "entro 450 m: animazione ad ogni frame")
	# Pilota posato: sempre tutto attivo anche se il target e' lontano.
	target.global_position = org.position + Vector3(0.0, 0.0, 3000.0)
	org.set_pilot_docked(true)
	rot0 = tent.rotation
	org.call("_process", 0.01)
	_check(crown.collision_layer == 1 and not tent.rotation.is_equal_approx(rot0), "con pilota posato il LOD e' ignorato")
	org.set_pilot_docked(false)
	# Meteo: lontano lo scarto decade senza query sample_flow.
	org.set("_weather_offset", Vector3(6.0, 2.0, -3.0))
	for i in range(60):
		org.call("_process", 0.1)
		target.global_position = org.position + Vector3(0.0, 0.0, 3000.0)
	_check((org.get("_weather_offset") as Vector3).length() < 0.2, "oltre 1100 m lo scarto meteo decade verso zero")
	target.free()
	org.call("_process", 0.01)
	_check(crown.collision_layer == 1, "target non valido: tutto attivo")
	org.free()


## Oltre ANIM_FAR_RADIUS_M l'organismo si riduce a due mesh fuse (FarBody + FarDetails): le parti
## di dettaglio restano nell'albero ma nascoste e top_level, quindi fuori dalla propagazione delle
## trasformazioni. Rientrando si ripristinano le trasformazioni locali esatte.
func _test_organism_far_proxy() -> void:
	for variant_case in [["wild_floater", "lantern"], ["harvester", "bathyscaphe"], ["harvester", "standard"]]:
		var org := FloatingOrganismScript.new()
		org.configure({"id": "proxy_" + str(variant_case[1]), "kind": variant_case[0], "variant": variant_case[1], "radius_m": 18.0})
		root.add_child(org)
		org.call("_process", 0.01)
		var label := "%s/%s" % variant_case
		var body := org.get_node_or_null("FarBody") as MeshInstance3D
		var details := org.get_node_or_null("FarDetails") as MeshInstance3D
		_check(body != null and details != null, "%s: FarBody e FarDetails costruiti" % label)
		if body == null or details == null:
			org.free()
			continue
		var dome := org.get_node("Dome") as MeshInstance3D
		var dome_xf := dome.transform
		var near_visible := _visible_meshes(org)
		_check(not body.visible and not details.visible and dome.visible and not dome.top_level,
			"%s: senza target il proxy e' spento e il dettaglio pieno" % label)
		_check(body.get_aabb().grow(0.01).encloses(dome.get_aabb()), "%s: FarBody contiene la cupola" % label)
		_check(details.visibility_range_end == FloatingOrganismScript.DETAIL_FADE_END_M
			and details.visibility_range_fade_mode == GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF,
			"%s: FarDetails sfuma come i tentacoli" % label)
		var target := _lod_target_at(org.position + Vector3(0.0, 0.0, 1500.0))
		org.lod_target = target
		org.call("_process", 0.01)
		var far_visible := _visible_meshes(org)
		_check(far_visible == 2 and body.visible and details.visible, "%s: lontano solo 2 mesh visibili (vicino %d)" % [label, near_visible])
		_check(_propagating_nodes(org) == 2, "%s: lontano solo i 2 proxy seguono la deriva (%d)" % [label, _propagating_nodes(org)])
		_check(dome.top_level and not dome.visible, "%s: cupola nascosta e top_level" % label)
		for i in range(20):
			org.call("_process", 0.1)
			target.global_position = org.position + Vector3(0.0, 0.0, 1500.0)
		# Isteresi: a 1050 m il proxy resta acceso.
		target.global_position = org.position + Vector3(0.0, 0.0, 1050.0)
		org.call("_process", 0.01)
		_check(body.visible and dome.top_level, "%s: isteresi, a 1050 m resta il proxy" % label)
		target.global_position = org.position + Vector3(0.0, 0.0, 900.0)
		org.call("_process", 0.01)
		_check(not body.visible and not details.visible and dome.visible and not dome.top_level,
			"%s: a 900 m torna il dettaglio pieno" % label)
		_check(dome.transform.is_equal_approx(dome_xf) and dome.global_position.is_equal_approx(org.to_global(dome_xf.origin)),
			"%s: cupola alla posizione locale esatta dopo la deriva" % label)
		_check(_visible_meshes(org) == near_visible, "%s: tutte le mesh di dettaglio tornano visibili" % label)
		target.free()
		org.free()


func _visible_meshes(n: Node) -> int:
	var count := 0
	for mi in n.find_children("*", "MeshInstance3D", true, false):
		if (mi as MeshInstance3D).is_visible_in_tree():
			count += 1
	return count


## Nodi raggiunti dalla propagazione delle trasformazioni (i rami top_level ne sono esclusi).
func _propagating_nodes(n: Node) -> int:
	var count := 0
	for c in n.get_children():
		var c3 := c as Node3D
		if c3 != null and c3.top_level:
			continue
		count += 1 + _propagating_nodes(c)
	return count


func _test_shared_materials_and_fade() -> void:
	var a := HabitatStation.new()
	a.configure({"id": "mat_a", "name": "A", "style": "charter_relay", "alt_km": 60.0, "pos_xz": Vector2(50000.0, 0.0)}, 800.0)
	var b := HabitatStation.new()
	b.configure({"id": "mat_b", "name": "B", "style": "charter_aerostat", "alt_km": 60.0, "pos_xz": Vector2(50000.0, 500.0)}, 800.0)
	root.add_child(a)
	root.add_child(b)
	_check(a.call("_brass_mat") == b.call("_brass_mat") and a.call("_copper_mat") == b.call("_copper_mat")
		and a.call("_copper_mat") != a.call("_iron_mat"), "ottone/rame condivisi tra stazioni, rame e ferro distinti")
	_check(a.call("_mat", Color(0.1, 0.2, 0.3), 0.5, 0.1) == b.call("_mat", Color(0.1, 0.2, 0.3), 0.5, 0.1), "_mat: stessi parametri -> stessa istanza")
	_check(a.call("_mat", Color(0.1, 0.2, 0.3), 0.5, 0.1) != a.call("_mat", Color(0.1, 0.2, 0.3), 0.6, 0.1), "_mat: parametri diversi -> istanze diverse")
	_check(a.call("_emissive", Color.RED, 2.0) == b.call("_emissive", Color.RED, 2.0), "_emissive condiviso")
	_check(a.call("_glass_mat") == b.call("_glass_mat") and a.call("_translucent", Color.GREEN) == b.call("_translucent", Color.GREEN), "vetro e traslucido condivisi")
	_check(a.get("_beacon_material") != b.get("_beacon_material"), "il materiale del faro e' dedicato (emissione animata)")
	# Luci con distance fade nativo.
	var lights := 0
	for st: Node3D in _scene.get_node("Habitats").get_children():
		for l: OmniLight3D in st.find_children("*", "OmniLight3D", true, false):
			lights += 1
			_check(l.distance_fade_enabled and is_equal_approx(l.distance_fade_begin, HabitatStation.LIGHT_FADE_BEGIN_M)
				and is_equal_approx(l.distance_fade_length, HabitatStation.LIGHT_FADE_LENGTH_M), "%s: luce con distance fade" % st.name)
	for org: Node3D in _scene.get_node("Ecosystem").get_children():
		for l: OmniLight3D in org.find_children("*", "OmniLight3D", true, false):
			lights += 1
			_check(l.distance_fade_enabled and is_equal_approx(l.distance_fade_begin, FloatingOrganismScript.LIGHT_FADE_BEGIN_M)
				and is_equal_approx(l.distance_fade_length, FloatingOrganismScript.LIGHT_FADE_LENGTH_M), "%s: luce con distance fade" % org.name)
	_check(lights >= 20 + 53, "luci di stazioni (20) e harvester (53 fari/gondole) coperte (%d)" % lights)
	a.free()
	b.free()
	# Materiali condivisi tra organismi; dissolvenza solo su tentacoli e reti.
	var orgs := _scene.get_node("Ecosystem").get_children()
	_check(orgs[0].call("_mat", Color(0.3, 0.3, 0.3), 0.5, 0.2) == orgs[1].call("_mat", Color(0.3, 0.3, 0.3), 0.5, 0.2), "organismi: _mat condiviso")
	_check(orgs[0].call("_opaque_organic", Color(0.5, 0.5, 0.5)) == orgs[1].call("_opaque_organic", Color(0.5, 0.5, 0.5)), "organismi: _opaque_organic condiviso")
	for org: Node3D in orgs:
		var knees: Array = org.get("_tentacle_knees")
		var bends: Array = org.get("_knee_bends")
		_check(bends.size() == knees.size(), "%s: _knee_bends parallelo a _tentacle_knees" % org.name)
		for i in range(knees.size()):
			_check((knees[i] as Node).get_meta("bend") == bends[i], "%s: bend %d coerente col meta" % [org.name, i])
		var faded := 0
		for pivot: Node3D in org.get("_tentacles"):
			for mi: MeshInstance3D in pivot.find_children("*", "MeshInstance3D", true, false):
				faded += 1
				_check(mi.visibility_range_end == 1500.0 and mi.visibility_range_end_margin == 250.0
					and mi.visibility_range_fade_mode == GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF,
					"%s/%s: dissolvenza graduale nella foschia" % [org.name, mi.name])
		_check(faded > 0, "%s: tentacoli/reti con dissolvenza (%d)" % [org.name, faded])
		for nm in ["Dome", "HullBulge_0", "ArmoredHull", "Chamber_0", "BrigHull", "CoreSac", "CrownRing"]:
			var big := org.get_node_or_null(nm) as MeshInstance3D
			if big != null:
				_check(big.visibility_range_end == 0.0, "%s/%s: mai nascosto" % [org.name, nm])
	# Baking dei dettagli anonimi: nodi nominati intatti.
	var floater: Node3D = null
	var harvester: Node3D = null
	for org: Node3D in orgs:
		if floater == null and str(org.get("organism_kind")) == "wild_floater" and str(org.get("variant")) == "standard":
			floater = org
		if harvester == null and str(org.get("organism_kind")) == "harvester" and str(org.get("variant")) == "standard":
			harvester = org
	_check(floater != null and floater.get_node_or_null("BakedDetails_0") != null, "floater: BakedDetails_0 presente")
	_check(harvester != null and harvester.get_node_or_null("BakedDetails_0") != null, "harvester: BakedDetails_0 presente")
	for nm in ["Dome", "BellSkirt", "CoreSac", "CrownMembrane", "MarginLobe_0", "Tentacle_0", "Tentacle_0/Knee"]:
		_check(floater != null and floater.get_node_or_null(nm) != null, "floater: %s intatto" % nm)
	for nm in ["Dome", "HullBulge_0", "SideLobe_0", "Gondola", "Gondola/Porthole_0", "TailFin", "CopperTank_0", "CrownRing", "HarvestNet_0", "HarvestNet_0/Cage"]:
		_check(harvester != null and harvester.get_node_or_null(nm) != null, "harvester: %s intatto" % nm)
	for org: Node3D in [floater, harvester]:
		var anon := 0
		for c in org.get_children():
			if c is MeshInstance3D and (str(c.name).begins_with("@") or str(c.name).begins_with("MeshInstance3D")):
				anon += 1
		_check(anon <= 4, "%s: poche mesh anonime residue (%d)" % [org.name, anon])


# --- SPEC #9: missioni, mercati e upgrade motore ------------------------------------------

func _mission_sys() -> MissionSystemScript:
	var ms := MissionSystemScript.new()
	var err := ms.load_from_file()
	_check(err == OK, "MissionSystem carica il JSON")
	return ms


func _test_mission_catalog() -> void:
	var ms := _mission_sys()
	_check(ms.missions.size() >= 5 and ms.upgrades.size() == 9, "catalogo: %d missioni, %d upgrade" % [ms.missions.size(), ms.upgrades.size()])
	var tiers := {}
	for m: Dictionary in ms.missions:
		tiers[int(m["tier"])] = int(tiers.get(int(m["tier"]), 0)) + 1
		_check(int(m["reward_credits"]) > 0 and not str(m["origin_id"]).is_empty() and not str(m["destination_id"]).is_empty(), "%s: campi validi" % m["id"])
	_check(tiers.keys().size() == 4 and tiers.has(1) and tiers.has(4), "tier 1..4 presenti (%s)" % [tiers])
	var rewards: Array = []
	for m: Dictionary in ms.missions_sorted():
		rewards.append(int(m["reward_credits"]))
	_check(int(rewards[rewards.size() - 1]) > int(rewards[0]), "ricompense crescenti col tier")
	var proto := ms.get_mission("smuggle_medicines_01")
	_check(int(proto["tier"]) == 1 and str(proto["origin_id"]) == "windward_rest" and str(proto["destination_id"]) == "shadow_cove"
		and int(proto["reward_credits"]) == 300, "prototipo smuggling medicine: Windward Rest -> Shadow Cove, 300 CR")
	# Catalogo di riserva identico al JSON.
	var fallback := MissionSystemScript.new()
	fallback.load_from_dict({})
	_check(fallback.missions == ms.missions and fallback.upgrades == ms.upgrades, "DEFAULT_MISSIONS/DEFAULT_UPGRADES identici al JSON")
	# Tutte le categorie di entrambi i mercati.
	var legal_cats := {}
	for u: Dictionary in ms.upgrades_for_market(MissionSystemScript.MARKET_LEGAL):
		legal_cats[str(u["category"])] = true
	var illegal_cats := {}
	for u: Dictionary in ms.upgrades_for_market(MissionSystemScript.MARKET_ILLEGAL):
		illegal_cats[str(u["category"])] = true
	for c in MissionSystemScript.LEGAL_CATEGORIES:
		_check(legal_cats.has(c), "mercato legale: categoria %s" % c)
	for c in MissionSystemScript.ILLEGAL_CATEGORIES:
		_check(illegal_cats.has(c), "mercato illegale: categoria %s" % c)
	_check(legal_cats.size() == 6 and illegal_cats.size() == 3, "6 categorie legali e 3 illegali")
	var eng := ms.get_upgrade("engine_overdrive_mk1")
	_check(int(eng["cost"]) == 250 and str(eng["market"]) == "legal" and str(eng["category"]) == "engine" and is_equal_approx(float(eng["effects"]["thrust_mult"]), 1.2),
		"engine_overdrive_mk1: 250 CR, legale, +20% spinta")
	# JSON malformato / vuoto: fallback senza errori.
	var bad := MissionSystemScript.new()
	bad.load_from_dict({"missions": [{"id": ""}, 5, {"id": "x", "tier": 99, "reward_credits": -4}], "upgrades": "no"})
	_check(bad.missions.size() == 1 and int(bad.missions[0]["tier"]) == 4 and int(bad.missions[0]["reward_credits"]) == 0, "voci non valide normalizzate")
	_check(bad.upgrades.size() == 9, "upgrades non valido -> catalogo di riserva")
	_check(ms.load_from_file("res://data/" + "missing.json") == ERR_FILE_NOT_FOUND, "file mancante -> errore")
	# Habitat dal JSON.
	var model := _model()
	var legal := {}
	var illegal := {}
	for h in model.habitats:
		if str(h["id"]) == "fairwind_exchange":
			legal = h
		elif str(h["id"]) == "shadow_cove":
			illegal = h
	_check(str(legal.get("market_type", "")) == "legal" and str(legal.get("style", "")) == "charter_market" and is_equal_approx(float(legal.get("alt_km", 0.0)), 54.6),
		"fairwind_exchange: legale, charter_market, 54.6 km")
	_check(str(illegal.get("market_type", "")) == "illegal" and str(illegal.get("style", "")) == "black_market_den" and is_equal_approx(float(illegal.get("alt_km", 0.0)), 46.4),
		"shadow_cove: illegale, black_market_den, 46.4 km")
	var plain := 0
	for h in model.habitats:
		if str(h["market_type"]) == "":
			plain += 1
	_check(plain == 18, "gli altri 18 habitat senza mercato (%d)" % plain)
	# Distanze e separazione dagli altri habitat.
	for h in [legal, illegal]:
		for o in model.habitats:
			if str(o["id"]) != str(h["id"]):
				_check((h["pos_xz"] as Vector2).distance_to(o["pos_xz"] as Vector2) >= 560.0, "%s a >= 560 m da %s" % [h["id"], o["id"]])


func _test_mission_progression() -> void:
	var ms := _mission_sys()
	_check(ms.max_unlocked_tier() == 1 and ms.credits == 0, "all'inizio: tier 1 sbloccato, 0 crediti")
	_check(ms.is_mission_unlocked("smuggle_medicines_01") and not ms.is_mission_unlocked("supply_relay_cells_02"), "tier 2 bloccato")
	_check(ms.tier_required_to_unlock("supply_relay_cells_02") == 1 and ms.tier_required_to_unlock("extremis_cryo_core_04") == 3, "tier da completare")
	_check(not ms.accept_mission("supply_relay_cells_02")["ok"] and not ms.accept_mission("inesistente")["ok"], "contratti bloccati/sconosciuti rifiutati")
	_check(str(ms.accept_mission("supply_relay_cells_02").get("reason", "")) == "locked_or_busy", "motivo del rifiuto")
	# Accettato altrove: ritiro all'attracco sull'origine.
	var acc := ms.accept_mission("smuggle_medicines_01", "shadow_cove")
	_check(bool(acc["ok"]) and int(acc["stage"]) == MissionSystemScript.Stage.PICKUP and str(acc["target_station_id"]) == "windward_rest", "accettato altrove: PICKUP verso l'origine")
	_check(not ms.can_accept_mission("courier_charts_01"), "un solo contratto alla volta")
	_check(str(ms.on_station_docked("fairwind_exchange")["event"]) == "none", "attracco su habitat estraneo: nessun evento")
	_check(str(ms.on_station_docked("shadow_cove")["event"]) == "none", "consegna prima del ritiro: nessun evento")
	var pick := ms.on_station_docked("windward_rest")
	_check(str(pick["event"]) == "pickup" and int(ms.active_stage) == MissionSystemScript.Stage.DELIVERY and str(pick["target_station_id"]) == "shadow_cove", "ritiro all'origine -> DELIVERY")
	_check(ms.get_objective_station_id() == "shadow_cove", "obiettivo = destinazione")
	var done := ms.on_station_docked("shadow_cove")
	_check(str(done["event"]) == "completed" and int(done["reward"]) == 300 and ms.credits == 300 and int(done["credits"]) == 300, "consegna: +300 CR")
	_check(ms.active_mission_id.is_empty() and int(ms.active_stage) == MissionSystemScript.Stage.NONE and ms.is_mission_completed("smuggle_medicines_01"), "contratto chiuso e completato")
	_check(ms.max_unlocked_tier() == 2 and ms.can_accept_mission("supply_relay_cells_02"), "completato il tier 1 -> tier 2 sbloccato")
	_check(not ms.can_accept_mission("smuggle_medicines_01"), "contratto completato non riaccettabile")
	_check(str(ms.on_station_docked("shadow_cove")["event"]) == "none", "nessun doppio pagamento")
	# Un tier 1 completato dopo non anticipa il tier 3.
	ms.accept_mission("courier_charts_01", "windward_rest")
	ms.on_station_docked("fairwind_exchange")
	_check(ms.credits == 480 and ms.max_unlocked_tier() == 2, "altro tier 1: tier massimo resta 2 (%d CR)" % ms.credits)
	ms.accept_mission("supply_relay_cells_02", "fairwind_exchange")
	ms.on_station_docked("highgale")
	_check(ms.max_unlocked_tier() == 3 and ms.credits == 930, "tier 2 completato -> tier 3")
	ms.accept_mission("smuggle_live_cultures_03", "shadow_cove")
	ms.on_station_docked("sextant_observatory")
	_check(ms.max_unlocked_tier() == 4 and ms.credits == 1730, "tier 3 completato -> tier 4")
	ms.accept_mission("extremis_cryo_core_04", "fairwind_exchange")
	ms.on_station_docked("albatross_catamaran")
	_check(ms.max_unlocked_tier() == 4 and ms.credits == 3030, "tier massimo 4 (%d CR)" % ms.credits)
	# Morte: contratto annullato, non completato, riaccettabile.
	var d := _mission_sys()
	_check(str(d.on_player_died()["event"]) == "none", "morte senza contratto: nessun evento")
	d.accept_mission("smuggle_medicines_01", "windward_rest")
	var dead := d.on_player_died()
	_check(str(dead["event"]) == "failed" and str(dead["mission_id"]) == "smuggle_medicines_01", "morte: contratto fallito")
	_check(d.active_mission_id.is_empty() and not d.is_mission_completed("smuggle_medicines_01") and d.credits == 0, "nessun completamento ne' crediti")
	_check(d.can_accept_mission("smuggle_medicines_01"), "riaccettabile dopo la morte")
	# Abbandono.
	d.accept_mission("courier_charts_01")
	d.abandon_mission()
	_check(d.active_mission_id.is_empty() and d.can_accept_mission("courier_charts_01"), "abbandono: contratto libero")
	d.credits = 99
	d.reset_progress()
	_check(d.credits == 0 and d.completed_mission_ids.is_empty(), "reset_progress")


func _test_market_upgrades() -> void:
	var ms := _mission_sys()
	_check(ms.upgrades_for_market("legal").size() == 6 and ms.upgrades_for_market("illegal").size() == 3 and ms.upgrades_for_market("").is_empty(), "6 legali, 3 illegali, nessuno senza mercato")
	_check(not ms.can_buy_upgrade("engine_overdrive_mk1", "legal"), "senza crediti non si compra")
	_check(str(ms.buy_upgrade("engine_overdrive_mk1", "legal")["reason"]) == "insufficient_credits", "motivo: crediti insufficienti")
	ms.credits = 300
	_check(str(ms.buy_upgrade("weapon_arc_lance", "legal")["reason"]) == "wrong_market" and ms.credits == 300, "illegale non comprabile al mercato legale")
	_check(str(ms.buy_upgrade("engine_overdrive_mk1", "illegal")["reason"]) == "wrong_market", "legale non comprabile al mercato illegale")
	_check(str(ms.buy_upgrade("engine_overdrive_mk1", "")["reason"]) == "wrong_market", "nessun acquisto senza mercato")
	_check(str(ms.buy_upgrade("nope", "legal")["reason"]) == "unknown_upgrade", "upgrade sconosciuto")
	var base := ms.compute_modifiers()
	_check(is_equal_approx(float(base["thrust_mult"]), 1.0) and not bool(base["weapon_installed"]) and not bool(base["defense_installed"]), "baseline senza upgrade")
	var res := ms.buy_upgrade("engine_overdrive_mk1", "legal")
	_check(bool(res["ok"]) and ms.credits == 50 and int(res["credits"]) == 50 and ms.has_upgrade("engine_overdrive_mk1"), "acquisto: 300 - 250 = 50 CR")
	_check(is_equal_approx(float((res["modifiers"] as Dictionary)["thrust_mult"]), 1.2), "modificatore thrust_mult = 1.20")
	_check(str(ms.buy_upgrade("engine_overdrive_mk1", "legal")["reason"]) == "already_installed", "niente doppio acquisto")
	# Cumulo: legale 1.20 * illegale 1.15 = 1.38, usura acida 1.10.
	ms.credits = 5000
	ms.buy_upgrade("illegal_governor_cut", "illegal")
	ms.buy_upgrade("suit_ceramic_weave", "legal")
	ms.buy_upgrade("oxygen_rebreather_mk2", "legal")
	ms.buy_upgrade("wing_carbon_spars", "legal")
	ms.buy_upgrade("comms_maser_dish", "legal")
	ms.buy_upgrade("floater_symbiont_rig", "legal")
	ms.buy_upgrade("weapon_arc_lance", "illegal")
	ms.buy_upgrade("defense_acid_chaff", "illegal")
	var m := ms.compute_modifiers()
	_check(is_equal_approx(float(m["thrust_mult"]), 1.2 * 1.15), "thrust cumulato 1.2 * 1.15")
	_check(is_equal_approx(float(m["acid_wear_mult"]), 0.75 * 1.1), "usura acida 0.75 * 1.10")
	_check(is_equal_approx(float(m["o2_drain_mult"]), 0.8) and is_equal_approx(float(m["wing_damage_mult"]), 0.7), "ossigeno 0.8, ali 0.7")
	_check(is_equal_approx(float(m["radar_range_mult"]), 1.35) and is_equal_approx(float(m["floater_refuel_mult"]), 1.5), "radar 1.35, floater 1.5")
	_check(bool(m["weapon_installed"]) and bool(m["defense_installed"]), "arma e difesa installate")
	_check(ms.credits == 5000 - 580 - 300 - 280 - 340 - 260 - 380 - 520 - 440, "crediti residui coerenti (%d)" % ms.credits)


func _test_engine_overdrive_physics() -> void:
	var atmo := _model().sample(55.0)
	var basis := Basis.looking_at(Vector3.FORWARD)
	var base_fp := FlightPhysicsScript.new()
	base_fp.turbulence_enabled = false
	var boost_fp := FlightPhysicsScript.new()
	boost_fp.turbulence_enabled = false
	_check(is_equal_approx(base_fp.thrust_power_multiplier, 1.0), "default thrust_power_multiplier = 1.0")
	var v0 := Vector3(0.0, 0.0, -30.0)
	var r0 := base_fp.compute_step(v0, basis, atmo, 1.0, false, 0.05)
	var r_default := boost_fp.compute_step(v0, basis, atmo, 1.0, false, 0.05)
	_check(float(r0["thrust_force"]) == float(r_default["thrust_force"]) and r0["velocity"] == r_default["velocity"], "moltiplicatore 1.0: risultato identico")
	boost_fp.thrust_power_multiplier = 1.2
	var r1 := boost_fp.compute_step(v0, basis, atmo, 1.0, false, 0.05)
	_approx(float(r1["thrust_force"]) / float(r0["thrust_force"]), 1.2, 0.000001, "thrust_force esattamente +20%")
	# L'accelerazione in avanti cresce esattamente di 0.2 * spinta.
	var h := 0.05
	var dv0 := ((r0["velocity"] as Vector3) - v0).dot(Vector3.FORWARD)
	var dv1 := ((r1["velocity"] as Vector3) - v0).dot(Vector3.FORWARD)
	_approx(dv1 - dv0, 0.2 * float(r0["thrust_force"]) * h, 0.00001, "accelerazione lungo fwd +0.2 * spinta")
	# Acceleratore a zero: nessuna spinta anche col moltiplicatore.
	_check(float(boost_fp.compute_step(v0, basis, atmo, 0.0, false, 0.05)["thrust_force"]) == 0.0, "gas a zero: spinta 0")
	boost_fp.thrust_power_multiplier = NAN
	_approx(float(boost_fp.compute_step(v0, basis, atmo, 1.0, false, 0.05)["thrust_force"]), float(r0["thrust_force"]), 0.000001, "NaN -> baseline")
	boost_fp.thrust_power_multiplier = INF
	_approx(float(boost_fp.compute_step(v0, basis, atmo, 1.0, false, 0.05)["thrust_force"]), float(r0["thrust_force"]), 0.000001, "inf -> baseline")
	boost_fp.thrust_power_multiplier = -3.0
	_check(float(boost_fp.compute_step(v0, basis, atmo, 1.0, false, 0.05)["thrust_force"]) == 0.0, "negativo -> 0, mai spinta inversa")


func _test_upgrade_suit_radar() -> void:
	var atmo := {"temp_c": 20.0, "acid_intensity": 1.0}
	var a := SuitSystemsScript.new()
	var b := SuitSystemsScript.new()
	b.acid_wear_mult = 0.5
	b.o2_drain_mult = 0.5
	for i in range(10):
		a.step(1.0, atmo, 0.0, false, false)
		b.step(1.0, atmo, 0.0, false, false)
	_approx(b.acid_wear, a.acid_wear * 0.5, 0.0001, "acid_wear_mult 0.5: usura dimezzata")
	_approx(100.0 - b.oxygen, (100.0 - a.oxygen) * 0.5, 0.0001, "o2_drain_mult 0.5: consumo dimezzato")
	var hit_a := SuitSystemsScript.new()
	var hit_b := SuitSystemsScript.new()
	hit_b.wing_damage_mult = 0.5
	hit_a.apply_impact(20.0)
	hit_b.apply_impact(20.0)
	_approx(100.0 - hit_b.wing_integrity, (100.0 - hit_a.wing_integrity) * 0.5, 0.0001, "wing_damage_mult 0.5: danno alle ali dimezzato")
	hit_b.reset()
	_check(is_equal_approx(hit_b.wing_damage_mult, 0.5) and is_equal_approx(b.acid_wear_mult, 0.5), "i moltiplicatori sopravvivono a reset()")
	var c := SuitSystemsScript.new()
	c.acid_wear_mult = NAN
	c.o2_drain_mult = -2.0
	c.step(1.0, atmo, 0.0, false, false)
	_check(is_equal_approx(c.acid_wear, SuitSystemsScript.ACID_WEAR_RATE) and is_equal_approx(c.oxygen, 100.0), "NaN -> 1.0, negativo -> 0")
	# Radar: portata 4200 * moltiplicatore.
	var radar := RadarMinimapScript.new()
	_check(is_equal_approx(radar.effective_range_m(), 4200.0), "radar: portata base 4200 m")
	radar.range_multiplier = 1.35
	_approx(radar.effective_range_m(), 5670.0, 0.001, "radar: portata 4200 * 1.35")
	radar.range_multiplier = 0.0
	_check(is_equal_approx(radar.effective_range_m(), 4200.0), "moltiplicatore non valido -> baseline")
	radar.range_multiplier = 1.0
	var st := Node3D.new()
	st.position = Vector3(0.0, 0.0, -5400.0)
	radar.update_radar(Vector3.ZERO, 0.0, [st])
	_check(bool((radar.last_blips[0] as Dictionary)["clamped"]), "5400 m: fuori portata a 1.0")
	radar.range_multiplier = 1.35
	radar.update_radar(Vector3.ZERO, 0.0, [st])
	_check(not bool((radar.last_blips[0] as Dictionary)["clamped"]), "5400 m: dentro portata a 1.35")
	st.free()
	radar.free()


func _habitat_by_id(habitat_id: String) -> Node3D:
	for st: Node3D in _scene.get_node("Habitats").get_children():
		if str(st.get("habitat_id")) == habitat_id:
			return st
	return null


func _test_market_habitats_scene() -> void:
	var legal := _habitat_by_id("fairwind_exchange")
	var illegal := _habitat_by_id("shadow_cove")
	_check(legal != null and illegal != null, "habitat mercato in scena")
	if legal == null or illegal == null:
		return
	_check(str(legal.get("market_type")) == "legal" and str(legal.get("style")) == "charter_market", "Fairwind Exchange: mercato legale")
	_check(str(illegal.get("market_type")) == "illegal" and str(illegal.get("style")) == "black_market_den", "Shadow Cove: mercato illegale")
	for st: Node3D in [legal, illegal]:
		_check(int(st.get("baked_part_count")) >= 60 and int(st.get("baked_metallic_part_count")) >= 20, "%s: ricchezza pre-bake (%d, %d)" % [st.name, int(st.get("baked_part_count")), int(st.get("baked_metallic_part_count"))])
		_check(st.find_children("*", "MeshInstance3D", true, false).size() <= 25, "%s: <= 25 MeshInstance3D" % st.name)
		_check((st.get("_spinners") as Array).size() >= 2, "%s: >= 2 elementi rotanti" % st.name)
		var hull := st.get_node("HullBody") as StaticBody3D
		_check(_pad_clearance_hits(st, hull) == 0 and _all_unscaled(st), "%s: scafo fuori dall'approccio al pad, forme non scalate" % st.name)
		for box in _local_shape_aabbs(st, hull):
			var above := box.position.y >= HabitatStation.PAD_CLEAR_Y_MAX
			var x_clear := box.end.x < -HabitatStation.PAD_CLEAR_RADIUS or box.position.x > HabitatStation.PAD_CLEAR_RADIUS
			var z_clear := box.end.z < -HabitatStation.PAD_CLEAR_RADIUS or box.position.z > HabitatStation.PAD_CLEAR_RADIUS
			_check(above or x_clear or z_clear, "%s: collider fuori da PAD_CLEAR_RADIUS (%s)" % [st.name, box])
	_check((legal.get("beacon_color") as Color).is_equal_approx(Color(1.0, 0.86, 0.32)), "faro dorato del mercato legale")
	_check((illegal.get("beacon_color") as Color).is_equal_approx(Color(1.0, 0.36, 0.28)), "faro rosso del mercato illegale")
	_check(legal.get_node("HullBody").get_child_count() == 3 and illegal.get_node("HullBody").get_child_count() == 5, "forme di collisione: blocco serbatoi + 2 e + 4")
	for st: Node3D in _scene.get_node("Habitats").get_children():
		if st != legal and st != illegal:
			_check(str(st.get("market_type")) == "", "%s: nessun mercato" % st.name)


func _test_upgrade_card_helpers() -> void:
	var C := UpgradeCardScript
	_check(C.card_state(false, 250, 250) == C.STATE_BUY, "crediti esatti = buy")
	_check(C.card_state(false, 249, 250) == C.STATE_POOR, "un credito in meno = poor")
	_check(C.card_state(true, 0, 250) == C.STATE_INSTALLED, "installato vince sui crediti")
	_check(C.button_text(C.STATE_POOR, 230, 250) == "NEED 20 CR", "NEED 20 CR")
	_check(C.button_text(C.STATE_BUY, 300, 250) == "BUY" and C.button_text(C.STATE_INSTALLED, 0, 250) == "INSTALLED", "testi bottone")
	var l: Array = C.effect_lines({"thrust_mult": 1.2})
	_check(l.size() == 1 and l[0]["text"] == "+20% thrust" and not l[0]["harmful"], "+20% thrust")
	l = C.effect_lines({"thrust_mult": 1.15, "acid_wear_mult": 1.1})
	_check(l.size() == 2 and l[0]["text"] == "+10% acid wear" and l[0]["harmful"] and l[1]["text"] == "+15% thrust" and not l[1]["harmful"], "governor: usura acida in rosso")
	_check(C.effect_lines({"acid_wear_mult": 0.75})[0]["text"] == "-25% acid wear", "-25% acid wear")
	_check(C.effect_lines({"weapon_installed": true})[0]["text"] == "Weapon installed", "arma")
	_check(C.effect_lines({}).is_empty() and C.effect_lines({"mystery": 2.0}).is_empty(), "effetti vuoti/sconosciuti")
	var card: UpgradeCard = C.new()
	card.setup({"id": "x_test", "category": "nonsense", "name": "Test", "cost": 10, "market": "legal", "effects": {}}, C.STATE_POOR, 0, false)
	_check(card.name == "Upgrade_x_test" and card.find_child("Buy_x_test", true, false) != null and card.find_child("Icon", true, false) != null, "nodi della scheda")
	_check((card.find_child("Buy_x_test", true, false) as Button).disabled, "poor: bottone disattivato")
	card.start_flash()
	_check(card.is_processing() and card.is_flashing(), "il lampeggio accende _process")
	card.free()


func _nav_stub(src: GDScript, nm: String, pos: Vector3, props: Dictionary) -> Node3D:
	var n := Node3D.new()
	n.set_script(src)
	n.name = nm
	n.position = pos
	for k: String in props:
		n.set(k, props[k])
	return n


func _test_nav_terminal_helpers() -> void:
	var N := NavTerminalScript
	_check(N.format_distance(820.4) == "820 m" and N.format_distance(1400.0) == "1.4 km" and N.format_distance(999.4) == "999 m", "format_distance")
	var hab_src := GDScript.new()
	hab_src.source_code = "extends Node3D\nvar habitat_id: String = \"\"\nvar display_name: String = \"\"\nvar alt_km: float = 50.0\nvar market_type: String = \"\"\n"
	hab_src.reload()
	var fauna_src := GDScript.new()
	fauna_src.source_code = "extends Node3D\nvar organism_kind: String = \"\"\nvar display_name: String = \"\"\nvar alt_km: float = 50.0\n"
	fauna_src.reload()
	var near := _nav_stub(hab_src, "Near", Vector3(100, 0, 0), {"habitat_id": "near_id", "display_name": "Near", "market_type": "legal"})
	var far := _nav_stub(hab_src, "Far", Vector3(0, 0, 3000), {"habitat_id": "far_id", "display_name": "Far", "alt_km": 55.0, "market_type": "illegal"})
	var plain := _nav_stub(hab_src, "Plain", Vector3(-500, 0, 0), {"habitat_id": "plain_id", "display_name": "Plain"})
	var herd := _nav_stub(fauna_src, "Herd", Vector3(0, 0, 200), {"organism_kind": "harvester", "display_name": "Herd"})
	var gone := _nav_stub(hab_src, "Gone", Vector3.ZERO, {"habitat_id": "gone_id"})
	gone.free()
	var targets: Array = [near, far, herd, plain, gone, null]
	var rows: Array = N.build_rows(targets, Vector3.ZERO, 50.0, "far_id", false)
	_check(rows.size() == 3, "3 habitat (nodi liberati e null saltati)")
	if rows.size() == 3:
		_check(rows[0]["node"] == far and rows[1]["node"] == near and rows[2]["node"] == plain, "obiettivo in cima, poi per distanza")
		_check(bool(rows[0]["objective"]) and not bool(rows[1]["objective"]), "solo l'obiettivo ha la stella")
		_check(rows[0]["detail"] == "Black Market" and rows[1]["detail"] == "Legal Market" and rows[2]["detail"] == "", "mercati")
		_check(rows[0]["glyph"] == "^" and rows[1]["glyph"] == "=", "frecce di quota")
		_check(is_equal_approx(float(rows[1]["distance_m"]), 100.0) and rows[1]["name"] == "Near", "distanza e nome")
	rows = N.build_rows(targets, Vector3.ZERO, 50.0, "", false)
	_check(rows.size() == 3 and rows[0]["node"] == near and rows[1]["node"] == plain and rows[2]["node"] == far, "senza contratto: solo per distanza")
	var any_obj := false
	for r: Dictionary in rows:
		any_obj = any_obj or bool(r["objective"])
	_check(not any_obj, "senza contratto: nessuna stella")
	rows = N.build_rows(targets, Vector3.ZERO, 50.0, "missing_id", false)
	_check(rows.size() == 3 and rows[0]["node"] == near, "obiettivo assente: nessun crash")
	rows = N.build_rows(targets, Vector3.ZERO, 50.0, "far_id", true)
	_check(rows.size() == 1 and rows[0]["node"] == herd and rows[0]["detail"] == "Harvester herd", "fauna: branco di harvester")
	_check(N.tab_from_key(KEY_KP_2, 0) == N.TAB_FAUNA and N.tab_from_key(0, KEY_1) == N.TAB_HABITATS and N.tab_from_key(KEY_3, 0) == "", "tab_from_key")
	for n: Node3D in [near, far, plain, herd]:
		n.free()


func _test_suit_engine_hit() -> void:
	var S := SuitSystemsScript
	var suit := S.new()
	var calm := _model().sample(54.0)
	_check(is_equal_approx(suit.engine_integrity, 100.0) and suit.can_use_thrust() and is_equal_approx(suit.engine_health_ratio(), 1.0), "motore integro")
	var res: Dictionary = suit.apply_lightning_hit(0.0)
	_approx(float(res["wing_damage"]), 20.0, 0.001, "colpo: ali -20")
	_check(is_equal_approx(suit.engine_integrity, 85.0) and is_equal_approx(float(res["engine_damage"]), 15.0), "colpo: motore 85")
	_check(is_equal_approx(suit.engine_flameout_s, 4.0) and not suit.can_use_thrust(), "colpo: spegnimento di 4 s")
	_check(suit.status == S.Status.ALIVE, "il fulmine non uccide")
	suit.step(4.1, calm, 0.0, false, false)
	_check(suit.can_use_thrust() and suit.engine_flameout_s <= 0.0, "dopo 4 s il motore riparte")
	for i in 6:
		suit.apply_lightning_hit(0.0)
	_check(is_equal_approx(suit.engine_integrity, 0.0) and suit.is_engine_dead(), "7 colpi: motore morto, nessun limite inferiore")
	suit.step(4.1, calm, 0.0, false, false)
	_check(not suit.can_use_thrust() and suit.energy > 0.0, "motore morto: niente spinta anche con energia")
	_check(suit.status == S.Status.ALIVE and suit.can_deploy_balloon(), "vivo e col pallone disponibile")
	var docked_flameout := S.new()
	docked_flameout.apply_lightning_hit(0.0)
	docked_flameout.step(4.1, calm, 0.0, false, true)
	_check(docked_flameout.engine_flameout_s <= 0.0, "lo spegnimento scade anche da attraccati")
	suit.refuel(1.0)
	_approx(suit.engine_integrity, S.WING_REPAIR_RATE, 0.001, "riparazione del motore all'habitat")
	var before: float = suit.engine_integrity
	suit.refuel(1.0, 1.0, {"wing_repair": 0.0})
	_check(is_equal_approx(suit.engine_integrity, before), "nessuna riparazione dove non si riparano le ali")
	var spars := S.new()
	spars.wing_damage_mult = 0.7
	_approx(float(spars.apply_lightning_hit(1.0)["wing_damage"]), 21.0, 0.001, "Carbon Wing Spars riducono il danno alle ali")
	suit.reset()
	_check(is_equal_approx(suit.engine_integrity, 100.0) and suit.engine_flameout_s == 0.0, "reset ripristina il motore")
	var dead := S.new()
	dead.status = S.Status.HYPOXIA
	var none: Dictionary = dead.apply_lightning_hit(1.0)
	_check(float(none["engine_damage"]) == 0.0 and is_equal_approx(dead.engine_integrity, 100.0), "da morti nessun danno")


## Attraversamenti rettilinei di una cella a 35 m/s: frazione di passaggi con almeno un colpo.
## Ritorna {"core", "edge", "deflected"}.
func _storm_crossings(cell_id: String, chaff: bool) -> Dictionary:
	var core_hits := 0
	var core_n := 0
	var edge_hits := 0
	var edge_n := 0
	var deflected := 0
	for seed_i in 12:
		for i in 60:
			var o := float(i) / 60.0
			var is_core := o < 0.35
			var is_edge := o >= 0.65 and o <= 0.95
			if not is_core and not is_edge:
				continue
			var w := _weather()
			var cell := _cell(w, cell_id)
			var center: Vector2 = cell["pos_xz"]
			var radius := float(cell["radius_m"])
			var alt := float(cell["alt_km"])
			w._strike_count = seed_i * 17 + i * 3
			w._lightning_accum = fposmod(float(i) * 0.37 + float(seed_i) * 0.29, 1.0)
			var x := center.x - 1.3 * radius
			var hit := false
			while x < center.x + 1.3 * radius:
				var pos := Vector3(x, (alt - 40.0) * AtmosphereModelScript.WORLD_Y_PER_KM, center.y + o * radius)
				var res: Dictionary = w.step_lightning(0.1, pos, alt, true, chaff)
				if bool(res.get("hit", false)):
					hit = true
				if bool(res.get("deflected", false)):
					deflected += 1
				x += 3.5
			if is_core:
				core_n += 1
				core_hits += 1 if hit else 0
			else:
				edge_n += 1
				edge_hits += 1 if hit else 0
	return {"core": float(core_hits) / float(maxi(core_n, 1)), "edge": float(edge_hits) / float(maxi(edge_n, 1)), "deflected": deflected}


func _test_lightning_hit_chance() -> void:
	var w := _weather()
	var cell := _cell(w, "kraken_maelstrom")
	var center: Vector2 = cell["pos_xz"]
	var alt := float(cell["alt_km"])
	var core_pos := Vector3(center.x, (alt - 40.0) * AtmosphereModelScript.WORLD_Y_PER_KM, center.y)
	_approx(w.storm_depth_at(core_pos, alt), 1.0, 0.001, "profondita' 1 al centro della tempesta")
	_check(w.storm_depth_at(Vector3(center.x + 2000.0, 0.0, center.y), alt) == 0.0, "profondita' 0 fuori")
	var up := _cell(w, "thermal_north")
	var up_c: Vector2 = up["pos_xz"]
	_check(w.storm_depth_at(Vector3(up_c.x, 0.0, up_c.y), float(up["alt_km"])) == 0.0, "le correnti ascendenti non sono tempeste")
	var hits := 0
	for k in 6000:
		var r: Dictionary = w.step_lightning(0.1, core_pos, alt)
		hits += 1 if bool(r.get("hit", false)) else 0
	_check(hits == 0, "non esposto (attraccato/morto): mai colpito")
	var w2 := _weather()
	var got_hit := {}
	for k in 6000:
		var r: Dictionary = w2.step_lightning(0.1, core_pos, alt, true, false)
		if bool(r.get("hit", false)):
			got_hit = r
			break
	_check(not got_hit.is_empty(), "esposto al centro: prima o poi colpito")
	if not got_hit.is_empty():
		_check(float(got_hit["distance_m"]) == 0.0 and (got_hit["strike_end"] as Vector3) == core_pos and bool(got_hit["is_near"]), "il fulmine termina sul pilota")
		_check(float(got_hit["hit_severity"]) >= 0.0 and float(got_hit["hit_severity"]) < 1.0, "severita' in [0,1)")
	var plain := _storm_crossings("kraken_maelstrom", false)
	print("    crossings: core %.2f edge %.2f" % [plain["core"], plain["edge"]])
	_check(float(plain["core"]) >= 0.25 and float(plain["core"]) <= 0.42, "nel cuore ~1 attraversamento su 3 (%.2f)" % plain["core"])
	_check(float(plain["edge"]) >= 0.06 and float(plain["edge"]) <= 0.2, "sul bordo raro (%.2f)" % plain["edge"])
	var chaff := _storm_crossings("kraken_maelstrom", true)
	print("    crossings chaff: core %.2f deflected %d" % [chaff["core"], chaff["deflected"]])
	_check(float(chaff["core"]) <= 0.18, "col chaff molto meno (%.2f)" % chaff["core"])
	_check(int(chaff["deflected"]) > 0, "il chaff devia almeno un fulmine")


func _terminal_labels(node: Node, out: PackedStringArray) -> void:
	if node is Label:
		out.append((node as Label).text)
	elif node is Button:
		out.append((node as Button).text)
	for c in node.get_children():
		_terminal_labels(c, out)


func _terminal_text(terminal: Control) -> String:
	var lines := PackedStringArray()
	_terminal_labels(terminal, lines)
	return "\n".join(lines)


func _press_action(hud: Node, action: String) -> void:
	var ev := InputEventAction.new()
	ev.action = action
	ev.pressed = true
	hud.call("_unhandled_input", ev)


## Riporta pilota, crediti e upgrade a uno stato neutro (la scena e' condivisa con gli altri test).
func _reset_mission_state(player: Node, missions: MissionSystemScript) -> void:
	missions.reset_progress()
	player.call("apply_upgrade_modifiers", missions.compute_modifiers())


func _test_station_terminal_scene() -> void:
	var hud := _scene.get_node("HUD")
	var player := _scene.get_node("Player")
	var missions: MissionSystemScript = _scene.get("missions")
	var terminal: Control = hud.get("station_terminal")
	_check(terminal != null and terminal is StationTerminalScript and not terminal.visible, "StationTerminal chiuso all'avvio")
	_check(InputMap.has_action("toggle_terminal"), "azione toggle_terminal presente")
	var events := InputMap.action_get_events("toggle_terminal")
	_check(not events.is_empty() and (events[0] as InputEventKey).physical_keycode == KEY_M, "toggle_terminal su [M]")
	var ipanel: Control = hud.get("instrument_panel")
	_check(hud.get_node("HudRoot").find_child("MissionLabel", false, false) == null, "niente piu' riga missione in alto a sinistra")
	_check(ipanel.get_node_or_null("MissionCredits") is Label and ipanel.get_node_or_null("MissionBody") is Label, "contratto e crediti nel pannello strumenti")
	var hint: Label = hud.get("_hint_label")
	_check(hint.text == "[H] help" and ControlsHelpScript.controls_text().contains("Station terminal"), "aiuto [H] con M terminal")
	var root := hud.get_node("HudRoot")
	_check(root.get_child(root.get_child_count() - 1) == hud.get("pause_menu") and root.get_child(root.get_child_count() - 3) == terminal, "terminale sotto [T] e il menu pausa")
	_reset_mission_state(player, missions)
	var windward := _habitat_by_id("windward_rest")
	var fairwind := _habitat_by_id("fairwind_exchange")
	var port := _habitat_by_id("shadow_cove")
	# In volo non si apre.
	if int(player.get("state")) == 2:
		player.call("respawn")
	if int(player.get("state")) == 0:
		player.call("launch")
	_press_action(hud, "toggle_terminal")
	_check(not terminal.visible, "in volo [M] non apre il terminale")
	# Attraccato a un habitat senza mercato: indicazioni verso i due mercati.
	player.call("dock_at", windward, true)
	player.call("_emit_telemetry")
	var alarm: Label = hud.get("_alarm_label")
	_check(alarm.text.contains("[M] terminal  ·  [T] nav") and alarm.text.begins_with("DOCKED - "), "allarme: riga [M] terminal · [T] nav dopo la riga DOCKED")
	_press_action(hud, "toggle_terminal")
	_check(terminal.visible and terminal.is_open(), "[M] apre il terminale da attraccati")
	var text := _terminal_text(terminal)
	_check(text.contains("CREDITS: 0 CR") and text.contains("Windward Rest"), "intestazione: habitat e crediti")
	_check(text.contains("Fairwind Exchange (54.6 km, Legal Market)") and text.contains("Shadow Cove (46.4 km, Deep Black Market)"), "senza mercato: indicazioni verso i due mercati")
	terminal.select_tab(StationTerminalScript.TAB_MARKET)
	var empty_grid := terminal.find_child("MarketGrid", true, false) as GridContainer
	_check(terminal.find_child("NoMarketLabel", true, false) != null and empty_grid != null and empty_grid.get_child_count() == 0, "senza mercato: tab MARKET senza schede")
	terminal.select_tab(StationTerminalScript.TAB_CONTRACTS)
	_check(terminal.mission_state("smuggle_medicines_01") == "Accept" and terminal.mission_state("supply_relay_cells_02") == "Locked - Complete Tier 1"
		and terminal.mission_state("extremis_cryo_core_04") == "Locked - Complete Tier 3", "stati dei contratti")
	var tier_idx: Array = []
	for m: Dictionary in missions.missions_sorted():
		tier_idx.append(int(m["tier"]))
	var sorted_tiers := tier_idx.duplicate()
	sorted_tiers.sort()
	_check(tier_idx == sorted_tiers, "contratti ordinati per tier")
	_check(not (terminal.find_child("AbandonButton", true, false) as Button).visible, "[Abandon] nascosto senza contratto")
	_press_action(hud, "toggle_terminal")
	_check(not terminal.visible, "[M] richiude il terminale")
	# ESC chiude il terminale prima della pausa.
	_press_action(hud, "toggle_terminal")
	_press_action(hud, "pause")
	_check(not terminal.visible and not get_paused(), "ESC chiude il terminale senza aprire la pausa")
	# Mercato legale: 6 upgrade con prezzo e bottone.
	player.call("dock_at", fairwind, true)
	_press_action(hud, "toggle_terminal")
	text = _terminal_text(terminal)
	_check(text.contains("LEGAL MARKET") and text.contains("Turbine Overdrive Mk.I (+20% Thrust)") and text.contains("250 CR"), "mercato legale con l'upgrade motore")
	var legal_rows := 0
	for u: Dictionary in missions.upgrades:
		var present := terminal.find_child("Buy_%s" % u["id"], true, false) != null
		if str(u["market"]) == "legal":
			legal_rows += 1
			_check(present, "%s in vendita al mercato legale" % u["id"])
		else:
			_check(not present, "%s assente dal mercato legale" % u["id"])
	_check(legal_rows == 6, "6 upgrade legali")
	var buy_btn := terminal.find_child("Buy_engine_overdrive_mk1", true, false) as Button
	_check(buy_btn.disabled and buy_btn.text == "NEED 250 CR", "senza crediti: NEED 250 CR")
	var card := terminal.find_child("Upgrade_engine_overdrive_mk1", true, false) as UpgradeCard
	_check(card != null and card.state == UpgradeCardScript.STATE_POOR, "scheda motore in stato poor")
	_check(card.is_inside_tree() and not card.is_processing(), "scheda nell'albero ferma senza lampeggio")
	var grid := terminal.find_child("MarketGrid", true, false) as GridContainer
	_check(grid != null and grid.columns == 3 and grid.get_child_count() == 6, "griglia a 3 colonne con 6 schede")
	terminal.select_tab(StationTerminalScript.TAB_MARKET)
	_check((terminal.find_child("MarketPage", true, false) as Control).visible and not (terminal.find_child("ContractsPage", true, false) as Control).visible, "tab MARKET visibile")
	var key := InputEventKey.new()
	key.physical_keycode = KEY_1
	key.pressed = true
	# Da attraccati la manetta ignora i tasti (player_controller._unhandled_input esce se non FLYING).
	terminal._unhandled_input(key)
	_check(terminal.current_tab == StationTerminalScript.TAB_CONTRACTS, "[1] torna ai contratti")
	_check(not (terminal.find_child("MarketTitle", true, false) as Label).visible, "titolo del mercato nascosto nella tab CONTRACTS")
	key.physical_keycode = KEY_2
	terminal._unhandled_input(key)
	_check(terminal.current_tab == StationTerminalScript.TAB_MARKET, "[2] apre il mercato")
	var kp := InputEventKey.new()
	kp.keycode = KEY_KP_1
	kp.pressed = true
	terminal._unhandled_input(kp)
	_check(terminal.current_tab == StationTerminalScript.TAB_CONTRACTS, "tastierino [1] torna ai contratti")
	kp.keycode = KEY_KP_2
	terminal._unhandled_input(kp)
	_check(terminal.current_tab == StationTerminalScript.TAB_MARKET, "tastierino [2] apre il mercato")
	_check(StationTerminalScript.tab_from_key(0, KEY_2) == StationTerminalScript.TAB_MARKET and StationTerminalScript.tab_from_key(KEY_1, 0) == StationTerminalScript.TAB_CONTRACTS
		and StationTerminalScript.tab_from_key(KEY_3, KEY_3) == "" and StationTerminalScript.tab_from_key(KEY_KP_3, 0) == "", "tab_from_key: 1/2 riga e tastierino, altri tasti ignorati")
	terminal.close_terminal()
	key.physical_keycode = KEY_1
	terminal._unhandled_input(key)
	_check(terminal.current_tab == StationTerminalScript.TAB_MARKET, "a terminale chiuso [1] non cambia tab")
	_press_action(hud, "toggle_terminal")
	_check(terminal.current_tab == StationTerminalScript.TAB_MARKET and (terminal.find_child("MarketPage", true, false) as Control).visible, "il terminale ricorda l'ultima tab")
	# Mercato illegale.
	player.call("dock_at", port, true)
	terminal.close_terminal()
	_press_action(hud, "toggle_terminal")
	text = _terminal_text(terminal)
	_check(text.contains("DEEP BLACK MARKET") and text.contains("Concealed Electrostatic Lance"), "mercato illegale con arma")
	var illegal_rows := 0
	for u: Dictionary in missions.upgrades:
		if terminal.find_child("Buy_%s" % u["id"], true, false) != null:
			illegal_rows += 1
			_check(str(u["market"]) == "illegal", "%s e' illegale" % u["id"])
	_check(illegal_rows == 3, "3 upgrade illegali")
	# Decollo: il terminale si chiude da solo.
	player.call("launch")
	player.call("_emit_telemetry")
	_check(not terminal.visible, "al decollo il terminale si chiude")
	# Mai su un organismo.
	var floater: Node3D = null
	for org: Node3D in _scene.get_node("Ecosystem").get_children():
		if str(org.get("organism_kind")) == "wild_floater":
			floater = org
			break
	player.call("dock_at", floater, true)
	_press_action(hud, "toggle_terminal")
	_check(not terminal.visible, "sui floater il terminale non si apre")
	player.call("launch")
	terminal.select_tab(StationTerminalScript.TAB_CONTRACTS)
	_reset_mission_state(player, missions)


func _test_nav_terminal_scene() -> void:
	var hud := _scene.get_node("HUD")
	var player := _scene.get_node("Player")
	var missions: MissionSystemScript = _scene.get("missions")
	var nav: Control = hud.get("nav_terminal")
	_reset_mission_state(player, missions)
	_check(nav != null and nav is NavTerminalScript and not nav.visible, "NavTerminal chiuso all'avvio")
	var nav_events: Array = InputMap.action_get_events("toggle_nav") if InputMap.has_action("toggle_nav") else []
	_check(not nav_events.is_empty() and (nav_events[0] as InputEventKey).physical_keycode == KEY_T, "toggle_nav su [T]")
	var root := hud.get_node("HudRoot")
	_check(root.get_child(root.get_child_count() - 1) == hud.get("pause_menu") and root.get_child(root.get_child_count() - 2) == nav, "[T] sotto il menu pausa")
	var hint: Label = hud.get("_hint_label")
	_check(hint.text == "[H] help" and ControlsHelpScript.controls_text().contains("Navigation list"), "aiuto [H] con T nav")
	_check(hint.get_combined_minimum_size().x <= hint.offset_right - hint.offset_left, "hint dentro la sua area")
	# In volo.
	if int(player.get("state")) == 2:
		player.call("respawn")
	if int(player.get("state")) == 0:
		player.call("launch")
	_press_action(hud, "toggle_nav")
	_check(nav.visible and get_paused(), "[T] in volo apre e mette in pausa")
	var hab_list := nav.find_child("HabitatList", true, false)
	_check(hab_list != null and hab_list.get_child_count() == 20, "20 habitat in lista")
	var fair := _habitat_by_id("fairwind_exchange")
	nav.choose(fair)
	_check(not nav.visible and not get_paused() and hud.get_selected_target() == fair, "clic: target impostato, pausa tolta")
	var targets: Array = hud.get("nav_targets")
	hud.cycle_target()
	_check(int(hud.get("selected_target_index")) == targets.find(fair) + 1, "TAB riparte dal target scelto")
	_press_action(hud, "toggle_nav")
	_press_action(hud, "pause")
	_check(not nav.visible and not get_paused() and not (hud.get("pause_menu") as Control).visible, "ESC chiude [T] senza aprire la pausa")
	_press_action(hud, "toggle_nav")
	nav.clear_and_close()
	_check(hud.get_selected_target() == null and not get_paused(), "[Clear target] toglie il target")
	_press_action(hud, "toggle_nav")
	_press_action(hud, "toggle_nav")
	_check(not nav.visible and not get_paused(), "[T] di nuovo chiude")
	_press_action(hud, "pause")
	_press_action(hud, "toggle_nav")
	_check(not nav.visible and get_paused(), "[T] ignorato col menu pausa")
	_press_action(hud, "pause")
	_check(not get_paused(), "pausa tolta")
	# Obiettivo del contratto (PICKUP a Windward Rest) in cima con la stella.
	var windward := _habitat_by_id("windward_rest")
	missions.accept_mission("courier_charts_01", "")
	_press_action(hud, "toggle_nav")
	var first := hab_list.get_child(0)
	_check(str(first.name) == "Row_%s" % windward.name, "obiettivo del contratto in cima")
	var star := first.get_node_or_null("Star")
	_check(star != null and bool(star.get_meta("objective", false)), "stella sull'obiettivo")
	var cols := first.get_node_or_null("Cols")
	_check(cols != null and cols.get_child_count() == 4 and (cols.get_child(0) as Label).text == "Windward Rest", "riga in 4 colonne: nome, quota, distanza, dettaglio")
	nav.close_nav()
	# Attraccati con il terminale [M] aperto: [T] ignorato.
	player.call("dock_at", windward, true)
	_press_action(hud, "toggle_terminal")
	_press_action(hud, "toggle_nav")
	_check(not nav.visible and not get_paused(), "[T] ignorato col terminale [M] aperto")
	(hud.get("station_terminal") as Control).call("close_terminal")
	_press_action(hud, "toggle_nav")
	_check(nav.visible, "[T] funziona anche da attraccati")
	nav.close_nav()
	player.call("launch")
	# Da morti [T] non si apre: la schermata YOU DIED resta pulita e R funziona.
	player.call("_die", 1)
	_press_action(hud, "toggle_nav")
	_check(not nav.visible and not get_paused(), "[T] ignorato da morti")
	player.call("respawn")
	hud.call("clear_target")
	_reset_mission_state(player, missions)


func get_paused() -> bool:
	return paused


func _test_mission_flow_scene() -> void:
	var hud := _scene.get_node("HUD")
	var player := _scene.get_node("Player")
	var missions: MissionSystemScript = _scene.get("missions")
	var terminal: Control = hud.get("station_terminal")
	var windward := _habitat_by_id("windward_rest")
	var fairwind := _habitat_by_id("fairwind_exchange")
	var port := _habitat_by_id("shadow_cove")
	_reset_mission_state(player, missions)
	if int(player.get("state")) == 2:
		player.call("respawn")
	if int(player.get("state")) == 0:
		player.call("launch")
	# 1) Attraccati a Windward Rest: accettando lo smuggling il carico e' subito a bordo.
	player.call("dock_at", windward, true)
	_press_action(hud, "toggle_terminal")
	_check(terminal.accept_mission("smuggle_medicines_01"), "contratto accettato dal terminale")
	_check(missions.active_mission_id == "smuggle_medicines_01" and missions.active_stage == MissionSystemScript.Stage.DELIVERY, "carico subito a bordo (DELIVERY)")
	var target: Node3D = hud.call("get_selected_target")
	_check(target == port and str(hud.get("_target_label").text).contains("Shadow Cove"), "bersaglio HUD agganciato a Shadow Cove")
	_check(terminal.mission_state("smuggle_medicines_01") == "Active" and (terminal.find_child("AbandonButton", true, false) as Button).visible, "contratto Active, [Abandon] visibile")
	_check(not terminal.accept_mission("courier_charts_01"), "un solo contratto alla volta")
	player.call("_emit_telemetry")
	var ipanel: Control = hud.get("instrument_panel")
	var mtext := str(ipanel.call("mission_text"))
	_check(mtext.contains("CREDITS: 0 CR") and mtext.contains("Smuggling: Sealed Medicine Crates") and mtext.contains("DELIVER Shadow Cove") and mtext.contains("T1  +300 CR  Smuggling"), "pannello: contratto e destinazione (%s)" % mtext.replace("\n", " | "))
	terminal.close_terminal()
	# 2) Consegna a Shadow Cove: +300 CR e tier 2.
	player.call("launch")
	player.call("dock_at", port)
	_check(missions.credits == 300 and missions.active_mission_id.is_empty() and missions.max_unlocked_tier() == 2, "consegna: +300 CR, tier 2 sbloccato")
	_check(str(ipanel.call("mission_text")).contains("CREDITS: 300 CR"), "pannello aggiornato a 300 CR")
	# 3) Mercato illegale: engine legale rifiutato, crediti intatti.
	_press_action(hud, "toggle_terminal")
	_check(terminal.visible and not terminal.buy_upgrade("engine_overdrive_mk1") and missions.credits == 300, "upgrade legale rifiutato al mercato illegale")
	_check(not terminal.buy_upgrade("weapon_arc_lance") and missions.credits == 300, "arma 520 CR non acquistabile con 300 CR")
	terminal.close_terminal()
	# 4) Mercato legale: acquisto motore.
	player.call("launch")
	player.call("dock_at", fairwind)
	_press_action(hud, "toggle_terminal")
	_check(not terminal.buy_upgrade("weapon_arc_lance") and missions.credits == 300, "upgrade illegale rifiutato al mercato legale")
	_check(is_equal_approx(player.physics.thrust_power_multiplier, 1.0), "prima dell'acquisto: spinta baseline")
	_check(terminal.buy_upgrade("engine_overdrive_mk1"), "acquisto engine_overdrive_mk1")
	_check(missions.credits == 50 and str(ipanel.call("mission_text")).contains("CREDITS: 50 CR"), "250 CR spesi: restano 50 CR")
	var badges: Array = ipanel.get("badges")
	_check(badges.size() == 1 and str(badges[0]["category"]) == "engine", "badge del motore nel pannello strumenti")
	_check(is_equal_approx(player.physics.thrust_power_multiplier, 1.2), "player.physics.thrust_power_multiplier = 1.20")
	_check(terminal.upgrade_state("engine_overdrive_mk1") == "Installed" and (terminal.find_child("Buy_engine_overdrive_mk1", true, false) as Button).text == "INSTALLED", "bottone INSTALLED")
	var bought := terminal.find_child("Upgrade_engine_overdrive_mk1", true, false) as UpgradeCard
	_check(bought != null and bought.state == UpgradeCardScript.STATE_INSTALLED and bought.is_flashing(), "scheda installata e lampeggiante")
	var maser := terminal.find_child("Upgrade_comms_maser_dish", true, false) as UpgradeCard
	_check(maser != null and maser.state == UpgradeCardScript.STATE_POOR, "dopo l'acquisto le altre schede si aggiornano")
	_check(not terminal.buy_upgrade("engine_overdrive_mk1"), "niente doppio acquisto")
	# 5) +20% di spinta in volo, anche nella telemetria.
	var atmo := _model().sample(55.0)
	var fwd := Basis.looking_at(Vector3.FORWARD)
	var upgraded: Dictionary = player.physics.compute_step(Vector3(0.0, 0.0, -30.0), fwd, atmo, 1.0, false, 0.05)
	var baseline := FlightPhysicsScript.new().compute_step(Vector3(0.0, 0.0, -30.0), fwd, atmo, 1.0, false, 0.05)
	_approx(float(upgraded["thrust_force"]) / float(baseline["thrust_force"]), 1.2, 0.000001, "spinta in volo +20% rispetto alla baseline")
	player.call("_emit_telemetry")
	_approx(float((player.get("last_telemetry") as Dictionary).get("thrust_mult", 0.0)), 1.2, 0.000001, "telemetria thrust_mult 1.20")
	# Il decollo chiude da solo il terminale (alla prossima telemetria).
	player.call("launch")
	player.call("_emit_telemetry")
	_check(not terminal.visible, "decollo: terminale chiuso")
	_check(is_equal_approx(player.physics.thrust_power_multiplier, 1.2), "upgrade mantenuto dopo il decollo")
	# Mercato illegale con fondi: arma e difesa.
	missions.credits = 2000
	player.call("dock_at", port)
	_press_action(hud, "toggle_terminal")
	_check(terminal.buy_upgrade("weapon_arc_lance") and terminal.buy_upgrade("illegal_governor_cut") and not terminal.buy_upgrade("comms_maser_dish"), "acquisti illegali ok, maser (legale) rifiutato")
	_check(player.weapon_installed and not player.defense_installed, "arma installata, difesa no")
	_approx(player.physics.thrust_power_multiplier, 1.2 * 1.15, 0.000001, "spinta cumulata 1.2 * 1.15")
	terminal.close_terminal()
	# Radar: il maser amplia la portata.
	player.call("launch")
	missions.credits = 500
	player.call("dock_at", fairwind)
	_press_action(hud, "toggle_terminal")
	_check(terminal.buy_upgrade("comms_maser_dish"), "acquisto maser")
	player.call("_emit_telemetry")
	var radar: Control = hud.get("radar_minimap")
	_approx(radar.effective_range_m(), 4200.0 * 1.35, 0.001, "radar con maser: portata 5670 m")
	terminal.close_terminal()
	player.call("launch")
	_reset_mission_state(player, missions)
	player.call("_emit_telemetry")
	_approx(radar.effective_range_m(), 4200.0, 0.001, "dopo il reset il radar torna a 4200 m")
	_check(is_equal_approx(player.physics.thrust_power_multiplier, 1.0) and not player.weapon_installed, "modificatori azzerati dal reset di test")
	_check(windward != null, "Windward Rest presente")


func _test_mission_death_scene() -> void:
	var hud := _scene.get_node("HUD")
	var player := _scene.get_node("Player")
	var missions: MissionSystemScript = _scene.get("missions")
	var windward := _habitat_by_id("windward_rest")
	_reset_mission_state(player, missions)
	if int(player.get("state")) == 2:
		player.call("respawn")
	if int(player.get("state")) == 0:
		player.call("launch")
	player.call("dock_at", windward, true)
	var terminal: Control = hud.get("station_terminal")
	_press_action(hud, "toggle_terminal")
	terminal.accept_mission("smuggle_medicines_01")
	terminal.close_terminal()
	player.call("launch")
	_check(missions.active_mission_id == "smuggle_medicines_01", "contratto attivo in volo")
	player.call("_die", SuitSystemsScript.Status.IMPACT)
	_check(missions.active_mission_id.is_empty() and not missions.is_mission_completed("smuggle_medicines_01") and missions.credits == 0, "morte: contratto fallito, nessun credito")
	_check(missions.can_accept_mission("smuggle_medicines_01"), "contratto riaccettabile dopo la morte")
	_check(str(hud.get("instrument_panel").call("mission_text")).contains("No contract"), "pannello: nessun contratto attivo")
	_check(str(hud.get("_message_label").text).contains("CONTRACT FAILED") or hud.get("_game_over").visible, "messaggio di fallimento")
	player.call("respawn")
	_check(int(player.get("state")) == 0 and missions.active_mission_id.is_empty(), "rinascita senza contratto")
	# Dopo la rinascita il terminale funziona e il contratto si riaccetta.
	_press_action(hud, "toggle_terminal")
	_check(terminal.visible and terminal.accept_mission("smuggle_medicines_01"), "contratto riaccettato dopo la morte")
	terminal.close_terminal()
	# Un contratto attivo fallisce anche se il pilota si schianta dopo il decollo da un altro habitat.
	player.call("launch")
	_reset_mission_state(player, missions)
	player.call("respawn")
	hud.call("update_mission_panel")


## Riferimento: la sequenza d'assetto che il pilota eseguiva in linea in _process_flying.
func _ref_attitude(n: Node3D, pitch_in: float, roll_in: float, stalled: bool, balloon: bool, ctrl: float, dt: float) -> void:
	var P := PlayerControllerScript
	n.rotate_object_local(Vector3.RIGHT, pitch_in * 1.15 * dt)
	n.rotate_object_local(Vector3.FORWARD, roll_in * 1.47 * dt)
	if stalled and not balloon:
		if (-n.transform.basis.z).y > P.STALL_RECOVERY_NOSE_Y:
			n.rotate_object_local(Vector3.RIGHT, -P.STALL_RECOVERY_PITCH_RATE * dt)
	var right := n.transform.basis.x
	n.rotate(Vector3.UP, right.y * 1.1 * dt)
	if absf(roll_in) < 0.1:
		n.rotate_object_local(Vector3.FORWARD, right.y * 0.7 * ctrl * dt)
	n.transform.basis = n.transform.basis.orthonormalized()


func _test_attitude_step_shared() -> void:
	var P := PlayerControllerScript
	var n := Node3D.new()
	var b := Basis()
	var dt := 1.0 / 60.0
	var max_err := 0.0
	for i in range(200):
		var pitch_in := sin(i * 0.11)
		var roll_in := 0.0 if i % 7 == 0 else cos(i * 0.07)
		var stalled := i % 5 == 0
		var balloon := i % 11 == 0
		var ctrl := 0.35 if i > 150 else 1.0
		_ref_attitude(n, pitch_in, roll_in, stalled, balloon, ctrl, dt)
		b = P.step_attitude(b, pitch_in, roll_in, stalled, balloon, ctrl, dt)
		for k in range(3):
			max_err = maxf(max_err, (b[k] - n.transform.basis[k]).length())
	_check(max_err < 1e-5, "step_attitude identico alla sequenza del pilota (errore %.9f)" % max_err)
	var bad: Basis = P.step_attitude(Basis(), NAN, NAN, false, false, 1.0, NAN)
	_check(bad.x.is_finite() and bad.y.is_finite() and bad.z.is_finite(), "input NaN: assetto finito")
	n.free()


func _test_stall_tolerance() -> void:
	var P := PlayerControllerScript
	var F := FlightPhysicsScript
	_approx(F.STALL_AOA_RAD, 0.42, 0.0, "stallo a ~24 gradi")
	var dt := 1.0 / 60.0
	var nose := func(b: Basis) -> float: return (-b.z).y
	# Nessun vincolo sul comando: pieno anche vicino allo stallo (il margine viene dalla soglia).
	var full: float = nose.call(P.step_attitude(Basis(), 1.0, 0.0, false, false, 1.0, dt))
	_approx(asin(full), 1.15 * dt, 0.0001, "muso su: comando pieno")
	var st_plain: float = nose.call(P.step_attitude(Basis(), 0.0, 0.0, true, false, 1.0, dt))
	_check(st_plain < 0.0, "in stallo la coppia di recupero abbassa il muso")
	# Planata simulata a 52 km: mezzo comando tenuto 3 s stalla, planata libera no.
	var hold := _stall_sim(func(t: float) -> float: return 0.5 if t < 3.0 else 0.0, 10.0)
	_check(hold > 0.0, "mezzo comando 3 s: stallo ancora possibile (%.2f s)" % hold)
	var free := _stall_sim(func(_t: float) -> float: return 0.0, 20.0)
	_check(free < 0.0, "planata senza comandi: nessuno stallo")


## Bug: il comando morbido e la stabilita' di beccheggio impedivano la richiamata fino alla
## verticale (usata per l'attracco). Il pilota deve poter cabrare liberamente.
func _test_full_pull_to_vertical() -> void:
	var m := AtmosphereModelScript.new()
	var fp := FlightPhysicsScript.new()
	fp.turbulence_enabled = false
	var b := Basis()
	var v := Vector3(0.0, -1.5, -30.0)
	var dt := 1.0 / 60.0
	var aoa := NAN
	var stalled := false
	var max_nose := -1.0
	var t := 0.0
	while t < 3.0:
		b = PlayerControllerScript.step_attitude(b, 1.0, 0.0, stalled, false, 1.0, dt)
		var r: Dictionary = fp.compute_step(v, b, m.sample(52.0), 0.0, false, dt)
		stalled = bool(r["is_stalled_aoa"])
		aoa = deg_to_rad(float(r["aoa_deg"]))
		v = r["velocity"]
		max_nose = maxf(max_nose, (-b.z).y)
		t += dt
	_check(max_nose > 0.97, "tirando a fondo il muso arriva in verticale (max %.2f)" % max_nose)
	# Senza comando il gioco non muove il muso da solo (fuori dallo stallo).
	var still: Basis = PlayerControllerScript.step_attitude(Basis(), 0.0, 0.0, false, false, 1.0, dt)
	_approx((-still.z).y, 0.0, 0.000001, "senza comando e fuori stallo: muso fermo")


## Planata a 52 km da 30 m/s con il profilo di comando dato: secondi in stallo (-1 se mai).
func _stall_sim(profile: Callable, secs: float) -> float:
	var m := AtmosphereModelScript.new()
	var fp := FlightPhysicsScript.new()
	fp.turbulence_enabled = false
	var b := Basis()
	var v := Vector3(0.0, -1.5, -30.0)
	var dt := 1.0 / 60.0
	var t := 0.0
	var stalled_s := 0.0
	var aoa := NAN
	var stalled := false
	while t < secs:
		b = PlayerControllerScript.step_attitude(b, float(profile.call(t)), 0.0, stalled, false, 1.0, dt)
		var r: Dictionary = fp.compute_step(v, b, m.sample(52.0), 0.0, false, dt)
		stalled = bool(r["is_stalled_aoa"])
		aoa = deg_to_rad(float(r["aoa_deg"]))
		if stalled:
			stalled_s += dt
		v = r["velocity"]
		t += dt
	return stalled_s if stalled_s > 0.0 else -1.0


## Pilota NPC in aria calma (turbolenza spenta, niente meteo) in volo livellato verso dir.
func _calm_pilot(m: AtmosphereModelScript, alt_km: float, dir: Vector3, skill: float = 0.5) -> NpcPilotScript:
	var p := NpcPilotScript.new(m, null, skill, 0.0)
	p.physics.turbulence_enabled = false
	p.pos = Vector3(0.0, m.altitude_km_to_world_y(alt_km), 0.0)
	var rho := float(m.sample(alt_km)["density_kg_m3"])
	# Velocita' rispetto all'aria: il vento medio (deriva) si somma.
	p.vel = dir.normalized() * NpcPilotScript.safe_speed(rho) + FlightPhysicsScript.air_drift(m.sample(alt_km), Vector3.ZERO)
	p.basis = Basis.looking_at(dir.normalized(), Vector3.UP)
	p.mode = NpcPilotScript.Mode.CRUISE
	return p


## Vola per secs secondi; ritorna {min_margin (airspeed / velocita' di stallo), max_stall_run_s, stalled_any}.
func _fly_pilot(p: NpcPilotScript, m: AtmosphereModelScript, secs: float) -> Dictionary:
	var dt := 1.0 / 60.0
	var min_margin := INF
	var run := 0.0
	var max_run := 0.0
	var stalled_any := false
	for i in range(int(secs * 60.0)):
		p.step(dt, i * dt)
		var rho := float(m.sample(p.alt_km)["density_kg_m3"])
		var air := float(p.last_flight.get("airspeed", 0.0))
		min_margin = minf(min_margin, air / NpcPilotScript.stall_speed(rho))
		var st := bool(p.last_flight.get("is_stalled_aoa", false))
		stalled_any = stalled_any or st
		run = run + dt if st else 0.0
		max_run = maxf(max_run, run)
	return {"min_margin": min_margin, "max_stall_run_s": max_run, "stalled_any": stalled_any}


func _test_npc_pilot_cruise() -> void:
	var P := NpcPilotScript
	var m := _model()
	_approx(P.stall_speed(0.32), 32.4, 0.3, "velocita' di stallo a rho 0.32")
	_approx(P.stall_speed(1.35), 15.9, 0.3, "velocita' di stallo a rho 1.35")
	for alt in [62.8, 46.0]:
		var p := _calm_pilot(m, alt, Vector3.RIGHT)
		var y0 := p.pos.y
		p.set_route(PackedVector3Array([p.pos, p.pos + Vector3(6000, 0, 0)]))
		var r := _fly_pilot(p, m, 60.0)
		_check(not bool(r["stalled_any"]), "%.1f km: crociera senza stallo" % alt)
		_check(float(r["min_margin"]) >= 1.0, "%.1f km: mai sotto la velocita' di stallo (margine %.2f)" % [alt, float(r["min_margin"])])
		_check(absf(p.pos.y - y0) < 20.0, "%.1f km: quota mantenuta (scarto %.1f m)" % [alt, p.pos.y - y0])
		_check(absf(p.pos.z) < 30.0, "%.1f km: sulla rotta (scarto laterale %.1f m)" % [alt, p.pos.z])
		_check(p.pos.x > 1000.0, "%.1f km: avanza lungo la rotta (%.0f m)" % [alt, p.pos.x])
	# Salita in linea retta di una rotta mista: +180 m su 900 m (pendenza ~11 gradi).
	# Pendenze maggiori diventano spirali nella rotta (pianificazione del traffico).
	var c := _calm_pilot(m, 54.0, Vector3.RIGHT)
	var top := c.pos.y + 180.0
	c.set_route(PackedVector3Array([c.pos, Vector3(900.0, top, 0.0)]))
	var t_end := 0.0
	var stall_run := 0.0
	var max_stall_run := 0.0
	while c.route_remaining() > 1.0 and t_end < 90.0:
		c.step(1.0 / 60.0, t_end)
		t_end += 1.0 / 60.0
		stall_run = stall_run + 1.0 / 60.0 if bool(c.last_flight.get("is_stalled_aoa", false)) else 0.0
		max_stall_run = maxf(max_stall_run, stall_run)
	_check(c.route_remaining() <= 1.0, "salita: fine rotta raggiunta (%.0f s)" % t_end)
	_check(absf(c.pos.y - top) < 20.0, "salita da 54 km +180 m: quota raggiunta a fine rotta (scarto %.1f m)" % (c.pos.y - top))
	_check(max_stall_run <= 2.0, "salita: mai in stallo per piu' di 2 s (%.1f s)" % max_stall_run)
	_approx(rad_to_deg(P.climb_gamma(0.94, 25.0)), 23.0, 4.0, "pendenza massima di salita a 55 km, 25 m/s")
	_check(P.climb_gamma(0.32, 44.0) < P.climb_gamma(0.94, 25.0), "in alto si sale meno ripido")
	# Input non finiti.
	var n := _calm_pilot(m, 58.0, Vector3.RIGHT)
	n.set_route(PackedVector3Array([n.pos, n.pos + Vector3(500, 0, 0)]))
	n.step(NAN, 0.0)
	n.step(1.0 / 60.0, NAN)
	_check(n.pos.is_finite() and n.vel.is_finite() and n.basis.x.is_finite(), "dt o tempo NaN: stato finito")


func _test_npc_pilot_takeoff() -> void:
	var P := NpcPilotScript
	var m := _model()
	for c in [[62.8, Vector3.RIGHT, 15.0], [62.8, Vector3.LEFT, 15.0], [46.0, Vector3.RIGHT, 5.0]]:
		var alt: float = c[0]
		var dir: Vector3 = c[1]
		var p := P.new(m, null, 0.5, 0.0)
		p.physics.turbulence_enabled = false
		var pad := Vector3(0.0, m.altitude_km_to_world_y(alt), 0.0)
		p.set_route(PackedVector3Array([pad, pad + dir * 6000.0]))
		p.launch(pad, dir, Vector3.ZERO)
		_check(p.mode == P.Mode.TAKEOFF, "%.1f km: decollo avviato" % alt)
		_check(p.vel.is_equal_approx(dir * PlayerControllerScript.LAUNCH_SPEED + Vector3.UP * PlayerControllerScript.LAUNCH_LIFT),
			"%.1f km: spinta di lancio come il pilota" % alt)
		var min_y := p.pos.y
		var t := 0.0
		while p.mode == P.Mode.TAKEOFF and t < 30.0:
			p.step(1.0 / 60.0, t)
			t += 1.0 / 60.0
			min_y = minf(min_y, p.pos.y)
		_check(p.mode == P.Mode.CRUISE and t <= float(c[2]), "%.1f km verso %s: crociera entro %.0f s (%.1f s)" % [alt, str(dir), float(c[2]), t])
		_check(pad.y - min_y <= 60.0, "%.1f km verso %s: quota persa <= 1.5 km (%.1f m)" % [alt, str(dir), pad.y - min_y])
		var after := _fly_pilot(p, m, 10.0)
		_check(not bool(after["stalled_any"]), "%.1f km verso %s: nessuno stallo nei 10 s dopo il decollo" % [alt, str(dir)])


## Vola un pilota verso un pad fermo finche' non attracca (o per secs). Ritorna
## {docked, speed (velocita' rispetto all'aria all'attracco), attempts, go_around_seen, t}.
func _fly_to_dock(p: NpcPilotScript, m: AtmosphereModelScript, secs: float) -> Dictionary:
	var dt := 1.0 / 60.0
	var t := 0.0
	var speed := INF
	var ga := false
	while t < secs:
		p.step(dt, t)
		t += dt
		ga = ga or p.mode == NpcPilotScript.Mode.GO_AROUND
		if p.docked_this_step:
			speed = p.dock_speed
			break
	return {"docked": p.mode == NpcPilotScript.Mode.RESTING, "speed": speed, "attempts": p.approach_attempts_last, "go_around_seen": ga, "t": t}


func _test_npc_pilot_docking() -> void:
	var P := NpcPilotScript
	var m := _model()
	# Gli NPC possono sbagliare: su 12 casi ne basta 11 attraccati entro 240 s; la regola
	# della velocita' d'attracco vale sempre.
	var docked_n := 0
	var missed: Array = []
	for alt in [62.4, 58.6, 54.4, 46.4]:
		for side in [Vector3.RIGHT, Vector3.LEFT, Vector3.FORWARD]:
			var pad := Vector3(0.0, m.altitude_km_to_world_y(alt) + 1.4, 0.0)
			# Il pad guarda verso side: si arriva da quel lato, volando verso -side.
			var start: Vector3 = pad + side * 600.0
			var p := _calm_pilot(m, alt, -side)
			p.pos = start
			p.set_route(PackedVector3Array([start, pad]))
			var rest_off := Vector3(0, 0, 6)
			p.set_target_pad(null, pad, side, rest_off, alt)
			var r := _fly_to_dock(p, m, 240.0)
			var lim := PlayerControllerScript.dock_speed_limit(alt)
			if not bool(r["docked"]):
				missed.append("%.1f km da %s" % [alt, str(side)])
			if bool(r["docked"]):
				docked_n += 1
				_check(float(r["speed"]) < lim, "%.1f km: velocita' d'attracco %.1f < %.1f" % [alt, float(r["speed"]), lim])
				_check(int(r["attempts"]) <= 3, "%.1f km, da %s: al massimo 3 tentativi (%d)" % [alt, str(side), int(r["attempts"])])
				_check(p.pos.distance_to(pad + rest_off) < 0.01, "%.1f km: in sosta al posto accanto al pad" % alt)
				_check(p.pos.distance_to(pad) >= 4.0, "%.1f km: mai sul punto d'attracco" % alt)
	_check(docked_n >= 11, "attraccati %d casi su 12 (mancati: %s)" % [docked_n, ", ".join(missed)])
	# Troppo veloce e troppo vicino: il primo passaggio non attracca, riattacca e poi attracca.
	var alt2 := 58.6
	var pad2 := Vector3(0.0, m.altitude_km_to_world_y(alt2) + 1.4, 0.0)
	var f := _calm_pilot(m, alt2, Vector3.LEFT)
	f.pos = pad2 + Vector3.RIGHT * 80.0
	f.vel = Vector3.LEFT * 45.0 + FlightPhysicsScript.air_drift(m.sample(alt2), Vector3.ZERO)
	f.set_route(PackedVector3Array([f.pos, pad2]))
	f.set_target_pad(null, pad2, Vector3.RIGHT, Vector3(0, 0, 6), alt2)
	var rf := _fly_to_dock(f, m, 300.0)
	_check(float(rf["t"]) > 10.0, "arrivo troppo veloce: nessun attracco al primo passaggio (%.1f s)" % float(rf["t"]))
	_check(bool(rf["docked"]), "dopo essersi allontanato: attraccato")
	_check(float(rf["speed"]) < PlayerControllerScript.dock_speed_limit(alt2), "attracco sotto il limite (%.1f)" % float(rf["speed"]))


func _test_npc_pilot_balloon_and_loss() -> void:
	var P := NpcPilotScript
	var m := _model()
	var dt := 1.0 / 60.0
	# Aria troppo rarefatta a 64.5 km: pallone entro 3 s, poi ritirato vicino a 53 km.
	var p := _calm_pilot(m, 64.5, Vector3.FORWARD)
	p.vel = Vector3.FORWARD * 20.0
	p.set_route(PackedVector3Array([p.pos, p.pos + Vector3.FORWARD * 5000.0]))
	var opened_at := INF
	var retracted := false
	var alt_at_retract := 0.0
	for i in range(3600 * 60):
		p.step(dt, i * dt)
		if p.balloon and opened_at == INF:
			opened_at = i * dt
		if opened_at < INF and not p.balloon:
			retracted = true
			alt_at_retract = p.alt_km
			break
	_check(opened_at <= 3.0, "pallone aperto entro 3 s a 64.5 km (t=%.1f)" % opened_at)
	_check(retracted, "pallone ritirato dopo la discesa")
	_check(absf(alt_at_retract - 53.0) < 1.0, "ritiro vicino a 53 km (%.2f)" % alt_at_retract)
	_check(p.needs_reroute, "dopo il pallone serve una nuova rotta")
	_check(p.mode == P.Mode.CRUISE, "dopo il pallone si torna in crociera")
	# NPC delle quote basse: a 45.5 km in picchiata il pallone si apre prima di 45 km.
	var d := _calm_pilot(m, 45.5, Vector3.FORWARD)
	d.deep = true
	d.basis = Basis.looking_at(Vector3(0, -0.5, -1).normalized(), Vector3.UP)
	d.vel = Vector3(0, -6.0, -12.0)
	d.set_route(PackedVector3Array([d.pos, d.pos + Vector3(0, -1700, -17000)]))
	var alt_open := INF
	var min_alt := INF
	for i in range(240 * 60):
		d.step(dt, i * dt)
		min_alt = minf(min_alt, d.alt_km)
		if d.balloon and alt_open == INF:
			alt_open = d.alt_km
	_check(alt_open >= 44.99 and alt_open < INF, "pallone aperto entro un passo da 45 km (%.2f)" % alt_open)
	_check(min_alt >= 44.0, "mai sotto 44 km (%.2f)" % min_alt)
	_check(d.mode != P.Mode.LOST, "NPC con pallone non perso")
	# Senza pallone, picchiata a 44.5 km: sotto 44 km l'NPC e' perso.
	var l := _calm_pilot(m, 44.5, Vector3.FORWARD)
	l.allow_balloon = false
	l.basis = Basis.looking_at(Vector3(0, -1, -0.3).normalized(), Vector3.UP)
	l.vel = Vector3(0, -15.0, -5.0)
	l.set_route(PackedVector3Array([l.pos, l.pos + Vector3(0, -400, -100)]))
	var lost_flag := false
	for i in range(30 * 60):
		l.step(dt, i * dt)
		if l.lost_this_step:
			lost_flag = true
			break
	_check(lost_flag and l.mode == P.Mode.LOST, "sotto 44 km senza pallone l'NPC e' perso")
	_check(not l.balloon, "pallone vietato dal test: mai aperto")


## Distanza minima tra NPC e giocatore in volo rettilineo verso di lui (frontale, stessa quota).
func _head_on_miss(m: AtmosphereModelScript, dodge: bool) -> float:
	var p := _calm_pilot(m, 52.0, Vector3.FORWARD)
	p.set_route(PackedVector3Array([p.pos, p.pos + Vector3.FORWARD * 3000.0]))
	var closing := 40.0
	var npc_ground := -p.vel.z
	var pl_pos := p.pos + Vector3.FORWARD * 60.0
	var pl_vel := Vector3.BACK * (closing - npc_ground)
	var dt := 1.0 / 60.0
	var best := INF
	for i in range(int(4.0 / dt)):
		if dodge:
			p.set_threat(pl_pos, pl_vel)
		p.step(dt, i * dt)
		pl_pos += pl_vel * dt
		best = minf(best, p.pos.distance_to(pl_pos))
	return best


func _test_npc_pilot_dodge() -> void:
	var P := NpcPilotScript
	var m := _model()
	var without := _head_on_miss(m, false)
	var with_dodge := _head_on_miss(m, true)
	_check(with_dodge > without + 5.0, "la schivata allarga il passaggio (%.1f contro %.1f m)" % [with_dodge, without])
	# In avvicinamento a meno di 60 m dal pad non si schiva.
	var alt := 54.4
	var pad := Vector3(0.0, m.altitude_km_to_world_y(alt) + 1.4, 0.0)
	var a := _calm_pilot(m, alt, Vector3.LEFT)
	a.pos = pad + Vector3.RIGHT * 50.0
	a.set_target_pad(null, pad, Vector3.RIGHT, Vector3(0, 0, 6), alt)
	a.mode = P.Mode.APPROACH
	_check(not a.dodge_allowed(), "nessuna schivata in avvicinamento entro 60 m dal pad")
	a.pos = pad + Vector3.RIGHT * 200.0
	_check(a.dodge_allowed(), "schivata ammessa in avvicinamento lontano dal pad")
	# Urto: la spinta si somma alla velocita'.
	var k := _calm_pilot(m, 52.0, Vector3.FORWARD)
	var v0 := k.vel
	k.apply_kick(Vector3(6, 0, 0))
	_check(k.vel.is_equal_approx(v0 + Vector3(6, 0, 0)), "apply_kick somma la spinta alla velocita'")


func _test_traffic_physics_step() -> void:
	var player := _scene.get_node_or_null("Player") as Node3D
	var habitats := _scene.get_node_or_null("Habitats")
	if player == null or habitats == null:
		_check(false, "scena pronta")
		return
	if int(player.get("state")) != 0:
		player.call("respawn")
	var tr: Node3D = AviatorTrafficScript.new()
	_scene.add_child(tr)
	tr.set_physics_process(false)
	tr.call("setup", habitats.get_children(), player)
	var records: Array = tr.get("records")
	_check(records.size() == 19, "19 aviatori (%d)" % records.size())
	var before: Array = []
	var all_pilots := true
	for r in records:
		all_pilots = all_pilots and r.get("pilot") is NpcPilotScript
		before.append(int((r["pilot"] as NpcPilotScript).substeps) if r.get("pilot") is NpcPilotScript else 0)
	_check(all_pilots, "ogni NPC ha il suo NpcPilot")
	var flying := 0
	for r in records:
		if not bool(r["_resting"]):
			flying += 1
	_check(flying > 0 and flying < records.size(), "all'avvio alcuni in volo e alcuni in sosta (%d in volo)" % flying)
	tr.call("step", 8.0 / 60.0)
	var steps_ok := true
	var finite_ok := true
	for i in range(records.size()):
		var r: Dictionary = records[i]
		var pl: NpcPilotScript = r["pilot"]
		steps_ok = steps_ok and int(pl.substeps) - int(before[i]) == 8
		finite_ok = finite_ok and (r["_pos"] as Vector3).is_finite() and pl.vel.is_finite()
	_check(steps_ok, "step(8/60): 8 passi di fisica per ogni pilota")
	_check(finite_ok, "posizioni e velocita' finite")
	var basis_ok := true
	var checked := 0
	for r in records:
		var npc: Variant = (tr.get("_npcs") as Dictionary).get(int(r["index"]))
		# I modelli lontani esistono gia' (costruiti al caricamento) ma restano nascosti e fermi.
		if npc == null or not (npc as Node3D).visible or bool(r["_resting"]):
			continue
		checked += 1
		var pb: Basis = (r["pilot"] as NpcPilotScript).basis
		basis_ok = basis_ok and (npc as Node3D).basis.z.is_equal_approx(pb.z) and (npc as Node3D).basis.y.is_equal_approx(pb.y)
	_check(basis_ok, "modello orientato come il pilota (%d controllati)" % checked)
	_check(int(tr.get("legs_started")) >= 0 and int(tr.get("docks")) >= 0 and int(tr.get("losses")) >= 0, "contatori presenti")
	_scene.remove_child(tr)
	tr.free()


## Vola una tappa intera (decollo dal posto di sosta, rotta pianificata, attracco) in aria calma.
func _fly_leg(m: AtmosphereModelScript, from: Dictionary, to: Dictionary, secs: float) -> Dictionary:
	var T := AviatorTrafficScript
	var p := NpcPilotScript.new(m, null, 0.5, 0.0)
	p.physics.turbulence_enabled = false
	var fwd: Vector3 = from["dock_fwd"]
	p.launch(T.rest_spot(from, 0), fwd, Vector3.ZERO)
	var dock: Vector3 = to["dock_pos"]
	p.set_route(T.plan_route(m, p.pos, fwd, dock, to["dock_fwd"], 0.0))
	p.set_target_pad(null, dock, to["dock_fwd"], T.rest_spot(to, 0) - dock, float(to["alt_km"]))
	p.route_min_alt_km = minf(float(from["alt_km"]), float(to["alt_km"]))
	var dt := 1.0 / 60.0
	for i in range(int(secs / dt)):
		p.step(dt, i * dt)
		if p.docked_this_step:
			return {"docked": true, "t": i * dt, "balloon": false}
		if p.balloon or p.mode == NpcPilotScript.Mode.LOST:
			return {"docked": false, "t": i * dt, "balloon": true}
	return {"docked": false, "t": secs, "balloon": false}


func _test_traffic_steep_leg() -> void:
	var T := AviatorTrafficScript
	var m := _model()
	var habs := _traffic_habitats()
	var by_id := {}
	for h in habs:
		by_id[h["id"]] = h
	var low: Dictionary = by_id.get("lowgale", {})
	var high: Dictionary = by_id.get("highgale", {})
	_check(not low.is_empty() and not high.is_empty(), "lowgale e highgale presenti")
	if low.is_empty() or high.is_empty():
		return
	# Rotta ripida: l'elica tiene la pendenza entro quella sostenibile.
	var route: PackedVector3Array = T.plan_route(m, low["dock_pos"], Vector3.RIGHT, high["dock_pos"], high["dock_fwd"], 0.0)
	var rho := float(m.sample(float(high["alt_km"]))["density_kg_m3"])
	var g_ok := NpcPilotScript.climb_gamma(rho, NpcPilotScript.safe_speed(rho)) * T.HELIX_GAMMA_FRACTION
	# Pendenza dell'elica (tratti prima della curva finale) e pendenza media della curva finale.
	var helix_end := route.size() - 1 - T.ROUTE_SAMPLES
	_check(helix_end > 0, "tappa ripida: elica presente")
	var max_slope := 0.0
	for i in range(1, helix_end + 1):
		var d := route[i] - route[i - 1]
		max_slope = maxf(max_slope, d.y / maxf(Vector2(d.x, d.z).length(), 0.01))
	var rest := route[route.size() - 1] - route[helix_end]
	var rest_slope := rest.y / maxf(Vector2(rest.x, rest.z).length(), 0.01)
	_check(max_slope <= tan(g_ok) * 1.05, "pendenza dell'elica %.3f <= %.3f" % [max_slope, tan(g_ok)])
	_check(rest_slope <= tan(g_ok) * 1.05, "pendenza media dopo l'elica %.3f <= %.3f" % [rest_slope, tan(g_ok)])
	_approx(route[route.size() - 1].y, (high["dock_pos"] as Vector3).y, 0.01, "la rotta finisce al pad d'arrivo")
	# Volo vero: salita 46 -> 61.5 km e attracco.
	var up := _fly_leg(m, low, high, 2400.0)
	_check(bool(up["docked"]), "lowgale -> highgale: attraccato (t=%.0f s, pallone %s)" % [up["t"], up["balloon"]])
	var down := _fly_leg(m, high, low, 2400.0)
	_check(bool(down["docked"]), "highgale -> lowgale: attraccato (t=%.0f s, pallone %s)" % [down["t"], down["balloon"]])
	# Tappa mista della specifica: da circa 54 km a circa 61 km.
	var a: Dictionary = {}
	var b: Dictionary = {}
	for h in habs:
		if absf(float(h["alt_km"]) - 54.0) < 1.5 and a.is_empty():
			a = h
		if absf(float(h["alt_km"]) - 61.0) < 1.0 and b.is_empty() and h["id"] != "highgale":
			b = h
	_check(not a.is_empty() and not b.is_empty(), "habitat a ~54 e ~61 km")
	if not a.is_empty() and not b.is_empty():
		var mix := _fly_leg(m, a, b, 2400.0)
		_check(bool(mix["docked"]), "%s -> %s: attraccato (t=%.0f s)" % [a["id"], b["id"], mix["t"]])


## Traffico fuori scena: habitat finti (stessa interfaccia di HabitatStation), atmosfera e meteo veri.
func _offline_traffic() -> Node3D:
	var m := _model()
	var w := WeatherSystemScript.new()
	w.load_from_file("res://data/venus_atmosphere.json")
	var src := GDScript.new()
	src.source_code = "extends Node3D\nvar habitat_id := \"\"\nvar alt_km := 50.0\nvar dock := Vector3.ZERO\nvar fwd := Vector3.RIGHT\nfunc get_dock_position() -> Vector3:\n\treturn dock\nfunc get_dock_forward() -> Vector3:\n\treturn fwd\n"
	src.reload()
	var stations: Array = []
	for h in _traffic_habitats():
		var n: Node3D = src.new()
		n.set("habitat_id", h["id"])
		n.set("alt_km", h["alt_km"])
		n.set("dock", h["dock_pos"])
		n.set("fwd", h["dock_fwd"])
		stations.append(n)
	var tr: Node3D = AviatorTrafficScript.new()
	tr.set_physics_process(false)
	tr.call("setup", stations, null, m, w)
	tr.set_meta("stations", stations)
	return tr


func _free_offline_traffic(tr: Node3D) -> void:
	for n in tr.get_meta("stations"):
		(n as Node).free()
	tr.free()


func _test_traffic_cost() -> void:
	var tr := _offline_traffic()
	var dt := 1.0 / 60.0
	for i in range(60):
		tr.call("step", dt)
	var t0 := Time.get_ticks_usec()
	for i in range(600):
		tr.call("step", dt)
	var ms := float(Time.get_ticks_usec() - t0) / 1000.0 / 600.0
	_check(ms < 1.0, "19 NPC: %.3f ms per passo di fisica (< 1 ms)" % ms)
	_free_offline_traffic(tr)


func _test_traffic_long_run() -> void:
	var tr := _offline_traffic()
	var dt := 1.0 / 60.0
	for i in range(int(30.0 * 60.0 / dt)):
		tr.call("step", dt)
	var legs := int(tr.get("legs_started"))
	var docks := int(tr.get("docks"))
	var losses := int(tr.get("losses"))
	_check(legs > 40, "30 minuti: tappe iniziate %d" % legs)
	_check(float(docks) / maxf(float(legs), 1.0) >= 0.8, "attracchi/tappe %d/%d >= 0.8" % [docks, legs])
	_check(losses <= 3, "NPC persi in 30 minuti: %d <= 3" % losses)
	var finite := true
	for r in tr.get("records"):
		var p: NpcPilotScript = r["pilot"]
		finite = finite and (r["_pos"] as Vector3).is_finite() and p.vel.is_finite() and p.basis.x.is_finite()
	_check(finite, "tutti i record finiti dopo 30 minuti")
	_free_offline_traffic(tr)


func _test_traffic_reroute_and_respawn() -> void:
	var tr := _offline_traffic()
	var records: Array = tr.get("records")
	var classes: Dictionary = tr.get("classes")
	var habs: Array = (classes["high"] as Array) + (classes["low"] as Array)
	# Pallone finito accanto a un habitat: nuova tappa verso un altro habitat, non quello.
	var r: Dictionary = records[0]
	var p: NpcPilotScript = r["pilot"]
	var here: Dictionary = habs[0]
	p.mode = NpcPilotScript.Mode.CRUISE
	p.pos = (here["dock_pos"] as Vector3) + Vector3(10, 0, 0)
	p.vel = Vector3(30, 0, 0)
	p.needs_reroute = true
	tr.call("step", 1.0 / 60.0)
	_check(not p.needs_reroute and p.has_pad, "dopo il pallone: nuova tappa con pad")
	_check(str((r["to"] as Dictionary)["id"]) != str(here["id"]), "nuova tappa verso un habitat diverso da quello accanto (%s)" % (r["to"] as Dictionary)["id"])
	_check(p.mode == NpcPilotScript.Mode.CRUISE or p.mode == NpcPilotScript.Mode.APPROACH, "dopo il pallone: in volo verso il pad")
	# NPC perso: rimpiazzo dopo RESPAWN_DELAY_S, in sosta, lontano dal pilota.
	var player := _scene.get_node_or_null("Player") as Node3D
	if player == null:
		_check(false, "pilota in scena")
		_free_offline_traffic(tr)
		return
	var saved := player.global_position
	var r2: Dictionary = records[1]
	var near_hab: Dictionary = AviatorTrafficScript._pool(str(r2["group"]), classes, int(r2["leg"]))[0]
	player.global_position = AviatorTrafficScript.rest_spot(near_hab, int(r2["index"]))
	tr.set("_player", player)
	var p2: NpcPilotScript = r2["pilot"]
	p2.mode = NpcPilotScript.Mode.CRUISE
	p2.pos = Vector3(0, _model().altitude_km_to_world_y(43.5), 0)
	p2.vel = Vector3(20, -5, 0)
	var losses0 := int(tr.get("losses"))
	tr.call("step", 1.0 / 60.0)
	_check(int(tr.get("losses")) == losses0 + 1, "sotto 44 km: NPC perso e contato")
	_check((r2["pilot"] as NpcPilotScript).mode == NpcPilotScript.Mode.LOST, "NPC perso fermo in LOST")
	for i in range(int((AviatorTrafficScript.RESPAWN_DELAY_S - 1.0) * 60.0)):
		tr.call("step", 1.0 / 60.0)
	_check((r2["pilot"] as NpcPilotScript).mode == NpcPilotScript.Mode.LOST, "nessun rimpiazzo prima del ritardo")
	for i in range(int(3.0 * 60.0)):
		tr.call("step", 1.0 / 60.0)
	var p3: NpcPilotScript = r2["pilot"]
	_check(p3.mode == NpcPilotScript.Mode.RESTING, "rimpiazzo in sosta dopo %.0f s" % AviatorTrafficScript.RESPAWN_DELAY_S)
	_check(p3.pos.distance_to(player.global_position) >= AviatorTrafficScript.MODEL_SPAWN_M, "rimpiazzo lontano dal pilota (%.0f m)" % p3.pos.distance_to(player.global_position))
	player.global_position = saved
	_free_offline_traffic(tr)


func _test_controls_help_unit() -> void:
	var covered := ControlsHelpScript.covered_actions()
	for action in MainScript.DEFAULT_INPUTS.keys():
		_check(covered.has(str(action)), "tabella comandi copre %s" % action)
		_check(InputMap.has_action(str(action)), "azione %s nella mappa input" % action)
	var help_events: Array = InputMap.action_get_events("help") if InputMap.has_action("help") else []
	_check(not help_events.is_empty() and (help_events[0] as InputEventKey).physical_keycode == KEY_H, "help su [H]")
	var text := ControlsHelpScript.controls_text()
	_check(text.split("\n").size() == ControlsHelpScript.ROWS.size(), "una riga per comando")
	_check(text.contains("1 - 9, 0") and text.contains("\\"), "preset motore 1-0 e \\ in tabella")
	var tips := "\n".join(ControlsHelpScript.TIPS)
	_check(tips.contains("44 km") and tips.contains("64 km"), "promemoria 44 km e 64 km")
	var grid := ControlsHelpScript.build_grid(13)
	_check(grid.columns == 2 and grid.get_child_count() == ControlsHelpScript.ROWS.size() * 2, "griglia a due colonne")
	grid.free()
	var menu := PauseMenuScript.new()
	_check(menu.find_child("ControlsGrid", true, false) != null, "menu pausa usa la tabella comandi")
	menu.free()


func _press_key(code: int, pressed: bool = true, echo: bool = false) -> InputEventKey:
	var ev := InputEventKey.new()
	ev.keycode = code
	ev.physical_keycode = code
	ev.pressed = pressed
	ev.echo = echo
	return ev


func _test_help_screen_unit() -> void:
	var hs := HelpScreenScript.new()
	_check(not hs.is_open() and not hs.visible and hs.process_mode == Node.PROCESS_MODE_ALWAYS, "aiuto chiuso e attivo in pausa")
	_check(hs.find_child("ControlsGrid", true, false) != null, "aiuto con la tabella comandi")
	hs.open_title()
	_check(hs.is_open() and hs.visible and hs.mode == HelpScreenScript.MODE_TITLE, "schermata iniziale aperta")
	_check(hs.title_label.text == "WINGS OF CYTHEREA" and hs.intro_label.visible and hs.start_button.visible, "titolo, introduzione e Start")
	_check(hs.hint_label.text.contains("ENTER"), "invito a premere ENTER")
	_check(HelpScreenScript.is_start_event(_press_key(KEY_ENTER)) and HelpScreenScript.is_start_event(_press_key(KEY_KP_ENTER)), "ENTER avvia")
	_check(not HelpScreenScript.is_start_event(_press_key(KEY_SPACE)), "SPACE non avvia (farebbe decollare)")
	_check(not HelpScreenScript.is_start_event(_press_key(KEY_ENTER, false)) and not HelpScreenScript.is_start_event(_press_key(KEY_ENTER, true, true)), "rilascio ed eco ignorati")
	var n := [0]
	hs.closed.connect(func() -> void: n[0] += 1)
	hs.start_button.pressed.emit()
	_check(not hs.is_open() and not hs.visible and n[0] == 1, "Start chiude la schermata")
	hs.open_help()
	_check(hs.mode == HelpScreenScript.MODE_HELP and not hs.intro_label.visible and not hs.start_button.visible, "aiuto [H] senza introduzione")
	_check(hs.title_label.text == "CONTROLS" and hs.hint_label.text.contains("H or ESC"), "aiuto: titolo e come riprendere")
	hs.close_screen()
	hs.close_screen()
	_check(n[0] == 2, "chiusura doppia emette un solo closed")
	hs.free()


func _test_title_and_help_scene() -> void:
	var hud := _scene.get_node_or_null("HUD")
	var hs: Variant = hud.get("help_screen") if hud != null else null
	if hs == null:
		_check(false, "help_screen nell'HUD")
		return
	var menu: Control = hud.get("pause_menu")
	var nav: Control = hud.get("nav_terminal")
	var root_ctrl := hud.get_node("HudRoot")
	_check((hs as Control).get_parent() == root_ctrl and root_ctrl.get_child(root_ctrl.get_child_count() - 1) == menu, "aiuto nell'HUD, menu pausa sempre sopra")
	# Schermata iniziale: pausa finche' non si preme ENTER; gli altri tasti non fanno nulla.
	hud.call("show_title")
	_check(hs.is_open() and get_paused(), "schermata iniziale mette in pausa")
	for a in ["pause", "help", "toggle_nav", "toggle_terminal"]:
		_press_action(hud, a)
	_check(hs.is_open() and hs.mode == HelpScreenScript.MODE_TITLE and not menu.visible and not nav.visible, "sulla schermata iniziale ESC, H, T, M ignorati")
	var size: Vector2 = (hs.find_child("HelpPanel", true, false) as Control).get_combined_minimum_size()
	_check(size.x <= 1600.0 - 16.0 and size.y <= 900.0 - 16.0, "schermata iniziale entra in 1600x900 (%s)" % size)
	hs.call("_input", _press_key(KEY_ENTER))
	_check(not hs.is_open() and not get_paused(), "ENTER avvia il gioco")
	# Tasto H: pausa con i comandi; H o ESC riprendono.
	_press_action(hud, "help")
	_check(hs.is_open() and hs.mode == HelpScreenScript.MODE_HELP and get_paused(), "[H] apre l'aiuto e mette in pausa")
	var hsize: Vector2 = (hs.find_child("HelpPanel", true, false) as Control).get_combined_minimum_size()
	_check(hsize.y <= 900.0 - 16.0, "aiuto entra in altezza (%.0f)" % hsize.y)
	hs.call("_input", _press_key(KEY_ENTER))
	_check(hs.is_open(), "ENTER non chiude l'aiuto [H]")
	_press_action(hud, "help")
	_check(not hs.is_open() and not get_paused(), "[H] di nuovo riprende")
	_press_action(hud, "help")
	_press_action(hud, "pause")
	_check(not hs.is_open() and not get_paused() and not menu.visible, "ESC chiude l'aiuto senza aprire la pausa")
	# Sopra il menu pausa [H] non si apre.
	menu.call("set_paused", true)
	_press_action(hud, "help")
	_check(not hs.is_open() and menu.visible, "[H] ignorato col menu pausa aperto")
	menu.call("set_paused", false)
	_check(not get_paused(), "pausa chiusa")


func _test_save_game_unit() -> void:
	_check(SaveGameScript.DEFAULT_PATH == "user://savegame.json", "percorso del salvataggio")
	var m := MissionSystemScript.new()
	var uid := str((m.upgrades[0] as Dictionary)["id"])
	m.credits = 750
	m.completed_mission_ids = ["smuggle_medicines_01"]
	m.purchased_upgrade_ids = [uid]
	m.accept_mission("courier_charts_01")
	var d := m.progress_to_dict()
	# Dopo JSON gli interi diventano float: il caricamento deve reggere.
	for src: Variant in [d, JSON.parse_string(JSON.stringify(d))]:
		var n := MissionSystemScript.new()
		n.progress_from_dict(src)
		_check(n.credits == 750 and n.completed_mission_ids == ["smuggle_medicines_01"] and n.purchased_upgrade_ids == [uid], "progressi ripristinati")
		_check(n.active_mission_id == "courier_charts_01" and n.active_stage == MissionSystemScript.Stage.PICKUP, "contratto in corso ripristinato con la sua fase")
		_check(n.credits is int, "crediti interi")
	var g := MissionSystemScript.new()
	g.progress_from_dict({"credits": -5, "completed_mission_ids": ["nope", 3, "smuggle_medicines_01", "smuggle_medicines_01"],
		"purchased_upgrade_ids": "x", "active_mission_id": "nope", "active_stage": 1})
	_check(g.credits == 0 and g.completed_mission_ids == ["smuggle_medicines_01"] and g.purchased_upgrade_ids.is_empty(), "dati sporchi: scartati gli id sconosciuti e i doppioni")
	_check(g.active_mission_id.is_empty() and g.active_stage == MissionSystemScript.Stage.NONE, "contratto sconosciuto scartato")
	g.progress_from_dict({"completed_mission_ids": ["smuggle_medicines_01"], "active_mission_id": "smuggle_medicines_01", "active_stage": 2})
	_check(g.active_mission_id.is_empty(), "contratto gia' completato non torna attivo")
	g.progress_from_dict({"active_mission_id": "courier_charts_01", "active_stage": 7, "credits": "abc"})
	_check(g.active_mission_id.is_empty() and g.credits == 0, "fase non valida e crediti non numerici scartati")
	g.progress_from_dict({"credits": 1e15})
	_check(g.credits == MissionSystemScript.MAX_CREDITS, "crediti limitati")
	# File su disco.
	var path := "user://_test_savegame.json"
	SaveGameScript.erase(path)
	_check(SaveGameScript.read(path).is_empty(), "file assente: nessun dato")
	_check(SaveGameScript.write(path, {"version": SaveGameScript.VERSION, "progress": d, "station_id": "shadow_cove"}) == OK, "scrittura riuscita")
	var back := SaveGameScript.read(path)
	_check(str(back.get("station_id", "")) == "shadow_cove" and int(back.get("version", 0)) == SaveGameScript.VERSION, "rilettura (%s)" % back)
	_check(not FileAccess.file_exists(path + ".tmp"), "nessun file temporaneo lasciato")
	for junk: String in ["{rotto", "[1, 2]", ""]:
		var f := FileAccess.open(path, FileAccess.WRITE)
		f.store_string(junk)
		f.close()
		_check(SaveGameScript.read(path).is_empty(), "file rotto (%s): nessun dato" % junk)
	SaveGameScript.erase(path)
	_check(not FileAccess.file_exists(path), "file cancellato")


func _test_save_game_scene() -> void:
	var hud := _scene.get_node("HUD")
	var player := _scene.get_node("Player")
	var missions: MissionSystemScript = _scene.get("missions")
	var path := "user://_test_scene_save.json"
	SaveGameScript.erase(path)
	_scene.set("save_path", path)
	if int(player.get("state")) == 2:
		player.call("respawn")
	_reset_mission_state(player, missions)
	var windward := _habitat_by_id("windward_rest")
	var port := _habitat_by_id("shadow_cove")
	player.call("dock_at", windward, true)
	# Contratto accettato: salvato subito.
	missions.accept_mission("smuggle_medicines_01", "windward_rest")
	_scene.call("_on_mission_accepted", "smuggle_medicines_01")
	var saved := SaveGameScript.read(path)
	var prog: Dictionary = saved.get("progress", {})
	_check(str(prog.get("active_mission_id", "")) == "smuggle_medicines_01", "contratto accettato: salvato (%s)" % saved)
	_check(str(saved.get("station_id", "")) == "windward_rest", "habitat di ripartenza salvato")
	# Acquisto: salvato con i crediti rimasti.
	var uid := str((missions.upgrades[0] as Dictionary)["id"])
	missions.credits = 900
	missions.purchased_upgrade_ids.append(uid)
	_scene.call("_on_upgrade_purchased", uid)
	prog = SaveGameScript.read(path).get("progress", {})
	_check(uid in (prog.get("purchased_upgrade_ids", []) as Array) and int(prog.get("credits", 0)) == 900, "acquisto salvato")
	# Consegna all'attracco: salvata.
	player.call("dock_at", port, true)
	saved = SaveGameScript.read(path)
	prog = saved.get("progress", {})
	_check(int(prog.get("credits", 0)) == 1200 and "smuggle_medicines_01" in (prog.get("completed_mission_ids", []) as Array), "consegna salvata (%s)" % prog)
	var last: Node3D = player.get("last_station")
	_check(str(saved.get("station_id", "")) == str(last.get("habitat_id")), "ultimo habitat sicuro salvato")
	# Morte con contratto in corso: il fallimento e' salvato.
	missions.accept_mission("courier_charts_01", "")
	_scene.call("_on_mission_accepted", "courier_charts_01")
	player.call("_die", SuitSystemsScript.Status.IMPACT)
	prog = SaveGameScript.read(path).get("progress", {})
	_check(str(prog.get("active_mission_id", "x")).is_empty() and int(prog.get("credits", 0)) == 1200, "morte: contratto fallito salvato, crediti tenuti")
	player.call("respawn")
	# Caricamento: progressi, potenziamenti montati e ripartenza dall'habitat salvato.
	var data := SaveGameScript.read(path)
	data["station_id"] = "shadow_cove"
	data["progress"]["active_mission_id"] = "courier_charts_01"
	data["progress"]["active_stage"] = MissionSystemScript.Stage.DELIVERY
	_reset_mission_state(player, missions)
	player.call("dock_at", windward, true)
	_scene.call("load_saved_game", data)
	_check(missions.credits == 1200 and missions.is_mission_completed("smuggle_medicines_01") and uid in missions.purchased_upgrade_ids, "caricamento: progressi")
	_check((player.get("upgrade_modifiers") as Dictionary) == missions.compute_modifiers(), "caricamento: potenziamenti montati")
	_check(player.get("current_station") == port and int(player.get("state")) == 0, "caricamento: attraccato all'habitat salvato")
	var target: Variant = hud.call("get_selected_target")
	_check(target != null and str((target as Node3D).get("habitat_id")) == "fairwind_exchange", "caricamento: bersaglio sull'obiettivo del contratto")
	_check(str(hud.get("instrument_panel").call("mission_text")).contains("1200 CR"), "caricamento: targa aggiornata")
	_check(int(hud.get("instrument_panel").call("badge_count")) == missions.purchased_upgrade_ids.size() and missions.purchased_upgrade_ids.size() > 0, "caricamento: badge degli upgrade")
	# Salvataggio vuoto o rotto: partenza da zero all'habitat iniziale.
	_scene.call("load_saved_game", {"station_id": "nope", "progress": "rotto"})
	_check(missions.credits == 0 and missions.completed_mission_ids.is_empty() and player.get("current_station") == windward, "dati rotti: partita nuova a Windward Rest")
	# Nuova partita dal menu pausa, con conferma.
	_scene.call("load_saved_game", data)
	var menu: Control = hud.get("pause_menu")
	var btn: Button = menu.get("new_game_button")
	_check(btn != null and btn.text == "New game", "pulsante New game nel menu pausa")
	menu.call("set_paused", true)
	btn.emit_signal("pressed")
	_check(missions.credits == 1200 and btn.text.contains("Confirm"), "primo click: chiede conferma")
	menu.call("set_paused", false)
	menu.call("set_paused", true)
	_check(btn.text == "New game", "chiudendo il menu la conferma si annulla")
	btn.emit_signal("pressed")
	btn.emit_signal("pressed")
	_check(missions.credits == 0 and missions.completed_mission_ids.is_empty() and missions.purchased_upgrade_ids.is_empty(), "nuova partita: progressi azzerati")
	_check(not bool(menu.get("is_paused_menu")) and not _scene.get_tree().paused, "nuova partita: menu chiuso")
	_check(player.get("current_station") == windward and int(player.get("state")) == 0, "nuova partita: attraccato a Windward Rest")
	prog = SaveGameScript.read(path).get("progress", {})
	_check(int(prog.get("credits", -1)) == 0 and (prog.get("completed_mission_ids", ["x"]) as Array).is_empty(), "nuova partita: salvataggio azzerato")
	SaveGameScript.erase(path)
	_scene.set("save_path", "")
	_reset_mission_state(player, missions)
