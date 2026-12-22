# Phase-1 lab: the stacked cast, drawn from atlases baked at build time (tools/bake.gd).
# SHOW = one model up close, LANE = a self-playing mock of the game's lane, BENCH = fps test.
extends Node2D

const BENCH_COUNTS := [1, 25, 100, 250, 500]
const BENCH_SECS := 3.0
const CAST := ["ninja", "normal", "fast", "tank", "shadow", "boss", "tower", "shuriken"]
const FOES := ["normal", "fast", "tank", "shadow", "boss"]
const SPEED := {"normal": 45.0, "fast": 85.0, "tank": 28.0, "shadow": 55.0, "boss": 22.0}
const HP := {"normal": 1, "fast": 1, "tank": 3, "shadow": 1, "boss": 5}
const LANE_Y := 520.0
const RIGHT := -PI / 4.0 # facing along the lane, turned a little to the viewer so the face shows
const LEFT := PI / 4.0

var meta: Dictionary
var atlas := {}
var slices := {}
var angles := 0
var sin_e := 0.0
var cos_e := 0.0
var load_ms := 0

var lane := false
var pick := 0
var auto_turn := true
var turn := 0.0
var t := 0.0

var hero_ang := RIGHT
var foes: Array[Dictionary] = []
var stars: Array[Dictionary] = []
var deaths: Array[Dictionary] = []
var spawn_in := 0.0
var throw_in := 0.0
var spawned := 0

var benching := false
var bench_step := 0
var bench_time := 0.0
var bench_frames := 0
var bench_worst := 0.0
var draw_us := 0 # script time inside _draw, independent of GPU speed
var results: Array[String] = []

var hud: Label
var res_label: Label
var btn_mode: Button
var btn_auto: Button
var btn_bench: Button

func _ready() -> void:
	var t0 := Time.get_ticks_msec()
	meta = (load("res://art/stacks.json") as JSON).data
	angles = int(meta.angles)
	sin_e = sin(deg_to_rad(meta.elev))
	cos_e = cos(deg_to_rad(meta.elev))
	for n: String in CAST:
		atlas[n] = load("res://art/%s.png" % n)
		slices[n] = load("res://art/%s_slices.png" % n)
	load_ms = Time.get_ticks_msec() - t0
	_build_ui()

func _build_ui() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	hud = Label.new()
	hud.position = Vector2(8, 6)
	hud.add_theme_font_size_override("font_size", 14)
	layer.add_child(hud)
	res_label = Label.new()
	res_label.position = Vector2(8, 74)
	res_label.add_theme_font_size_override("font_size", 14)
	layer.add_child(res_label)
	var row := HBoxContainer.new()
	row.position = Vector2(6, 784)
	row.size = Vector2(378, 50)
	row.add_theme_constant_override("separation", 4)
	layer.add_child(row)
	btn_mode = _btn(row, func(): lane = not lane)
	_btn(row, func(): pick = (pick + 1) % CAST.size()).text = "NEXT"
	btn_auto = _btn(row, func(): auto_turn = not auto_turn)
	_btn(row, func(): auto_turn = false; turn -= TAU / angles).text = "<"
	_btn(row, func(): auto_turn = false; turn += TAU / angles).text = ">"
	_btn(row, func(): if not lane: _die(CAST[pick], Vector2(195, 600), 5 if CAST[pick] == "tower" else 7, turn)).text = "BREAK"
	btn_bench = _btn(row, _start_bench)

func _btn(parent: Control, cb: Callable) -> Button:
	var b := Button.new()
	b.add_theme_font_size_override("font_size", 13)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.pressed.connect(func(): if not benching: cb.call())
	parent.add_child(b)
	return b

func _start_bench() -> void:
	benching = true
	bench_step = 0
	results.clear()
	deaths.clear()
	_begin_step()

func _begin_step() -> void:
	bench_time = 0.0
	bench_frames = 0
	bench_worst = 0.0
	draw_us = 0

func _process(delta: float) -> void:
	t += delta
	if auto_turn or benching:
		turn += delta * 1.2
	if benching:
		_bench_tick(delta)
	elif lane:
		_lane_tick(delta)
	for d in deaths:
		d.age += delta
	deaths = deaths.filter(func(d): return d.age < 0.9)
	btn_mode.text = "SHOW" if lane else "LANE"
	btn_auto.text = "STOP" if auto_turn else "SPIN"
	btn_bench.text = "..." if benching else "BENCH"
	var m: Dictionary = meta.models[CAST[pick]]
	hud.text = "PHASE 1 | %d fps | %d angles | %d deg | load %d ms\n%s | %s\n%s" % [
		Engine.get_frames_per_second(), angles, int(meta.elev), load_ms, OS.get_name(), RenderingServer.get_video_adapter_name(),
		"mixed cast x%d" % BENCH_COUNTS[bench_step] if benching else ("lane demo" if lane else "%s  %dx%dx%d" % [CAST[pick], m.w, m.l, m.h])]
	res_label.text = "\n".join(results)
	queue_redraw()

func _bench_tick(delta: float) -> void:
	bench_time += delta
	bench_frames += 1
	bench_worst = maxf(bench_worst, delta)
	if bench_time < BENCH_SECS:
		return
	results.append("x%d: %.0f fps, worst %.0f ms, draw %.2f ms" % [BENCH_COUNTS[bench_step], bench_frames / bench_time, bench_worst * 1000.0, draw_us / 1000.0 / bench_frames])
	print(results[-1])
	if bench_step + 1 == BENCH_COUNTS.size():
		benching = false
	else:
		bench_step += 1
		_begin_step()

