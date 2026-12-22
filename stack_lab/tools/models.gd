# Every phase-1 character as code. Colours follow the 2D art in godot_project/art/.
# pose: 0 standing, 1 / -1 the two halves of a walk.
extends RefCounted

const StackModel := preload("res://scripts/StackModel.gd")
const NAMES := ["ninja", "normal", "fast", "tank", "shadow", "boss", "shuriken", "tower", "bamboo", "sakura", "pine", "lantern", "torii", "rock"]
const PROPS := ["bamboo", "sakura", "pine", "lantern", "torii", "rock"] # scenery never turns, so it gets few angles

static func poses(name: String) -> Array:
	return [0] if name in ["shuriken", "tower", "sakura", "pine", "lantern", "torii", "rock"] else [0, 1, -1]

static func build(name: String, pose: int) -> StackModel:
	match name:
		"ninja": return _ninja(pose)
		"normal": return _normal(pose)
		"fast": return _fast(pose)
		"tank": return _tank(pose)
		"shadow": return _shadow(pose)
		"boss": return _boss(pose)
		"shuriken": return _shuriken()
		"tower": return _tower()
		"bamboo": return _bamboo(pose)
		"sakura": return _sakura()
		"pine": return _pine()
		"lantern": return _lantern()
		"torii": return _torii()
		_: return _rock()

static func _model(w: int, l: int, h: int, colors: Array) -> StackModel:
	var m := StackModel.new(w, l, h)
	for c: String in colors:
		m.palette.append(Color(c))
	return m

# Legs up to z = lh, torso up to tz, arms swinging against the legs.
static func _body(m: StackModel, pose: int, lh: int, tz: int, tw: int, td: int, pants: int, boots: int, suit: int, sleeve: int, glove: int) -> void:
	for s: int in [-1, 1]:
		var o := s * pose * 2
		m.box(s, s * (tw - 1), o - 1, o + 1, 0, lh, pants)
		m.box(s, s * (tw - 1), o - 1, o + 2, 0, 1, boots)
		m.box(s * (tw + 1), s * (tw + 2), -s * pose - 1, -s * pose + 1, tz - 7, tz, sleeve)
		m.box(s * (tw + 1), s * (tw + 2), -s * pose - 1, -s * pose + 1, tz - 8, tz - 6, glove)
	m.box(-tw, tw, -td, td, lh + 1, tz, suit)

# Face slit and eyes, two cells deep (a one-cell face can fall between two pixel rows) and wrapped
# round the corners so it still reads from the side. hw / f = head half width / front.
static func _face(m: StackModel, hw: int, f: int, z0: int, z1: int, c: int, eye0: int, eye1: int, ez0: int, ez1: int, eye: int) -> void:
	m.box(1 - hw, hw - 1, f - 1, f, z0, z1, c)
	for s: int in [-1, 1]:
		m.box(s * hw, s * hw, f - 2, f - 1, z0, z1, c)
		m.box(s * eye0, s * eye1, f - 1, f, ez0, ez1, eye)

static func _ninja(pose: int) -> StackModel:
	var m := _model(15, 11, 30, ["2f4a8a", "1f3264", "f0c39a", "e23b3b", "f2c230", "aab4bd", "14141f", "7a4a2a"])
	_body(m, pose, 7, 16, 4, 2, 2, 6, 1, 1, 6)
	m.box(0, 0, 2, 2, 11, 16, 2)            # jacket seam
	m.box(-4, 4, -2, 2, 8, 9, 5)            # gold sash
	m.box(2, 3, 3, 3, 4, 8, 4)              # its red end
	m.round_box(-4, 4, -4, 4, 18, 28, 1)    # hood
	m.round_box(-3, 3, -3, 3, 29, 29, 1)
	_face(m, 4, 4, 21, 24, 3, 2, 2, 22, 23, 7)
	m.round_box(-5, 5, -5, 5, 25, 26, 0)
	m.round_box(-4, 4, -4, 4, 25, 26, 4)    # headband
	m.box(-1, 1, 4, 4, 25, 26, 6)           # its steel plate
	m.box(-1, 1, -5, -5, 22, 26, 4)         # knot tails
	m.round_box(-4, 4, -3, 3, 16, 17, 4)    # scarf
	m.box(-2, 0, -4, -3, 11, 16, 4)
	for t in 13:                            # sword across the back
		m.put(5 - t * 10 / 13, -3, 19 - t, 8 if t > 3 else 5)
	return m

