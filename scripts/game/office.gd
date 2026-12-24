class_name Office
extends Node2D
## Draws a Run: the room, the bulldog boss in front of the window, the cat behind
## its desk on the right, the door at the far left, and short-lived labels.
## Sprites come from SpriteBook; any pose without art is drawn as grey shapes.
## Holds no rules; Main steps the run.

const P = BossMove.Phase
## Sprite anchors are the bottom centre of the sprite's canvas.
const CAT_AT := Vector2(259, 170)
const BOSS_AT := Vector2(172, 175)
## The boss's head, relative to his anchor: speech bubbles and line of sight start here.
const HEAD := Vector2(0, -100)
const DESK_AT := Vector2(184, 108)
## The goldfish bowl, at the desk's left end beside the monitor.
const FISHBOWL_AT := Vector2(206, 123)
## The monitor's glass on the desk sprite, in room coordinates.
const SCREEN := Rect2(225, 117, 15, 18)
## Door and whiteboard as painted in room.png.
const DOOR := Rect2(0, 28, 26, 132)
const BOARD := Rect2(88, 66, 46, 33)
const BALL := Vector2(232, 34)
## The warning stamp's centre: over the boss's legs, so his face and pointing
## hand stay visible through the lecture.
const STAMP_AT := Vector2(112, 150)
const FLOAT_TIME := 1.4
## Under the multiplier's place: the pot, or what the cat pretends to do.
const CAPTION_AT := Vector2(4, 38)
## "HOLD = LOOK" over the boss's head, below the demo's strip and above his bubbles,
## between the longest work caption and the wall clock.
const HOLD_AT := BOSS_AT + HEAD + Vector2(-6, -35)
const LINE_TIME := 2.2
## Speech bubbles: where the boss speaks from (the top of his head), the tail's
## length, the box height and the side padding, in game pixels.
const MOUTH := Vector2(6, -8)
const TAIL := 6.0
const BUBBLE_H := 16.0
const BUBBLE_PAD := 6.0
## A bubble rises 2 px into place as it appears and fades over its last 0.2 s.
const BUBBLE_IN := 0.1
const BUBBLE_OUT := 0.2
## "TAP!" over the cat, under the wall clock.
const TAP_AT := CAT_AT + Vector2(-16, -98)
## The first-seconds hints ("TAP!", "HOLD = LOOK") go after this long, or once
## that side has acted.
const HINT_TIME := 10.0
## Confetti at ×5: how long a burst falls, and how many pieces.
const CONFETTI_TIME := 1.6
const CONFETTI_COUNT := 24
const CONFETTI_COLORS: Array[Color] = [Style.ACCENT, Style.SCREEN_GAME, Style.PAPER, Color("#ffd23f")]
## The party vanishes in two frames when the cat stops: one poof frame each.
const VANISH_FRAME := 0.08
## A catch jolts the room once, by at most this many pixels; nothing else shakes.
const SHAKE_MAX := 2.0
## Seconds for the stamp and a new tier label to pop in.
const POP_TIME := 0.35
## Fired: seconds the cat takes to carry his box from the desk out of the door.
const EXIT_TIME := 2.5
const EXIT_TO := Vector2(14, 170)
## The wall clock in room.png: its centre and hand lengths (the hands are drawn here).
const CLOCK_AT := Vector2i(260, 44)
const HOUR_HAND := 4
const MINUTE_HAND := 6
const HAND := Color("#211718")

var run: Run
## Short-lived labels, kept here so tests can read them.
var float_text := ""
var stamp_text := ""
var boss_line := ""
## True after the first stop during the boss's turn; until then "STOP!" shows.
var tutorial_done := false
## True once the person at the cat's button has kept a pot from a streak that reached ×2;
## until then its strip says how. A few stray taps bank too, but teach nothing.
var pot_kept := false
var work_pose := ""
## Which sides a bot is playing; Main keeps these current.
var bot_cat := false
var bot_boss := false
## "Press = hold": one tap of the boss starts a look.
var press_is_hold := false
## In a browser the bot strips name the keyboard's letters.
var web := OS.has_feature("web")
## The FUN line the HUD last wrote.
var hud_fun := ""
## A touch screen: bot strips say "tap this side" instead of naming a key.
var touch := DisplayServer.is_touchscreen_available()
## Whether each side has acted yet; the hint over it shows until then.
var cat_started := false
var boss_turned := false
## Falling confetti pieces: {at, speed, sway, color, spin}.
var confetti: Array[Dictionary] = []
## Off in the operator menu for players who find shaking uncomfortable.
var shake_enabled := true

