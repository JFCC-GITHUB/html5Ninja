# godot --headless --path stack_lab --script res://tools/bake.gd
# Writes art/<name>.png (columns = angles, rows = poses), art/<name>_slices.png and art/stacks.json.
extends SceneTree

const StackModel := preload("res://scripts/StackModel.gd")
const Models := preload("res://tools/models.gd")
const ANGLES := 48
const ELEV := 40.0

func _init() -> void:
	var meta := {"angles": ANGLES, "elev": ELEV, "models": {}}
	for name: String in Models.NAMES:
		var poses := Models.poses(name)
		var atlas: Image
		var f: Dictionary
		for p in poses.size():
			var m := Models.build(name, poses[p])
			if p == 0:
				f = StackModel.frame_info(m.w, m.l, m.h, ELEV)
				atlas = Image.create(f.fw * ANGLES, f.fh * poses.size(), false, Image.FORMAT_RGBA8)
				m.slice_atlas().save_png("res://art/%s_slices.png" % name)
				meta.models[name] = {"w": m.w, "l": m.l, "h": m.h, "fw": f.fw, "fh": f.fh, "px": f.px, "py": f.py, "poses": poses.size()}
			for a in ANGLES:
				atlas.blit_rect(m.bake_frame(TAU * a / ANGLES, ELEV), Rect2i(0, 0, f.fw, f.fh), Vector2i(a * f.fw, p * f.fh))
		assert(atlas.get_width() <= 4096) # largest texture every phone accepts
		atlas.save_png("res://art/%s.png" % name)
		print(name, " ", meta.models[name])
	var out := FileAccess.open("res://art/stacks.json", FileAccess.WRITE)
	out.store_string(JSON.stringify(meta, "\t"))
	quit()
