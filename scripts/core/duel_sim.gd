class_name DuelSim
extends RefCounted
## Bot against bot, for the balance table and the tests.


## Plays `runs` days of one cat skill against one boss skill. Returns the
## cat's share of wins, the median score, mean catches, and the share of days
## that ended fired.
static func simulate(tuning: Tuning, cat_skill: StringName, boss_skill: StringName, runs: int, dt: float, first_seed := 0) -> Dictionary:
	var scores: Array[float] = []
	var cat_wins := 0
	var fired := 0
	var catches := 0
	for i in runs:
		var seed := first_seed + i
		var run := Run.new(tuning)
		var cat := CatBot.new(seed + 1000, cat_skill)
		var boss := BossBot.new(seed + 2000, boss_skill)
		while not run.is_over:
			run.step(dt, cat.decide(run, dt), boss.decide(run, dt))
		scores.append(run.score)
		catches += run.strikes
		if run.winner == &"cat":
			cat_wins += 1
		if run.strikes >= tuning.strikes_to_fire:
			fired += 1
	var n := maxf(runs, 1)
	return {
		cat_wins = cat_wins / n,
		median_score = median(scores),
		catches = catches / n,
		fired = fired / n,
	}


static func median(values: Array[float]) -> float:
	values.sort()
	if values.is_empty():
		return 0.0
	var mid := values.size() / 2
	return values[mid] if values.size() % 2 == 1 else (values[mid - 1] + values[mid]) / 2.0