var _float_left := 0.0
var _line_left := 0.0
## Seconds since the current boss line appeared, for its pop-in.
var _line_age := 0.0
## The boss's last phase, to tell a hint that ran out of cups from a fake.
var _boss_was: BossMove.Phase = P.AWAY
const OUT_OF_COFFEE := "Out of coffee. TAP = bluff"
const OUT_OF_COFFEE_TOGGLE := "Out of coffee. TAP TAP = bluff"
var _clock := 0.0
## The cat animation clock; it stops while a catch freezes the cat.
var _cat_clock := 0.0
var _confetti_left := 0.0
var _vanish_left := 0.0
var _rng := RandomNumberGenerator.new()
## The multiplier tier the running streak has reached.
var _streak_tier := 0
var _trauma := 0.0
var _stamp_age := INF
var _tier_age := INF
## Seconds since the fired cat began to walk, below 0 while the stamp comes down; INF
## while he still works here.
var _exit_age := INF


func setup(the_run: Run, gag_seed := 0) -> void:
	run = the_run
	_rng.seed = gag_seed
	work_pose = Gags.WORK_POSES[0]
	run.banked.connect(_on_banked)
	run.caught.connect(_on_caught)
	run.boss.phase_changed.connect(_on_boss_phase)
	run.play_started.connect(func(): cat_started = true)
	run.tier_up.connect(_on_tier_up)
	run.finished.connect(func(_score: int, cause: StringName): _exit_age = -run.tuning.catch_freeze if cause == &"fired" else INF)
	queue_redraw()


func _process(delta: float) -> void:
	_clock += delta
	_trauma = Juice.decay(_trauma, delta, 1.5)
	_stamp_age += delta
	_tier_age += delta
	_exit_age += delta
	position = shake_offset()
	# What is said about a catch lasts as long as the lecture, so these count as the run does: a
	# slow frame is max_step of the day at most.
	var game := minf(delta, run.tuning.max_step) if run != null else delta
	_float_left = maxf(_float_left - game, 0.0)
	_line_left = maxf(_line_left - game, 0.0)
	_line_age += game
	_vanish_left = maxf(_vanish_left - delta, 0.0)
	_confetti_left = maxf(_confetti_left - delta, 0.0)
	if _confetti_left <= 0.0:
		confetti.clear()
	for c in confetti:
		c.at += Vector2(sin(_clock * 4.0 + c.sway) * 12.0, c.speed) * delta
		c.spin += delta * 8.0
	queue_redraw()


## Which poof frame shows while the party vanishes: 0, 1, or -1 when it is over.
func vanish_frame() -> int:
	if _vanish_left <= 0.0:
		return -1
	return 0 if _vanish_left > VANISH_FRAME else 1


func shake_offset() -> Vector2:
	if not shake_enabled or _trauma <= 0.0:
		return Vector2.ZERO
	return Juice.jolt(_trauma, SHAKE_MAX).round()


func stamp_scale() -> float:
	return Juice.press(_stamp_age / POP_TIME)


func tier_scale() -> float:
	return Juice.pop(_tier_age / POP_TIME)


func _on_tier_up(tier: int) -> void:
	_streak_tier = tier
	_tier_age = 0.0
	if tier < 3:
		return
	confetti.clear()
	for i in CONFETTI_COUNT:
		confetti.append({
			at = Vector2(_rng.randf_range(196, 316), _rng.randf_range(Hud.HEIGHT - 30, Hud.HEIGHT)),
			speed = _rng.randf_range(40, 80),
			sway = _rng.randf() * TAU,
			color = CONFETTI_COLORS[i % CONFETTI_COLORS.size()],
			spin = _rng.randf() * 4.0,
		})
	_confetti_left = CONFETTI_TIME


func _end_party() -> void:
	confetti.clear()
	_confetti_left = 0.0


