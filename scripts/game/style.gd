class_name Style
extends Object
## The palette and the fonts. WALL and FLOOR are the room art's own colours,
## for the grey shapes drawn when a sprite is missing (or with --grey).
## Text keeps at least 4.5:1 contrast (WCAG AA) on the note paper (#efe9d3): INK,
## CALM, DANGER and ACCENT_TEXT do; ACCENT itself is for fills and the dark HUD only.

const WALL := Color("#d18630")
const FLOOR := Color("#493b41")
const INK := Color("#1f2430")
const PAPER := Color("#fbf6e9")
const ACCENT := Color("#ff8a3d")
## ACCENT darkened for words on paper: 4.7:1.
const ACCENT_TEXT := Color("#ad4700")
## 5.6:1, and 4.7:1 on the menu's selected row.
const DANGER := Color("#a82e25")
## 5.4:1, and 4.7:1 on the whiteboard.
const CALM := Color("#2c665f")
const CAT := Color("#f0a04b")
const SUIT := Color("#4a5068")
const SKIN := Color("#d9b48f")
const SCREEN_OFF := Color("#cfe3e0")
const SCREEN_GAME := Color("#7b5cff")

## Type sizes in virtual (320x180) pixels. canvas_items stretch renders them crisp at 1080p.
const TEXT_SIZE := 10
const MONO_SIZE := 10
## Callers pass title sizes on the old 8 px grid; this maps them to Bevan.
const TITLE_SCALE := 1.25

static var _small: FontFile
static var _big: FontFile
static var _mono: FontFile


## Libre Franklin Medium: the body text.
static func small() -> Font:
	if _small == null:
		_small = load("res://assets/fonts/LibreFranklin-Medium.ttf")
	return _small


## Bevan: 1940s poster slab for titles and stamps.
static func big() -> Font:
	if _big == null:
		_big = load("res://assets/fonts/Bevan-Regular.ttf")
	return _big


## Courier Prime Bold: typewriter figures for the clock, score and timesheet.
static func mono() -> Font:
	if _mono == null:
		_mono = load("res://assets/fonts/CourierPrime-Bold.ttf")
	return _mono


static func text(canvas: CanvasItem, pos: Vector2, s: String, color := INK, align := HORIZONTAL_ALIGNMENT_LEFT, width := -1.0) -> void:
	canvas.draw_string(small(), pos, s, align, width, TEXT_SIZE, color)


## Body text that shrinks (down to 7 px) until it fits width; for fixed frames like the whiteboard.
static func text_fit(canvas: CanvasItem, pos: Vector2, s: String, color := INK, align := HORIZONTAL_ALIGNMENT_CENTER, width := 40.0) -> void:
	canvas.draw_string(small(), pos, s, align, width, fit_size(s, width), color)


static func fit_size(s: String, width: float) -> int:
	var size := TEXT_SIZE
	while size > 7 and small().get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x > width:
		size -= 1
	return size


static func typed(canvas: CanvasItem, pos: Vector2, s: String, color := INK, align := HORIZONTAL_ALIGNMENT_LEFT, width := -1.0) -> void:
	canvas.draw_string(mono(), pos, s, align, width, MONO_SIZE, color)


static func title(canvas: CanvasItem, pos: Vector2, s: String, size := 8, color := INK, align := HORIZONTAL_ALIGNMENT_LEFT, width := -1.0) -> void:
	canvas.draw_string(big(), pos, s, align, width, roundi(size * TITLE_SCALE), color)


static func text_width(s: String) -> float:
	return small().get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, TEXT_SIZE).x


static func title_width(s: String, size := 8) -> float:
	return big().get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, roundi(size * TITLE_SCALE)).x
