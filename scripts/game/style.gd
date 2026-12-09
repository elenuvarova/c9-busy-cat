class_name Style
extends Object
## Grey-box colours and the two fonts. Final art replaces the shapes, not this file's role.

const WALL := Color("#9ad1c9")
const FLOOR := Color("#6fa9a1")
const INK := Color("#1f2430")
const PAPER := Color("#fbf6e9")
const ACCENT := Color("#ff8a3d")
const DANGER := Color("#d8433a")
const CALM := Color("#3f7f77")
const CAT := Color("#f0a04b")
const SUIT := Color("#4a5068")
const SKIN := Color("#d9b48f")
const SCREEN_OFF := Color("#cfe3e0")
const SCREEN_GAME := Color("#7b5cff")

static var _small: FontFile
static var _big: FontFile


## monogram at 16 px: the body text.
static func small() -> Font:
	if _small == null:
		_small = load("res://assets/fonts/monogram.ttf")
	return _small


## Press Start 2P at 8 px multiples: titles and stamps.
static func big() -> Font:
	if _big == null:
		_big = load("res://assets/fonts/PressStart2P-Regular.ttf")
	return _big


static func text(canvas: CanvasItem, pos: Vector2, s: String, color := INK, align := HORIZONTAL_ALIGNMENT_LEFT, width := -1.0) -> void:
	canvas.draw_string(small(), pos, s, align, width, 16, color)


static func title(canvas: CanvasItem, pos: Vector2, s: String, size := 8, color := INK, align := HORIZONTAL_ALIGNMENT_LEFT, width := -1.0) -> void:
	canvas.draw_string(big(), pos, s, align, width, size, color)