func _on_banked(amount: int, _bonus: int, tell_left: float) -> void:
	_end_party()
	_vanish_left = VANISH_FRAME * 2.0
	pot_kept = pot_kept or (_streak_tier > 0 and not bot_cat)
	_streak_tier = 0
	float_text = "+%d FUN" % amount
	if tell_left >= 0.0:
		tutorial_done = true
	if tell_left >= 0.0 and tell_left <= run.tuning.phew_margin:
		float_text += "  PHEW! %.2f s" % tell_left
	_float_left = FLOAT_TIME
	work_pose = Gags.WORK_POSES[_rng.randi_range(0, Gags.WORK_POSES.size() - 1)]


func _on_caught(lost: int, strikes: int) -> void:
	_end_party()
	_vanish_left = 0.0
	_streak_tier = 0
	_trauma = 1.0
	_stamp_age = 0.0
	# The pot is lost, not the FUN already banked (which the HUD shows).
	float_text = "CAUGHT! pot lost: %d" % lost if lost > 0 else "CAUGHT!"
	stamp_text = Gags.warning(strikes)
	boss_line = Gags.caught_line(run.caught_tier)
	_line_age = 0.0
	_float_left = run.tuning.catch_freeze + run.tuning.lecture_time
	_line_left = _float_left


func _on_boss_phase(phase: BossMove.Phase) -> void:
	var was := _boss_was
	_boss_was = phase
	if phase == P.TURN:
		boss_turned = true
	if phase == P.HINT:
		_line_left = 0.0 # the "?" is what the cat has to see
	# Held through the hint with no cups left: he cannot turn, and says why. A tap that
	# only met the bluff's cooldown ends the hint too, with the button already up.
	if phase == P.AWAY and was == P.HINT and run.boss.button_down() and run.boss.cups_left == 0 and not run.is_over:
		boss_line = OUT_OF_COFFEE_TOGGLE if press_is_hold else OUT_OF_COFFEE
		_line_age = 0.0
		_line_left = LINE_TIME
		return
	# A look that saw nothing ends with a remark.
	if phase == P.RETURN and was == P.LOOK and _line_left <= 0.0 and not run.is_over:
		boss_line = Gags.NOTHING_SEEN[_rng.randi_range(0, Gags.NOTHING_SEEN.size() - 1)]
		_line_age = 0.0
		_line_left = LINE_TIME * 0.6


func _draw() -> void:
	if run == null:
		return
	if not SpriteBook.draw_prop(self, &"room", Vector2.ZERO):
		draw_rect(Rect2(0, 0, 320, 180), Style.WALL)
		draw_rect(Rect2(0, 146, 320, 34), Style.FLOOR)
		draw_rect(DOOR, Color("#b98b5e"))
		draw_rect(DOOR, Style.INK, false, 1.0)
	elif not SpriteBook.grey:
		draw_clock_hands(self, run.elapsed / run.tuning.day_length * DayStats.DAY_MINUTES)
	_draw_board()
	_draw_boss()
	if leaving():
		_draw_desk()
		_draw_exit()
	else:
		_draw_cat()
		_draw_desk()
	_draw_party()
	_draw_labels()
	hud_fun = Hud.paint(self, run, run.tuning)


## True while the fired cat walks out with his box.
func leaving() -> bool:
	return _exit_age >= 0.0 and _exit_age < INF


## The third catch: the same freeze and stamp as the first two, before he walks.
func being_fired() -> bool:
	return _exit_age < 0.0


func shows_stamp() -> bool:
	return being_fired() or run.freeze_left > 0.0 or (run.boss.phase == P.LECTURE and _line_left > 0.0)


func cat_pose() -> StringName:
	return &"cat_caught" if being_fired() else Poses.cat(run)


func boss_pose() -> StringName:
	return &"boss_angry" if being_fired() else Poses.boss(run).pose


## Where the leaving cat's feet are now: from his desk to the door.
func exit_at() -> Vector2:
	return CAT_AT.lerp(EXIT_TO, clampf(_exit_age / EXIT_TIME, 0.0, 1.0))


func _draw_exit() -> void:
	var at := exit_at()
	if not SpriteBook.draw(self, &"cat_box", at, _exit_age, -1.0, true):
		_draw_cat_shape(at + Vector2(0, -56))
		draw_rect(Rect2(at + Vector2(-16, -44), Vector2(32, 18)), Color("#cc9860"))


