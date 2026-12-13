extends GdUnitTestSuite
## The attract demo: a scripted day where the cat parties, gets caught once,
## and parties again, all inside the demo window.

const DT := 1.0 / 60.0


func _play(seconds: float) -> Run:
	var tuning: Tuning = load("res://data/tuning.tres")
	var run := Run.new(tuning)
	var demo := DemoScript.new()
	var t := 0.0
	while t < seconds - 0.00001:
		var press := demo.decide(run, DT)
		run.step(DT, press.x > 0.5, press.y > 0.5)
		t += DT
	return run


func test_the_demo_cat_is_caught_exactly_once_in_the_window() -> void:
	var run := _play(Tuning.new().attract_demo_time)
	assert_int(run.strikes).is_equal(1)
	assert_bool(run.is_over).is_false()


func test_the_demo_cat_has_fun_again_after_the_lecture() -> void:
	var run := _play(Tuning.new().attract_demo_time)
	assert_bool(run.score > 0 or run.pot.live()).is_true()


func test_captions_follow_the_boss() -> void:
	assert_str(DemoScript.caption(BossMove.Phase.AWAY, 3)).contains("×3")
	assert_str(DemoScript.caption(BossMove.Phase.TURN, 1)).contains("STOP")
	assert_str(DemoScript.caption(BossMove.Phase.LECTURE, 1)).contains("fired")
