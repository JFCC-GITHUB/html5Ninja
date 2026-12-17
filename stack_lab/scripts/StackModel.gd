# A sprite-stack model: a grid of palette indices (0 = empty), width x length x height.
# Technique (slices, per-cell shading, outline) after RayFernando1337/sprite-stack-kit (MIT);
# this is an independent GDScript implementation, no kit code is copied.
class_name StackModel
extends RefCounted

var w: int
var l: int
var h: int
var cells := PackedByteArray()
var shade := PackedByteArray() # 0 dark, 1 mid, 2 light per cell
var palette: Array[Color] = [Color.TRANSPARENT]
const OUTLINE := Color(0.05, 0.04, 0.10)

func _init(w_: int, l_: int, h_: int) -> void:
	w = w_; l = l_; h = h_
	cells.resize(w * l * h)

func idx(i: int, k: int, z: int) -> int:
	return (z * l + k) * w + i

func get_c(i: int, k: int, z: int) -> int:
	if i < 0 or k < 0 or z < 0 or i >= w or k >= l or z >= h:
		return 0
	return cells[idx(i, k, z)]

# x, y are centred (x across, y along, +y = front); mirrored in x so models stay symmetric.
func put(x: int, y: int, z: int, c: int, mirror := true) -> void:
	for sx in ([x, -x] if mirror else [x]):
		var i: int = sx + w / 2
		var k := y + l / 2
		if i >= 0 and k >= 0 and z >= 0 and i < w and k < l and z < h:
			cells[idx(i, k, z)] = c

func box(x0: int, x1: int, y0: int, y1: int, z0: int, z1: int, c: int, mirror := true) -> void:
	for x in range(x0, x1 + 1):
		for y in range(y0, y1 + 1):
			for z in range(z0, z1 + 1):
				put(x, y, z, c, mirror)

# Lit from the top-left-front: open top = light, open back/right side = dark.
func compute_shade() -> void:
	shade.resize(cells.size())
	for z in h:
		for k in l:
			for i in w:
				var s := 1
				if get_c(i, k, z + 1) == 0:
					s = 2
				elif get_c(i + 1, k, z) == 0 or get_c(i, k - 1, z) == 0:
					s = 0
				shade[idx(i, k, z)] = s

func color_at(i: int, k: int, z: int) -> Color:
	var c := cells[idx(i, k, z)]
	if c == 0:
		return Color.TRANSPARENT
	var base := palette[c]
	match shade[idx(i, k, z)]:
		0: return base.lerp(Color(0.04, 0.03, 0.14), 0.45)
		2: return base.lerp(Color.WHITE, 0.22)
		_: return base

# Bake `angles` rotations of the model, seen from `elev_deg` above the ground, into one atlas
# (frames side by side). Each slice is rotated by inverse mapping (no holes), slices are
# painted bottom to top, then a 1px outline is added. Returns {image, frame (Vector2i), pivot}.
func bake(angles: int, elev_deg: float) -> Dictionary:
	var s := sin(deg_to_rad(elev_deg))
	var c := cos(deg_to_rad(elev_deg))
	var r := int(ceil(Vector2(w, l).length() / 2.0)) + 1
	var fw := 2 * r + 3
	var fh := int(ceil(2.0 * r * s + h * c)) + 5
	var cx := fw / 2.0
	var base_y := fh - 2.5 - r * s
	var atlas := Image.create(fw * angles, fh, false, Image.FORMAT_RGBA8)
	for a in angles:
		var th := TAU * a / angles
		var ct := cos(th)
		var st := sin(th)
		var frame := Image.create(fw, fh, false, Image.FORMAT_RGBA8)
		for z in h:
			var y0 := base_y - z * c
			var py_lo := int(floor(y0 - r * s)) - 1
			var py_hi := int(ceil(y0 + r * s)) + 1
			for py in range(py_lo, py_hi + 1):
				var dy := (py + 0.5 - y0) / s
				for px in fw:
					var dx := px + 0.5 - cx
					var u := ct * dx + st * dy
					var v := -st * dx + ct * dy
					var i := int(floor(u + w / 2.0))
					var k := int(floor(v + l / 2.0))
					if i < 0 or k < 0 or i >= w or k >= l:
						continue
					if cells[idx(i, k, z)] != 0:
						frame.set_pixel(px, py, color_at(i, k, z))
		var out := frame.duplicate() as Image
		for py in fh:
			for px in fw:
				if frame.get_pixel(px, py).a > 0.0:
					continue
				for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
					var q: Vector2i = Vector2i(px, py) + d
					if q.x >= 0 and q.y >= 0 and q.x < fw and q.y < fh and frame.get_pixel(q.x, q.y).a > 0.0:
						out.set_pixel(px, py, OUTLINE)
						break
		atlas.blit_rect(out, Rect2i(0, 0, fw, fh), Vector2i(a * fw, 0))
	return {"image": atlas, "frame": Vector2i(fw, fh), "pivot": Vector2(cx, base_y), "s": s, "c": c}

# Un-rotated slices side by side (w x l each), for the live per-slice drawing mode.
func slice_atlas() -> Image:
	var img := Image.create(w * h, l, false, Image.FORMAT_RGBA8)
	for z in h:
		for k in l:
			for i in w:
				if cells[idx(i, k, z)] != 0:
					img.set_pixel(z * w + i, k, color_at(i, k, z))
	return img
