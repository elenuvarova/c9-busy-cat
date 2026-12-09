extends GdUnitTestSuite
## One workday: holding fills the pot, letting go banks it, being seen loses it.

const P = BossMove.Phase
const DT := 1.0 / 60.0

var tuning: Tuning


func before_test() -> void:
	tuning = Tuning.new()


## A run whose boss never moves, for pot and clock checks.
func _quiet_run() -> Run:
	tuning.first_hint_at = 1000.0
	return Run.new(tuning, 1)


func _hold(run: Run, seconds: float, held := true) -> void:
	var t := 0.0
	while t < seconds - 0.0001:
		run.step(DT, held)
		t += DT


## Steps with the button up until the boss reaches this phase.
func _wait_for(run: Run, phase: int) -> void:
	var guard := 0
	while run.boss.phase != phase and guard < 60 * 120:
		run.step(DT, false)
		guard += 1


func test_holding_fills_the_pot_not_the_score() -> void:
	var run := _quiet_run()
	_hold(run, 1.0)
	assert_float(run.pot.pot).is_equal_approx(10.0, 0.2)
	assert_int(run.score).is_equal(0)


func test_letting_go_banks_the_pot() -> void:
	var run := _quiet_run()
	var banks: Array = []
	run.banked.connect(func(amount, bonus, tell_left): banks.append([amount, bonus, tell_left]))
	_hold(run, 1.0)
	run.step(DT, false)
	assert_int(run.score).is_equal(10)
	assert_array(banks).is_equal([[10, 0, -1.0]])


func test_being_seen_while_holding_is_a_warning() -> void:
	var run := Run.new(tuning, 1)
	var caught: Array = []
	run.caught.connect(func(lost, strikes): caught.append([lost, strikes]))
	_wait_for(run, P.LOOK)
	_hold(run, 0.05, false)
	run.step(DT, true)
	run.step(DT, true)
	assert_int(run.strikes).is_equal(1)
	assert_int(caught.size()).is_equal(1)
	assert_float(run.pot.pot).is_equal(0.0)
	assert_int(run.score).is_equal(0)
	assert_float(run.freeze_left).is_greater(0.0)


func test_a_warning_ignores_the_button_during_the_freeze_and_lecture() -> void:
	var run := Run.new(tuning, 1)
	_wait_for(run, P.LOOK)
	while run.strikes == 0:
		run.step(DT, true)
	_hold(run, tuning.catch_freeze + tuning.lecture_time - 0.1)
	assert_float(run.pot.pot).is_equal(0.0)
	assert_int(run.strikes).is_equal(1)


func test_letting_go_halfway_through_the_turn_adds_a_quarter() -> void:
	var run := Run.new(tuning, 1)
	_wait_for(run, P.TURN)
	var turn := run.boss.phase_left + run.boss.phase_time
	_hold(run, turn * 0.5 - run.boss.phase_time, true)
	run.pot.pot = 100.0
	run.step(0.0, false)
	assert_int(run.score).is_between(124, 126)
	assert_int(run.stats.close_calls).is_equal(1)


func test_letting_go_inside_the_grace_is_safe() -> void:
	var run := Run.new(tuning, 1)
	_wait_for(run, P.TURN)
	_hold(run, run.boss.phase_left + tuning.look_grace * 0.5, true)
	assert_int(run.boss.phase).is_equal(P.LOOK)
	run.step(DT * 0.1, false)
	_hold(run, 1.5, false)
	assert_int(run.strikes).is_equal(0)
	assert_float(run.stats.best_tell_left).is_between(0.0, tuning.look_grace)


func test_pressing_during_the_look_is_caught_at_once() -> void:
	var run := Run.new(tuning, 1)
	_wait_for(run, P.LOOK)
	_hold(run, tuning.look_grace + DT, false)
	run.step(DT, true)
	assert_int(run.strikes).is_equal(1)


func test_holding_through_a_fake_is_safe() -> void:
	tuning.move_weights = PackedInt32Array([0, 1, 0, 0, 0])
	tuning.fake_from = 9
	var run := Run.new(tuning, 1)
	_wait_for(run, P.RETURN) # get past the first glance
	_wait_for(run, P.HINT)
	assert_int(run.boss.move).is_equal(BossMove.Kind.FAKE)
	_hold(run, tuning.hint_time + tuning.sneeze_time + 0.1)
	assert_int(run.strikes).is_equal(0)
	assert_float(run.pot.pot).is_greater(0.0)


