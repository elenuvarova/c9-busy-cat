extends GdUnitTestSuite
## One workday of the duel: the cat taps for FUN, the boss holds to look.
## A pause banks the cat's pot; a tap while the boss sees loses it.

const P = BossMove.Phase
const DT := 1.0 / 60.0

var tuning: Tuning


func before_test() -> void:
	tuning = Tuning.new()


## Taps every `gap` seconds for `seconds`, with the boss button as given.
func _tap(run: Run, seconds: float, gap := 0.2, boss := false) -> void:
	var t := 0.0
	var next := 0.0
	while t < seconds - 0.0001 and not run.is_over:
		var down := t + 0.0001 >= next and t + 0.0001 < next + DT
		if down:
			next += gap
		run.step(DT, down, boss)
		t += DT


func _wait(run: Run, seconds: float, cat := false, boss := false) -> void:
	var t := 0.0
	while t < seconds - 0.0001 and not run.is_over:
		run.step(DT, cat, boss)
		t += DT


## Holds the boss button (cat idle) until the boss reaches this phase.
func _boss_to(run: Run, phase: int) -> void:
	var guard := 0
	while run.boss.phase != phase and guard < 600:
		run.step(DT, false, true)
		guard += 1


func test_taps_fill_the_pot_not_the_score() -> void:
	var run := Run.new(tuning)
	_tap(run, 1.0)
	assert_float(run.pot.pot).is_equal(5 * tuning.tap_fun)
	assert_int(run.score).is_equal(0)
	assert_bool(run.is_playing()).is_true()


func test_a_pause_banks_the_pot() -> void:
	var run := Run.new(tuning)
	var banks: Array = []
	run.banked.connect(func(amount, bonus, tell_left): banks.append([amount, bonus, tell_left]))
	_tap(run, 1.0)
	_wait(run, 0.6)
	assert_int(run.score).is_equal(20)
	assert_array(banks).is_equal([[20, 0, -1.0]])
	assert_bool(run.is_playing()).is_false()


func test_holding_the_cat_button_is_one_tap_and_never_caught() -> void:
	var run := Run.new(tuning)
	_wait(run, 0.1, true)
	var t := 0.0
	while t < 4.0:
		run.step(DT, true, true)
		t += DT
	assert_int(run.strikes).is_equal(0)
	assert_int(run.score).is_equal(roundi(tuning.tap_fun))


func test_a_tap_inside_the_grace_is_safe() -> void:
	var run := Run.new(tuning)
	_boss_to(run, P.LOOK)
	while run.boss.phase_time < tuning.look_grace - 0.006:
		run.step(0.005, false, true)
	run.step(0.0, true, true)
	assert_int(run.strikes).is_equal(0)


func test_a_tap_just_after_the_grace_is_caught() -> void:
	var run := Run.new(tuning)
	var caught: Array = []
	run.caught.connect(func(lost, strikes): caught.append([lost, strikes]))
	_tap(run, 1.0)
	_boss_to(run, P.LOOK)
	while run.boss.phase_time < tuning.look_grace + 0.01:
		run.step(0.005, false, true)
	run.step(0.0, true, true)
	assert_int(run.strikes).is_equal(1)
	assert_array(caught).has_size(1)
	assert_float(run.freeze_left).is_greater(0.0)
	assert_int(run.boss.phase).is_equal(P.LECTURE)


func test_a_catch_loses_the_live_pot() -> void:
	var run := Run.new(tuning)
	var caught: Array = []
	run.caught.connect(func(lost, strikes): caught.append([lost, strikes]))
	# The boss turns while the cat keeps tapping straight through the look.
	var t := 0.0
	var next := 0.0
	while run.strikes == 0 and t < 5.0:
		var down := t + 0.0001 >= next and t + 0.0001 < next + DT
		if down:
			next += 0.2
		run.step(DT, down, true)
		t += DT
	assert_int(run.strikes).is_equal(1)
	assert_int(caught[0][0]).is_greater(0)
	assert_int(run.score).is_equal(0)
	assert_float(run.pot.pot).is_equal(0.0)


func test_taps_do_nothing_during_the_lecture() -> void:
	var run := Run.new(tuning)
	_boss_to(run, P.LOOK)
	_wait(run, 0.2, false, true)
	run.step(DT, true, true)
	assert_int(run.strikes).is_equal(1)
	_tap(run, tuning.catch_freeze + tuning.lecture_time - 0.2)
	assert_float(run.pot.pot).is_equal(0.0)
	assert_int(run.strikes).is_equal(1)


