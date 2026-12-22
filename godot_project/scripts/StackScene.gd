# The dusk courtyard. draw_back() goes under the characters, draw_front() over them.
# Laid out from the view size and the lane's ground line, so it fits portrait and landscape.
# moon: 0 = dusk, 1 = blood moon (boss); in between the sun sets and the sky changes band by band.
extends RefCounted

const StackSet := preload("res://scripts/StackSet.gd")
const DUSK := ["140f33", "1f1642", "2e1c54", "452762", "63306c", "8c3b6c", "c2545c", "e8794f"]
const BLOOD := ["0a0612", "16081a", "260a22", "3a0c28", "54102c", "741830", "962433", "b83a36"]
const PETALS := 26
const FRONT_EDGE := 56.0 # from the lane's ground line down to the top of the stone wall

var stacks: StackSet
var tex := {}
var size := Vector2.ZERO
var lane_y := 0.0
var horizon := 0.0
var props: Array[Array] = [] # [y, kind, x, angle, tint, scale], back to front
var stars: PackedVector2Array

func _init(stacks_: StackSet) -> void:
	stacks = stacks_
	for n in ["far", "mid", "near", "far_moon", "mid_moon", "near_moon", "sun", "moon", "clouds", "grass", "path", "wall", "dither"]:
		tex[n] = load("res://art/bg_%s.png" % n)

static func _h(a: float, b: float) -> float:
	return fposmod(sin(a * 91.7 + b * 47.3) * 43758.5453, 1.0)

func layout(size_: Vector2, lane_y_: float) -> void:
	if size == size_ and lane_y == lane_y_:
		return
	size = size_
	lane_y = lane_y_
	horizon = roundf(lane_y - clampf(size.y * 0.2, 104.0, 168.0))
	stars.clear()
	for i in int(size.x * horizon / 3500.0):
		stars.append(Vector2(_h(i, 1), _h(i, 2) * 0.6) * Vector2(size.x, horizon))
	props.clear()
	var mid := size.x / 2.0
	var far_tint := Color(0.62, 0.52, 0.72) # haze: the far row is darker and more purple
	var x := -10.0
	var i := 0
	while x < size.x + 30.0: # far tree line
		props.append([horizon + 14.0 + _h(i, 3) * 12.0, "pine" if _h(i, 4) < 0.6 else "bamboo", x, _h(i, 5) * TAU, far_tint, 2])
		x += 34.0 + _h(i, 6) * 26.0
		i += 1
	# main row, mirrored from the edges inwards; the middle stays clear for the tower
	var back := lane_y - 46.0
	for s: int in [-1, 1]:
		var edge := 0.0 if s < 0 else size.x
		props.append([back - 14.0, "bamboo", edge - s * 4.0, 1.0 * s, Color.WHITE, 3])
		props.append([back - 34.0, "bamboo", edge - s * 40.0, 2.5, Color(0.85, 0.8, 0.9), 2])
		props.append([lane_y + 50.0, "lantern", edge - s * 78.0, 0.0, Color.WHITE, 2])
	props.append([back - 22.0, "torii", mid - minf(mid - 72.0, 250.0), 0.0, Color.WHITE, 3])
	props.append([back - 16.0, "sakura", mid + minf(mid - 62.0, 240.0), 0.0, Color.WHITE, 3])
	if mid > 500.0: # landscape has room for more
		props.append([back - 24.0, "sakura", mid - 440.0, 2.0, Color.WHITE, 3])
		props.append([back - 20.0, "pine", mid + 420.0, 1.0, Color.WHITE, 3])
	props.append([lane_y + 48.0, "rock", 26.0, 0.5, Color.WHITE, 2])
	props.append([lane_y + 50.0, "rock", size.x - 34.0, 3.0, Color.WHITE, 2])
	props.sort_custom(func(a, b): return a[0] < b[0])

func _tile(ci: CanvasItem, name: String, y: float, h: float, tint := Color.WHITE) -> void:
	ci.draw_texture_rect(tex[name], Rect2(0, y, size.x, h), true, tint)

