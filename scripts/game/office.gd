class_name Office
extends Node2D
## Draws a Run as a grey box: the cat at its desk on the left, the boss at his
## whiteboard on the right, the door, and short-lived labels. Holds no rules;
## Main steps the run.

const P = BossMove.Phase
const CAT_AT := Vector2(46, 98)
const BOSS_AT := Vector2(244, 96)
const DOOR := Rect2(288, 44, 28, 96)
const FLOAT_TIME := 1.4
const LINE_TIME := 2.2

var run: Run
## Short-lived labels, kept here so tests can read them.
var float_text := ""
var stamp_text := ""
var boss_line := ""
## True after the first release during the boss's turn; until then "LET GO!" shows.
var tutorial_done := false
var work_pose := ""

var _float_left := 0.0
var _line_left := 0.0
var _clock := 0.0
var _rng := RandomNumberGenerator.new()


func setup(the_run: Run, gag_seed := 0) -> void:
	run = the_run
	_rng.seed = gag_seed
	work_pose = Gags.WORK_POSES[0]
	run.banked.connect(_on_banked)
	run.caught.connect(_on_caught)
	run.boss.phase_changed.connect(_on_boss_phase)
	queue_redraw()


func _process(delta: float) -> void:
	_clock += delta
	_float_left = maxf(_float_left - delta, 0.0)
	_line_left = maxf(_line_left - delta, 0.0)
	queue_redraw()


func _on_banked(amount: int, _bonus: int, tell_left: float) -> void:
	float_text = "+%d" % amount
	if tell_left >= 0.0:
		tutorial_done = true
	if tell_left >= 0.0 and tell_left <= run.tuning.phew_margin:
		float_text += "  PHEW! %.2f s" % tell_left
	_float_left = FLOAT_TIME
	work_pose = Gags.WORK_POSES[_rng.randi_range(0, Gags.WORK_POSES.size() - 1)]


func _on_caught(lost: int, strikes: int) -> void:
	float_text = "CAUGHT! -%d FUN" % lost
	stamp_text = Gags.warning(strikes)
	boss_line = Gags.caught_line(run.caught_tier)
	_float_left = run.tuning.catch_freeze + run.tuning.lecture_time
	_line_left = _float_left


func _on_boss_phase(phase: BossMove.Phase) -> void:
	# A look that saw nothing ends with a remark.
	if phase == P.RETURN and _line_left <= 0.0 and not run.is_over:
		boss_line = Gags.NOTHING_SEEN[_rng.randi_range(0, Gags.NOTHING_SEEN.size() - 1)]
		_line_left = LINE_TIME * 0.6


func _draw() -> void:
	if run == null:
		return
	draw_rect(Rect2(0, 0, 320, 180), Style.WALL)
	draw_rect(Rect2(0, 140, 320, 40), Style.FLOOR)
	_draw_board()
	_draw_door()
	_draw_desk()
	_draw_cat()
	_draw_boss()
	_draw_labels()
	Hud.paint(self, run, run.tuning)


func _draw_board() -> void:
	var r := Rect2(196, 26, 78, 40)
	draw_rect(r, Style.PAPER)
	draw_rect(r, Style.INK, false, 1.0)
	Style.text(self, Vector2(r.position.x, r.position.y + 24), Gags.board(run.hour()), Style.CALM, HORIZONTAL_ALIGNMENT_CENTER, r.size.x)


func _draw_door() -> void:
	draw_rect(DOOR, Color("#b98b5e"))
	draw_rect(DOOR, Style.INK, false, 1.0)
	var knob := Vector2(DOOR.position.x + 5, 96)
	var turning := run.boss.phase == P.HANDLE
	var angle := 0.9 if turning else 0.0
	draw_line(knob, knob + Vector2(7, 0).rotated(angle), Style.DANGER if turning else Style.INK, 2.0)
	if turning:
		Style.title(self, Vector2(DOOR.position.x + 4, DOOR.position.y - 4), "!", 16, Style.DANGER)


func _draw_desk() -> void:
	draw_rect(Rect2(12, 116, 112, 6), Style.INK)
	draw_rect(Rect2(16, 122, 4, 18), Style.INK)
	draw_rect(Rect2(116, 122, 4, 18), Style.INK)
	var screen := Rect2(78, 88, 36, 24)
	draw_rect(screen.grow(2), Style.INK)
	if run.is_playing():
		draw_rect(screen, Style.SCREEN_GAME)
		for i in 3:
			var x := screen.position.x + 4 + fmod(_clock * 30.0 + i * 12.0, 28.0)
			draw_rect(Rect2(x, screen.position.y + 6 + i * 6, 4, 4), Style.ACCENT)
	else:
		draw_rect(screen, Style.PAPER)
		for i in 4:
			draw_line(Vector2(screen.position.x, screen.position.y + 5 + i * 5), Vector2(screen.end.x, screen.position.y + 5 + i * 5), Style.SCREEN_OFF)
	draw_rect(Rect2(114, 106, 8, 10), Color("#8fd3ff")) # goldfish bowl
	draw_rect(Rect2(116, 110, 3, 2), Style.ACCENT)


