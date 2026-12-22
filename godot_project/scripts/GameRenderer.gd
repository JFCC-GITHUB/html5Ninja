# GameRenderer.gd
# Draws the play field as sprite stacks seen from 40 degrees above. Game rules live in Main (`g`);
# this only owns what is purely visual (turning, the sky, things flying apart).
class_name GameRenderer
extends Node2D

const StackSet := preload("res://scripts/StackSet.gd")
const StackScene := preload("res://scripts/StackScene.gd")

const RIGHT := -PI / 4.0 # facing along the lane, turned a little to the viewer so the face shows
const LEFT := PI / 4.0
const TOWER_ANGLE := TAU / 12.0
const TOWER_BACK := 20.0 # the tower stands this far behind the lane, so the ninja passes in front
# Whole-number scales chosen so each body is about as wide as its hitbox in Config.
const PLAYER_SCALE := 3
const TOWER_SCALE := 3
const SHURIKEN_SCALE := 2
const ENEMY_SCALE := {"NORMAL": 3, "FAST": 3, "TANK": 3, "SHADOW": 3, "BOSS": 4}
const BREAK_SECS := 0.9
const FLASH_SECS := 0.08

var g # Main
var stacks := StackSet.new()
var scene := StackScene.new(stacks)
var t := 0.0
var moon := 0.0 # 0 dusk .. 1 blood moon
var player_angle := RIGHT
var breaking: Array[Dictionary] = []

func reset() -> void:
	breaking.clear()
	player_angle = RIGHT

func tick(delta: float) -> void:
	scene.layout(Vector2(g.view_width, g.view_height), roundf(g.ground_y))
	if g.state != g.GameState.PAUSED:
		t += delta
		var boss: bool = g.state != g.GameState.MENU and g.enemies.any(func(e): return e["type"] == "BOSS")
		moon = move_toward(moon, 1.0 if boss else 0.0, delta * 0.7)
		if not g.player.is_empty():
			player_angle = move_toward(player_angle, RIGHT if g.player["facing"] == "right" else LEFT, delta * 16.0)
		for b in breaking:
			b.age += delta
		breaking = breaking.filter(func(b): return b.age < BREAK_SECS)
	queue_redraw()

func break_enemy(e: Dictionary) -> void:
	_break(e["type"].to_lower(), _feet(e), ENEMY_SCALE[e["type"]], _enemy_angle(e))

func break_player() -> void:
	_break("ninja", _feet(g.player), PLAYER_SCALE, player_angle)

func break_tower() -> void:
	_break("tower", _feet(g.tower) - Vector2(0, TOWER_BACK), TOWER_SCALE, TOWER_ANGLE)

func _break(kind: String, pos: Vector2, sc: int, ang: float) -> void:
	breaking.append({"kind": kind, "pos": pos, "sc": sc, "ang": ang, "age": 0.0})

func _feet(e: Dictionary) -> Vector2:
	return Vector2(e["x"] + e["width"] / 2.0, e["y"] + e["height"])

func _enemy_angle(e: Dictionary) -> float:
	return RIGHT if e["vx"] > 0 else LEFT

# standing, left step, standing, right step
func _walk(phase: float) -> int:
	return [0, 1, 0, 2][posmod(int(phase), 4)]

func _draw() -> void:
	var f: Font = g.custom_font if g.custom_font else ThemeDB.fallback_font
	scene.draw_back(self, t, moon)
	if g.state == g.GameState.MENU:
		scene.draw_front(self, t, moon)
		draw_rect(Rect2(0, 0, g.view_width, g.view_height), Color(0.02, 0.02, 0.06, 0.5))
		return

	if g.selected_mode == "DEFENSE" and not g.tower.is_empty() and g.tower["hp"] > 0:
		stacks.draw(self, "tower", _feet(g.tower) - Vector2(0, TOWER_BACK), TOWER_SCALE, TOWER_ANGLE)
	for e in g.enemies:
		var flash: bool = g.game_time - e.get("hit_at", -1.0) < FLASH_SECS
		stacks.draw(self, e["type"].to_lower(), _feet(e), ENEMY_SCALE[e["type"]], _enemy_angle(e),
			_walk(absf(e["x"]) / (e["width"] * 0.4)), Color(4, 4, 4) if flash else Color.WHITE)
	if not g.player.is_empty() and g.player["hp"] > 0:
		_draw_player()
	for s in g.shurikens:
		stacks.draw(self, "shuriken", Vector2(s["x"], s["y"]) + Vector2.ONE * s["size"] / 2.0, SHURIKEN_SCALE, t * 18.0)
	for a in g.tower_arrows:
		draw_set_transform(Vector2(a["x"], a["y"]), Vector2(a["vx"], a["vy"]).angle(), Vector2.ONE)
		draw_texture_rect(g.tex_arrow, Rect2(-18, -4.5, 36, 9), false)
	draw_set_transform(Vector2.ZERO)
	for b in breaking:
		stacks.draw_breaking(self, b.kind, b.pos, b.sc, b.ang, b.age)
	scene.draw_front(self, t, moon)

	for e in g.enemies:
		if e["maxHp"] > 1:
			var top: float = _feet(e).y - stacks.models[e["type"].to_lower()].py * ENEMY_SCALE[e["type"]] + 8.0
			var hp_pct = clamp(float(e["hp"]) / float(e["maxHp"]), 0.0, 1.0)
			draw_rect(Rect2(e["x"], top, e["width"], 4), Color("#000000"))
			draw_rect(Rect2(e["x"], top, e["width"] * hp_pct, 4), Color("#2ecc71"))
	for p in g.particles:
		draw_rect(Rect2(p["x"], p["y"], 4, 4), p["color"])
	for ft in g.floating_texts:
		var c = ft["color"]
		c.a = clamp(ft["life"], 0.0, 1.0)
		draw_string(f, Vector2(ft["x"] - 60, ft["y"]), ft["text"], HORIZONTAL_ALIGNMENT_CENTER, 120, 14, c)

	if g.state == g.GameState.PLAYING:
		_draw_touch_controls(f)