## The wall clock's hands for `minutes` past 09:00, drawn pixel by pixel so they
## stay crisp. Static, so the dimmed office behind other screens can show it too.
static func draw_clock_hands(canvas: CanvasItem, minutes: float, tint := Color.WHITE) -> void:
	var m := clampf(minutes, 0.0, DayStats.DAY_MINUTES)
	var hour_turn := fmod(9.0 + m / 60.0, 12.0) / 12.0
	var minute_turn := fmod(m, 60.0) / 60.0
	var ink := HAND * tint
	for hand in [[hour_turn, HOUR_HAND], [minute_turn, MINUTE_HAND]]:
		var a: float = hand[0] * TAU
		var tip := Vector2(CLOCK_AT) + Vector2(sin(a), -cos(a)) * float(hand[1])
		_pixel_line(canvas, Vector2(CLOCK_AT), tip, ink)
	canvas.draw_rect(Rect2(Vector2(CLOCK_AT), Vector2.ONE), ink)


static func _pixel_line(canvas: CanvasItem, from: Vector2, to: Vector2, color: Color) -> void:
	var n := maxi(int(maxf(absf(to.x - from.x), absf(to.y - from.y))), 1)
	for i in n + 1:
		var p := from.lerp(to, float(i) / n).round()
		canvas.draw_rect(Rect2(p, Vector2.ONE), color)


func _draw_board() -> void:
	var line := board_line()
	Style.text_fit(self, line.position, Gags.board(run.hour()), Style.CALM, HORIZONTAL_ALIGNMENT_CENTER, line.size.x)


## The line the whiteboard's word is centred on (its baseline is the top edge).
static func board_line() -> Rect2:
	return Rect2(BOARD.position.x + 2, BOARD.position.y + 21, BOARD.size.x - 4, 0)


func _draw_desk() -> void:
	if SpriteBook.draw_prop(self, &"desk", DESK_AT):
		_draw_screen(SCREEN)
		SpriteBook.draw_prop(self, &"fishbowl", FISHBOWL_AT)
		return
	draw_rect(Rect2(DESK_AT + Vector2(20, 28), Vector2(104, 6)), Style.INK)
	draw_rect(Rect2(DESK_AT + Vector2(24, 34), Vector2(96, 36)), Color("#b98b5e"))
	_draw_screen(Rect2(DESK_AT + Vector2(30, 4), Vector2(28, 20)))


## What the monitor shows: a game while the cat plays, a spreadsheet otherwise.
func _draw_screen(screen: Rect2) -> void:
	if screen == SCREEN and SpriteBook.draw_prop(self, &"screen_game" if run.is_playing() else &"screen_work", screen.position):
		return
	if run.is_playing():
		draw_rect(screen, Style.SCREEN_GAME)
		var x := screen.position.x + fmod(_clock * 20.0, screen.size.x - 3.0)
		draw_rect(Rect2(x, screen.position.y + screen.size.y / 2.0 - 1.0, 3, 3), Style.ACCENT)
	else:
		draw_rect(screen, Style.PAPER)
		for i in int(screen.size.y / 4.0):
			var y := screen.position.y + 2.0 + i * 4.0
			draw_line(Vector2(screen.position.x, y), Vector2(screen.end.x, y), Style.SCREEN_OFF)


func _draw_cat() -> void:
	var pose := cat_pose()
	if pose == &"cat_work":
		pose = Gags.work_sprite(work_pose)
	# While playing, each tap is one dance step; otherwise the loop runs on the clock.
	if run.freeze_left <= 0.0:
		_cat_clock = SpriteBook.time_for_frame(pose, run.stats.taps) if run.is_playing() else _clock
	if SpriteBook.draw(self, pose, CAT_AT, _cat_clock):
		return
	_draw_cat_shape(CAT_AT + Vector2(0, -56))


func _draw_cat_shape(c: Vector2) -> void:
	var playing := run.is_playing()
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


