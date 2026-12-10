extends GdUnitTestSuite
## Run state → pose names. Every pose named here must exist in the SpriteBook.

const P = BossMove.Phase
const K = BossMove.Kind

var tuning: Tuning
var run: Run


func before_test() -> void:
	tuning = Tuning.new()
	run = Run.new(tuning, 1)


func _set_boss(phase: BossMove.Phase, move: int, time := 0.0, left := 1.0) -> void:
	run.boss.phase = phase
	run.boss.move = move
	run.boss.phase_time = time
	run.boss.phase_left = left


func test_the_cat_works_when_the_button_is_up() -> void:
	assert_str(Poses.cat(run)).is_equal("cat_work")


func test_the_cat_pose_follows_the_fun_tier() -> void:
	run.step(0.01, true)
	assert_str(Poses.cat(run)).is_equal("cat_phone")
	for i in 40: # 2.0 s more: ×2
		run.step(0.05, true)
	assert_str(Poses.cat(run)).is_equal("cat_joystick")


func test_a_release_shows_the_work_pose_in_the_same_step() -> void:
	for i in 20:
		run.step(0.05, true)
	assert_str(Poses.cat(run)).is_not_equal("cat_work")
	run.step(0.05, false)
	assert_str(Poses.cat(run)).is_equal("cat_work")


func test_a_caught_cat_is_frozen_then_back_to_work_for_the_lecture() -> void:
	run.freeze_left = 0.5
	assert_str(Poses.cat(run)).is_equal("cat_caught")
	run.freeze_left = 0.0
	assert_str(Poses.cat(run)).is_equal("cat_work")


func test_the_boss_turn_frame_follows_the_turn_phase() -> void:
	_set_boss(P.TURN, K.GLANCE, 0.0, 0.9)
	assert_dict(Poses.boss(run)).is_equal({pose = &"boss_turn", progress = 0.0})
	_set_boss(P.TURN, K.GLANCE, 0.45, 0.45)
	assert_float(Poses.boss(run).progress).is_equal_approx(0.5, 0.001)
	_set_boss(P.RETURN, K.GLANCE, 0.0, 0.3)
	assert_float(Poses.boss(run).progress).is_equal_approx(1.0, 0.001)


func test_the_boss_is_out_of_the_room_during_a_step_out() -> void:
	_set_boss(P.OUT, K.STEP_OUT)
	assert_str(Poses.boss(run).pose).is_equal("")
	_set_boss(P.HANDLE, K.STEP_OUT)
	assert_str(Poses.boss(run).pose).is_equal("")
	_set_boss(P.LOOK, K.STEP_OUT)
	assert_str(Poses.boss(run).pose).is_equal("boss_look")
	assert_bool(Poses.in_door(run)).is_true()


func test_every_phase_of_every_move_has_a_pose_the_book_knows() -> void:
	for kind in K.values():
		for phase in P.values():
			_set_boss(phase, kind, 0.4, 0.4)
			var pose: StringName = Poses.boss(run).pose
			if pose != &"":
				assert_bool(SpriteBook.has_pose(pose)).override_failure_message("%s in %s/%s" % [pose, kind, phase]).is_true()
	for pose in Poses.CAT_PLAY + [&"cat_work", &"cat_caught"]:
		assert_bool(SpriteBook.has_pose(pose)).override_failure_message(pose).is_true()


func test_a_whole_day_only_ever_asks_for_known_poses() -> void:
	var bot := CatBot.new(3, &"novice")
	while not run.is_over:
		run.step(0.05, bot.decide(run))
		assert_bool(SpriteBook.has_pose(Poses.cat(run))).is_true()
		var pose: StringName = Poses.boss(run).pose
		if pose != &"":
			assert_bool(SpriteBook.has_pose(pose)).is_true()