func _draw_player() -> void:
	var inv: float = g.player["invincibleTimer"]
	if not (inv > 0.0 and fmod(inv * 10.0, 1.0) > 0.5):
		stacks.draw(self, "ninja", _feet(g.player), PLAYER_SCALE, player_angle, _walk(t * 10.0) if g.player["moving"] else 0)
	if not g.is_sword_attacking:
		return
	# The slash lies flat in the world, so it is squashed by the camera tilt; its reach along the lane is the real range.
	var reach: float = g._get_sword_range()
	draw_set_transform(_feet(g.player) - Vector2(0, 34), 0.0, Vector2(1.0, stacks.sin_e))
	if g.selected_difficulty == "GOD":
		draw_circle(Vector2.ZERO, reach, Color(1, 0.8, 0.2, 0.35))
	else:
		var from := -PI / 3.0 if g.player["facing"] == "right" else PI - PI / 3.0
		var done: float = clampf(1.0 - g.sword_attack_timer / (Config.PLAYER["SWORD_DURATION_MS"] / 1000.0) + 0.35, 0.0, 1.0)
		draw_arc(Vector2.ZERO, reach - 4.0, from, from + done * TAU / 3.0, 20, Color(1, 0.75, 0.25, 0.9), 8.0)
		draw_arc(Vector2.ZERO, reach - 12.0, from, from + done * TAU / 3.0, 20, Color(1, 0.95, 0.7, 0.55), 8.0)
	draw_set_transform(Vector2.ZERO)

func _draw_touch_controls(f: Font):
	var u = Config.UI_TEXT[g.current_lang]
	var c = g._touch_circle_center()
	var r = g._sword_radius()
	var pad_r = clamp(g.view_width * 0.13, 40.0, 60.0)
	var lc = Vector2(g.view_width * 0.2, c.y)
	var rc = Vector2(g.view_width * 0.8, c.y)
	var label_col = Color(0.8, 0.83, 0.85, 0.9)

	for pad in [[lc, g.key_left, -1.0, u["touch_left"]], [rc, g.key_right, 1.0, u["touch_right"]]]:
		var pc: Vector2 = pad[0]
		var on: bool = pad[1]
		var dir: float = pad[2]
		draw_circle(pc, pad_r, Color(0.16, 0.5, 0.73, 0.55 if on else 0.28))
		draw_arc(pc, pad_r, 0, TAU, 48, Color(1, 1, 1, 0.45), 3.0)
		draw_colored_polygon(PackedVector2Array([
			pc + Vector2(dir * pad_r * 0.3, 0),
			pc + Vector2(-dir * pad_r * 0.25, -pad_r * 0.35),
			pc + Vector2(-dir * pad_r * 0.25, pad_r * 0.35)]), Color(1, 1, 1, 0.92))
		draw_string(f, pc + Vector2(-100, pad_r + 26), pad[3], HORIZONTAL_ALIGNMENT_CENTER, 200, 16, label_col)

	draw_circle(c, r, Color(0.75, 0.22, 0.17, 0.75 if g.sword_held else 0.5))
	draw_arc(c, r, 0, TAU, 48, Color(1, 0.6, 0.55, 0.7), 3.0)
	draw_string(f, c + Vector2(-r, 7), u["touch_sword"], HORIZONTAL_ALIGNMENT_CENTER, r * 2.0, 18, Color.WHITE)
