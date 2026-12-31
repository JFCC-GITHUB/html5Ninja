# Loads the baked atlases and draws stacked models on any CanvasItem. Shared by the scene and the cast.
extends RefCounted

var models: Dictionary
var atlas := {}
var slices := {}
var elev := 0.0
var sin_e := 0.0
var cos_e := 0.0

func _init() -> void:
	var meta: Dictionary = (load("res://art/stacks.json") as JSON).data
	models = meta.models
	elev = meta.elev
	sin_e = sin(deg_to_rad(elev))
	cos_e = cos(deg_to_rad(elev))
	for n: String in models:
		atlas[n] = load("res://art/%s.png" % n)
		if ResourceLoader.exists("res://art/%s_slices.png" % n):
			slices[n] = load("res://art/%s_slices.png" % n)

# One still frame as a texture, for icons in the UI.
func icon(kind: String, ang: float) -> AtlasTexture:
	var m: Dictionary = models[kind]
	var tex := AtlasTexture.new()
	tex.atlas = atlas[kind]
	tex.region = Rect2(posmod(roundi(ang / TAU * m.angles), int(m.angles)) * m.fw, 0, m.fw, m.fh)
	return tex

# Walk pose after moving `travel` pixels forwards at draw scale `sc`: tied to distance, so planted feet stay put.
func walk_pose(kind: String, travel: float, sc: int) -> int:
	return 1 + posmod(floori(travel / (models[kind].step * sc)), 8)

# pos = the ground point under the model
func draw(ci: CanvasItem, kind: String, pos: Vector2, sc: int, ang: float, pose := 0, tint := Color.WHITE) -> void:
	var m: Dictionary = models[kind]
	var a := posmod(roundi(ang / TAU * m.angles), int(m.angles))
	ci.draw_texture_rect_region(atlas[kind], Rect2(pos.round() - Vector2(m.px, m.py) * sc, Vector2(m.fw, m.fh) * sc),
		Rect2(a * m.fw, mini(pose, int(m.poses) - 1) * m.fh, m.fw, m.fh), tint)

# Death: the slices come apart, each flying its own way. Slices fade by dropping out, not by blending.
func draw_breaking(ci: CanvasItem, kind: String, pos: Vector2, sc: int, facing: float, age: float) -> void:
	var m: Dictionary = models[kind]
	for z in int(m.h):
		var r := fposmod(sin(z * 12.9898) * 43758.5453, 1.0) # fixed per slice
		if age > 0.35 + r * 0.55:
			continue
		var ang := facing + (r - 0.5) * 9.0 * age
		var o := pos + Vector2((r - 0.5) * 60.0 * age, -(z * (cos_e + age * 1.6)) + 70.0 * age * age * r) * sc
		ci.draw_set_transform_matrix(Transform2D(Vector2(cos(ang), sin_e * sin(ang)) * sc, Vector2(-sin(ang), sin_e * cos(ang)) * sc, o))
		ci.draw_texture_rect_region(slices[kind], Rect2(-m.w / 2.0, -m.l / 2.0, m.w, m.l), Rect2(z * m.w, 0, m.w, m.l))
	ci.draw_set_transform_matrix(Transform2D.IDENTITY)
