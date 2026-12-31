# A sprite-stack model: a grid of palette indices (0 = empty), width x length x height.
# Only used at build time by tools/bake.gd; the page itself just draws the baked PNG atlases.
# Technique (slices, tones, outline) after RayFernando1337/sprite-stack-kit (MIT);
# this is an independent GDScript implementation, no kit code is copied.
extends RefCounted

const OUTLINE := Color("0b0a14")
const SIDES: Array[Vector2i] = [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]

var w: int
var l: int
var h: int
var lean := 0.0 # cells pushed forward per cell of height, applied by put()
var bob := 0 # whole screen pixels the slices from bob_from up are drawn lower; whole pixels keep the face identical
var bob_from := 0
var shadow := true
var cells := PackedByteArray()
var palette: Array[Color] = [Color.TRANSPARENT]

func _init(w_: int, l_: int, h_: int) -> void:
	w = w_; l = l_; h = h_
	cells.resize(w * l * h)

func get_c(i: int, k: int, z: int) -> int:
	if i < 0 or k < 0 or z < 0 or i >= w or k >= l or z >= h:
		return 0
	return cells[(z * l + k) * w + i]

# x and y are centred: x across, +y = front.
func put(x: int, y: int, z: int, c: int) -> void:
	var i := x + w / 2
	var k := y + roundi(z * lean) + l / 2
	if i >= 0 and k >= 0 and z >= 0 and i < w and k < l and z < h:
		cells[(z * l + k) * w + i] = c

func box(x0: int, x1: int, y0: int, y1: int, z0: int, z1: int, c: int) -> void:
	for x in range(mini(x0, x1), maxi(x0, x1) + 1):
		for y in range(y0, y1 + 1):
			for z in range(z0, z1 + 1):
				put(x, y, z, c)

# Box with its vertical edges cut off, for heads and robes.
func round_box(x0: int, x1: int, y0: int, y1: int, z0: int, z1: int, c: int) -> void:
	for x in range(x0, x1 + 1):
		for y in range(y0, y1 + 1):
			if (x == x0 or x == x1) and (y == y0 or y == y1):
				continue
			for z in range(z0, z1 + 1):
				put(x, y, z, c)

# Three flat tones: open top = light, sides facing the light (front left of the screen) = base, others = dark.
func _tone(i: int, k: int, z: int, ct: float, st: float) -> Color:
	var base := palette[get_c(i, k, z)]
	if get_c(i, k, z + 1) == 0:
		return base.lerp(Color.WHITE, 0.2)
	var nx := int(get_c(i + 1, k, z) == 0) - int(get_c(i - 1, k, z) == 0)
	var ny := int(get_c(i, k + 1, z) == 0) - int(get_c(i, k - 1, z) == 0)
	var lit := -0.7 * (nx * ct - ny * st) + 0.7 * (nx * st + ny * ct)
	return base if lit > -0.1 else base.lerp(Color(0.05, 0.03, 0.16), 0.4)

static func frame_info(w_: int, l_: int, h_: int, elev_deg: float) -> Dictionary:
	var s := sin(deg_to_rad(elev_deg))
	var c := cos(deg_to_rad(elev_deg))
	var r := ceili(Vector2(w_, l_).length() / 2.0)
	var fh := ceili(2.0 * r * s + h_ * c) + 4
	return {"fw": 2 * r + 3, "fh": fh, "px": r + 1.5, "py": fh - 2.0 - r * s, "r": r, "s": s, "c": c}

# Where slices meet, tones of one colour can alternate pixel by pixel, which sparkles while turning. A pixel that
# matches none of its neighbours takes the tone most of those of its own colour have; other colours stay untouched.
static func _clean(img: Image, ink: PackedByteArray) -> void:
	var w_ := img.get_width()
	var src := img.duplicate() as Image
	for y in range(1, img.get_height() - 1):
		for x in range(1, w_ - 1):
			var own := ink[y * w_ + x]
			if own == 0:
				continue
			var c := src.get_pixel(x, y)
			var votes := {}
			var alone := true
			for d in SIDES:
				if ink[(y + d.y) * w_ + x + d.x] != own:
					continue
				var n := src.get_pixel(x + d.x, y + d.y)
				alone = alone and n != c
				votes[n] = votes.get(n, 0) + 1
			if not alone:
				continue
			for n: Color in votes:
				if votes[n] >= 2:
					img.set_pixel(x, y, n)

# One rotation. Each slice is inverse mapped (so no holes), bottom to top, then outlined.
func bake_frame(theta: float, elev_deg: float) -> Image:
	var f := frame_info(w, l, h, elev_deg)
	var ct := cos(theta)
	var st := sin(theta)
	var img := Image.create(f.fw, f.fh, false, Image.FORMAT_RGBA8)
	var ink := PackedByteArray() # palette index per pixel
	ink.resize(f.fw * f.fh)
	for z in h:
		var y0: float = f.py - z * f.c + (bob if z >= bob_from else 0)
		for py in range(maxi(0, floori(y0 - f.r * f.s)), mini(f.fh - 1, ceili(y0 + f.r * f.s)) + 1):
			var dy: float = (py + 0.5 - y0) / f.s
			for px in f.fw:
				var dx: float = px + 0.5 - f.px
				var i := floori(ct * dx + st * dy + w / 2.0)
				var k := floori(-st * dx + ct * dy + l / 2.0)
				if get_c(i, k, z) != 0:
					img.set_pixel(px, py, _tone(i, k, z, ct, st))
					ink[py * f.fw + px] = get_c(i, k, z)
	_clean(img, ink)
	var out := img.duplicate() as Image
	for py in f.fh:
		for px in f.fw:
			if img.get_pixel(px, py).a > 0.0:
				continue
			for d in SIDES:
				var q := Vector2i(px, py) + d
				if q.x >= 0 and q.y >= 0 and q.x < f.fw and q.y < f.fh and img.get_pixelv(q).a > 0.0:
					out.set_pixel(px, py, OUTLINE)
					break
	for py in range(1, f.fh - 1): # close pinholes: outline them like any other inner edge
		for px in range(1, f.fw - 1):
			if out.get_pixel(px, py).a == 0.0 and SIDES.all(func(d): return out.get_pixel(px + d.x, py + d.y).a == 1.0):
				out.set_pixel(px, py, OUTLINE)
	if shadow: # baked in, so an object stays a single draw
		for py in f.fh:
			for px in f.fw:
				if out.get_pixel(px, py).a == 0.0 and Vector2(px + 0.5 - f.px, (py + 0.5 - f.py) / f.s).length() < w * 0.5:
					out.set_pixel(px, py, Color(0, 0, 0, 0.3))
	return out

# Unrotated slices side by side, for the "flies apart in slices" death effect.
func slice_atlas() -> Image:
	var img := Image.create(w * h, l, false, Image.FORMAT_RGBA8)
	for z in h:
		for k in l:
			for i in w:
				if get_c(i, k, z) != 0:
					img.set_pixel(z * w + i, k, palette[get_c(i, k, z)])
	return img
