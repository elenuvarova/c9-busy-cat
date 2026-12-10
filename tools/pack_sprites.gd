extends SceneTree
## Packs frames into one sprite strip (frames side by side) and reports what to
## check by eye. Runs headless, opens no window.
##
## godot --headless --path . -s tools/pack_sprites.gd -- <out.png> [--flip] [--feet=N] <frame.png>...
##
## Every frame must be the same size. Half-transparent pixels are snapped to fully
## clear or fully opaque, so sprites stay crisp. The report gives, per frame, the
## lowest opaque row (the feet: it should not jump) and how much of the sprite
## changed from the previous frame; and the strip's colour count.
## Exits 1 if the frames differ in size or a file is missing.


func _init() -> void:
	var args: Array[String] = []
	var flip := false
	var feet_row := -1
	for a in OS.get_cmdline_user_args():
		if a == "--flip":
			flip = true
		elif a.begins_with("--feet="):
			feet_row = a.trim_prefix("--feet=").to_int()
		else:
			args.append(a)
	if args.size() < 2:
		push_error("usage: pack_sprites.gd -- <out.png> [--flip] [--feet=N] <frame.png>...")
		quit(1)
		return
	var out: String = args[0]
	var frames: Array[Image] = []
	for path in args.slice(1):
		var img := Image.load_from_file(path)
		if img == null or img.is_empty():
			push_error("cannot read " + path)
			quit(1)
			return
		img.convert(Image.FORMAT_RGBA8)
		if flip:
			img.flip_x()
		frames.append(img)
	var size := frames[0].get_size()
	for i in frames.size():
		if frames[i].get_size() != size:
			push_error("frame %d is %s, frame 0 is %s" % [i, frames[i].get_size(), size])
			quit(1)
			return
	# --feet=N moves every frame by the same amount so frame 0's feet land on row N
	# (so a pose from another set stands on the same floor line as the rest).
	if feet_row >= 0:
		var shift := feet_row - _lowest_row(frames[0])
		for i in frames.size():
			var moved := Image.create(size.x, size.y, false, Image.FORMAT_RGBA8)
			moved.blit_rect(frames[i], Rect2i(Vector2i.ZERO, size), Vector2i(0, shift))
			frames[i] = moved

	var strip := Image.create(size.x * frames.size(), size.y, false, Image.FORMAT_RGBA8)
	var snapped := 0
	var colours := {}
	var report: Array[String] = []
	var prev: Image = null
	for i in frames.size():
		var img := frames[i]
		var feet := -1
		var changed := 0
		var opaque := 0
		for y in size.y:
			for x in size.x:
				var c := img.get_pixel(x, y)
				if c.a > 0.0 and c.a < 1.0:
					snapped += 1
					c.a = 1.0 if c.a >= 0.5 else 0.0
					img.set_pixel(x, y, c)
				if c.a > 0.0:
					opaque += 1
					feet = y
					colours[c.to_html(false)] = true
				if prev != null and prev.get_pixel(x, y) != c:
					changed += 1
		strip.blit_rect(img, Rect2i(Vector2i.ZERO, size), Vector2i(i * size.x, 0))
		var change := "" if prev == null else "  changed %d%% of the sprite" % roundi(100.0 * changed / maxf(opaque, 1.0))
		report.append("frame %d: feet at row %d%s" % [i, feet, change])
		prev = img

	var err := strip.save_png(out)
	if err != OK:
		push_error("cannot write %s (error %d)" % [out, err])
		quit(1)
		return
	print("%s: %d frames of %dx%d, %d colours, %d half-transparent pixels snapped" % [out, frames.size(), size.x, size.y, colours.size(), snapped])
	for line in report:
		print("  " + line)
	quit(0)


func _lowest_row(img: Image) -> int:
	for y in range(img.get_height() - 1, -1, -1):
		for x in img.get_width():
			if img.get_pixel(x, y).a > 0.0:
				return y
	return -1