func test_stopping_halfway_through_the_turn_adds_a_quarter() -> void:
	var run := Run.new(tuning)
	var banks: Array = []
	run.banked.connect(func(amount, bonus, tell_left): banks.append([amount, bonus, tell_left]))
	# The boss presses; the cat taps once halfway through the turn, then stops.
	while run.boss.phase != P.TURN:
		run.step(DT, false, true)
	while run.boss.tell_progress() < 0.5:
		run.step(DT, false, true)
	run.step(DT, true, true)
	var pot := run.pot.pot
	_boss_to(run, P.LOOK)
	_wait(run, 0.3, false, true)
	assert_array(banks).has_size(1)
	assert_int(banks[0][0]).is_equal(roundi(pot * 1.25))
	assert_float(banks[0][2]).is_between(0.3, 0.45)
	assert_int(run.stats.close_calls).is_equal(1)


func test_three_catches_fire_the_cat_and_the_boss_wins() -> void:
	var run := Run.new(tuning)
	var finished: Array = []
	run.finished.connect(func(score, cause): finished.append(cause))
	var guard := 0
	while not run.is_over and guard < 60 * 60:
		# The cat taps every frame it can; the boss holds and lets go in turn.
		run.step(DT, guard % 6 == 0, (guard / 120) % 2 == 0)
		guard += 1
	assert_array(finished).is_equal([&"fired"])
	assert_str(String(run.winner)).is_equal("boss")
	assert_int(run.fired_hour).is_between(9, 17)


func test_the_day_ends_at_six_and_the_cat_wins_with_the_quota() -> void:
	tuning.quota = 100
	var run := Run.new(tuning)
	var finished: Array = []
	run.finished.connect(func(score, cause): finished.append([score, cause]))
	_tap(run, tuning.day_length + 0.1)
	assert_array(finished).has_size(1)
	assert_str(String(finished[0][1])).is_equal("clocked_out")
	assert_str(String(run.winner)).is_equal("cat")
	assert_int(finished[0][0]).is_greater(tuning.quota)


func test_under_the_quota_at_six_the_boss_wins() -> void:
	tuning.quota = 100000
	var run := Run.new(tuning)
	var finished: Array = []
	run.finished.connect(func(score, cause): finished.append(cause))
	_tap(run, tuning.day_length + 0.1)
	assert_array(finished).is_equal([&"under_quota"])
	assert_str(String(run.winner)).is_equal("boss")


func test_twenty_seconds_without_either_button_ends_the_run() -> void:
	var run := Run.new(tuning)
	var finished: Array = []
	run.finished.connect(func(score, cause): finished.append(cause))
	_wait(run, 19.9)
	assert_array(finished).is_empty()
	_wait(run, 0.2)
	assert_array(finished).is_equal([&"idle"])
	assert_str(String(run.winner)).is_equal("")


func test_a_boss_holding_on_is_not_idle() -> void:
	var run := Run.new(tuning)
	_wait(run, 25.0, false, true)
	assert_bool(run.is_over).is_false()


func test_clock_runs_from_nine_to_six() -> void:
	var run := Run.new(tuning)
	assert_str(run.clock_text()).is_equal("09:00")
	_tap(run, 30.0)
	assert_str(run.clock_text()).is_equal("13:30")
	assert_int(run.hour()).is_equal(13)
	_tap(run, 30.5)
	assert_str(run.clock_text()).is_equal("18:00")


func test_a_frame_hitch_does_not_skip_the_turn() -> void:
	var run := Run.new(tuning)
	_boss_to(run, P.TURN)
	run.step(5.0, false, true)
	assert_int(run.boss.phase).is_equal(P.TURN)
	assert_float(run.elapsed).is_less(1.0)


func test_random_play_never_lowers_the_score() -> void:
	var run := Run.new(tuning)
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var last := 0
	for i in 20000:
		if run.is_over:
			run = Run.new(tuning)
			last = 0
		run.step(rng.randf_range(0.0, 0.06), rng.randf() < 0.5, rng.randf() < 0.5)
		assert_int(run.score).is_greater_equal(last)
		last = run.score