static func _normal(pose: int) -> StackModel:
	var m := _model(15, 11, 28, ["b03038", "6e1c22", "d8b066", "aab4bd", "15151f", "ffffff", "e24444"])
	_body(m, pose, 6, 15, 4, 2, 2, 4, 1, 1, 4)
	m.box(-4, 4, -2, 2, 7, 8, 3)
	m.round_box(-4, 4, -4, 4, 16, 26, 7)
	m.round_box(-3, 3, -3, 3, 27, 27, 7)
	_face(m, 4, 4, 18, 22, 5, 2, 2, 20, 21, 6)
	return m

static func _fast(pose: int) -> StackModel:
	var m := _model(13, 17, 28, ["d9b310", "8f7408", "ff9a2e", "3f566b", "15151f", "ffffff"])
	m.lean = 0.16
	_body(m, pose * 2, 8, 16, 3, 1, 2, 4, 1, 1, 4)
	m.box(-3, 3, -1, 1, 9, 9, 5)
	m.round_box(-3, 3, -3, 3, 18, 26, 1)
	m.round_box(-2, 2, -2, 2, 27, 27, 1)
	_face(m, 3, 3, 20, 23, 5, 1, 1, 21, 22, 6)
	m.round_box(-3, 3, -2, 2, 16, 17, 3)
	for t in 7:                             # scarf streaming behind
		m.box(-1, 1, -3 - t, -3 - t, 16 + t / 3, 17 + t / 3, 3)
	return m

static func _tank(pose: int) -> StackModel:
	var m := _model(19, 13, 32, ["8a44b0", "4d2466", "aab4bd", "6b7a88", "f2c230", "15151f", "ff4a4a"])
	_body(m, pose, 6, 17, 6, 4, 2, 4, 1, 3, 3)
	m.box(-6, 6, -4, 4, 8, 9, 4)
	m.box(-3, 3, 5, 5, 10, 16, 3)           # breastplate
	for s: int in [-1, 1]:
		m.box(s * 6, s * 9, -3, 3, 15, 19, 3) # pauldrons
	m.round_box(-5, 5, -5, 5, 18, 28, 3)
	m.round_box(-4, 4, -4, 4, 29, 29, 3)
	_face(m, 5, 5, 21, 24, 6, 2, 3, 22, 23, 7)
	m.box(0, 0, -5, 4, 29, 31, 5)           # crest
	return m

static func _shadow(pose: int) -> StackModel:
	var m := _model(15, 13, 29, ["33475a", "1c2833", "15151f", "7fd0ff"])
	for z in 18:                            # robe: narrows upwards, ragged hem that sways
		var r := 5 - z / 6
		m.round_box(-r - 1, r + 1, -r, r, z, z, 1)
	for x in range(-6, 7):
		for y in range(-5, 6):
			if posmod(x + y * 2 + pose, 3) == 0:
				m.box(x, x, y, y, 0, 2, 0)
	for s: int in [-1, 1]:
		m.box(s * 4, s * 6, 0, 2, 9, 15, 2)
	m.round_box(-4, 4, -4, 4, 17, 27, 1)
	m.round_box(-3, 3, -3, 3, 28, 28, 1)
	_face(m, 4, 4, 19, 23, 3, 2, 3, 21, 22, 4)
	return m

