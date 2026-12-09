extends GdUnitTestSuite
## The boss's brain: which move when, the current phase, and whether he sees the cat.

const P = BossMove.Phase
const K = BossMove.Kind
const DT := 1.0 / 60.0
const DAY := 81.0
const HOUR_LEN := 9.0

var tuning: Tuning


func before_test() -> void:
	tuning = Tuning.new()


func _hour(t: float) -> int:
	return 9 + int(t / HOUR_LEN)


## Plays a whole day and returns one entry per phase start: {phase, move, t, hour}.
func _day(seed: int) -> Array:
	var brain := BossBrain.new(tuning, seed)
	var log: Array = []
	var clock := {t = 0.0}
	brain.phase_changed.connect(func(p): log.append({phase = p, move = brain.move, t = clock.t, hour = _hour(clock.t)}))
	while clock.t < DAY:
		clock.t += DT
		brain.step(DT, _hour(clock.t))
	return log


func test_same_seed_gives_the_same_day() -> void:
	assert_array(_day(42)).is_equal(_day(42))
	assert_array(_day(42)).is_not_equal(_day(43))


func test_first_move_is_a_slow_glance_at_three_seconds() -> void:
	var brain := BossBrain.new(tuning, 1)
	var t := 0.0
	while brain.phase == P.AWAY:
		brain.step(DT, 9)
		t += DT
	assert_int(brain.phase).is_equal(P.HINT)
	assert_int(brain.move).is_equal(K.GLANCE)
	assert_float(t).is_equal_approx(3.0, DT * 1.5)
	while brain.phase == P.HINT:
		brain.step(DT, 9)
	assert_int(brain.phase).is_equal(P.TURN)
	assert_float(brain.phase_left + brain.phase_time).is_equal_approx(1.4, 0.001)


func test_moves_unlock_by_the_hour() -> void:
	for seed in 100:
		for entry in _day(seed):
			if entry.phase != P.HINT:
				continue
			match entry.move:
				K.FAKE:
					assert_int(entry.hour).is_greater_equal(11)
				K.DOUBLE_TAKE:
					assert_int(entry.hour).is_greater_equal(13)
				K.STARE:
					assert_int(entry.hour).is_greater_equal(15)


func test_lunch_hour_has_exactly_one_step_out() -> void:
	for seed in 100:
		var lunch := 0
		for entry in _day(seed):
			if entry.phase == P.HINT and entry.move == K.STEP_OUT:
				assert_int(entry.hour).is_not_equal(13)
				if entry.hour == 12:
					lunch += 1
		assert_int(lunch).override_failure_message("seed %d" % seed).is_equal(1)


func test_pauses_stay_within_their_time_of_day_bounds() -> void:
	for seed in 50:
		var day := _day(seed)
		for i in range(1, day.size() - 1):
			var e: Dictionary = day[i]
			if e.phase != P.AWAY or e.move != -1:
				continue
			var length: float = day[i + 1].t - e.t
			var bounds := BossBrain.pause_bounds(tuning, e.hour)
			assert_float(length).is_between(bounds.x - 0.05, bounds.y + 0.05)
	assert_vector(BossBrain.pause_bounds(tuning, 9)).is_equal_approx(Vector2(2.5, 4.5), Vector2(0.001, 0.001))
	assert_vector(BossBrain.pause_bounds(tuning, 17)).is_equal_approx(Vector2(1.5, 3.5), Vector2(0.001, 0.001))


func test_lecture_slows_the_next_two_turns() -> void:
	var brain := BossBrain.new(tuning, 5)
	# A lecture only ever follows a look, so get past the slow first glance.
	while not brain.sees():
		brain.step(DT, 9)
	brain.lecture(2.0)
	assert_int(brain.phase).is_equal(P.LECTURE)
	var turns: Array[float] = []
	var guard := 0
	while turns.size() < 3 and guard < 60 * 60:
		var was := brain.phase
		brain.step(DT, 9)
		if brain.phase == P.TURN and was != P.TURN:
			turns.append(brain.phase_left + brain.phase_time)
		guard += 1
	assert_float(turns[0]).is_equal_approx(0.9 * 1.3, 0.001)
	assert_float(turns[1]).is_equal_approx(0.9 * 1.3, 0.001)
	assert_float(turns[2]).is_equal_approx(0.9, 0.001)


func test_every_look_follows_a_clear_tell_of_at_least_six_tenths() -> void:
	_check_tells(Tuning.new())


func test_live_tuning_keeps_every_tell_at_least_six_tenths() -> void:
	_check_tells(load("res://data/tuning.tres"))


func test_live_tuning_tells_are_never_set_below_the_floor() -> void:
	var live: Tuning = load("res://data/tuning.tres")
	for t in live.turn_times:
		assert_float(t).is_greater_equal(0.6)
	assert_float(live.double_turn).is_greater_equal(0.6)
	assert_float(live.handle_time).is_greater_equal(0.6)


func _check_tells(tuning: Tuning) -> void:
	for seed in 200:
		var brain := BossBrain.new(tuning, seed)
		var t := 0.0
		var tell := 0.0
		var was_seeing := false
		while t < DAY:
			var before := brain.phase
			brain.step(DT, _hour(t))
			t += DT
			if brain.phase == P.TURN or brain.phase == P.HANDLE:
				tell = tell + DT if before == brain.phase or before == P.TURN or before == P.HANDLE else brain.phase_time
			elif brain.phase != P.LOOK:
				tell = 0.0
			if brain.sees() and not was_seeing:
				assert_float(tell).override_failure_message("seed %d at %.2f s: tell %.2f s" % [seed, t, tell]).is_greater_equal(0.6 - DT)
			was_seeing = brain.sees()


func test_tell_left_counts_down_to_being_seen() -> void:
	var brain := BossBrain.new(tuning, 1)
	while brain.phase != P.TURN:
		brain.step(DT, 9)
	var left := brain.tell_left()
	assert_float(left).is_equal_approx(brain.phase_left + tuning.look_grace, 0.001)
	var t := 0.0
	while not brain.sees():
		brain.step(DT, 9)
		t += DT
	assert_float(t).is_equal_approx(left, DT * 1.5)
	assert_float(brain.tell_left()).is_equal(-1.0)


func test_a_huge_step_does_not_skip_phases() -> void:
	var brain := BossBrain.new(tuning, 1)
	var seen: Array = []
	brain.phase_changed.connect(func(p): seen.append(p))
	brain.step(5.0, 9)
	assert_array(seen).contains([P.HINT, P.TURN, P.LOOK])


func test_a_day_has_between_nine_and_sixteen_looks() -> void:
	for seed in 200:
		var looks := 0
		for entry in _day(seed):
			if entry.phase == P.LOOK:
				looks += 1
		assert_int(looks).override_failure_message("seed %d" % seed).is_between(9, 16)
