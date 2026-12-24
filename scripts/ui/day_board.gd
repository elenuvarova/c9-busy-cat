class_name DayBoard
extends Object
## Today's board: the cats of the day by FUN, and one line for the boss of the
## day (the fastest firing, in office minutes left before 18:00).


## An empty board says how to get on it, not that nobody did it: a bot may just have.
const NO_CATS := "reach the quota to sign here"


## The boss line under its heading, e.g. "REX fired the cat at 11:40".
static func boss_line(row: Dictionary) -> String:
	if row.is_empty():
		return "fire the cat to sign here"
	var at := DayStats.DAY_MINUTES - int(row["score"])
	return "%s fired the cat at %02d:%02d" % [row["name"], 9 + at / 60, at % 60]


## The row just signed is lit, by its place: two cats may share three letters.
static func row_color(place: int, mark_place: int) -> Color:
	return Style.ACCENT_TEXT if place == mark_place else Style.INK


## Returns what it wrote in place of the cats' rows when there are none, else "".
static func paint(canvas: CanvasItem, cats: ScoreTable, bosses: ScoreTable, today_start: int, mark_place := 0) -> String:
	if not SpriteBook.draw_prop(canvas, &"room", Vector2.ZERO, Color(0.45, 0.45, 0.5)):
		canvas.draw_rect(Rect2(0, 0, 320, 180), Style.WALL)
	else:
		# After hours: the board goes up at 18:00.
		Office.draw_clock_hands(canvas, DayStats.DAY_MINUTES, Color(0.45, 0.45, 0.5))
	var sheet := Rect2(70, 8, 180, 164)
	if not SpriteBook.draw_frame(canvas, &"timesheet", sheet):
		canvas.draw_rect(sheet, Style.PAPER)
	Style.title(canvas, Vector2(0, 28), "CATS OF THE DAY", 8, Style.INK, HORIZONTAL_ALIGNMENT_CENTER, 320)
	var rows := cats.top(BoothFlow.CAT_ROWS, today_start)
	var empty_note := NO_CATS if rows.is_empty() else ""
	if rows.is_empty():
		Style.text(canvas, Vector2(0, 60), empty_note, Style.CALM, HORIZONTAL_ALIGNMENT_CENTER, 320)
	for i in rows.size():
		var y := 46 + i * 15
		var color := row_color(i + 1, mark_place)
		Style.text(canvas, Vector2(90, y), "%d. %s" % [i + 1, rows[i]["name"]], color)
		Style.text(canvas, Vector2(150, y), "%d FUN" % rows[i]["score"], color, HORIZONTAL_ALIGNMENT_RIGHT, 80)
		canvas.draw_line(Vector2(86, y + 3), Vector2(234, y + 3), ResultTimesheet.RULE)
		if i == 0:
			SpriteBook.draw_prop(canvas, &"rosette", Vector2(72, y - 11))
	var boss := bosses.top(1, today_start)
	SpriteBook.draw_frame(canvas, &"note", Rect2(86, 124, 148, 30))
	Style.title(canvas, Vector2(0, 137), "BOSS OF THE DAY", 8, Style.INK, HORIZONTAL_ALIGNMENT_CENTER, 320)
	Style.text(canvas, Vector2(0, 150), boss_line(boss[0] if boss.size() > 0 else {}), Style.DANGER, HORIZONTAL_ALIGNMENT_CENTER, 320)
	return empty_note
