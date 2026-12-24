class_name OperatorMenuView
extends Node2D
## Draws the operator menu over whatever is on screen. Adapted from Quack.

const HELP := "arrows: choose   enter: select   esc: close"
## Baselines of the title and of the warning under it.
const TITLE_Y := 26.0
const UNSAVED_Y := 34.0

var menu: OperatorMenu
var build := OperatorMenu.read_build_label()
## The settings, or the boards, could not be written.
var settings_unsaved := false
var boards_unsaved := false


func _draw() -> void:
	draw_rect(Rect2(0, 0, 320, 180), Color(0, 0, 0, 0.8))
	var box := Rect2(50, 8, 220, 166)
	if not SpriteBook.draw_frame(self, &"note", box):
		draw_rect(box, Style.PAPER)
	Style.title(self, Vector2(0, TITLE_Y), "OPERATOR", 8, Style.INK, HORIZONTAL_ALIGNMENT_CENTER, 320)
	if notice() != "":
		Style.text(self, Vector2(0, UNSAVED_Y), notice(), Style.DANGER, HORIZONTAL_ALIGNMENT_CENTER, 320)
	if menu == null:
		return
	var rows := menu.rows()
	var items := menu.shown()
	var top := rows_top(items.size())
	for row in items.size():
		var i: int = items[row]
		var y := top + row * 12.0
		var active := i == menu.selected
		if active:
			draw_rect(Rect2(box.position.x + 6, y - 9, box.size.x - 12, 12), Color(Style.ACCENT, 0.25))
		Style.text(self, Vector2(62, y), rows[i][0], Style.INK if active else Style.CALM)
		var value: String = rows[i][1]
		if value != "":
			var danger := i == OperatorMenu.Item.RESET and menu.reset_armed
			var shown := "< %s >" % value if active and i < OperatorMenu.Item.RESET else value
			Style.text(self, Vector2(140, y), shown, Style.DANGER if danger else Style.INK, HORIZONTAL_ALIGNMENT_RIGHT, 118)
	Style.text(self, Vector2(0, 155), build, Style.CALM, HORIZONTAL_ALIGNMENT_CENTER, 320)
	Style.text(self, Vector2(0, 166), HELP, Style.CALM, HORIZONTAL_ALIGNMENT_CENTER, 320)


func notice() -> String:
	return unsaved_text(settings_unsaved, boards_unsaved)


static func unsaved_text(settings: bool, boards: bool) -> String:
	if settings and boards:
		return "settings and boards not saved"
	if settings:
		return "settings not saved"
	return "boards not saved" if boards else ""


## Baseline of the first row: fewer rows sit lower, to stay in the middle.
static func rows_top(shown: int) -> float:
	return 46.0 + (OperatorMenu.Item.size() - shown) * 6.0
