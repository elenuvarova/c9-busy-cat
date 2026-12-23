extends GdUnitTestSuite
## Game-feel helpers: shake, squash and pop stay within sane bounds.


func test_no_trauma_means_no_jolt() -> void:
	assert_vector(Juice.jolt(0.0)).is_equal(Vector2.ZERO)


func test_a_jolt_stays_within_its_maximum() -> void:
	for i in 200:
		var offset := Juice.jolt(i * 0.01, 3.0)
		assert_float(absf(offset.x)).is_less_equal(3.0)
		assert_float(absf(offset.y)).is_less_equal(3.0)


func test_trauma_decays_to_zero_and_stops() -> void:
	assert_float(Juice.decay(0.5, 0.1)).is_equal_approx(0.2, 0.0001)
	assert_float(Juice.decay(0.1, 1.0)).is_equal(0.0)


func test_pop_starts_at_zero_overshoots_and_settles() -> void:
	assert_float(Juice.pop(0.0)).is_equal_approx(0.0, 0.0001)
	assert_float(Juice.pop(0.5)).is_greater(1.0)
	assert_float(Juice.pop(1.0)).is_equal(1.0)
	assert_float(Juice.pop(2.0)).is_equal(1.0)
