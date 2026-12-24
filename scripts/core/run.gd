class_name Run
extends RefCounted
## One workday of the duel, with no nodes: step(dt, cat_down, boss_down).
## Each cat press is a tap that adds FUN; a pause banks it. A tap while the
## boss sees loses the pot and is a catch. Three catches and the boss wins;
## at 18:00 the cat wins if the score reaches the quota. Tests, bots and the
## screens all drive this same class.

signal play_started
signal tapped(counted: bool)
signal tier_up(tier: int)
signal banked(amount: int, bonus: int, tell_left: float)
signal caught(lost: int, strikes: int)
signal hour_changed(hour: int)
signal finished(score: int, cause: StringName)

const P = BossMove.Phase

var elapsed := 0.0
var score := 0
var strikes := 0
var is_over := false
## &"cat", &"boss", or empty when the run ended idle.
var winner: StringName = &""
## Seconds left of the catch freeze frame.
var freeze_left := 0.0
## What the boss caught the cat doing (multiplier tier), for the line he says.
var caught_tier := 0
## The hour the cat was fired, or 0.
var fired_hour := 0
## Points the last spotless day added.
var spotless := 0
var pot: FunPot
var boss: Boss
## Somebody took the cat over under a look: the button is off until the boss turns back.
var cat_spared := false
## What the bot had when a person took the cat over (the score and the pot still alive): the
## day keeps it, the person does not sign the board with it.
var bot_fun := 0
## Warnings already given when a person took the boss over.
var bot_warnings := 0
var stats := DayStats.new()

var tuning: Tuning
var _cat_was := false
var _idle := 0.0
var _hour := 9
## The boss's turn progress and time-to-see at the cat's last tap.
var _last_progress := 0.0
var _last_tell := -1.0


func _init(run_tuning: Tuning) -> void:
	tuning = run_tuning
	pot = FunPot.new(run_tuning)
	boss = Boss.new(run_tuning)


## True while the cat's streak is running.
func is_playing() -> bool:
	return pot.live() and boss.phase != P.LECTURE


## Hour on the office clock, 9..18.
func hour() -> int:
	return mini(9 + int(elapsed / (tuning.day_length / 9.0) + 0.00001), 18)


func clock_text() -> String:
	var minutes := DayStats.office_minutes(elapsed, tuning.day_length)
	return "%02d:%02d" % [9 + minutes / 60, minutes % 60]


func step(dt: float, cat_down: bool, boss_down: bool) -> void:
	if is_over:
		return
	var delta := clampf(dt, 0.0, tuning.max_step)
	var closed := elapsed >= tuning.day_length - 0.00001
	# The clock stops at 18:00, but a lecture that started before it is still shown.
	elapsed = minf(elapsed + delta, tuning.day_length)
	freeze_left = maxf(freeze_left - delta, 0.0)
	boss.step(delta, boss_down)
	if hour() != _hour:
		_hour = hour()
		hour_changed.emit(_hour)

	cat_spared = cat_spared and _looking_round()
	var press := cat_down and not _cat_was and not cat_spared and not closed
	_cat_was = cat_down
	# A bot's presses count too: a lone person who stops pressing may be
	# waiting the day out on purpose (no cups left, the quota already made),
	# and a day that just plays out returns to attract by itself.
	if cat_down or boss_down:
		_idle = 0.0
	else:
		_idle += delta

	var lecturing := boss.phase == P.LECTURE
	if not lecturing:
		if press:
			if boss.sees():
				_catch()
				return
			_tap()
		var grew := pot.tick(delta)
		if grew >= 0:
			tier_up.emit(grew)
		stats.top_tier = maxi(stats.top_tier, pot.tier())
		if pot.live():
			stats.play_time += delta
		elif pot.ended():
			_bank()

	if elapsed >= tuning.day_length - 0.00001 and not lecturing:
		_end_day()
	elif _idle + 0.00001 >= tuning.idle_limit and not quota_made():
		_finish(&"idle")


## Whether the cat wins if nothing more happens. Such a cat may rightly sit still (two
## warnings, nothing to gain), so the quiet does not end his day.
func quota_made() -> bool:
	return score + DayStats.spotless_bonus(score, strikes, tuning) >= tuning.quota


## A person has just taken the cat over from the bot. Their press means "me!", not a tap, and
## people drum on the button as they join: a look already under way does not count against them.
func spare_newcomer() -> void:
	cat_spared = _looking_round()
	_cat_was = false # the bot's button was never theirs
	bot_fun = score + roundi(pot.pot)


## A person has just taken the boss over from the bot. Their press means "me!", not a move.
func take_over_boss() -> void:
	boss.swallow_press()
	bot_warnings = strikes


## The FUN the person at the cat's button made, for their board. The spotless bonus counts over
## that share alone.
func own_fun() -> int:
	var own := maxi(score - spotless - bot_fun, 0)
	return own + DayStats.spotless_bonus(own, strikes, tuning) if spotless > 0 else own


## A firing is the person's only if every warning of the day came after they took the boss.
func boss_signs() -> bool:
	return bot_warnings == 0


func _looking_round() -> bool:
	return boss.phase == P.TURN or boss.phase == P.LOOK


## Treat the cat's button as already down: a press used up elsewhere (the
## operator menu) is not a tap.
func swallow_press() -> void:
	_cat_was = true


func _tap() -> void:
	if not pot.live():
		play_started.emit()
	_last_progress = boss.tell_progress() if _looking_round() else 0.0
	_last_tell = boss.tell_left()
	stats.taps += 1
	tapped.emit(pot.tap())


func _bank() -> void:
	var base := roundi(pot.pot)
	var amount := pot.bank(_last_progress)
	score += amount
	stats.best_bank = maxi(stats.best_bank, amount)
	if _last_tell >= 0.0:
		stats.close_calls += 1
		if stats.best_tell_left < 0.0 or _last_tell < stats.best_tell_left:
			stats.best_tell_left = _last_tell
	banked.emit(amount, amount - base, _last_tell)
	_last_progress = 0.0
	_last_tell = -1.0


func _catch() -> void:
	caught_tier = pot.tier()
	var lost := pot.bust()
	bot_fun = mini(bot_fun, score) # the bot's pot, if this one was, reached nobody's score
	_last_progress = 0.0
	_last_tell = -1.0
	strikes += 1
	stats.catches += 1
	caught.emit(lost, strikes)
	if strikes >= tuning.strikes_to_fire:
		fired_hour = hour()
		_finish(&"fired")
		return
	freeze_left = tuning.catch_freeze
	boss.lecture(tuning.catch_freeze + tuning.lecture_time)


func _end_day() -> void:
	if pot.live() or pot.ended():
		_bank()
	spotless = DayStats.spotless_bonus(score, strikes, tuning)
	score += spotless
	_finish(&"clocked_out" if score >= tuning.quota else &"under_quota")


func _finish(cause: StringName) -> void:
	is_over = true
	match cause:
		&"fired", &"under_quota":
			winner = &"boss"
		&"clocked_out":
			winner = &"cat"
	finished.emit(score, cause)
