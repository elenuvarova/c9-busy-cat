class_name BoardView
extends Node2D
## Today's boards as a node, for the second monitor's window: DayBoard plus
## the FUN of the day being played.

var cats: ScoreTable
var bosses: ScoreTable
var today_start := 0
## The cat's FUN in the day being played, or -1.
var live_score := -1
## The place on the cats' board just signed, highlighted; 0 none.
var mark_place := 0


static func footer(score: int) -> String:
	return "" if score < 0 else "now playing: %d FUN" % score


func _draw() -> void:
	if cats == null or bosses == null:
		return
	DayBoard.paint(self, cats, bosses, today_start, mark_place)
	var line := footer(live_score)
	if line != "":
		var w := Style.text_width(line) + 14
		SpriteBook.draw_frame(self, &"note", Rect2(160 - w / 2, 158, w, 16))
		Style.text(self, Vector2(0, 169), line, Style.ACCENT_TEXT, HORIZONTAL_ALIGNMENT_CENTER, 320)
