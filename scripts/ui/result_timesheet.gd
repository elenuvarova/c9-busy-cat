class_name ResultTimesheet
extends Object
## The result screen: a timesheet with the winner, the day's numbers and a
## verdict stamp.


## Pale ruled lines under each row of the sheet.
const RULE := Color(0.6, 0.72, 0.85, 0.6)
## Width of the sheet left of the winner peeking in at its right corner.
const PROMPT_WIDTH := 180.0


## The big line at the top: who won, and how.
static func headline(run: Run, cause: StringName) -> String:
	match cause:
		&"fired":
			return "BOSS WINS – the cat is fired"
		&"under_quota":
			return "BOSS WINS – FUN under quota"
		&"clocked_out":
			return "CAT WINS – quota reached"
	return "NOBODY WINS – everyone went home"


## The line under the sheet: where a press goes (the rematch comes after the board).
static func prompt_text(signs: bool) -> String:
	return "PRESS TO SIGN THE BOARD" if signs else "PRESS TO SEE THE BOARD"


## Who played which side, e.g. "you (cat) vs bot (boss)".
static func players(mode: StringName) -> String:
	match mode:
		&"duel":
			return "cat vs boss, two players"
		&"cat_vs_bot":
			return "you (cat) vs bot (boss)"
		&"boss_vs_bot":
			return "you (boss) vs bot (cat)"
	return "bot vs bot"


static func lines(run: Run) -> Array[String]:
	var played := run.stats.played_minutes(run.tuning.day_length)
	var worked := run.stats.worked_minutes(run.tuning.day_length, run.elapsed)
	var closest := "none" if run.stats.best_tell_left < 0.0 else "%.2f s" % run.stats.best_tell_left
	var out: Array[String] = [
		"Worked %d h %02d, played %d h %02d" % [worked / 60, worked % 60, played / 60, played % 60],
		"Closest call .. %s" % closest,
		"Warnings ...... %d of %d" % [run.strikes, run.tuning.strikes_to_fire],
		"Cups drunk .... %d of %d" % [run.tuning.cups - run.boss.cups_left, run.tuning.cups],
	]
	if run.spotless > 0:
		out.append("Spotless record +%d" % run.spotless)
	out.append("FUN %d of %d quota" % [run.score, run.tuning.quota])
	# The cat was taken over from the bot: the board takes only this much.
	if run.own_fun() != run.score:
		out.append("Your own FUN .. %d" % run.own_fun())
	return out


## Space between the sheet's rows: the longest sheet closes up to keep the stamp off the prompt.
static func row_step(rows: int) -> float:
	return 13.0 if rows <= 6 else 11.0


## signs: a press goes on to the name screen (the winner signs the board), else to the board.
static func paint(canvas: CanvasItem, run: Run, cause: StringName, prompt: bool, mode: StringName = &"demo", signs := false) -> void:
	var cat_won := run.winner == &"cat"
	# The office behind, dimmed; the sheet on top; the winner peeking in at the corner.
	if not SpriteBook.draw_prop(canvas, &"room", Vector2.ZERO, Color(0.55, 0.55, 0.6)):
		canvas.draw_rect(Rect2(0, 0, 320, 180), Style.WALL)
	else:
		Office.draw_clock_hands(canvas, run.elapsed / run.tuning.day_length * DayStats.DAY_MINUTES, Color(0.55, 0.55, 0.6))
	var sheet := Rect2(16, 8, 288, 164)
	if not SpriteBook.draw_frame(canvas, &"timesheet", sheet):
		canvas.draw_rect(sheet, Style.PAPER)
		canvas.draw_rect(sheet, Style.INK, false, 2.0)
	Style.title(canvas, Vector2(28, 26), headline(run, cause), 8, Style.ACCENT_TEXT if cat_won else Style.DANGER)
	Style.text(canvas, Vector2(28, 40), "TIMESHEET – " + players(mode), Style.CALM)
	var y := 56.0
	var rows := lines(run)
	for line in rows:
		canvas.draw_line(Vector2(24, y + 3), Vector2(sheet.end.x - 6, y + 3), RULE)
		Style.typed(canvas, Vector2(28, y), line)
		y += row_step(rows.size())
	if run.winner == &"cat":
		SpriteBook.draw(canvas, &"cat_party", Vector2(268, 178), Time.get_ticks_msec() / 1000.0)
	elif run.winner == &"boss":
		SpriteBook.draw(canvas, &"boss_angry", Vector2(262, 196), 0.0)
	# The verdict is stamped across the sheet.
	var verdict := DayStats.verdict(run.score, cause, run.fired_hour, run.tuning)
	var ink := Style.ACCENT_TEXT if cat_won else Style.DANGER
	var w := Style.text_width(verdict)
	canvas.draw_set_transform(Vector2(28 + w / 2.0 + 6, y + 8), -0.06)
	SpriteBook.draw_frame(canvas, &"stamp", Rect2(-w / 2.0 - 7, -13, w + 14, 19))
	Style.text(canvas, Vector2(-w / 2.0, 0), verdict, ink)
	canvas.draw_set_transform(Vector2.ZERO)
	if prompt:
		# Centred on the sheet left of the winner, who stands over its right corner.
		Style.text(canvas, Vector2(sheet.position.x, 166), prompt_text(signs), Style.INK, HORIZONTAL_ALIGNMENT_CENTER, PROMPT_WIDTH)