func test_three_warnings_and_the_cat_is_fired() -> void:
	var run := Run.new(tuning, 1)
	var finished: Array = []
	run.finished.connect(func(score, cause): finished.append(cause))
	_hold(run, 81.0)
	assert_int(run.strikes).is_equal(3)
	assert_array(finished).is_equal([&"fired"])
	assert_bool(run.is_over).is_true()
	var t := run.elapsed
	run.step(DT, true)
	assert_float(run.elapsed).is_equal(t)


func test_the_day_ends_at_six_and_the_pot_counts() -> void:
	var run := _quiet_run()
	var finished: Array = []
	run.finished.connect(func(score, cause): finished.append([score, cause]))
	_hold(run, tuning.day_length + 0.1)
	assert_array(finished).has_size(1)
	assert_str(String(finished[0][1])).is_equal("clocked_out")
	var day_pot := run.stats.best_bank
	assert_int(day_pot).is_greater(3000)
	assert_int(finished[0][0]).is_equal(day_pot + DayStats.spotless_bonus(day_pot, 0, tuning))


func test_twenty_seconds_without_a_press_ends_the_run() -> void:
	var run := _quiet_run()
	var finished: Array = []
	run.finished.connect(func(score, cause): finished.append(cause))
	_hold(run, 19.9, false)
	assert_array(finished).is_empty()
	_hold(run, 0.2, false)
	assert_array(finished).is_equal([&"idle"])


func test_clock_runs_from_nine_to_six() -> void:
	var run := _quiet_run()
	assert_str(run.clock_text()).is_equal("09:00")
	_hold(run, 40.5)
	assert_str(run.clock_text()).is_equal("13:30")
	assert_int(run.hour()).is_equal(13)
	_hold(run, 40.5)
	assert_str(run.clock_text()).is_equal("18:00")


func test_a_frame_hitch_does_not_skip_the_warning() -> void:
	var run := Run.new(tuning, 1)
	_wait_for(run, P.HINT)
	run.step(5.0, true)
	assert_int(run.strikes).is_equal(0)
	assert_float(run.elapsed).is_less_equal(3.0 + 0.2)


func test_same_seed_and_input_give_the_same_score() -> void:
	assert_int(_scripted(7)).is_equal(_scripted(7))


func _scripted(seed: int) -> int:
	var run := Run.new(tuning, seed)
	var rng := RandomNumberGenerator.new()
	rng.seed = 99
	var held := false
	while not run.is_over:
		if rng.randf() < 0.03:
			held = not held
		run.step(DT, held)
	return run.score


func test_random_play_never_lowers_the_score() -> void:
	var run := Run.new(tuning, 3)
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var last := 0
	for i in 10000:
		if run.is_over:
			run = Run.new(tuning, i)
			last = 0
		run.step(rng.randf_range(0.0, 0.2), rng.randf() < 0.5)
		assert_int(run.score).is_greater_equal(last)
		last = run.score


func test_a_catch_at_the_end_of_the_day_is_shown_before_clocking_out() -> void:
	tuning.first_hint_at = 79.0
	var run := Run.new(tuning, 1)
	var clock := {frame = 0}
	var events: Array = []
	run.caught.connect(func(_l, _s): events.append(["caught", clock.frame]))
	run.finished.connect(func(_s, cause): events.append([String(cause), clock.frame]))
	while not run.is_over and clock.frame < 60 * 120:
		run.step(DT, true)
		clock.frame += 1
	assert_int(events.size()).is_equal(2)
	assert_str(events[0][0]).is_equal("caught")
	assert_str(events[1][0]).is_equal("clocked_out")
	var shown: float = (events[1][1] - events[0][1]) * DT
	assert_float(shown).is_greater_equal(tuning.catch_freeze + tuning.lecture_time - DT)
	assert_str(run.clock_text()).is_equal("18:00")


func test_one_step_never_eats_the_whole_grace() -> void:
	assert_float(tuning.max_step).is_less_equal(tuning.look_grace / 2.0)