func _draw_cat() -> void:
	var c := CAT_AT
	var playing := run.is_playing()
	var tier := run.pot.tier() if playing else 0
	var frozen := run.freeze_left > 0.0
	draw_circle(c + Vector2(0, 6), 14, Style.CAT)
	draw_circle(c + Vector2(0, -12), 11, Style.CAT)
	for side in [-1, 1]:
		draw_colored_polygon(PackedVector2Array([c + Vector2(side * 10, -16), c + Vector2(side * 4, -22), c + Vector2(side * 9, -28)]), Style.CAT)
	var eye_shift := Vector2(3, 0) if playing else Vector2.ZERO
	for side in [-1, 1]:
		var e := c + Vector2(side * 4, -13) + eye_shift
		if frozen:
			draw_circle(e, 2.5, Style.PAPER)
			draw_circle(e, 1, Style.INK)
		else:
			draw_rect(Rect2(e - Vector2(1, 1), Vector2(2, 2)), Style.INK)
	if playing:
		if tier >= 1:
			draw_rect(Rect2(c + Vector2(8, 2), Vector2(10, 6)), Style.INK) # joystick
		if tier >= 2:
			draw_arc(c + Vector2(0, -14), 12, PI, TAU, 12, Style.INK, 2.0) # headphones
			draw_rect(Rect2(c + Vector2(-26, 14), Vector2(10, 8)), Color("#e8c547")) # chips
		if tier >= 3:
			var ball := Vector2(70, 34)
			draw_line(Vector2(ball.x, Hud.HEIGHT), ball, Style.INK)
			draw_circle(ball, 7, Color("#c9d3e0"))
			# At most 2.5 flashes a second (accessibility: no more than 3).
			if int(_clock * 5.0) % 2 == 0:
				for k in 4:
					draw_rect(Rect2(ball + Vector2(cos(k * 1.6) * 16, sin(k * 1.6) * 10), Vector2(3, 3)), Style.ACCENT)


func _draw_boss() -> void:
	var b := run.boss
	var at := BOSS_AT
	var in_door := b.move == BossMove.Kind.STEP_OUT and (b.phase == P.LOOK or b.phase == P.RETURN)
	if b.phase == P.OUT or b.phase == P.HANDLE or (b.move == BossMove.Kind.STEP_OUT and b.phase == P.HINT and b.phase_time > 0.3):
		Style.text(self, Vector2(196, 86), "(out)", Style.CALM, HORIZONTAL_ALIGNMENT_CENTER, 96)
		return
	if in_door:
		at = Vector2(DOOR.position.x + 14, 96)
	draw_rect(Rect2(at + Vector2(-14, -24), Vector2(28, 54)), Style.SUIT)
	draw_circle(at + Vector2(0, -32), 10, Style.SKIN)
	var facing := b.phase in [P.LOOK, P.LECTURE] or in_door
	var half := b.phase in [P.TURN, P.RETURN]
	if facing:
		var eye := Style.DANGER if b.sees() or b.phase == P.LECTURE else Style.INK
		draw_rect(Rect2(at + Vector2(-5, -34), Vector2(3, 3)), eye)
		draw_rect(Rect2(at + Vector2(2, -34), Vector2(3, 3)), eye)
		draw_line(at + Vector2(-90, -26), at + Vector2(-10, -32), Color(eye, 0.35), 1.0) # line of sight
	elif half:
		draw_rect(Rect2(at + Vector2(-6, -34), Vector2(3, 3)), Style.INK)
	else:
		draw_arc(at + Vector2(0, -32), 10, PI, TAU, 10, Style.INK, 3.0) # back of the head
	match b.phase:
		P.HINT:
			_bubble(at + Vector2(10, -56), "?")
		P.TURN:
			Style.title(self, at + Vector2(14, -44), "!", 16, Style.DANGER)
		P.SNEEZE:
			_bubble(at + Vector2(10, -56), "ACHOO!")


func _draw_labels() -> void:
	var c := CAT_AT
	var playing := run.is_playing()
	if playing:
		var label := Gags.tier_label(run.pot.tier(), run.pot.mult())
		Style.text(self, Vector2(4, 34), label, Style.ACCENT)
		Style.text(self, Vector2(4, 48), "pot %d" % roundi(run.pot.pot), Style.INK)
	else:
		Style.text(self, Vector2(4, 48), work_pose, Style.CALM)
	if _float_left > 0.0:
		var rise := (1.0 - _float_left / FLOAT_TIME) * 10.0 if run.freeze_left <= 0.0 else 0.0
		Style.text(self, Vector2(4, 64 - rise), float_text, Style.DANGER if float_text.begins_with("CAUGHT") else Style.INK)
	if not tutorial_done and playing and run.boss.tell_left() >= 0.0:
		Style.title(self, c + Vector2(-24, -40), "LET GO!", 8, Style.DANGER)
	if _line_left > 0.0 and boss_line != "":
		_bubble(BOSS_AT + Vector2(-60, -64), boss_line)
	if run.freeze_left > 0.0 or (run.boss.phase == P.LECTURE and _line_left > 0.0):
		draw_set_transform(Vector2(160, 92), -0.12)
		var w := Style.big().get_string_size(stamp_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x
		draw_rect(Rect2(-w / 2 - 4, -12, w + 8, 16), Style.DANGER, false, 2.0)
		Style.title(self, Vector2(-w / 2, 0), stamp_text, 8, Style.DANGER)
		draw_set_transform(Vector2.ZERO)


func _bubble(at: Vector2, s: String) -> void:
	var w := Style.small().get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x
	var r := Rect2(at - Vector2(4, 11), Vector2(w + 8, 14))
	draw_rect(r, Style.PAPER)
	draw_rect(r, Style.INK, false, 1.0)
	Style.text(self, at, s)
