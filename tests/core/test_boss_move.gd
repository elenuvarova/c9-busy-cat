extends GdUnitTestSuite
## A boss move is a list of [phase, seconds] beats.

const P = BossMove.Phase
const K = BossMove.Kind

var tuning: Tuning
var rng: RandomNumberGenerator


func before_test() -> void:
	tuning = Tuning.new()
	rng = RandomNumberGenerator.new()
	rng.seed = 7


func _phases(beats: Array) -> Array:
	return beats.map(func(b): return b[0])


func _time_of(beats: Array, phase: int, nth := 0) -> float:
	var seen := 0
	for b in beats:
		if b[0] == phase:
			if seen == nth:
				return b[1]
			seen += 1
	return -1.0


func test_glance_in_the_morning() -> void:
	var beats := BossMove.beats(K.GLANCE, tuning, 9, rng)
	assert_array(_phases(beats)).is_equal([P.HINT, P.TURN, P.LOOK, P.RETURN])
	assert_float(_time_of(beats, P.HINT)).is_equal_approx(0.5, 0.001)
	assert_float(_time_of(beats, P.TURN)).is_equal_approx(0.9, 0.001)
	assert_float(_time_of(beats, P.LOOK)).is_equal_approx(1.2, 0.001)
	assert_float(_time_of(beats, P.RETURN)).is_equal_approx(0.3, 0.001)


func test_turn_gets_faster_towards_evening() -> void:
	assert_float(_time_of(BossMove.beats(K.GLANCE, tuning, 13, rng), P.TURN)).is_equal_approx(0.75, 0.001)
	assert_float(_time_of(BossMove.beats(K.GLANCE, tuning, 16, rng), P.TURN)).is_equal_approx(0.6, 0.001)


func test_fake_never_looks() -> void:
	var beats := BossMove.beats(K.FAKE, tuning, 11, rng)
	assert_array(_phases(beats)).not_contains([P.LOOK, P.TURN])
	assert_array(_phases(beats)).is_equal([P.HINT, P.SNEEZE])


func test_double_take_looks_twice_with_a_fast_second_turn() -> void:
	var beats := BossMove.beats(K.DOUBLE_TAKE, tuning, 13, rng)
	assert_int(_phases(beats).count(P.LOOK)).is_equal(2)
	assert_float(_time_of(beats, P.TURN, 1)).is_equal_approx(0.6, 0.001)


func test_step_out_leaves_for_four_to_six_seconds_then_the_handle_turns() -> void:
	for i in 50:
		var beats := BossMove.beats(K.STEP_OUT, tuning, 12, rng)
		assert_array(_phases(beats)).is_equal([P.HINT, P.OUT, P.HANDLE, P.LOOK, P.RETURN])
		assert_float(_time_of(beats, P.OUT)).is_between(4.0, 6.0)
		assert_float(_time_of(beats, P.HANDLE)).is_equal_approx(0.8, 0.001)


func test_stare_looks_for_three_seconds() -> void:
	assert_float(_time_of(BossMove.beats(K.STARE, tuning, 15, rng), P.LOOK)).is_equal_approx(3.0, 0.001)


func test_turn_scale_stretches_only_turns_and_handles() -> void:
	var beats := BossMove.beats(K.GLANCE, tuning, 9, rng, 1.3)
	assert_float(_time_of(beats, P.TURN)).is_equal_approx(1.17, 0.001)
	assert_float(_time_of(beats, P.HINT)).is_equal_approx(0.5, 0.001)
	assert_float(_time_of(beats, P.LOOK)).is_equal_approx(1.2, 0.001)
	var out := BossMove.beats(K.STEP_OUT, tuning, 12, rng, 1.3)
	assert_float(_time_of(out, P.HANDLE)).is_equal_approx(1.04, 0.001)
