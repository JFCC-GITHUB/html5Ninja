# godot --headless --path stack_lab --script res://tools/bake.gd
# Writes art/<name>.png (columns = angles, rows = poses), art/<name>_slices.png, the backdrop PNGs and art/stacks.json.
extends SceneTree

const StackModel := preload("res://scripts/StackModel.gd")
const Models := preload("res://tools/models.gd")
const ANGLES := 48
const PROP_ANGLES := 8
const Backdrop := preload("res://tools/backdrop.gd")
const ELEV := 40.0

func _init() -> void:
	_check_gaits()
	var meta := {"elev": ELEV, "models": {}}
	for name: String in Models.NAMES:
		var poses := Models.poses(name)
		var angles := PROP_ANGLES if name in Models.PROPS else ANGLES
		var atlas: Image
		var f: Dictionary
		for p in poses.size():
			var m := Models.build(name, poses[p])
			if p == 0:
				f = StackModel.frame_info(m.w, m.l, m.h, ELEV)
				atlas = Image.create(f.fw * angles, f.fh * poses.size(), false, Image.FORMAT_RGBA8)
				if not name in Models.PROPS: # scenery does not die
					m.slice_atlas().save_png("res://art/%s_slices.png" % name)
				meta.models[name] = {"w": m.w, "l": m.l, "h": m.h, "fw": f.fw, "fh": f.fh, "px": f.px, "py": f.py, "poses": poses.size(), "angles": angles, "step": Models.step(name)}
			for a in angles:
				atlas.blit_rect(Models.build(name, poses[p], TAU * a / angles).bake_frame(TAU * a / angles, ELEV), Rect2i(0, 0, f.fw, f.fh), Vector2i(a * f.fw, p * f.fh))
		assert(atlas.get_width() <= 4096) # largest texture every phone accepts
		atlas.save_png("res://art/%s.png" % name)
		print(name, " ", meta.models[name])
	var out := FileAccess.open("res://art/stacks.json", FileAccess.WRITE)
	out.store_string(JSON.stringify(meta, "\t"))
	Backdrop.bake()
	quit()

# A planted foot must move back exactly as far as the ground passes, or it slides
func _check_gaits() -> void:
	for name: String in Models.GAITS:
		var gait: Dictionary = Models.GAITS[name]
		for p in range(1, 3 if gait.run else 5):
			assert(is_equal_approx(Models._foot(gait, p, 1).x - Models._foot(gait, p + 1, 1).x, Models.step(name)))