func draw_back(ci: CanvasItem, t: float, moon: float) -> void:
	var band := horizon / 8.0
	for b in 8:
		var c := _band(b, moon)
		ci.draw_rect(Rect2(0, floorf(b * band), size.x, ceilf(band) + 1.0), c)
		if b > 0:
			_tile(ci, "dither", floorf(b * band) - 16.0, 16.0, c)
	for i in stars.size():
		if int(t * 1.5 + i) % 7 != 0: # twinkle
			ci.draw_rect(Rect2(stars[i].round(), Vector2(2, 2)), Color("e8dcff"))
	var disc_y := horizon - 128.0
	ci.draw_texture(tex.sun, Vector2(size.x / 2.0 - 80.0, disc_y - 80.0 + moon * 260.0).round())
	if moon > 0.0:
		ci.draw_texture(tex.moon, Vector2(size.x / 2.0 - 68.0, disc_y - 68.0 + (1.0 - moon) * 260.0).round())
	var drift := roundf(fposmod(t * 3.0, 512.0) / 2.0) * 2.0
	ci.draw_texture_rect(tex.clouds, Rect2(drift - 512.0, horizon - 200.0, size.x + 1024.0, 120.0), true, Color.WHITE.lerp(Color(0.8, 0.3, 0.4), moon))
	for r: Array in [["far", 0.3], ["mid", 0.5], ["near", 0.7]]:
		var tx: Texture2D = tex[r[0] + ("_moon" if moon > r[1] else "")]
		ci.draw_texture_rect(tx, Rect2(0, horizon - tx.get_height() + 4.0, size.x, tx.get_height()), true)
	var ground := Color.WHITE.lerp(Color(0.85, 0.55, 0.6), moon)
	_tile(ci, "grass", horizon, lane_y + FRONT_EDGE - horizon, ground)
	ci.draw_set_transform(Vector2(0, horizon + 16.0), 0.0, Vector2(1, -1)) # haze thins out towards the viewer
	_tile(ci, "dither", 0.0, 16.0, Color("33224f").lerp(Color("260a1e"), moon))
	ci.draw_set_transform(Vector2.ZERO)
	_tile(ci, "path", lane_y - 36.0, 68.0, ground)
	for p in props:
		if p[0] < lane_y:
			_prop(ci, p, t, ground)

func draw_front(ci: CanvasItem, t: float, moon: float) -> void:
	var ground := Color.WHITE.lerp(Color(0.85, 0.55, 0.6), moon)
	_tile(ci, "wall", lane_y + FRONT_EDGE, 36.0, ground)
	ci.draw_rect(Rect2(0, lane_y + FRONT_EDGE + 36.0, size.x, size.y), Color("0c0a14"))
	for p in props:
		if p[0] >= lane_y:
			_prop(ci, p, t, ground)
	var fall := lane_y + 40.0 - horizon * 0.5
	for i in PETALS:
		var life := fposmod(t * (0.09 + _h(i, 7) * 0.06) + _h(i, 8), 1.0)
		var x := fposmod(_h(i, 9) * size.x + life * 170.0 + sin(t * 1.7 + i) * 14.0, size.x)
		var y := horizon * 0.5 + life * fall
		var wide := int(t * 4.0 + i) % 3 != 0 # tumbling: flat, then on edge
		ci.draw_rect(Rect2(Vector2(x, y).round(), Vector2(4, 2) if wide else Vector2(2, 4)), Color("ffb7d0") if i % 3 else Color("f08bb0"))

func _band(b: int, moon: float) -> Color:
	return Color(BLOOD[b] if moon * 8.0 > 7 - b else DUSK[b])

func _prop(ci: CanvasItem, p: Array, t: float, ground: Color) -> void:
	var pose: int = [0, 1, 0, 2][int(t * 1.3 + p[2] * 0.02) % 4] if p[1] == "bamboo" else 0
	stacks.draw(ci, p[1], Vector2(p[2], p[0]), p[5], p[3], pose, p[4] if p[1] == "lantern" else p[4] * ground) # lanterns keep their glow