## Party props that are not in the cat's sprite: at ×5 the disco ball, its light
## spots and a burst of confetti; when the cat stops, a two-frame poof.
func _draw_party() -> void:
	if run.is_playing() and run.pot.tier() >= 3:
		_draw_spots()
		if not SpriteBook.draw(self, &"disco_ball", Vector2(BALL.x, Hud.HEIGHT + 28), _clock):
			draw_line(Vector2(BALL.x, Hud.HEIGHT), BALL, Style.INK)
			draw_circle(BALL, 7, Color("#c9d3e0"))
	for c in confetti:
		var at: Vector2 = c.at.round()
		# The frame follows the spin: the piece tumbles, it does not flash.
		if not SpriteBook.draw(self, &"confetti", at, 0.0, fmod(c.spin, 1.0), false, c.color):
			draw_rect(Rect2(at, Vector2(2, 1 + int(c.spin) % 2)), c.color)
	var poof := vanish_frame()
	if poof >= 0 and not SpriteBook.draw(self, &"poof", CAT_AT + Vector2(0, -34), 0.0, float(poof)):
		draw_circle(CAT_AT + Vector2(0, -44), 18.0 - poof * 6.0, Color(Style.PAPER, 0.8 - poof * 0.4))


## Light spots sweep slowly over the wall round the ball. They glide and change
## colour twice a second; nothing flashes (accessibility: under 3 flashes a second).
func _draw_spots() -> void:
	var shade := int(_clock * 2.0)
	for k in 4:
		var a := _clock * 0.9 + k * TAU / 4.0
		var at := BALL + Vector2(cos(a) * 46.0, 34.0 + sin(a) * 18.0)
		var tint: Color = CONFETTI_COLORS[(k + shade) % CONFETTI_COLORS.size()]
		tint.a = 0.55
		if not SpriteBook.draw_prop(self, &"light_spot", (at - Vector2(12, 12)).round(), tint):
			draw_circle(at, 5, tint)


func _draw_boss() -> void:
	var b := run.boss
	var look := Poses.boss(run)
	var pose := boss_pose()
	var at := BOSS_AT
	if not SpriteBook.draw(self, pose, at, _clock, look.progress):
		_draw_boss_shape(at + Vector2(0, -70), pose)
	var head := at + HEAD
	if shows_sight():
		var eye := Style.DANGER if b.sees() or b.phase == P.LECTURE else Style.INK
		draw_line(head, CAT_AT + Vector2(0, -70), Color(eye, 0.35), 1.0) # line of sight
	# One bubble at a time: a line still showing keeps the "?" and "…" away.
	if _line_left <= 0.0:
		if b.phase == P.TURN:
			_draw_alarm(head + Vector2(20, -16))
		elif boss_says() != "":
			_bubble(head + MOUTH, boss_says(), b.phase_time, -1.0)


## The red "!" of a turn, with a paper edge: red alone sinks into the blue window.
func _draw_alarm(at: Vector2) -> void:
	for side in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
		Style.title(self, at + side, "!", 16, Style.PAPER)
	Style.title(self, at, "!", 16, Style.DANGER)


## What stands in the bubble over the boss now, or nothing. One at a time.
func boss_says() -> String:
	if _line_left > 0.0:
		return boss_line
	match run.boss.phase:
		P.HINT:
			return "?"
		P.FAKE:
			return "…"
	return ""


## The line from his eyes to the cat: while he faces the desk and the cat is at it.
func shows_sight() -> bool:
	return not leaving() and boss_pose() in [&"boss_look", &"boss_angry"]


func _draw_boss_shape(at: Vector2, pose: StringName) -> void:
	draw_rect(Rect2(at + Vector2(-14, -24), Vector2(28, 54)), Style.SUIT)
	draw_circle(at + Vector2(0, -32), 10, Style.SKIN)
	if pose == &"boss_look" or pose == &"boss_angry":
		draw_rect(Rect2(at + Vector2(-5, -34), Vector2(3, 3)), Style.INK)
		draw_rect(Rect2(at + Vector2(2, -34), Vector2(3, 3)), Style.INK)
	else:
		draw_arc(at + Vector2(0, -32), 10, PI, TAU, 10, Style.INK, 3.0) # back of the head


