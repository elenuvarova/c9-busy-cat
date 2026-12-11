class_name SpriteBook
extends Object
## Every sprite pose: its strip file, frame count and speed. A strip is the
## frames side by side, all the same size. A pose without its own art yet names
## a stand-in; a pose with neither is drawn as grey shapes by Office.
## Sprites are drawn with their feet (bottom centre of the frame) on the point given.

const DIR := "res://assets/sprites/"

## pose → {file, frames, fps, stand_in}. fps 0: the frame follows a progress value 0..1.
const POSES := {
	&"cat_work": {file = "cat_work.png", frames = 2, fps = 4.0},
	&"cat_party": {file = "cat_party.png", frames = 8, fps = 10.0},
	# While playing, the loops advance one frame per tap (Office), not by fps.
	&"cat_phone": {file = "cat_phone.png", frames = 4, fps = 8.0},
	&"cat_joystick": {file = "cat_joystick.png", frames = 4, fps = 8.0},
	&"cat_zone": {file = "cat_zone.png", frames = 4, fps = 8.0},
	&"cat_caught": {file = "cat_caught.png", frames = 1, fps = 0.0},
	&"boss_back": {file = "boss_back.png", frames = 4, fps = 4.0},
	# HINT and FAKE: the frame follows how far through the phase he is.
	&"boss_ear": {file = "boss_ear.png", frames = 3, fps = 0.0},
	&"boss_stretch": {file = "boss_stretch.png", frames = 7, fps = 0.0},
	&"boss_sneeze": {file = "boss_sneeze.png", frames = 7, fps = 0.0},
	&"boss_turn": {file = "boss_turn.png", frames = 7, fps = 0.0},
	&"boss_look": {file = "boss_look.png", frames = 1, fps = 0.0},
	# Hangs from the top strip at ×5.
	&"disco_ball": {file = "disco_ball.png", frames = 4, fps = 3.0},
	&"boss_angry": {file = "boss_angry.png", frames = 1, fps = 0.0},
	# Party at ×5: a confetti piece tumbling (the frame follows its spin, tinted per piece),
	# and the two-frame poof when the cat stops playing.
	&"confetti": {file = "confetti.png", frames = 4, fps = 0.0},
	&"poof": {file = "poof.png", frames = 2, fps = 0.0},
}

## Single images (backdrops and props), drawn from their top-left corner.
const PROPS := {
	&"room": "room.png",
	&"desk": "desk.png",
	# The monitor's glass (12×13): a spreadsheet, or a game while the cat plays.
	&"screen_work": "screen_work.png",
	&"screen_game": "screen_game.png",
	# One of the boss's coffee cups in the top strip (11×10).
	&"hud_cup": "hud_cup.png",
	# A white glow (24×24), tinted per light spot round the disco ball.
	&"light_spot": "light_spot.png",
}

static var _cache := {}
## True draws no sprites at all (the --grey flag): callers fall back to shapes.
static var grey := false


static func has_pose(pose: StringName) -> bool:
	return POSES.has(pose)


## The pose that actually has a file, following stand-ins; &"" if none does.
static func resolve(pose: StringName) -> StringName:
	var seen := 0
	while POSES.has(pose) and seen < 8:
		var row: Dictionary = POSES[pose]
		if row.has("file") and ResourceLoader.exists(DIR + row.file):
			return pose
		if not row.has("stand_in"):
			return &""
		pose = row.stand_in
		seen += 1
	return &""


## Frame to show: looping by time, or by progress 0..1 when progress >= 0.
static func frame_index(pose: StringName, time: float, progress := -1.0) -> int:
	var row: Dictionary = POSES[pose]
	var n: int = row.frames
	if progress >= 0.0 or row.fps <= 0.0:
		return clampi(roundi(clampf(progress, 0.0, 1.0) * (n - 1)), 0, n - 1)
	return int(floor(time * row.fps)) % n


## A time that shows frame `step` (wrapped) of a looping pose: lets a loop
## advance one frame per event instead of by the clock.
static func time_for_frame(pose: StringName, step: int) -> float:
	var real := resolve(pose)
	if real == &"":
		return 0.0
	var row: Dictionary = POSES[real]
	if row.fps <= 0.0:
		return 0.0
	return (posmod(step, int(row.frames)) + 0.5) / row.fps


static func texture(file: String) -> Texture2D:
	if not _cache.has(file):
		_cache[file] = load(DIR + file) if ResourceLoader.exists(DIR + file) else null
	return _cache[file]


## Draws the pose with its feet on `feet`. False if there is no art for it.
static func draw(canvas: CanvasItem, pose: StringName, feet: Vector2, time: float, progress := -1.0, flip := false, tint := Color.WHITE) -> bool:
	var real := resolve(pose)
	if real == &"" or grey:
		return false
	var row: Dictionary = POSES[real]
	var tex := texture(row.file)
	if tex == null:
		return false
	var w := tex.get_width() / int(row.frames)
	var h := tex.get_height()
	var i := frame_index(real, time, progress)
	var dest := Rect2(Vector2(roundf(feet.x - w / 2.0), feet.y - h), Vector2(w, h))
	if flip:
		dest = Rect2(dest.position + Vector2(w, 0), Vector2(-w, h))
	canvas.draw_texture_rect_region(tex, dest, Rect2(i * w, 0, w, h), tint)
	return true


## Draws a prop from its top-left corner. False if its file is missing.
static func draw_prop(canvas: CanvasItem, prop: StringName, at: Vector2, tint := Color.WHITE) -> bool:
	var tex := null if grey or not PROPS.has(prop) else texture(PROPS[prop])
	if tex == null:
		return false
	canvas.draw_texture(tex, at, tint)
	return true
