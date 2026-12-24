extends GdUnitTestSuite
## The boss is played with one button: a short press fakes, a long press turns
## round. Every look comes after a full shoulder turn.

const P = BossMove.Phase
const DT := 1.0 / 60.0

var tuning: Tuning
var boss: Boss
var phases: Array = []


func before_test() -> void:
	tuning = Tuning.new()
	boss = Boss.new(tuning)
	phases = []
	boss.phase_changed.connect(func(p): phases.append(p))


func _run(seconds: float, down: bool) -> void:
	var t := 0.0
	while t < seconds - 0.0001:
		boss.step(DT, down)
		t += DT


func test_a_short_press_is_a_fake_and_costs_no_cup() -> void:
	_run(0.1, true)
	assert_int(boss.phase).is_equal(P.HINT)
	_run(0.1, false)
	assert_int(boss.phase).is_equal(P.FAKE)
	_run(1.0, false)
	assert_int(boss.phase).is_equal(P.AWAY)
	assert_array(phases).not_contains([P.TURN, P.LOOK])
	assert_int(boss.cups_left).is_equal(tuning.cups)
	assert_int(boss.fakes).is_equal(1)


func test_a_long_press_turns_then_looks_and_costs_a_cup() -> void:
	_run(0.2, true)
	assert_int(boss.phase).is_equal(P.HINT)
	_run(0.1, true)
	assert_int(boss.phase).is_equal(P.TURN)
	assert_int(boss.cups_left).is_equal(tuning.cups - 1)
	_run(0.5, true)
	assert_int(boss.phase).is_equal(P.TURN)
	_run(0.1, true)
	assert_int(boss.phase).is_equal(P.LOOK)


func test_he_sees_only_after_the_grace() -> void:
	_run(0.3 + 0.62, true)
	assert_int(boss.phase).is_equal(P.LOOK)
	assert_bool(boss.sees()).is_false()
	_run(0.1, true)
	assert_bool(boss.sees()).is_true()


func test_holding_forever_gives_one_look_of_at_most_two_seconds() -> void:
	_run(10.0, true)
	assert_int(phases.count(P.LOOK)).is_equal(1)
	assert_int(boss.phase).is_equal(P.AWAY)
	assert_int(boss.looks).is_equal(1)


func test_a_look_lasts_at_least_its_minimum() -> void:
	_run(0.3 + 0.65, true)
	assert_int(boss.phase).is_equal(P.LOOK)
	_run(0.3, false)
	assert_int(boss.phase).is_equal(P.LOOK)
	_run(0.3, false)
	assert_int(boss.phase).is_equal(P.RETURN)


func test_letting_go_during_the_turn_calls_it_off_without_a_look() -> void:
	_run(0.5, true)
	assert_int(boss.phase).is_equal(P.TURN)
	_run(0.05, false)
	assert_int(boss.phase).is_equal(P.RETURN)
	_run(3.0, false)
	assert_array(phases).not_contains([P.LOOK])
	assert_int(boss.cups_left).is_equal(tuning.cups - 1)
	assert_int(boss.called_off).is_equal(1)


func test_fakes_come_at_most_once_in_two_seconds() -> void:
	_run(0.1, true)
	_run(1.0, false)
	_run(0.1, true)
	_run(0.5, false)
	assert_int(phases.count(P.FAKE)).is_equal(1)
	_run(1.0, false)
	_run(0.1, true)
	_run(0.2, false)
	assert_int(phases.count(P.FAKE)).is_equal(2)


func test_after_a_look_he_cannot_turn_again_at_once() -> void:
	_run(1.5, true)
	_run(1.0, false) # look ends, turns back
	assert_int(boss.phase).is_equal(P.AWAY)
	_run(0.5, true)
	assert_int(boss.phase).is_equal(P.AWAY)
	_run(1.5, false)
	_run(0.5, true)
	assert_int(boss.phase).is_equal(P.TURN)


func test_with_no_cups_left_a_long_press_does_not_turn() -> void:
	boss.cups_left = 0
	_run(2.0, true)
	assert_array(phases).not_contains([P.TURN, P.LOOK])


func test_a_lecture_takes_over_and_ignores_the_button() -> void:
	boss.lecture(2.8)
	assert_int(boss.phase).is_equal(P.LECTURE)
	_run(2.0, true)
	assert_int(boss.phase).is_equal(P.LECTURE)
	_run(1.0, false)
	assert_int(boss.phase).is_equal(P.AWAY)


func test_tell_counts_down_through_the_turn_to_being_seen() -> void:
	assert_float(boss.tell_left()).is_equal(-1.0)
	_run(0.3, true)
	assert_int(boss.phase).is_equal(P.TURN)
	assert_float(boss.tell_left()).is_between(0.6, 0.7)
	assert_float(boss.tell_progress()).is_less(0.1)
	_run(0.3, true)
	assert_float(boss.tell_progress()).is_between(0.45, 0.6)


func test_a_frame_hitch_does_not_skip_the_turn() -> void:
	_run(0.3, true)
	assert_int(boss.phase).is_equal(P.TURN)
	boss.step(5.0, true)
	assert_int(boss.phase).is_equal(P.TURN)


func test_any_button_play_never_looks_without_a_full_turn() -> void:
	for seed in 200:
		var rng := RandomNumberGenerator.new()
		rng.seed = seed
		var b := Boss.new(tuning)
		var turn := 0.0
		var down := false
		var t := 0.0
		while t < tuning.day_length:
			if rng.randf() < 0.08:
				down = not down
			var dt := rng.randf_range(0.004, tuning.max_step)
			var was := b.phase
			b.step(dt, down)
			if was == P.TURN:
				turn += dt
			if b.phase == P.TURN and was != P.TURN:
				turn = 0.0
			if b.phase == P.LOOK and was != P.LOOK:
				assert_int(was).is_equal(P.TURN)
				assert_float(turn + 0.0001).override_failure_message("seed %d: turn %.3f" % [seed, turn]).is_greater_equal(tuning.turn_time)
			if b.sees():
				assert_int(b.phase).is_equal(P.LOOK)
				assert_float(b.phase_time + 0.0001).is_greater_equal(tuning.look_grace)
			t += dt
		assert_int(b.looks).is_less_equal(tuning.cups)


## Pressed too soon after a look and still held: he turns as soon as he can.
func test_a_press_held_through_the_pause_after_a_look_counts_when_it_ends() -> void:
	_run(1.5, true)
	_run(0.9, false) # turned back; the 1.5 s pause has begun
	assert_int(boss.phase).is_equal(P.AWAY)
	_run(0.5, true)
	assert_bool(boss.waiting()).is_true()
	assert_int(boss.phase).is_equal(P.AWAY)
	_run(0.9, true)
	assert_int(boss.phase).is_equal(P.TURN)
	assert_bool(boss.waiting()).is_false()


func test_a_press_let_go_during_the_pause_is_forgotten() -> void:
	_run(1.5, true)
	_run(0.9, false)
	_run(0.3, true)
	_run(2.0, false)
	assert_int(boss.phase).is_equal(P.AWAY)
	assert_int(phases.count(P.HINT)).is_equal(1)


func test_a_press_while_he_turns_back_or_fakes_waits_too() -> void:
	_run(0.1, true)
	_run(0.1, false)
	assert_int(boss.phase).is_equal(P.FAKE)
	_run(1.0, true)
	assert_int(boss.phase).is_equal(P.TURN)