func _lane_tick(delta: float) -> void:
	spawn_in -= delta
	throw_in -= delta
	if spawn_in <= 0.0:
		spawn_in = 1.1
		var side := 1 if spawned % 2 == 0 else -1
		var kind: String = FOES[spawned % FOES.size()]
		foes.append({"kind": kind, "x": 195.0 - side * 240.0, "side": side, "hp": HP[kind], "flash": 0.0})
		spawned += 1
	var near: Dictionary = {}
	for f in foes:
		f.x += f.side * SPEED[f.kind] * delta
		f.flash -= delta
		if absf(f.x - 195.0) < 130.0 and (near.is_empty() or absf(f.x - 195.0) < absf(near.x - 195.0)):
			near = f
	if not near.is_empty():
		hero_ang = move_toward(hero_ang, RIGHT if near.x > 195.0 else LEFT, delta * 12.0)
		if throw_in <= 0.0:
			throw_in = 0.3
			stars.append({"x": 195.0, "vx": 420.0 * signf(near.x - 195.0)})
	for s in stars:
		s.x += s.vx * delta
		for f in foes:
			if f.hp > 0 and absf(f.x - s.x) < 14.0:
				f.hp -= 1
				f.flash = 0.08
				s.x = INF
				if f.hp == 0:
					_die(f.kind, Vector2(f.x, LANE_Y), 2, RIGHT if f.side > 0 else LEFT)
				break
	foes = foes.filter(func(f): return f.hp > 0 and absf(f.x - 195.0) > 24.0)
	stars = stars.filter(func(s): return absf(s.x - 195.0) < 260.0)

func _die(kind: String, pos: Vector2, sc: int, ang: float) -> void:
	deaths.append({"kind": kind, "pos": pos, "sc": sc, "ang": ang, "age": 0.0})

func _draw() -> void:
	var t0 := Time.get_ticks_usec()
	_draw_scene()
	draw_us += Time.get_ticks_usec() - t0

func _draw_scene() -> void:
	var size := get_viewport_rect().size
	draw_rect(Rect2(Vector2.ZERO, size), Color("2b2140"))
	draw_rect(Rect2(0, 400, size.x, size.y - 400), Color("57536a"))
	for i in 12: # stone rows, only here so the tilt reads (scenery is phase 2)
		var y := 400.0 + i * i * 3.2
		draw_line(Vector2(0, y), Vector2(size.x, y), Color("67637c"), 1.0)
	if benching:
		var count: int = BENCH_COUNTS[bench_step]
		var cols := ceili(sqrt(count * 390.0 / 330.0))
		var rows := ceili(float(count) / cols)
		for n in count:
			var kind: String = CAST[n % 6] # every walking character, not the tower
			var p := Vector2(390.0 * (n % cols + 0.5) / cols, 450.0 + 320.0 * (n / cols + 0.5) / rows)
			_draw_stack(kind, p, 3, turn + n * 0.37, _step(n))
	elif lane:
		_draw_stack("tower", Vector2(195, LANE_Y - 70), 3, TAU / 12.0)
		for f in foes:
			_draw_stack(f.kind, Vector2(f.x, LANE_Y), 2, RIGHT if f.side > 0 else LEFT, _step(f.x * 0.02),
				Color(4, 4, 4) if f.flash > 0.0 else Color.WHITE)
		_draw_stack("ninja", Vector2(195, LANE_Y), 2, hero_ang)
		for s in stars:
			_draw_stack("shuriken", Vector2(s.x, LANE_Y - 26), 1, t * 18.0)
	elif deaths.is_empty():
		_draw_stack(CAST[pick], Vector2(195, 600), 5 if CAST[pick] == "tower" else 7, turn, _step(0) if auto_turn else 0)
	for d in deaths:
		_draw_breaking(d)

# 0 / 1 / 0 / 2: standing, left step, standing, right step.
func _step(offset: float) -> int:
	return [0, 1, 0, 2][posmod(int(t * 7.0 + offset), 4)]

# pos = the ground point under the model
func _draw_stack(kind: String, pos: Vector2, sc: int, ang: float, pose := 0, tint := Color.WHITE) -> void:
	var m: Dictionary = meta.models[kind]
	var a := posmod(roundi(ang / TAU * angles), angles)
	draw_texture_rect_region(atlas[kind], Rect2(pos.round() - Vector2(m.px, m.py) * sc, Vector2(m.fw, m.fh) * sc),
		Rect2(a * m.fw, mini(pose, int(m.poses) - 1) * m.fh, m.fw, m.fh), tint)

# Death: the slices come apart, each flying its own way. Slices fade by dropping out, not by blending.
func _draw_breaking(d: Dictionary) -> void:
	var m: Dictionary = meta.models[d.kind]
	var sc: int = d.sc
	for z in int(m.h):
		var r := fposmod(sin(z * 12.9898) * 43758.5453, 1.0) # fixed per slice
		if d.age > 0.35 + r * 0.55:
			continue
		var ang: float = d.ang + (r - 0.5) * 9.0 * d.age
		var fly := Vector2((r - 0.5) * 60.0 * d.age, -(z * (cos_e + d.age * 1.6)) + 70.0 * d.age * d.age * r)
		var o: Vector2 = d.pos + fly * sc
		draw_set_transform_matrix(Transform2D(Vector2(cos(ang), sin_e * sin(ang)) * sc, Vector2(-sin(ang), sin_e * cos(ang)) * sc, o))
		draw_texture_rect_region(slices[d.kind], Rect2(-m.w / 2.0, -m.l / 2.0, m.w, m.l), Rect2(z * m.w, 0, m.w, m.l))
	draw_set_transform_matrix(Transform2D.IDENTITY)
