# Plays Main without a screen. Run from the repo root:
#   godot --headless --path godot_project --script ../tests/dash_combo_test.gd
extends SceneTree

const DT := 1.0 / 60.0
var m
var fails := 0

func check(ok: bool, what: String) -> void:
	print("ok   " if ok else "FAIL ", what)
	if not ok: fails += 1

# A fresh game with one dasher coming from the left and nothing else
func setup(type := "NORMAL", mode := "SLASH") -> Dictionary:
	m.selected_mode = mode
	m.selected_difficulty = "NORMAL"
	m.start_game()
	m.spawn_count = Config.DASH["EVERY"] - 1
	while m.enemies.is_empty() or m.enemies[0]["vx"] < 0 or m.enemies[0]["type"] != type:
		m.level = 8
		m.enemies.clear()
		m.spawn_count = Config.DASH["EVERY"] - 1
		m.last_dasher_time = -99.0
		m.spawn_enemy()
	m.level = 1
	m.player["facing"] = "left"
	return m.enemies[0]

func step() -> void:
	m.last_spawn_time = m.game_time # no other enemies
	m._update_game(DT)

func until(e: Dictionary, state: String) -> float:
	var secs := 0.0
	while e["dash"] != state and secs < 10.0:
		step()
		secs += DT
	return secs

func _initialize() -> void:
	m = load("res://scenes/Main.tscn").instantiate()
	root.add_child(m)
	await process_frame
	m.set_process(false)

	var e := setup()
	check(e["dash"] == "armed", "every 5th enemy is a dasher")
	until(e, "windup")
	check(e["hp"] == e["maxHp"], "shurikens bounce off before the dash")
	check(absf(until(e, "dash") - 0.6) < 0.05, "wind-up lasts 0.6 s")
	until(e, "recover")
	check(m.player["hp"] == 2, "standing still costs one heart")
	until(e, "")
	check(m.player["hp"] == 2, "no second heart while it recovers")

	e = setup()
	until(e, "windup")
	m.key_right = true
	until(e, "recover")
	m.key_right = false
	check(m.player["hp"] == 3, "backing off during the wind-up dodges")

	m.spawn_enemy()
	m.spawn_count = 99
	m.spawn_enemy()
	check(m.enemies[-1]["dash"] == "", "no second dasher within 6 s")

	e = setup("TANK")
	m.player["hp"] = 1
	until(e, "dash")
	while m._time_to_impact(e) > 0.08: step()
	m.perform_sword_attack(true)
	step()
	check(m.enemies.is_empty() and m.combo == 4, "perfect slash fells a tank and adds to the combo")
	check(m.player["hp"] == 2, "a perfect gives back one heart")
	check(m.score == 300, "below 5 in a row the score is x1")

	e = setup("TANK")
	until(e, "dash")
	while m._time_to_impact(e) > 0.08: step()
	m.perform_sword_attack(false)
	step()
	check(e["hp"] == 1 and e["dash"] == "recover" and m.player["hp"] == 3, "held key: a plain slash that still stops the dash")

	setup()
	m.enemies.clear()
	m.combo = 9
	m.combo_timer = Config.COMBO["TIME"]
	check(m.combo_mult() == 2, "combo 9 is x2")
	m.combo = 99
	check(m.combo_mult() == 4, "multiplier stops at x4")
	for i in 155: step()
	check(m.combo == 0, "combo ends when the timer runs out")

	# The original modes keep their v2.3.0 rules
	for mode in ["CLASSIC", "DEFENSE"]:
		m.selected_mode = mode
		m.start_game()
		for i in 30: m.spawn_enemy()
		check(m.enemies.all(func(en): return en["dash"] == ""), mode + ": nobody dashes")
		for en in m.enemies: en["hp"] = 0
		step()
		check(m.combo == 0, mode + ": no combo")
	var press := InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_LEFT
	press.pressed = true
	for mode in ["CLASSIC", "SLASH"]:
		m.selected_mode = mode
		m.start_game()
		m.touch_sword.gui_input.emit(press)
		check(m.is_sword_attacking == (mode == "SLASH"), mode + ": slash on touch-down only in Flash Slash")
		m.start_game()
		m.touch_sword.pressed.emit()
		check(m.is_sword_attacking == (mode == "CLASSIC"), mode + ": slash on release only in the original modes")

	print("failed: ", fails)
	quit(1 if fails else 0)
