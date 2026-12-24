class_name Hud
extends Object
## The strip across the top. Left, the boss's side: warnings given and coffee
## cups left (one per turn). Centre: the office clock. Right, the cat's side:
## a bar up to the quota and FUN banked of the FUN he needs.

const HEIGHT := 12
const CUPS_X := 36.0
## Room per warning card: the sprite is 10 wide.
const WARN_STEP := 11.0
## Room per cup: the sprite is 11 wide.
const CUP_STEP := 12.0
## How strongly a drunk cup and a warning not yet given still show.
const FADED := Color(1, 1, 1, 0.4)
const BAR := Rect2(182, 4, 40, 4)


## Returns the FUN line it wrote.
static func paint(canvas: CanvasItem, run: Run, tuning: Tuning) -> String:
	canvas.draw_rect(Rect2(0, 0, 320, HEIGHT), Style.INK)
	for i in tuning.strikes_to_fire:
		var r := Rect2(3 + i * WARN_STEP, 2, 8, 8)
		# A given warning is a red card; one still to come is the same card, faded.
		if SpriteBook.draw_prop(canvas, &"hud_warning", Vector2(2 + i * WARN_STEP, 1), Color.WHITE if i < run.strikes else FADED):
			continue
		if i < run.strikes:
			canvas.draw_rect(r, Style.DANGER)
			Style.text(canvas, Vector2(r.position.x + 2, 10), "!", Style.PAPER)
		else:
			canvas.draw_rect(r, Style.PAPER, false, 1.0)
	for i in tuning.cups:
		_cup(canvas, Vector2(CUPS_X + i * CUP_STEP, 1), i < run.boss.cups_left)
	Style.typed(canvas, Vector2(0, 10), run.clock_text(), Style.PAPER, HORIZONTAL_ALIGNMENT_CENTER, 320)
	var share := clampf(float(run.score) / maxf(tuning.quota, 1.0), 0.0, 1.0)
	canvas.draw_rect(BAR, Style.SUIT)
	canvas.draw_rect(Rect2(BAR.position, Vector2(BAR.size.x * share, BAR.size.y)), Style.ACCENT)
	# The quota: a finish flag at the end of the bar.
	if not SpriteBook.draw_prop(canvas, &"hud_quota", Vector2(BAR.end.x - 1, 0)):
		canvas.draw_line(Vector2(BAR.end.x, 1), Vector2(BAR.end.x, HEIGHT - 1), Style.PAPER)
	var fun := fun_text(run.score, tuning.quota)
	Style.typed(canvas, Vector2(0, 10), fun, Style.ACCENT if share >= 1.0 else Style.PAPER, HORIZONTAL_ALIGNMENT_RIGHT, 320)
	return fun


static func fun_text(score: int, quota: int) -> String:
	return "FUN %d/%d " % [score, quota]


## A coffee cup, full or drunk.
static func _cup(canvas: CanvasItem, at: Vector2, full: bool) -> void:
	# A drunk cup is the same mug, faded.
	if SpriteBook.draw_prop(canvas, &"hud_cup", at, Color.WHITE if full else FADED):
		return
	at += Vector2(3, 2)
	var body := Rect2(at, Vector2(5, 6))
	if full:
		canvas.draw_rect(body, Style.PAPER)
		canvas.draw_rect(Rect2(at + Vector2(1, 1), Vector2(3, 1)), Color("#7a4a2a"))
	else:
		canvas.draw_rect(body, Style.SUIT, false, 1.0)
	canvas.draw_rect(Rect2(at + Vector2(5, 2), Vector2(1, 2)), Style.PAPER if full else Style.SUIT)
