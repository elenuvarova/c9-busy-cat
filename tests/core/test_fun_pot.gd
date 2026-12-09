extends GdUnitTestSuite
## The pot: FUN piles up while the button is held, faster the longer the hold.

var pot: FunPot


func before_test() -> void:
	pot = FunPot.new(Tuning.new())


func test_one_second_fills_ten_at_x1() -> void:
	pot.tick(1.0)
	assert_float(pot.pot).is_equal_approx(10.0, 0.001)
	assert_int(pot.mult()).is_equal(1)
	assert_int(pot.tier()).is_equal(0)


func test_one_and_a_half_seconds_reaches_x2() -> void:
	pot.tick(1.5)
	assert_int(pot.mult()).is_equal(2)
	assert_int(pot.tier()).is_equal(1)


func test_three_and_a_half_seconds_gives_55_at_x3() -> void:
	pot.tick(3.5)
	assert_float(pot.pot).is_equal_approx(55.0, 0.001)
	assert_int(pot.mult()).is_equal(3)


func test_six_seconds_gives_130_at_x5() -> void:
	pot.tick(6.0)
	assert_float(pot.pot).is_equal_approx(130.0, 0.001)
	assert_int(pot.mult()).is_equal(5)


func test_one_long_step_splits_at_tier_boundaries() -> void:
	pot.tick(7.0)
	assert_float(pot.pot).is_equal_approx(180.0, 0.001)


func test_small_steps_add_up_to_the_same_pot() -> void:
	for i in 700:
		pot.tick(0.01)
	assert_float(pot.pot).is_equal_approx(180.0, 0.05)


func test_tick_reports_the_new_tier_once() -> void:
	assert_int(pot.tick(1.4)).is_equal(-1)
	assert_int(pot.tick(0.2)).is_equal(1)
	assert_int(pot.tick(0.2)).is_equal(-1)
	assert_int(pot.tick(5.0)).is_equal(3)


func test_bank_returns_the_pot_and_resets() -> void:
	pot.tick(7.0)
	assert_int(pot.bank()).is_equal(180)
	assert_float(pot.pot).is_equal(0.0)
	assert_float(pot.hold_time).is_equal(0.0)
	assert_int(pot.mult()).is_equal(1)


func test_bank_at_the_last_moment_adds_half() -> void:
	pot.pot = 100.0
	assert_int(pot.bank(1.0)).is_equal(150)


func test_bank_halfway_through_the_turn_adds_a_quarter() -> void:
	pot.pot = 100.0
	assert_int(pot.bank(0.5)).is_equal(125)


func test_bust_returns_what_was_lost_and_empties_the_pot() -> void:
	pot.tick(3.5)
	assert_int(pot.bust()).is_equal(55)
	assert_float(pot.pot).is_equal(0.0)
	assert_float(pot.hold_time).is_equal(0.0)
