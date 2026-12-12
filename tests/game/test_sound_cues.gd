extends GdUnitTestSuite
## Day events → sound names. SoundCues only names sounds; Sound plays them.

const P = BossMove.Phase

var run: Run
var cues: SoundCues
var heard: Array[StringName] = []
var pitches: Array[float] = []


func before_test() -> void:
	heard.clear()
	pitches.clear()
	run = Run.new(Tuning.new())
	cues = SoundCues.new(run, func(n: StringName, pitch: float) -> void:
		heard.append(n)
		pitches.append(pitch))


func test_a_counted_tap_clicks_higher_with_the_tier_and_a_wasted_one_is_silent() -> void:
	run.tapped.emit(true)
	run.tapped.emit(false)
	assert_array(heard).contains_exactly([&"tap"])
	run.pot.streak_time = 9.0 # well into ×5
	run.tapped.emit(true)
	assert_float(pitches[1]).is_greater(pitches[0])


func test_each_tier_up_rises() -> void:
	run.tier_up.emit(1)
	run.tier_up.emit(3)
	assert_array(heard).contains_exactly([&"tier_up", &"tier_up"])
	assert_float(pitches[1]).is_greater(pitches[0])


func test_a_bank_jingles_and_a_close_call_also_sighs() -> void:
	run.banked.emit(40, 0, -1.0)
	run.banked.emit(60, 20, 0.05)
	assert_array(heard).contains_exactly([&"bank", &"bank", &"phew"])


func test_crossing_the_quota_rings_once() -> void:
	run.score = run.tuning.quota
	run.banked.emit(10, 0, -1.0)
	run.score += 10
	run.banked.emit(10, 0, -1.0)
	assert_array(heard).contains_exactly([&"bank", &"quota", &"bank"])


func test_the_boss_phases_sound_like_his_poses() -> void:
	for phase in [P.HINT, P.TURN, P.LOOK]:
		run.boss.phase_changed.emit(phase)
	run.boss.fakes = 1
	run.boss.phase_changed.emit(P.FAKE)
	run.boss.fakes = 2
	run.boss.phase_changed.emit(P.FAKE)
	# fakes odd = the stretch pose = a yawn; even = the sneeze.
	assert_array(heard).contains_exactly([&"hm", &"turn", &"look", &"yawn", &"sneeze"])


func test_a_catch_scratches_stamps_and_grumbles() -> void:
	run.caught.emit(100, 1)
	assert_array(heard).contains_exactly([&"scratch", &"stamp", &"grumble"])


func test_the_end_of_the_day_says_who_won() -> void:
	run.finished.emit(0, &"fired")
	run.finished.emit(2000, &"clocked_out")
	run.finished.emit(100, &"under_quota")
	run.finished.emit(0, &"idle")
	assert_array(heard).contains_exactly([&"fired", &"win", &"day_over"])


func test_a_whole_bot_day_only_names_sounds_that_exist() -> void:
	var cat := CatBot.new(4, &"novice")
	var boss := BossBot.new(4, &"strong")
	while not run.is_over:
		run.step(1.0 / 30.0, cat.decide(run, 1.0 / 30.0), boss.decide(run, 1.0 / 30.0))
	assert_array(heard).is_not_empty()
	for n in heard:
		assert_bool(ResourceLoader.exists(Sound.SFX_DIR + String(n) + ".wav")).override_failure_message("missing " + n).is_true()