func _draw_labels() -> void:
	var playing := run.is_playing()
	if playing:
		var k := tier_scale()
		draw_set_transform(Vector2(4, 20), 0.0, Vector2(k, k))
		_note(Vector2(0, 4), Gags.tier_label(run.pot.tier(), run.pot.mult()), Style.ACCENT_TEXT)
		draw_set_transform(Vector2.ZERO)
		_note(CAPTION_AT, pot_label(), Style.INK)
	elif shows_work():
		_note(CAPTION_AT, work_pose, Style.CALM)
	if _float_left > 0.0:
		_note(float_at(), float_text, Style.DANGER if float_text.begins_with("CAUGHT") else Style.INK)
	var early := run.elapsed < HINT_TIME
	# Each hint is for the person on that side, so none over a bot.
	# While he turns or looks, the cat's hint is STOP!, never TAP!. None under a lecture either:
	# the button is off.
	var turning := run.boss.tell_left() >= 0.0 or run.boss.sees()
	if early and not cat_started and not bot_cat and not turning and run.boss.phase != P.LECTURE:
		_note(TAP_AT, "TAP!", Style.ACCENT_TEXT, true)
	if early and not boss_turned and not bot_boss:
		_note(HOLD_AT, look_hint(), Style.ACCENT_TEXT, true)
	# Bot strips sit 4 px inside the bottom edge (their frame spans y-11..y+4).
	if bot_boss and _exit_age == INF:
		_note(Vector2(4, 175), bot_tag(&"boss", touch, Controls.has_pad(&"boss"), Controls.shared_pad(), web), Style.CALM)
	if bot_cat and _exit_age == INF:
		var tag := bot_tag(&"cat", touch, Controls.has_pad(&"cat"), Controls.shared_pad(), web)
		_note(Vector2(316 - Style.text_width(tag), 175), tag, Style.CALM)
	if shows_stop():
		_note(CAT_AT + Vector2(-30, -98), "STOP!", Style.DANGER, true)
	if _line_left > 0.0 and boss_line != "":
		_bubble(BOSS_AT + HEAD + MOUTH, boss_line, _line_age, _line_left)
	if shows_stamp():
		draw_set_transform(STAMP_AT, -0.12, Vector2.ONE * stamp_scale())
		var w := Style.title_width(stamp_text)
		if not SpriteBook.draw_frame(self, &"stamp", Rect2(-w / 2 - 7, -15, w + 14, 21)):
			draw_rect(Rect2(-w / 2 - 4, -12, w + 8, 16), Style.PAPER)
			draw_rect(Rect2(-w / 2 - 4, -12, w + 8, 16), Style.DANGER, false, 2.0)
		Style.title(self, Vector2(-w / 2, 0), stamp_text, 8, Style.DANGER)
		draw_set_transform(Vector2.ZERO)


## The caption of what the cat pretends to do: not while he is caught, told off or fired.
func shows_work() -> bool:
	return not run.is_playing() and run.boss.phase != P.LECTURE and _exit_age == INF


## The pot is not FUN yet: a stop turns it into FUN, a catch loses it. Newcomers hear so
## while there is still something to keep.
func pot_label() -> String:
	var pot := "pot %d" % roundi(run.pot.pot)
	return pot if pot_kept or bot_cat else pot + " – stop to keep it"


## Over the boss in the first seconds: how to look.
func look_hint() -> String:
	return "TAP = LOOK" if press_is_hold else "HOLD = LOOK"


## STOP! over the cat while the boss turns or looks: until the first time he stopped in
## time, and for somebody who took the cat over under a look (the button is off till it ends).
func shows_stop() -> bool:
	if run.cat_spared:
		return true
	if tutorial_done or not (run.boss.tell_left() >= 0.0 or run.boss.sees()):
		return false
	return run.is_playing() or (run.elapsed < HINT_TIME and not cat_started and not bot_cat)


## Where "+120 FUN" or "CAUGHT!" is now: it rises while it shows, but not in the freeze.
func float_at() -> Vector2:
	var rise := maxf(1.0 - _float_left / FLOAT_TIME, 0.0) * 8.0 if run.freeze_left <= 0.0 and not being_fired() else 0.0
	return Vector2(4, 61 - rise)


## The paper strip under a label of this width written at `at`.
static func note_box(at: Vector2, width: float) -> Rect2:
	return Rect2(at - Vector2(3, 11), Vector2(width + 6, 15))


## A label on a paper strip, so it reads over the painted room.
func _note(at: Vector2, s: String, color: Color, big := false) -> void:
	if s == "":
		return
	var w := Style.title_width(s) if big else Style.text_width(s)
	if not SpriteBook.draw_frame(self, &"note", note_box(at, w)):
		draw_rect(Rect2(at - Vector2(2, 10), Vector2(w + 4, 13)), Style.PAPER)
	if big:
		Style.title(self, at, s, 8, color)
	else:
		Style.text(self, at, s, color)


