extends GdUnitTestSuite
## Cat bots against boss bots on real days. The bots react only to what a
## player can see, so their results stand in for people until the playtest.

const DT := 1.0 / 30.0
const RUNS := 120

var tuning: Tuning


func before_test() -> void:
	tuning = load("res://data/tuning.tres")


func test_a_bot_boss_never_looks_without_a_full_turn() -> void:
	for skill in BossBot.SKILLS:
		for seed in 20:
			var run := Run.new(tuning)
			var cat := CatBot.new(seed, &"calm")
			var boss := BossBot.new(seed, skill)
			var turn := 0.0
			while not run.is_over:
				var was := run.boss.phase
				run.step(DT, cat.decide(run, DT), boss.decide(run, DT))
				if was == BossMove.Phase.TURN:
					turn += DT
				if run.boss.phase == BossMove.Phase.TURN and was != BossMove.Phase.TURN:
					turn = 0.0
				if run.boss.phase == BossMove.Phase.LOOK and was != BossMove.Phase.LOOK:
					assert_float(turn + 0.0001).is_greater_equal(tuning.turn_time)
			assert_int(run.boss.looks).is_less_equal(tuning.cups)


func test_bots_use_both_buttons() -> void:
	var run := Run.new(tuning)
	var cat := CatBot.new(1, &"calm")
	var boss := BossBot.new(1, &"average")
	var fakes: Array = []
	run.boss.phase_changed.connect(func(p): if p == BossMove.Phase.FAKE: fakes.append(p))
	while not run.is_over:
		run.step(DT, cat.decide(run, DT), boss.decide(run, DT))
	assert_int(run.stats.taps).is_greater(100)
	assert_int(run.boss.looks).is_greater(2)
	assert_int(fakes.size()).is_greater(1)


func test_an_average_cat_wins_about_half_the_days_against_an_average_boss() -> void:
	var r := DuelSim.simulate(tuning, &"calm", &"average", RUNS, DT)
	assert_float(r.cat_wins).is_between(0.4, 0.6)


func test_the_boss_skill_matters_but_never_decides_alone() -> void:
	var weak := DuelSim.simulate(tuning, &"calm", &"weak", RUNS, DT)
	var strong := DuelSim.simulate(tuning, &"calm", &"strong", RUNS, DT)
	assert_float(weak.cat_wins).is_less_equal(0.9)
	assert_float(strong.cat_wins).is_greater_equal(0.08)
	assert_float(weak.cat_wins).is_greater(strong.cat_wins + 0.3)


func test_a_better_cat_scores_more() -> void:
	var novice := DuelSim.simulate(tuning, &"novice", &"average", RUNS, DT)
	var calm := DuelSim.simulate(tuning, &"calm", &"average", RUNS, DT)
	var expert := DuelSim.simulate(tuning, &"expert", &"average", RUNS, DT)
	assert_float(calm.median_score).is_greater(novice.median_score)
	assert_float(expert.median_score).is_greater(calm.median_score)
