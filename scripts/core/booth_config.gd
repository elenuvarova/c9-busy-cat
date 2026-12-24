class_name BoothConfig
extends RefCounted
## Booth operator settings, saved to user://booth.cfg. Plain data: no nodes,
## so it is easy to test. A missing or broken file gives the defaults.
## Adapted from Quack.

const PATH := "user://booth.cfg"
## Workday lengths the operator can pick (s, 09:00 to 18:00).
const DAY_LENGTHS: Array[float] = [45.0, 60.0, 75.0, 90.0]
const DEFAULT_DAY := 60.0

## "Press to hold" on the boss's button, for players who cannot hold one.
var toggle_boss := false
## The same, asked for by --toggle-boss or ?hold: on until the operator changes the row, never saved.
var hold_asked := false
var day_length := DEFAULT_DAY
## Master volume, 0..1 in steps of 0.1.
var volume := 0.8
var music := true
## Screen shake on a catch; some players find it uncomfortable.
var shake := true
## Which monitor the game window uses (desktop only).
var screen := 0
## Full screen in exported desktop builds, so the booth shows no window frame.
var fullscreen := true


func press_is_hold() -> bool:
	return toggle_boss or hold_asked


## The operator's choice, turning over what is in effect now.
func flip_press_is_hold() -> void:
	toggle_boss = not press_is_hold()
	hold_asked = false


func step_day_length(direction: int) -> void:
	var i := DAY_LENGTHS.find(day_length)
	if i < 0:
		i = DAY_LENGTHS.find(DEFAULT_DAY)
	day_length = DAY_LENGTHS[clampi(i + signi(direction), 0, DAY_LENGTHS.size() - 1)]


func step_volume(direction: int) -> void:
	volume = clampf(snappedf(volume + 0.1 * signi(direction), 0.1), 0.0, 1.0)


func step_screen(direction: int, screen_count: int) -> void:
	screen = clampi(screen + signi(direction), 0, maxi(screen_count - 1, 0))


## `copies` is the browser's second copy (see WebCopy); tests pass their own.
## Written beside the file and moved over it, so a save that is cut off leaves the old one whole.
func save(path := PATH, copies: WebCopy = null) -> Error:
	var f := ConfigFile.new()
	f.set_value("booth", "toggle_boss", toggle_boss)
	f.set_value("booth", "day_length", day_length)
	f.set_value("booth", "volume", volume)
	f.set_value("booth", "music", music)
	f.set_value("booth", "shake", shake)
	f.set_value("booth", "screen", screen)
	f.set_value("booth", "fullscreen", fullscreen)
	(copies if copies != null else WebCopy.new()).keep(path, f.encode_to_text())
	var error := f.save(path + ".tmp")
	if error != OK:
		return error
	return DirAccess.rename_absolute(ProjectSettings.globalize_path(path + ".tmp"), ProjectSettings.globalize_path(path))


## Reads the file; any value that is missing or of the wrong kind keeps its
## default, and out-of-range values are pulled back into range.
static func load_from(path := PATH, copies: WebCopy = null) -> BoothConfig:
	var c := BoothConfig.new()
	var f := ConfigFile.new()
	var kept := (copies if copies != null else WebCopy.new()).newer(path)
	if not (kept.begins_with("[booth]") and f.parse(kept) == OK):
		f = ConfigFile.new()
		# Windows deletes the old file before the new one moves in: cut off there, it is in .tmp.
		if f.load(path) != OK and f.load(path + ".tmp") != OK:
			return c
	c.toggle_boss = _flag(f.get_value("booth", "toggle_boss", c.toggle_boss), c.toggle_boss)
	var day := _num(f.get_value("booth", "day_length", c.day_length), c.day_length)
	c.day_length = day if DAY_LENGTHS.has(day) else DEFAULT_DAY
	c.volume = clampf(_num(f.get_value("booth", "volume", c.volume), c.volume), 0.0, 1.0)
	c.music = _flag(f.get_value("booth", "music", c.music), c.music)
	c.shake = _flag(f.get_value("booth", "shake", c.shake), c.shake)
	c.screen = maxi(int(_num(f.get_value("booth", "screen", c.screen), c.screen)), 0)
	c.fullscreen = _flag(f.get_value("booth", "fullscreen", c.fullscreen), c.fullscreen)
	return c


static func _num(v: Variant, fallback: float) -> float:
	return float(v) if v is float or v is int else fallback


static func _flag(v: Variant, fallback: bool) -> bool:
	return v if v is bool else fallback


## The window mode to set, or -1 to leave the window alone: only exported
## desktop builds go full screen, never the editor, the tests or the web.
static func window_mode(full: bool, is_exported: bool, is_web: bool) -> int:
	if not is_exported or is_web:
		return -1
	return DisplayServer.WINDOW_MODE_FULLSCREEN if full else DisplayServer.WINDOW_MODE_WINDOWED


## "1:30" for 90 s.
static func length_text(seconds: float) -> String:
	var s := int(seconds)
	return "%d:%02d" % [s / 60, s % 60]