func test_a_catch_at_the_end_of_the_day_is_shown_before_clocking_out() -> void:
	var run := Run.new(tuning)
	var clock := {frame = 0}
	var events: Array = []
	run.caught.connect(func(_l, _s): events.append(["caught", clock.frame]))
	run.finished.connect(func(_s, cause): events.append([String(cause), clock.frame]))
	_tap(run, tuning.day_length - 1.3)
	while not run.is_over and clock.frame < 60 * 10:
		run.step(DT, clock.frame % 6 == 0, true)
		clock.frame += 1
	assert_int(events.size()).is_equal(2)
	assert_str(events[0][0]).is_equal("caught")
	var shown: float = (events[1][1] - events[0][1]) * DT
	assert_float(shown).is_greater_equal(tuning.catch_freeze + tuning.lecture_time - DT)
	assert_str(run.clock_text()).is_equal("18:00")


func test_one_step_never_eats_the_whole_grace() -> void:
	assert_float(tuning.max_step).is_less_equal(tuning.look_grace / 2.0)


## Runs until the boss sees, then taps once: one catch.
func _get_caught(run: Run) -> void:
	var guard := 0
	while not run.boss.sees() and guard < 1200:
		run.step(DT, false, run.boss.phase != P.AWAY or guard % 2 == 0)
		guard += 1
	run.step(DT, true, true)
	run.step(DT, false, false)


func test_the_third_catch_fires_not_the_second_or_the_fourth() -> void:
	var run := Run.new(tuning)
	for strikes in [1, 2, 3]:
		_get_caught(run)
		assert_int(run.strikes).is_equal(strikes)
		assert_bool(run.is_over).override_failure_message("over after %d" % strikes).is_equal(strikes == 3)


func test_exactly_the_quota_is_enough_and_one_less_is_not() -> void:
	for missing in [0, 1]:
		var run := Run.new(tuning)
		run.strikes = 1 # no spotless bonus
		run.score = tuning.quota - missing
		run.elapsed = tuning.day_length - DT / 2.0
		run.step(DT, false, false)
		assert_str(String(run.winner)).is_equal("boss" if missing else "cat")


func test_a_day_without_a_warning_adds_a_tenth_to_the_score() -> void:
	var run := Run.new(tuning)
	run.score = 1500
	run.elapsed = tuning.day_length - DT / 2.0
	run.step(DT, false, false)
	assert_int(run.spotless).is_equal(150)
	assert_int(run.score).is_equal(1650)
	assert_str(String(run.winner)).is_equal("cat")


func test_the_bonus_is_only_for_a_tap_while_he_turns_and_only_once() -> void:
	var run := Run.new(tuning)
	var bonuses: Array = []
	run.banked.connect(func(_amount, bonus, _tell_left): bonuses.append(bonus))
	# A tap as he turns back (not a close call), then a pause.
	_boss_to(run, P.LOOK)
	while run.boss.phase != P.RETURN:
		run.step(DT, false, false)
	_wait(run, 0.2)
	run.step(DT, true, false)
	_wait(run, 0.6)
	assert_array(bonuses).is_equal([0])
	# A real close call, then a plain streak: its bank carries no bonus.
	_wait(run, 1.6)
	_boss_to(run, P.TURN)
	_wait(run, 0.4, false, true)
	run.step(DT, true, true)
	_wait(run, 1.2)
	_tap(run, 0.5)
	_wait(run, 0.6)
	assert_array(bonuses).has_size(3)
	assert_int(bonuses[1]).is_greater(0)
	assert_int(bonuses[2]).is_equal(0)


func test_a_catch_forgets_the_close_call_before_it() -> void:
	var run := Run.new(tuning)
	var tells: Array = []
	run.banked.connect(func(_amount, _bonus, tell_left): tells.append(tell_left))
	_boss_to(run, P.TURN)
	_wait(run, 0.4, false, true)
	run.step(DT, true, true) # close
	while not run.boss.sees():
		run.step(DT, false, true)
	run.step(DT, true, true) # caught
	assert_int(run.strikes).is_equal(1)
	assert_float(run.get("_last_tell")).is_equal(-1.0)
	assert_float(run.get("_last_progress")).is_equal(0.0)


func test_a_press_swallowed_by_the_menu_is_not_a_tap() -> void:
	var run := Run.new(tuning)
	run.swallow_press()
	run.step(DT, true, false)
	assert_int(run.stats.taps).is_equal(0)
	run.step(DT, false, false)
	run.step(DT, true, false)
	assert_int(run.stats.taps).is_equal(1)


