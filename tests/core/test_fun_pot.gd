extends GdUnitTestSuite
## The pot: every tap adds FUN, an unbroken streak of taps raises the multiplier,
## a pause ends the streak.

var tuning: Tuning
var pot: FunPot


func before_test() -> void:
	tuning = Tuning.new()
	pot = FunPot.new(tuning)


## Taps every `gap` seconds for `seconds`, ticking between taps.
func _tap_for(seconds: float, gap := 0.2) -> void:
	var t := 0.0
	pot.tap()
	while t + gap <= seconds + 0.0001:
		pot.tick(gap)
		pot.tap()
		t += gap


func test_the_first_tap_adds_fun_at_x1_and_starts_a_streak() -> void:
	assert_bool(pot.live()).is_false()
	pot.tap()
	assert_float(pot.pot).is_equal_approx(4.0, 0.001)
	assert_int(pot.mult()).is_equal(1)
	assert_bool(pot.live()).is_true()


func test_taps_faster_than_the_rhythm_add_nothing() -> void:
	pot.tap()
	pot.tick(0.05)
	pot.tap()
	pot.tick(0.05)
	pot.tap()
	assert_float(pot.pot).is_equal_approx(4.0, 0.001)
	pot.tick(0.05) # 0.15 s since the counted tap
	pot.tap()
	assert_float(pot.pot).is_equal_approx(8.0, 0.001)


func test_a_pause_ends_the_streak() -> void:
	pot.tap()
	pot.tick(0.49)
	assert_bool(pot.live()).is_true()
	assert_bool(pot.ended()).is_false()
	pot.tick(0.02)
	assert_bool(pot.live()).is_false()
	assert_bool(pot.ended()).is_true()


func test_an_unbroken_streak_climbs_the_multipliers() -> void:
	_tap_for(1.4)
	assert_int(pot.mult()).is_equal(1)
	_tap_for(0.2)
	assert_int(pot.mult()).is_equal(2)
	_tap_for(2.0)
	assert_int(pot.mult()).is_equal(3)
	_tap_for(2.6)
	assert_int(pot.mult()).is_equal(5)


func test_tick_reports_the_new_tier_once() -> void:
	_tap_for(1.2)
	assert_int(pot.tick(0.2)).is_equal(-1) # 1.4 s
	pot.tap()
	assert_int(pot.tick(0.2)).is_equal(1) # 1.6 s
	pot.tap()
	assert_int(pot.tick(0.2)).is_equal(-1)


func test_a_tap_at_x5_is_worth_five_times_as_much() -> void:
	_tap_for(6.0)
	var before := pot.pot
	pot.tick(0.2)
	pot.tap()
	assert_float(pot.pot - before).is_equal_approx(20.0, 0.001)


func test_bank_pays_and_resets() -> void:
	_tap_for(1.0)
	var expected := roundi(pot.pot)
	assert_int(pot.bank()).is_equal(expected)
	assert_float(pot.pot).is_equal(0.0)
	assert_float(pot.streak_time).is_equal(0.0)
	assert_bool(pot.live()).is_false()
	assert_bool(pot.ended()).is_false()


func test_bank_late_in_the_turn_adds_up_to_half() -> void:
	pot.pot = 100.0
	assert_int(pot.bank(1.0)).is_equal(150)
	pot.pot = 100.0
	assert_int(pot.bank(0.5)).is_equal(125)


func test_bust_loses_the_pot() -> void:
	_tap_for(1.0)
	var had := roundi(pot.pot)
	assert_int(pot.bust()).is_equal(had)
	assert_float(pot.pot).is_equal(0.0)
	assert_bool(pot.live()).is_false()


func test_ticking_without_a_streak_does_nothing() -> void:
	pot.tick(10.0)
	assert_float(pot.streak_time).is_equal(0.0)
	assert_bool(pot.ended()).is_false()


func test_the_pause_before_a_bank_does_not_count_as_streak() -> void:
	pot.tap()
	pot.tick(tuning.streak_gap - 0.1)
	pot.tick(5.0)
	assert_float(pot.streak_time).is_equal_approx(tuning.streak_gap - 0.1, 0.001)


func test_the_close_call_bonus_is_never_more_than_half() -> void:
	pot.tap()
	assert_int(pot.bank(3.0)).is_equal(6)