## A speech bubble drawn on the game's pixel grid: paper with a 1 px ink line
## and cut corners, its tail running down to tip (the speaker), the words
## centred. age: seconds shown (it rises 2 px into place); left: seconds to go
## (it fades out at the end), or -1 for a bubble that just vanishes.
func _bubble(tip: Vector2, s: String, age: float, left: float) -> void:
	var box := bubble_box(tip, Style.text_width(s))
	if age < BUBBLE_IN:
		box.position.y += 2.0 if age < BUBBLE_IN / 2.0 else 1.0
	var a := 1.0 if left < 0.0 else clampf(left / BUBBLE_OUT, 0.0, 1.0)
	var paper := Color(Style.PAPER, a)
	var ink := Color(Style.INK, a)
	var bx := clampf(roundf(tip.x) - 3.0, box.position.x + 3.0, box.end.x - 9.0)
	var bottom := box.end.y
	# Ink first, one pixel larger; then the paper over it, so the line is 1 px all round.
	_cut_rect(box, ink)
	draw_colored_polygon(PackedVector2Array([Vector2(bx - 1, bottom - 1), Vector2(bx + 7, bottom - 1), tip + Vector2(0, 1)]), ink)
	_cut_rect(box.grow(-1.0), paper)
	draw_colored_polygon(PackedVector2Array([Vector2(bx, bottom - 2), Vector2(bx + 6, bottom - 2), tip + Vector2(0, -0.5)]), paper)
	var w := Style.text_width(s)
	Style.text(self, Vector2(box.position.x + roundf((box.size.x - w) / 2.0), box.position.y + 11.0), s, ink)


## Where a bubble's box goes: above the tip, centred on it, inside the screen
## and below the HUD strip. Whole pixels, so its line stays on the pixel grid.
static func bubble_box(tip: Vector2, text_w: float) -> Rect2:
	var w := maxf(roundf(text_w) + BUBBLE_PAD * 2.0, 20.0)
	var x := clampf(roundf(tip.x - w / 2.0), 2.0, 318.0 - w)
	var y := maxf(roundf(tip.y - TAIL - BUBBLE_H), Hud.HEIGHT + 2.0)
	return Rect2(x, y, w, BUBBLE_H)


## A rectangle with its four corner pixels cut, for a softer pixel-art box.
func _cut_rect(r: Rect2, c: Color) -> void:
	draw_rect(Rect2(r.position.x + 1.0, r.position.y, r.size.x - 2.0, r.size.y), c)
	draw_rect(Rect2(r.position.x, r.position.y + 1.0, r.size.x, r.size.y - 2.0), c)


## The strip over a side a bot plays: how to take it over, by key on a
## keyboard, by a tap on that half of the screen on a phone. With gamepads (pad:
## one that plays this side is connected) the free one plays it; with a single,
## shared one, that hand's buttons do.
static func bot_tag(side: StringName, on_touch: bool, pad := false, shared := false, letters := true) -> String:
	var boss := side == &"boss"
	var who := "BOSS" if boss else "CAT"
	if on_touch:
		return "%s: bot. tap this side to play" % who
	if not letters: # the booth: two buttons, or gamepads
		if pad and not shared:
			return "%s: bot. take the %s gamepad to play" % [who, "left" if boss else "right"]
		var it := ("the D-pad" if boss else "gamepad A") if pad else ("the left button" if boss else "the right button")
		return "%s: bot. press %s to play" % [who, it]
	var button := "Z" if boss else "M"
	if pad and shared:
		button += " or the D-pad" if boss else " or gamepad A"
	elif pad:
		button += " or its gamepad"
	return "%s: bot. press %s to play" % [who, button]


## The same for the title and the join screen, where each side has a card of its own: one
## short line, verb "start" or "join". In a browser the keys work beside any gamepad.
static func start_tag(side: StringName, verb: String, on_touch: bool, pad := false, shared := false, letters := true) -> String:
	var boss := side == &"boss"
	if on_touch:
		return "tap here to %s" % verb
	if letters:
		var key := "Z" if boss else "M"
		if not pad:
			return "press %s to %s" % [key, verb]
		return "%s or %s to %s" % [key, ("D-pad" if boss else "pad A") if shared else "pad", verb]
	if pad and shared:
		return "%s to %s" % ["D-pad" if boss else "gamepad A", verb]
	return "%s %s to %s" % ["left" if boss else "right", "pad" if pad else "button", verb]
