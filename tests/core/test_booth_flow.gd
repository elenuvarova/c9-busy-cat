extends GdUnitTestSuite
## Screen order and timing for the two-button booth, with no nodes.

const DT := 1.0 / 60.0
const F = BoothFlow.Screen

var tuning: Tuning
var cats: ScoreTable
var bosses: ScoreTable
var flow: BoothFlow


func before_test() -> void:
	tuning = Tuning.new()
	cats = ScoreTable.new()
	bosses = ScoreTable.new()
	flow = BoothFlow.new(tuning, cats, bosses)


func _ticks(seconds: float, cat := false, boss := false) -> void:
	var t := 0.0
	while t < seconds - 0.00001:
		flow.tick(DT, cat, boss)
		t += DT


func _press(cat: bool, boss: bool) -> void:
	_ticks(tuning.press_rest + 0.05)
	flow.tick(DT, cat, boss)
	flow.tick(DT, false, false)


func _to_play(cat := true, boss := false) -> void:
	_press(cat, boss)
	_ticks(tuning.join_wait + 0.1)
	assert_int(flow.screen).is_equal(F.PLAY)


func test_attract_press_joins_and_the_wait_starts_the_day() -> void:
	assert_int(flow.screen).is_equal(F.ATTRACT)
	_press(true, false)
	assert_int(flow.screen).is_equal(F.JOIN)
	assert_bool(flow.human_cat).is_true()
	assert_bool(flow.human_boss).is_false()
	_ticks(tuning.join_wait + 0.1)
	assert_int(flow.screen).is_equal(F.PLAY)


func test_both_buttons_together_start_a_duel_at_once() -> void:
	_press(true, true)
	assert_int(flow.screen).is_equal(F.PLAY)
	assert_bool(flow.human_cat and flow.human_boss).is_true()


func test_the_second_player_joins_during_the_wait() -> void:
	_press(false, true)
	flow.tick(DT, true, false)
	assert_int(flow.screen).is_equal(F.PLAY)
	assert_bool(flow.human_cat).is_true()


func test_a_press_on_the_bot_side_takes_it_over_mid_day() -> void:
	_to_play()
	flow.tick(DT, false, true)
	assert_bool(flow.human_boss).is_true()


func test_a_cat_win_by_a_person_asks_the_cat_for_a_name() -> void:
	_to_play()
	flow.run_finished(2000, &"clocked_out", 0, 0)
	assert_int(flow.screen).is_equal(F.RESULT)
	_ticks(tuning.result_time + 0.1)
	assert_int(flow.screen).is_equal(F.NAME)
	assert_str(flow.name_side).is_equal("cat")


func test_a_bot_winner_signs_nothing() -> void:
	_to_play(false, true) # the person is the boss; the bot cat wins
	flow.run_finished(2000, &"clocked_out", 0, 0)
	_ticks(tuning.result_time + 0.1)
	assert_int(flow.screen).is_equal(F.BOARD)


func test_only_a_firing_goes_on_the_boss_board() -> void:
	_to_play(false, true)
	flow.run_finished(300, &"under_quota", 0, 0)
	_ticks(tuning.result_time + 0.1)
	assert_int(flow.screen).is_equal(F.BOARD)
	flow.to_attract()
	_to_play(false, true)
	flow.run_finished(300, &"fired", 200, 0)
	_ticks(tuning.result_time + 0.1)
	assert_int(flow.screen).is_equal(F.NAME)
	assert_str(flow.name_side).is_equal("boss")


func test_the_boss_board_keeps_only_the_fastest_firing() -> void:
	bosses.submit("OLD", 300, 10)
	_to_play(false, true)
	flow.run_finished(100, &"fired", 200, 0) # 200 minutes left beats nothing
	_ticks(tuning.result_time + 0.1)
	assert_int(flow.screen).is_equal(F.BOARD)


func test_the_name_is_saved_to_the_winners_table() -> void:
	var saved: Array = []
	flow.name_confirmed.connect(func(side, n, value): saved.append([side, n, value]))
	_to_play(false, true)
	flow.run_finished(100, &"fired", 420, 0)
	_ticks(tuning.result_time + 0.1)
	_ticks(tuning.screen_idle_limit + 0.1)
	assert_int(flow.screen).is_equal(F.BOARD)
	assert_array(saved).is_equal([[&"boss", "AAA", 420]])


func test_the_board_returns_to_attract_and_forgets_the_players() -> void:
	_to_play()
	flow.run_finished(100, &"under_quota", 0, 0)
	_ticks(tuning.result_time + 0.1)
	_ticks(tuning.board_time + 0.1)
	assert_int(flow.screen).is_equal(F.ATTRACT)
	assert_bool(flow.human_cat or flow.human_boss).is_false()


func test_an_idle_day_goes_straight_back_to_attract() -> void:
	_to_play()
	flow.run_finished(0, &"idle", 0, 0)
	assert_int(flow.screen).is_equal(F.ATTRACT)


func test_the_result_cannot_be_skipped_during_its_lock() -> void:
	_to_play()
	flow.run_finished(100, &"under_quota", 0, 0)
	flow.tick(DT, true, false)
	assert_int(flow.screen).is_equal(F.RESULT)


