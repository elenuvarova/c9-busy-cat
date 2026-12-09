class_name Hud
extends Object
## The strip across the top: warnings, office clock, FUN.

const HEIGHT := 12


static func paint(canvas: CanvasItem, run: Run, tuning: Tuning) -> void:
	canvas.draw_rect(Rect2(0, 0, 320, HEIGHT), Style.INK)
	for i in tuning.strikes_to_fire:
		var r := Rect2(3 + i * 10, 2, 8, 8)
		if i < run.strikes:
			canvas.draw_rect(r, Style.DANGER)
			Style.text(canvas, Vector2(r.position.x + 2, 10), "!", Style.PAPER)
		else:
			canvas.draw_rect(r, Style.PAPER, false, 1.0)
	Style.text(canvas, Vector2(0, 10), run.clock_text(), Style.PAPER, HORIZONTAL_ALIGNMENT_CENTER, 320)
	Style.text(canvas, Vector2(0, 10), "FUN %d " % run.score, Style.ACCENT, HORIZONTAL_ALIGNMENT_RIGHT, 320)