func test_a_quiet_day_with_the_quota_made_runs_to_six_and_is_won() -> void:
	var run := Run.new(tuning)
	run.score = tuning.quota
	run.strikes = 2 # one more warning and he is fired: he stops tapping on purpose
	_wait(run, tuning.day_length + 0.1)
	assert_str(String(run.winner)).is_equal("cat")


func test_the_spotless_bonus_counts_towards_a_quota_already_made() -> void:
	var run := Run.new(tuning)
	run.score = ceili(tuning.quota / (1.0 + tuning.spotless_share))
	_wait(run, tuning.day_length + 0.1)
	assert_str(String(run.winner)).is_equal("cat")
	var warned := Run.new(tuning)
	warned.score = run.score - run.spotless
	warned.strikes = 1 # no bonus, so the quota is not made and the quiet ends the day
	_wait(warned, tuning.day_length + 0.1)
	assert_str(String(warned.winner)).is_equal("")


func test_a_newcomer_is_safe_until_he_turns_back() -> void:
	for phase in [P.TURN, P.LOOK]:
		var run := Run.new(tuning)
		_boss_to(run, phase)
		if phase == P.LOOK:
			_wait(run, tuning.look_grace + 0.05, false, true)
		run.spare_newcomer()
		var guard := 0
		while run.boss.phase in [P.TURN, P.LOOK] and guard < 300:
			run.step(DT, guard % 6 == 0, true) # drumming, as people do when they join
			guard += 1
		assert_int(run.strikes).is_equal(0)
		assert_int(run.stats.taps).is_equal(0)
		_wait(run, 0.5)
		_tap(run, 0.5)
		assert_int(run.stats.taps).is_greater(0)


func test_a_newcomer_is_spared_one_look_only() -> void:
	var run := Run.new(tuning)
	_boss_to(run, P.LOOK)
	run.spare_newcomer()
	_wait(run, 6.0)
	_boss_to(run, P.LOOK)
	_wait(run, tuning.look_grace + 0.05, false, true)
	run.step(DT, true, true)
	assert_int(run.strikes).is_equal(1)


func test_a_newcomer_with_the_boss_turned_away_taps_at_once() -> void:
	var run := Run.new(tuning)
	run.spare_newcomer()
	run.step(DT, true, false)
	assert_int(run.stats.taps).is_equal(1)


## The bot's tap on the frame before is not the person's button: their first press was lost.
func test_a_newcomer_taps_at_once_even_right_after_a_tap_of_the_bot() -> void:
	var run := Run.new(tuning)
	run.step(DT, true, false)
	run.spare_newcomer()
	run.step(DT, true, false)
	assert_int(run.stats.taps).is_equal(2)


## A lecture may run past 18:00; the frame it ends is not a last chance to party.
func test_a_tap_after_closing_time_does_not_count() -> void:
	var t := Tuning.new()
	var day := Run.new(t)
	day.score = t.quota - 2
	day.strikes = 1
	day.elapsed = t.day_length - 0.1
	day.boss.lecture(0.5)
	for i in 200:
		if day.is_over:
			break
		var ends_now := day.boss.phase_left() <= 1.0 / 60.0 + 0.0001
		day.step(1.0 / 60.0, ends_now, false)
	assert_bool(day.is_over).is_true()
	assert_int(day.stats.taps).is_equal(0)
	assert_str(String(day.winner)).is_equal("boss")


func test_the_clock_shows_an_hour_only_once_it_has_come() -> void:
	var day := Run.new(Tuning.new())
	day.elapsed = 19.98
	assert_str(day.clock_text()).is_equal("11:59")
	assert_int(day.hour()).is_equal(11)
	for i in 10:
		day.elapsed = day.tuning.day_length * i / 9.0
		assert_str(day.clock_text()).is_equal("%02d:00" % (9 + i))


## The clock over the office, the board and the timesheet tell one time.
func test_the_board_and_the_timesheet_agree_with_the_clock() -> void:
	var main := preload("res://scripts/app/main.gd")
	var day := Run.new(Tuning.new())
	for i in 601:
		day.elapsed = i * 0.1
		assert_str(DayBoard.boss_line({name = "REX", score = main.minutes_left(day)})).is_equal("REX fired the cat at " + day.clock_text())
		var worked := day.stats.worked_minutes(day.tuning.day_length, day.elapsed)
		assert_str("%02d:%02d" % [9 + worked / 60, worked % 60]).is_equal(day.clock_text())


