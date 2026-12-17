# Phase-0 lab: one stacked ninja, baked at startup, with an on-screen benchmark.
# BAKED = one atlas region per object. LIVE = every slice drawn rotated each frame (no bake).
extends Node2D

const ANGLES := 32
const BENCH_COUNTS := [1, 25, 100, 250, 500]
const BENCH_SECS := 3.0
const ELEVS := [30.0, 40.0, 50.0]

var model: StackModel
var bake: Dictionary
var atlas_tex: ImageTexture
var slice_tex: ImageTexture
var elev_i := 1
var bake_ms := 0
var live := false
var auto_turn := true
var turn := 0.0 # radians
var t := 0.0
var count := 1
var scale_px := 3

var benching := false
var bench_step := 0
var bench_time := 0.0
var bench_frames := 0
var bench_worst := 0.0
var draw_us := 0 # time spent inside _draw this step: the script-side cost, independent of how fast the GPU is
var last_draw_ms := 0.0
var results: Array[String] = []

var hud: Label
var res_label: Label
var btn_live: Button
var btn_elev: Button
var btn_auto: Button
var btn_bench: Button

func _ready() -> void:
	model = NinjaModel.build()
	slice_tex = ImageTexture.create_from_image(model.slice_atlas())
	rebake()
	_build_ui()

func rebake() -> void:
	var t0 := Time.get_ticks_msec()
	bake = model.bake(ANGLES, ELEVS[elev_i])
	atlas_tex = ImageTexture.create_from_image(bake["image"])
	bake_ms = Time.get_ticks_msec() - t0

func _build_ui() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	hud = Label.new()
	hud.position = Vector2(8, 6)
	hud.add_theme_font_size_override("font_size", 14)
	layer.add_child(hud)
	res_label = Label.new()
	res_label.position = Vector2(8, 70)
	res_label.add_theme_font_size_override("font_size", 13)
	layer.add_child(res_label)
	var row := HBoxContainer.new()
	row.position = Vector2(6, 790)
	row.custom_minimum_size = Vector2(378, 44)
	row.size = Vector2(378, 44)
	row.add_theme_constant_override("separation", 4)
	layer.add_child(row)
	btn_live = _btn(row, "BAKED", func(): live = not live)
	btn_elev = _btn(row, "ELEV", func():
		elev_i = (elev_i + 1) % ELEVS.size()
		rebake())
	btn_auto = _btn(row, "AUTO", func(): auto_turn = not auto_turn)
	_btn(row, "<", func(): auto_turn = false; turn -= TAU / ANGLES)
	_btn(row, ">", func(): auto_turn = false; turn += TAU / ANGLES)
	btn_bench = _btn(row, "BENCH", _start_bench)

func _btn(parent: Control, text: String, cb: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(0, 44)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.pressed.connect(cb)
	parent.add_child(b)
	return b

func _start_bench() -> void:
	benching = true
	bench_step = 0
	results.clear()
	_begin_step()

func _begin_step() -> void:
	# steps 0..4 = BAKED at each count, 5..9 = LIVE at each count
	live = bench_step >= BENCH_COUNTS.size()
	count = BENCH_COUNTS[bench_step % BENCH_COUNTS.size()]
	bench_time = 0.0
	bench_frames = 0
	bench_worst = 0.0
	draw_us = 0

func _process(delta: float) -> void:
	t += delta
	if auto_turn:
		turn += delta * 1.2
	if benching:
		bench_time += delta
		bench_frames += 1
		bench_worst = maxf(bench_worst, delta)
		if bench_time >= BENCH_SECS:
			results.append("%s x%d: %.0f fps, worst %.0f ms, _draw %.2f ms" % ["LIVE " if live else "BAKED", count, bench_frames / bench_time, bench_worst * 1000.0, draw_us / 1000.0 / bench_frames])
			print(results[-1])
			bench_step += 1
			if bench_step >= BENCH_COUNTS.size() * 2:
				benching = false
				count = 1
				live = false
			else:
				_begin_step()
	btn_live.text = "LIVE" if live else "BAKED"
	btn_auto.text = "AUTO" if auto_turn else "MAN"
	btn_elev.text = "%d°" % int(ELEVS[elev_i])
	btn_bench.text = "..." if benching else "BENCH"
	hud.text = "%d fps | %s x%d | bake %d ms (%d angles)\n%s | %s\nframe %dx%d  slices %d  _draw %.2f ms" % [
		Engine.get_frames_per_second(), "LIVE slices (cost test)" if live else "BAKED atlas", count, bake_ms, ANGLES,
		OS.get_name(), RenderingServer.get_video_adapter_name(), bake["frame"].x, bake["frame"].y, model.h, last_draw_ms]
	res_label.text = "\n".join(results)
	queue_redraw()

func _draw() -> void:
	var t0 := Time.get_ticks_usec()
	_draw_scene()
	last_draw_ms = (Time.get_ticks_usec() - t0) / 1000.0
	if benching:
		draw_us += Time.get_ticks_usec() - t0

func _draw_scene() -> void:
	draw_rect(Rect2(0, 0, 390, 844), Color("1b1f3a"))
	draw_rect(Rect2(0, 430, 390, 414), Color("3b3a4a"))
	for i in 12: # squashed stone tiles so the tilt reads
		var y := 430.0 + i * i * 3.2
		draw_line(Vector2(0, y), Vector2(390, y), Color("4a495c"), 1.0)
	if count == 1:
		_draw_ninja(Vector2(195, 560), 7, turn)
		_draw_ninja(Vector2(80, 700), 3, turn + PI * 0.5)
		_draw_ninja(Vector2(310, 700), 3, turn - PI * 0.5)
	else:
		var cols := int(ceil(sqrt(count * 390.0 / 330.0)))
		var rows := int(ceil(float(count) / cols))
		for n in count:
			var p := Vector2(390.0 * (n % cols + 0.5) / cols, 450.0 + 330.0 * (n / cols + 0.5) / rows)
			_draw_ninja(p, scale_px, turn + n * 0.37)

# pos = ground point under the ninja
func _draw_ninja(pos: Vector2, sc: int, ang: float) -> void:
	if live:
		var s: float = bake["s"]
		var c: float = bake["c"]
		var ct := cos(ang)
		var st := sin(ang)
		var xa := Vector2(ct, s * st) * sc
		var ya := Vector2(-st, s * ct) * sc
		for z in model.h:
			draw_set_transform_matrix(Transform2D(xa, ya, pos + Vector2(0, -z * c * sc)))
			draw_texture_rect_region(slice_tex, Rect2(-model.w / 2.0, -model.l / 2.0, model.w, model.l), Rect2(z * model.w, 0, model.w, model.l))
		draw_set_transform_matrix(Transform2D.IDENTITY)
	else:
		var a := posmod(roundi(ang / TAU * ANGLES), ANGLES)
		var f: Vector2i = bake["frame"]
		var pv: Vector2 = bake["pivot"]
		draw_texture_rect_region(atlas_tex, Rect2(pos - pv * sc, Vector2(f) * sc), Rect2(a * f.x, 0, f.x, f.y))