func test_a_button_held_throughout_moves_only_by_the_timers() -> void:
	_to_play()
	var starts := 0
	flow.screen_changed.connect(func(s): starts += int(s == F.PLAY))
	flow.run_finished(100, &"under_quota", 0, 0)
	var t := 0.0
	while t < 60.0:
		flow.tick(DT, true, true)
		t += DT
	assert_int(starts).is_equal(0)
	assert_int(flow.screen).is_equal(F.ATTRACT)


func test_attract_cycles_title_demo_and_a_board_only_with_scores_today() -> void:
	_ticks(tuning.attract_title_time + 0.1)
	assert_int(flow.attract_phase(100)).is_equal(BoothFlow.AttractPhase.DEMO)
	_ticks(tuning.attract_demo_time)
	assert_int(flow.attract_phase(100)).is_equal(BoothFlow.AttractPhase.TITLE)
	cats.submit("CAT", 2000, 150)
	flow.to_attract()
	_ticks(tuning.attract_title_time + tuning.attract_demo_time + 0.1)
	assert_int(flow.attract_phase(100)).is_equal(BoothFlow.AttractPhase.BOARD)


func test_only_the_winners_button_spins_the_name() -> void:
	_to_play(true, true)
	flow.run_finished(2000, &"clocked_out", 0, 0)
	_ticks(tuning.result_time + 0.1)
	assert_int(flow.screen).is_equal(F.NAME)
	_ticks(0.42, false, true) # the boss's button
	assert_str(flow.name_text).is_equal("AAA")
	_ticks(0.42, true, false) # the cat's
	assert_str(flow.name_text).is_equal("DAA")


func test_three_set_letters_save_the_name() -> void:
	var saved: Array = []
	flow.name_confirmed.connect(func(side, n, value): saved.append(n))
	_to_play()
	flow.run_finished(2000, &"clocked_out", 0, 0)
	_ticks(tuning.result_time + 0.1)
	for i in 3:
		_ticks(0.14, true)
		_ticks(tuning.name_lock + 0.05)
	assert_int(flow.screen).is_equal(F.BOARD)
	assert_array(saved).is_equal(["BBB"])


## A person's cat has won and the name screen is open, nothing pressed yet.
func _to_name() -> void:
	_to_play()
	flow.run_finished(2000, &"clocked_out", 0, 0)
	_ticks(tuning.result_time + 0.1)
	assert_int(flow.screen).is_equal(F.NAME)


func test_a_button_held_down_does_not_hold_the_name_screen() -> void:
	# A bag on the button, a pad lying face down, or a latched "press = hold"
	# whose player walked away: nobody is choosing letters.
	_to_name()
	_ticks(tuning.screen_idle_limit + 0.5, true)
	assert_int(flow.screen).is_not_equal(F.NAME)


func test_a_flickering_button_cannot_hold_the_name_screen_for_ever() -> void:
	_to_name()
	for i in int((tuning.name_time_max + 1.0) / DT):
		flow.tick(DT, i % 10 < 5, false)
	assert_int(flow.screen).is_not_equal(F.NAME)


func test_choosing_letters_slowly_keeps_the_name_screen_open() -> void:
	_to_name()
	for i in int(40.0 / DT): # a short press every second: no letter ever locks
		flow.tick(DT, i % 60 < 10, false)
	assert_int(flow.screen).is_equal(F.NAME)


func test_the_name_countdown_tells_the_time_really_left() -> void:
	_to_name()
	_ticks(5.0, true) # held without a change: the seconds run down
	assert_int(flow.name_seconds_left()).is_between(10, 11)


func test_a_bot_boss_who_fires_the_cat_signs_nothing() -> void:
	_to_play(true, false)
	flow.run_finished(500, &"fired", 400, 0)
	assert_str(String(flow.signer())).is_equal("")


func test_a_rested_press_during_the_lock_does_not_skip_the_result() -> void:
	_to_play()
	flow.run_finished(500, &"under_quota", 0, 0)
	_ticks(tuning.press_rest + 0.1)
	flow.tick(DT, true, false)
	assert_int(flow.screen).is_equal(F.RESULT)


func test_office_minutes_left_count_only_at_a_firing() -> void:
	_to_play()
	flow.run_finished(500, &"under_quota", 7, 0)
	assert_int(flow.last_minutes_left).is_equal(0)


func test_the_cats_board_takes_only_the_persons_own_fun() -> void:
	var saved: Array = []
	flow.name_confirmed.connect(func(_side, _n, value): saved.append(value))
	_to_play()
	flow.run_finished(5905, &"clocked_out", 0, 0, 537)
	_ticks(tuning.result_time + 0.1)
	_ticks(tuning.screen_idle_limit + 0.1)
	assert_array(saved).is_equal([537])


func test_a_cat_with_no_fun_of_their_own_signs_nothing() -> void:
	_to_play()
	flow.run_finished(5905, &"clocked_out", 0, 0, 0)
	assert_str(String(flow.signer())).is_equal("")


func test_the_persons_own_fun_has_to_reach_the_board() -> void:
	for i in BoothFlow.CAT_ROWS:
		cats.submit("OLD", 1000, 10 + i)
	_to_play()
	flow.run_finished(5905, &"clocked_out", 0, 0, 537)
	assert_str(String(flow.signer())).is_equal("")


func test_a_boss_who_inherited_a_warning_signs_nothing() -> void:
	_to_play(false, true)
	flow.run_finished(100, &"fired", 420, 0, 100, false)
	assert_str(String(flow.signer())).is_equal("")
