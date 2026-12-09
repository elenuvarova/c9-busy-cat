class_name Run
extends RefCounted
## One workday with no nodes: step(dt, held) advances it. Holding the button
## fills the pot; letting go banks it; being seen while holding loses it and
## earns a warning. Tests, bots and the screens all drive this same class.

signal play_started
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
## Seconds left of the catch freeze frame.
var freeze_left := 0.0
## What the boss caught the cat doing (multiplier tier), for the line he says.
var caught_tier := 0
## The hour the cat was fired, or 0.
var fired_hour := 0
## Points the last spotless day added.
var spotless := 0
var pot: FunPot
var boss: BossBrain
var stats := DayStats.new()

var tuning: Tuning
var _holding := false
var _idle := 0.0
var _hour := 9


func _init(run_tuning: Tuning, seed: int) -> void:
	tuning = run_tuning
	pot = FunPot.new(run_tuning)
	boss = BossBrain.new(run_tuning, seed)


## True while the cat is playing (button held and not being lectured).
func is_playing() -> bool:
	return _holding


## Hour on the office clock, 9..18.
func hour() -> int:
	return mini(9 + int(elapsed / (tuning.day_length / 9.0) + 0.00001), 18)


func clock_text() -> String:
	var minutes := roundi(clampf(elapsed / tuning.day_length, 0.0, 1.0) * DayStats.DAY_MINUTES)
	return "%02d:%02d" % [9 + minutes / 60, minutes % 60]


func step(dt: float, held: bool) -> void:
	if is_over:
		return
	var delta := clampf(dt, 0.0, tuning.max_step)
	# The clock stops at 18:00, but a lecture that started before it is still shown.
	elapsed = minf(elapsed + delta, tuning.day_length)
	freeze_left = maxf(freeze_left - delta, 0.0)
	boss.step(delta, hour())
	if hour() != _hour:
		_hour = hour()
		hour_changed.emit(_hour)

	var lecturing := boss.phase == P.LECTURE
	var wants := held and not lecturing
	if wants:
		_idle = 0.0
		if not _holding:
			_holding = true
			play_started.emit()
		var grew := pot.tick(delta)
		stats.held_time += delta
		stats.top_tier = maxi(stats.top_tier, pot.tier())
		if grew >= 0:
			tier_up.emit(grew)
		if boss.sees():
			_catch()
			return
	else:
		if _holding:
			_release()
		if not held and not lecturing:
			_idle += delta
	if elapsed >= tuning.day_length - 0.00001 and not lecturing:
		_end_day()
	elif _idle + 0.00001 >= tuning.idle_limit:
		_finish(&"idle")


func _release() -> void:
	_holding = false
	var tell := boss.tell_left()
	var base := roundi(pot.pot)
	var amount := pot.bank(boss.tell_progress())
	score += amount
	stats.best_bank = maxi(stats.best_bank, amount)
	if tell >= 0.0:
		stats.close_calls += 1
		if stats.best_tell_left < 0.0 or tell < stats.best_tell_left:
			stats.best_tell_left = tell
	banked.emit(amount, amount - base, tell)


func _catch() -> void:
	_holding = false
	caught_tier = pot.tier()
	var lost := pot.bust()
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
	if _holding:
		_holding = false
		var amount := pot.bank()
		score += amount
		stats.best_bank = maxi(stats.best_bank, amount)
	spotless = DayStats.spotless_bonus(score, strikes, tuning)
	score += spotless
	_finish(&"clocked_out")


func _finish(cause: StringName) -> void:
	is_over = true
	finished.emit(score, cause)