static func _boss(pose: int) -> StackModel:
	var m := _model(23, 15, 42, ["c9a21a", "7d2323", "f5dc78", "7a5f0a", "c93328", "15151f", "ffd21f", "f2f2ea", "7a4a2a"])
	_body(m, pose, 8, 21, 6, 4, 2, 4, 1, 1, 2)
	for z in [13, 16, 19]:                  # lamellar armour rows
		m.box(-6, 6, -4, 4, z, z, 4)
	m.box(-6, 6, -4, 4, 9, 10, 2)
	for s: int in [-1, 1]:
		m.box(s * 6, s * 10, -3, 3, 18, 23, 3)
	m.round_box(-6, 6, -6, 6, 22, 33, 5)
	m.round_box(-5, 5, -5, 5, 34, 34, 5)
	_face(m, 6, 6, 27, 30, 6, 2, 4, 28, 29, 7)
	m.box(-3, 3, 5, 6, 24, 25, 6)
	for s: int in [-1, 1]:
		m.box(s * 2, s * 2, 5, 6, 24, 26, 8)  # fangs
		m.box(s * 5, s * 6, 1, 2, 32, 35, 8)  # horns
		m.box(s * 7, s * 8, 1, 2, 34, 38, 8)
		m.box(s * 8, s * 8, 1, 2, 39, 41, 8)
	for t in 24:                            # great sword on the back
		m.box(8 - t * 15 / 24, 9 - t * 15 / 24, -6, -5, 27 - t, 28 - t, 9)
	return m

static func _shuriken() -> StackModel:
	var m := _model(13, 13, 3, ["c3cbd2", "8893a0"])
	m.shadow = false # it flies
	for x in range(-6, 7):
		for y in range(-6, 7):
			var a := mini(absi(x), absi(y))
			var b := maxi(absi(x), absi(y))
			if b <= 6 and a <= (6 - b) / 2 + int(b < 4) and b > 1:
				m.box(x, x, y, y, 0, 2, 1 if b > 3 else 2)
	return m

static func _tower() -> StackModel:
	var m := _model(31, 31, 64, ["4a6580", "2b3d50", "c93a2b", "e8791a", "15151f", "f2c230", "ffd98a", "8e2219"])
	var z := 0
	for tier in 3:
		var r := 11 - tier * 2
		var wall := 16 if tier == 0 else 12
		m.box(-r, r, -r, r, z, z + wall - 1, 1)
		for sx: int in [-1, 1]:
			for sy: int in [-1, 1]:         # corner posts
				m.box(sx * r, sx * r, sy * r, sy * r, z, z + wall - 1, 2)
		if tier == 0:
			for t: int in [-1, 1]:          # door on the front, windows on the sides
				m.box(t, t * 4, r, r, 0, 10, 4)
				m.box(t * r, t * r, -3, 3, 6, 11, 7)
			m.box(0, 0, r, r, 0, 10, 5)
		else:
			for t: int in [-1, 1]:
				m.box(-3, 3, t * r, t * r, z + 2, z + 6, 7)
				m.box(t * r, t * r, -3, 3, z + 2, z + 6, 7)
		z += wall
		var steps := 7 if tier == 2 else 5
		for s in steps:                     # roof: dark and light tile rows, gold corner ridges
			var e := r + 4 - s - (maxi(0, s - 2) if tier == 2 else 0)
			m.box(-e, e, -e, e, z + s, z + s, 8 if s % 2 == 0 else 3)
			for tx: int in [-1, 1]:
				for ty: int in [-1, 1]:
					m.put(tx * e, ty * e, z + s, 6)
		z += steps
	m.box(0, 0, 0, 0, z, m.h - 1, 6)
	return m

# --- scenery -----------------------------------------------------------------

static func _hash(a: int, b: int, c: int) -> float:
	return fposmod(sin(a * 12.9898 + b * 78.233 + c * 37.719) * 43758.5453, 1.0)

# A lump of leaves: a flattened ball with a rough edge, mixing two colours.
static func _leaves(m: StackModel, cx: int, cy: int, cz: int, r: float, rz: float, c1: int, c2: int) -> void:
	for x in range(floori(-r), ceili(r) + 1):
		for y in range(floori(-r), ceili(r) + 1):
			for z in range(floori(-rz), ceili(rz) + 1):
				var d := (x * x + y * y) / (r * r) + z * z / (rz * rz)
				if d + _hash(x + cx, y + cy, z + cz) * 0.35 < 1.1:
					m.put(cx + x, cy + y, cz + z, c2 if _hash(x + cx, (z + cz) / 2, y + cy) > 0.72 else c1)