## Ends the day at 18:00 on the next step.
func _to_six(run: Run) -> void:
	run.elapsed = tuning.day_length
	run.step(DT, false, false)


func test_a_cat_played_all_day_owns_every_fun() -> void:
	var run := Run.new(tuning)
	run.score = 1000
	_to_six(run)
	assert_int(run.own_fun()).is_equal(run.score)
	assert_int(run.score).is_equal(1100)


func test_a_cat_taken_over_owns_only_what_came_after() -> void:
	var run := Run.new(tuning)
	run.score = 5000
	_tap(run, 1.0) # 20 FUN still in the pot
	run.spare_newcomer()
	run.score += 600
	_wait(run, 0.6) # the pot banks
	_to_six(run)
	# The day is unchanged: the whole score, its bonus and the winner.
	assert_int(run.score).is_equal(6182)
	assert_str(String(run.winner)).is_equal("cat")
	# 600 of their own, and the spotless bonus over that share alone.
	assert_int(run.own_fun()).is_equal(660)


## The bot's pot, lost to a catch, reached nobody's score, so it is not taken off the person's.
func test_the_bots_pot_lost_to_a_catch_costs_the_person_nothing() -> void:
	var run := Run.new(tuning)
	run.score = 500
	_tap(run, 1.0)
	run.spare_newcomer()
	run._catch()
	run.score += 600
	run._end_day()
	assert_int(run.own_fun()).is_equal(600)


func test_own_fun_is_never_below_nothing() -> void:
	var run := Run.new(tuning)
	_tap(run, 1.0)
	run.spare_newcomer()
	run.strikes = 1
	run.pot.bust() # caught: the bot's pot never reached the score
	_to_six(run)
	assert_int(run.own_fun()).is_equal(0)


func test_a_boss_taken_over_after_a_warning_did_not_make_the_whole_firing() -> void:
	var run := Run.new(tuning)
	assert_bool(run.boss_signs()).is_true()
	run.take_over_boss() # no warning yet
	run.strikes = 3
	assert_bool(run.boss_signs()).is_true()
	var late := Run.new(tuning)
	late.strikes = 1
	late.take_over_boss()
	late.strikes = 3
	assert_bool(late.boss_signs()).is_false()


## The press only said "me!": no bluff, no cup, no look, however long it is held.
func test_the_press_that_takes_the_boss_over_is_not_his_move() -> void:
	var run := Run.new(tuning)
	run.step(DT, false, false)
	var cups := run.boss.cups_left
	run.take_over_boss()
	for i in 90:
		run.step(DT, false, true)
	run.step(DT, false, false)
	assert_that(run.boss.phase).is_equal(BossMove.Phase.AWAY)
	assert_array([run.boss.cups_left, run.boss.fakes, run.boss.looks]).is_equal([cups, 0, 0])
	run.step(DT, false, true)
	assert_that(run.boss.phase).override_failure_message("the next press is his").is_equal(BossMove.Phase.HINT)


## The bot had asked for a look while he was turning back: its press is not the person's either.
func test_a_press_the_bot_made_early_is_forgotten_at_the_takeover() -> void:
	var run := Run.new(tuning)
	run.boss._enter(BossMove.Phase.RETURN)
	run.step(DT, false, true)
	run.take_over_boss()
	var cups := run.boss.cups_left
	for i in 300:
		run.step(DT, false, true)
	assert_array([run.boss.cups_left, run.boss.looks]).is_equal([cups, 0])


## The bot's ear was up as the person pressed: a tap made it a bluff, a longer press cost a cup.
func test_an_ear_the_bot_raised_drops_at_the_takeover() -> void:
	for held: int in [1, 60]:
		var run := Run.new(tuning)
		run.step(DT, false, true)
		assert_that(run.boss.phase).is_equal(BossMove.Phase.HINT)
		var cups := run.boss.cups_left
		run.take_over_boss()
		for i in held:
			run.step(DT, false, true)
		run.step(DT, false, false)
		assert_array([run.boss.cups_left, run.boss.fakes, run.boss.looks]).is_equal([cups, 0, 0])
		run.step(DT, false, true)
		assert_that(run.boss.phase).override_failure_message("the next press is his").is_equal(BossMove.Phase.HINT)
