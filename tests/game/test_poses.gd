extends GdUnitTestSuite
## Run state → pose names. Every pose named here must exist in the SpriteBook.

const P = BossMove.Phase

var tuning: Tuning
var run: Run


func before_test() -> void:
	tuning = Tuning.new()
	run = Run.new(tuning)


func _set_boss(phase: BossMove.Phase, time := 0.0) -> void:
	run.boss.phase = phase
	run.boss.phase_time = time


## Taps every 0.2 s for this long.
func _tap(seconds: float) -> void:
	for i in roundi(seconds / 0.05):
		run.step(0.05, i % 4 == 0, false)


func test_the_cat_works_before_any_tap() -> void:
	assert_str(Poses.cat(run)).is_equal("cat_work")


func test_the_cat_pose_follows_the_fun_tier() -> void:
	run.step(0.01, true, false)
	assert_str(Poses.cat(run)).is_equal("cat_phone")
	_tap(2.0) # ×2 from 1.5 s
	assert_str(Poses.cat(run)).is_equal("cat_joystick")


func test_a_pause_shows_the_work_pose_once_the_streak_ends() -> void:
	_tap(1.0)
	assert_str(Poses.cat(run)).is_not_equal("cat_work")
	for i in 12:
		run.step(0.05, false, false)
	assert_str(Poses.cat(run)).is_equal("cat_work")


func test_a_caught_cat_is_frozen_then_back_to_work_for_the_lecture() -> void:
	run.freeze_left = 0.5
	assert_str(Poses.cat(run)).is_equal("cat_caught")
	run.freeze_left = 0.0
	assert_str(Poses.cat(run)).is_equal("cat_work")


func test_the_boss_turn_frame_follows_the_turn_phase() -> void:
	_set_boss(P.TURN, 0.0)
	assert_dict(Poses.boss(run)).is_equal({pose = &"boss_turn", progress = 0.0})
	_set_boss(P.TURN, tuning.turn_time / 2.0)
	assert_float(Poses.boss(run).progress).is_equal_approx(0.5, 0.001)
	_set_boss(P.RETURN, 0.0)
	assert_float(Poses.boss(run).progress).is_equal_approx(1.0, 0.001)


func test_every_phase_has_a_pose_the_book_knows() -> void:
	for phase in P.values():
		_set_boss(phase, 0.4)
		var pose: StringName = Poses.boss(run).pose
		assert_bool(SpriteBook.has_pose(pose)).override_failure_message("%s in %s" % [pose, phase]).is_true()
	for pose in Poses.CAT_PLAY + [&"cat_work", &"cat_caught"]:
		assert_bool(SpriteBook.has_pose(pose)).override_failure_message(pose).is_true()


func test_a_whole_day_only_ever_asks_for_known_poses() -> void:
	var cat := CatBot.new(3, &"novice")
	var boss := BossBot.new(3, &"strong")
	while not run.is_over:
		run.step(0.05, cat.decide(run, 0.05), boss.decide(run, 0.05))
		assert_bool(SpriteBook.has_pose(Poses.cat(run))).is_true()
		assert_bool(SpriteBook.has_pose(Poses.boss(run).pose)).is_true()


func test_the_hint_shows_the_ear_twitch_through_the_hint() -> void:
	_set_boss(P.HINT, 0.0)
	assert_dict(Poses.boss(run)).is_equal({pose = &"boss_ear", progress = 0.0})
	_set_boss(P.HINT, tuning.hint_time / 2.0)
	assert_float(Poses.boss(run).progress).is_equal_approx(0.5, 0.001)


func test_fakes_take_turns_between_a_stretch_and_a_sneeze() -> void:
	_set_boss(P.FAKE, tuning.fake_time / 2.0)
	run.boss.fakes = 1
	assert_dict(Poses.boss(run)).is_equal({pose = &"boss_stretch", progress = 0.5})
	run.boss.fakes = 2
	assert_str(Poses.boss(run).pose).is_equal("boss_sneeze")
	run.boss.fakes = 3
	assert_str(Poses.boss(run).pose).is_equal("boss_stretch")



func test_each_work_caption_has_a_pose_the_book_knows() -> void:
	for caption in Gags.WORK_POSES:
		assert_bool(SpriteBook.has_pose(Gags.work_sprite(caption))).override_failure_message(caption).is_true()


func test_the_mug_and_the_papers_have_their_own_art() -> void:
	assert_str(Gags.work_sprite("sips WORLD’S OKAYEST EMPLOYEE")).is_equal("cat_mug")
	assert_str(Gags.work_sprite("shuffles papers")).is_equal("cat_papers")
	assert_str(Gags.work_sprite("types furiously")).is_equal("cat_work")


func test_the_fish_report_and_the_nap_have_their_own_art() -> void:
	assert_str(Gags.work_sprite("studies fish sales")).is_equal("cat_fish")
	assert_str(Gags.work_sprite("asleep, painted-on eyes")).is_equal("cat_sleep")


func test_the_look_and_the_lecture_are_loops_on_the_clock() -> void:
	for pose: StringName in [&"boss_look", &"boss_angry"]:
		var row: Dictionary = SpriteBook.POSES[pose]
		assert_int(row.frames).is_greater(1)
		assert_float(row.fps).is_greater(0.0)
		assert_int(SpriteBook.frame_index(pose, 0.0)).is_not_equal(SpriteBook.frame_index(pose, 1.0 / row.fps))


func test_the_phone_call_has_its_own_art() -> void:
	assert_str(Gags.work_sprite("on the phone, nodding")).is_equal("cat_call")
	assert_str(SpriteBook.resolve(&"cat_call")).is_equal("cat_call")


func test_the_box_walk_has_art() -> void:
	assert_str(SpriteBook.resolve(&"cat_box")).is_equal("cat_box")