# pose sways the tops to the left / right.
static func _bamboo(pose: int) -> StackModel:
	var m := _model(23, 17, 54, ["5f9a3f", "a9c95a", "3f7a3a", "6fae48"])
	for s: Array in [[-6, -3, 44], [-2, 3, 51], [3, -4, 48], [6, 2, 40], [0, -1, 36]]:
		var top: int = s[2]
		for z in top:
			var x: int = s[0] + roundi(pose * 2.0 * z * z / (54.0 * 54.0))
			m.box(x, x + 1, s[1], s[1] + 1, z, z, 2 if z % 8 == 7 else 1)
			if z > top * 0.45 and z % 5 == 0: # leaf sprays
				var side := 1 if (z / 5) % 2 == 0 else -1
				for t in 5:
					m.box(x + side * t, x + side * t, s[1] - 1, s[1] + 1, z + 1 - t / 2, z + 2 - t / 2, 3 if t % 2 == 0 else 4)
		_leaves(m, s[0] + roundi(pose * 2.0), s[1], top - 1, 3.0, 3.0, 4, 3)
	return m

static func _sakura() -> StackModel:
	var m := _model(35, 29, 44, ["5a3a34", "f2a0bf", "ffd0de", "d9779f"])
	m.box(-1, 1, -1, 1, 0, 20, 1)
	for t in 9:
		m.box(2 + t / 2, 3 + t / 2, 0, 1, 14 + t, 15 + t, 1)
		m.box(-3 - t / 2, -2 - t / 2, 0, 1, 12 + t, 13 + t, 1)
	_leaves(m, -8, 0, 26, 8.5, 6.0, 2, 4)
	_leaves(m, 8, 1, 28, 8.5, 6.0, 2, 4)
	_leaves(m, 0, -3, 34, 10.0, 7.0, 2, 3)
	_leaves(m, 1, 6, 25, 7.0, 5.0, 2, 3)
	return m

static func _pine() -> StackModel:
	var m := _model(27, 25, 52, ["4d3630", "2f5a4a", "3f7558"])
	m.box(-1, 1, -1, 1, 0, 46, 1)
	for p: Array in [[-3, 1, 15, 9.0], [3, -1, 24, 8.5], [-2, 0, 33, 7.0], [1, 0, 41, 5.0], [0, 0, 47, 3.0]]:
		_leaves(m, p[0], p[1], p[2], p[3], 3.0, 2, 3)
	return m

static func _lantern() -> StackModel:
	var m := _model(11, 11, 24, ["8d8a9c", "6c687e", "ffd98a", "ffb347"])
	m.box(-4, 4, -4, 4, 0, 2, 2)
	m.box(-1, 1, -1, 1, 3, 10, 1)
	m.box(-3, 3, -3, 3, 11, 12, 2)
	m.box(-3, 3, -3, 3, 13, 17, 1)
	m.box(-2, 2, -3, 3, 13, 16, 3)          # the lit window, open on all four sides
	m.box(-3, 3, -2, 2, 13, 16, 3)
	m.box(-5, 5, -5, 5, 18, 18, 2)
	m.box(-4, 4, -4, 4, 19, 19, 1)
	m.box(-2, 2, -2, 2, 20, 21, 1)
	m.box(0, 0, 0, 0, 22, 23, 2)
	return m

static func _torii() -> StackModel:
	var m := _model(47, 9, 44, ["d8402c", "1d1a28", "a82c22", "f2c230"])
	for s: int in [-1, 1]:
		m.box(s * 14, s * 17, -1, 2, 0, 36, 1)
		m.box(s * 13, s * 18, -2, 3, 0, 4, 2)
	m.box(-19, 19, -1, 1, 26, 29, 1)        # lower beam
	m.box(-1, 1, 0, 2, 29, 36, 4)           # name plate
	m.box(-21, 21, -2, 2, 36, 38, 1)
	for x in range(-23, 24):                # black top beam, curving up at the ends
		var up := maxi(0, (absi(x) - 14) / 4)
		m.box(x, x, -3, 3, 39 + up, 41 + up, 2)
	return m

static func _rock() -> StackModel:
	var m := _model(17, 13, 9, ["7d7a8e", "5d7a4a"])
	_leaves(m, -2, 0, 1, 6.0, 6.0, 1, 1)
	_leaves(m, 4, 1, 0, 4.0, 4.0, 1, 1)
	_leaves(m, -2, -1, 6, 4.0, 1.5, 2, 1)   # moss
	return m
