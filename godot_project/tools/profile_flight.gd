extends SceneTree
## Volo automatico con profilazione per frame (strumento di sviluppo, serve un display).
## godot --path godot_project --script res://tools/profile_flight.gd -- <out.csv> <secondi> [disable=a,b]
## disable: nodi da spegnere per confronto (nome = ferma e nasconde, hide:nome, stop:nome).
## Stampa FPS medi, mediana, p95, p99 e frame peggiore; il CSV ha i dati per frame.
var main: Node
var player: Node3D
var rows: PackedStringArray = []

func _init() -> void:
	var args := OS.get_cmdline_user_args()
	var out := args[0]
	var secs := float(args[1])
	var disable := args[2].trim_prefix("disable=").split(",", false) if args.size() > 2 else PackedStringArray()
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	main = load("res://scenes/main.tscn").instantiate()
	main.set("show_title_on_start", false)
	main.set("save_path", "")
	get_root().add_child(main)
	get_root().size = Vector2i(1600, 900)
	for i in 10:
		await process_frame
	player = main.get_node("Player")
	for d in disable:
		var n: Node = null
		var only_hide := d.begins_with("hide:")
		var only_stop := d.begins_with("stop:")
		n = main.find_child(d.trim_prefix("hide:").trim_prefix("stop:"), true, false)
		if n != null:
			if not only_hide:
				n.process_mode = Node.PROCESS_MODE_DISABLED
			if only_stop:
				print("fermato ", n.name)
				continue
			if n is Node3D:
				(n as Node3D).visible = false
			if n is CanvasLayer:
				(n as CanvasLayer).visible = false
			if n is CanvasItem:
				(n as CanvasItem).visible = false
			print("disabilitato ", n.name)
	player.call("launch")
	var t0 := Time.get_ticks_usec()
	var last := t0
	var t := 0.0
	rows.append("t_s,frame_ms,process_ms,physics_ms,draw_calls,objects,primitives,nodes,alt_km")
	while t < secs:
		# Virate lente alternate e un po' di muso su/giu'.
		var phase := fmod(t, 12.0)
		_set_action("roll_left", phase > 1.0 and phase < 2.2)
		_set_action("roll_right", phase > 7.0 and phase < 8.2)
		_set_action("pitch_down", phase > 3.0 and phase < 3.6)
		_set_action("thrust", fmod(t, 20.0) < 6.0)
		await process_frame
		var now := Time.get_ticks_usec()
		var dt_ms := float(now - last) / 1000.0
		last = now
		t = float(now - t0) / 1e6
		rows.append("%.3f,%.3f,%.3f,%.3f,%d,%d,%d,%d,%.2f" % [t, dt_ms,
			Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0,
			Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0,
			Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
			Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME),
			Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME),
			Performance.get_monitor(Performance.OBJECT_NODE_COUNT),
			float(player.call("get_altitude_km"))])
	var f := FileAccess.open(out, FileAccess.WRITE)
	f.store_string("\n".join(rows))
	f.close()
	var ft: Array[float] = []
	for i in range(31, rows.size()):
		ft.append(float(rows[i].split(",")[1]))
	ft.sort()
	if not ft.is_empty():
		var total := 0.0
		for v in ft:
			total += v
		var q := func(p: float) -> float: return ft[mini(ft.size() - 1, int(p * ft.size()))]
		print("FPS medi %.0f | mediana %.1f ms | p95 %.1f | p99 %.1f | peggiore %.1f ms" % [
			1000.0 * ft.size() / total, q.call(0.5), q.call(0.95), q.call(0.99), ft[ft.size() - 1]])
	quit()

func _set_action(a: String, on: bool) -> void:
	if on:
		Input.action_press(a)
	else:
		Input.action_release(a)
