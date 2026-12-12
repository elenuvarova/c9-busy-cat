extends SceneTree
## Fits the monitor pictures to the glass in desk.png. The monitor is drawn turned a little,
## so its glass is not a rectangle: the pictures are re-cut to the glass's own pixels
## (centred on the glass, the rest filled with each picture's most common colour).
## Prints the glass rectangle in desk coordinates for Office.SCREEN.
## Usage: godot --headless --path . -s tools/fit_screens.gd -- <work.png> <game.png>
func _init() -> void:
	var a := OS.get_cmdline_user_args()
	var desk := Image.load_from_file("res://assets/sprites/desk.png")
	desk.convert(Image.FORMAT_RGBA8)
	var area := Rect2i(38, 6, 24, 24) # the monitor's face
	var mask := {}
	var box := Rect2i()
	for y in range(area.position.y, area.end.y):
		for x in range(area.position.x, area.end.x):
			var c := desk.get_pixel(x, y)
			if c.a > 0.5 and c.g > c.r + 0.06 and c.g >= c.b and c.get_luminance() > 0.33:
				mask[Vector2i(x, y)] = true
				box = Rect2i(x, y, 1, 1) if box.size == Vector2i.ZERO else box.expand(Vector2i(x, y)).expand(Vector2i(x + 1, y + 1))
	for k in 2:
		var src := Image.load_from_file(a[k])
		src.convert(Image.FORMAT_RGBA8)
		var out := Image.create(box.size.x, box.size.y, false, Image.FORMAT_RGBA8)
		var fill := _most_common(src)
		var off := (box.size - src.get_size()) / 2
		for p in mask:
			var q: Vector2i = p - box.position
			var s := q - off
			var inside := s.x >= 0 and s.y >= 0 and s.x < src.get_width() and s.y < src.get_height()
			out.set_pixelv(q, src.get_pixelv(s) if inside and src.get_pixelv(s).a > 0.5 else fill)
		out.save_png(["res://assets/sprites/screen_work.png", "res://assets/sprites/screen_game.png"][k])
	print("glass ", box)
	quit()


func _most_common(im: Image) -> Color:
	var count := {}
	for y in im.get_height():
		for x in im.get_width():
			var c := im.get_pixel(x, y)
			if c.a > 0.5:
				count[c] = count.get(c, 0) + 1
	var best := Color.BLACK
	for c in count:
		if count[c] > count.get(best, 0):
			best = c
	return best
