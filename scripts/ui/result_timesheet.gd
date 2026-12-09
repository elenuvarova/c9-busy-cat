class_name ResultTimesheet
extends Object
## The result screen: a timesheet with the day's numbers and a verdict stamp.


static func lines(run: Run) -> Array[String]:
	var played := run.stats.played_minutes(run.tuning.day_length)
	var worked := run.stats.worked_minutes(run.tuning.day_length)
	var closest := "-" if run.stats.best_tell_left < 0.0 else "%.2f s" % run.stats.best_tell_left
	var out: Array[String] = [
		"Worked ........ %d h %02d min" % [worked / 60, worked % 60],
		"Played ........ %d h %02d min" % [played / 60, played % 60],
		"Closest call .. %s" % closest,
		"Warnings ...... %d" % run.strikes,
	]
	if run.spotless > 0:
		out.append("Spotless record +%d" % run.spotless)
	out.append("FUN ........... %d" % run.score)
	return out


static func paint(canvas: CanvasItem, run: Run, cause: StringName, prompt: bool) -> void:
	canvas.draw_rect(Rect2(0, 0, 320, 180), Style.WALL)
	var sheet := Rect2(16, 14, 288, 152)
	canvas.draw_rect(sheet, Style.PAPER)
	canvas.draw_rect(sheet, Style.INK, false, 2.0)
	var head := "FIRED" if cause == &"fired" else ("CLOCK OUT 18:00" if cause == &"clocked_out" else "WENT HOME EARLY")
	Style.title(canvas, Vector2(28, 32), "TIMESHEET", 8)
	Style.text(canvas, Vector2(28, 46), head, Style.CALM)
	var y := 64.0
	for line in lines(run):
		Style.text(canvas, Vector2(28, y), line)
		y += 13.0
	var verdict := DayStats.verdict(run.score, cause, run.fired_hour, run.tuning)
	Style.text(canvas, Vector2(28, y + 6), verdict, Style.DANGER if cause == &"fired" else Style.ACCENT)
	if prompt:
		Style.text(canvas, Vector2(0, 160), "PRESS TO CONTINUE", Style.INK, HORIZONTAL_ALIGNMENT_CENTER, 320)
