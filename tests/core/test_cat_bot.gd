extends GdUnitTestSuite
## Three bots play real days. They only react to what a player can see, with a
## human delay, so their results are a stand-in for people until the playtest.

const DT := 1.0 / 30.0
const RUNS := 60

var tuning: Tuning


func before_test() -> void:
	tuning = load("res://data/tuning.tres")


func test_no_bot_ever_holds_while_the_boss_sees() -> void:
	for skill in CatBot.SKILLS:
		for seed in 40:
			var run := Run.new(tuning, seed)
			var bot := CatBot.new(seed, skill)
			while not run.is_over:
				var held := bot.decide(run)
				assert_bool(held and run.boss.sees()).override_failure_message("%s seed %d at %.2f" % [skill, seed, run.elapsed]).is_false()
				run.step(DT, held)


func test_novice_scores_modestly_and_lasts_the_day() -> void:
	var r := CatBot.simulate(tuning, &"novice", RUNS, DT)
	assert_float(r.median_score).is_between(250.0, 700.0)
	assert_float(r.median_length).is_greater_equal(60.0)
	assert_float(r.fired_share).is_less(0.3)


func test_expert_scores_high_and_at_least_double_the_novice() -> void:
	var expert := CatBot.simulate(tuning, &"expert", RUNS, DT)
	var novice := CatBot.simulate(tuning, &"novice", RUNS, DT)
	assert_float(expert.median_score).is_between(1200.0, 2200.0)
	assert_float(expert.median_score).is_greater_equal(novice.median_score * 2.0)


func test_calm_sits_between_novice_and_expert() -> void:
	var calm := CatBot.simulate(tuning, &"calm", RUNS, DT)
	var novice := CatBot.simulate(tuning, &"novice", RUNS, DT)
	var expert := CatBot.simulate(tuning, &"expert", RUNS, DT)
	assert_float(calm.median_score).is_between(novice.median_score, expert.median_score)
