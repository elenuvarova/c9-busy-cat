extends SceneTree
## Days played by stand-ins for people (tools/humans.json) on the game's own
## rules, without a picture: who wins, how long until something happens, and
## which presses the game does not answer.
## Run: godot --headless --path . -s res://tools/humans.gd -- [days per pair] [cat:boss ...]
## A side can also be the game's bot: bot-calm, bot-average, ... No pairs = all the pairs below.
## --flinch=0.5 makes every cat stop at half of the "?".

const DT := 1.0 / 30.0
const P = BossMove.Phase
const PAIRS := [
	"first_day:bot-average", "second_day:bot-average", "usual:bot-average", "greedy:bot-average", "drummer:bot-average",
	"bot-calm:card", "bot-calm:watcher", "bot-calm:bluffer", "bot-calm:impatient", "bot-calm:faker",
	"first_day:card", "first_day:bluffer", "usual:card", "usual:watcher", "usual:bluffer", "usual:faker", "greedy:bluffer",
]


## What a person saw `react` seconds ago.
class Eyes:
	var past: Array = []
	var t := 0.0

	func look(run: Run, dt: float) -> void:
		t += dt
		past.append([t, run.boss.phase, run.pot.mult() if run.is_playing() else 0, run.boss.cups_left])
		if past.size() > 90:
			past.pop_front()

	func seen(late: float) -> Array:
		for i in range(past.size() - 1, -1, -1):
			if past[i][0] <= t - late:
				return past[i]
		return past[0]


class Cat:
	var m: Dictionary
	var eyes := Eyes.new()
	var rng := RandomNumberGenerator.new()
	var wait := 0.0
	var safe := 0.0
	var late := 0.0
	var missing := false
	var startled := false
	var last := P.AWAY
	var afraid: Array = []

	func _init(model: Dictionary, seed: int) -> void:
		m = model
		rng.seed = seed
		late = m.react
		for name: String in m.afraid:
			afraid.append(P[name.to_upper()])

	func decide(run: Run, dt: float) -> bool:
		eyes.look(run, dt)
		wait -= dt
		safe -= dt
		var phase: int = eyes.seen(late)[1]
		if phase != last:
			last = phase as BossMove.Phase
			if phase == P.HINT or phase == P.AWAY:
				late = m.react * rng.randf_range(0.75, 1.25)
			if phase == P.HINT:
				missing = rng.randf() < m.miss
				startled = rng.randf() < m.flinch
			elif phase == P.AWAY:
				missing = false
				startled = false
		if (phase in afraid and not missing) or (startled and phase in [P.HINT, P.FAKE]):
			safe = m.shy * rng.randf_range(0.7, 1.3)
			return false
		if safe > 0.0 or wait > 0.0:
			return false
		wait = 1.0 / m.rate * rng.randf_range(0.85, 1.15)
		return true


class Chief:
	var m: Dictionary
	var eyes := Eyes.new()
	var rng := RandomNumberGenerator.new()
	var wait := 1.0
	var down := 0.0
	## Seconds left to hold; INF while he waits to see the look he asked for.
	var hold := 0.0
	var looked := 0.0
	var fakes := 0

	func _init(model: Dictionary, seed: int) -> void:
		m = model
		rng.seed = seed

	func decide(run: Run, dt: float) -> bool:
		eyes.look(run, dt)
		var v := eyes.seen(m.react)
		if hold > 0.0:
			down += dt
			if hold == INF:
				if v[1] == P.LOOK:
					looked += dt
				# Enough seen, or caught him, or the button plainly does nothing.
				if looked >= m.look or v[1] == P.LECTURE or (down > 1.1 and v[1] in [P.AWAY, P.RETURN]):
					hold = 0.0
			else:
				hold -= dt
			if hold <= 0.0:
				hold = 0.0
				wait = rng.randf_range(m.gap[0], m.gap[1])
			return hold > 0.0
		wait -= dt
		if wait > 0.0:
			return false
		if not m.get("blind", false) and (v[1] != P.AWAY or v[2] < m.when):
			return false
		down = 0.0
		looked = 0.0
		if m.get("blind", false):
			hold = rng.randf_range(0.4, 1.3)
		elif fakes < m.fakes or not m.get("looks", true) or (m.get("dry_bluffs", false) and v[3] == 0):
			fakes += 1
			hold = rng.randf_range(0.1, 0.22)
		else:
			fakes = 0
			hold = INF
		return true


func _init() -> void:
	var models: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tools/humans.json"))
	var days := 300
	var flinch := -1.0
	var pairs := []
	for a in OS.get_cmdline_user_args():
		if a.is_valid_int():
			days = a.to_int()
		elif a.begins_with("--flinch="):
			flinch = a.get_slice("=", 1).to_float()
		else:
			pairs.append(a)
	if flinch >= 0.0:
		for name in models.cats:
			models.cats[name].flinch = flinch
	for pair: String in (pairs if not pairs.is_empty() else PAIRS):
		_pair(models, pair.get_slice(":", 0), pair.get_slice(":", 1), days)
	quit()


func _pair(models: Dictionary, cat_name: String, boss_name: String, days: int) -> void:
	var tuning: Tuning = load("res://data/tuning.tres")
	var wins := 0
	var fired := 0
	var fun: Array[float] = []
	var first_catch: Array[float] = []
	var no_cups: Array[float] = []
	var gap: Array[float] = []
	var dead := {}
	var held_dead := 0.0
	var presses := 0
	var moves := 0
	var verdicts := {}
	var fakes := 0
	for i in days:
		var run := Run.new(tuning)
		var cat = CatBot.new(i + 1000, StringName(cat_name.trim_prefix("bot-"))) if cat_name.begins_with("bot-") else Cat.new(models.cats[cat_name], i + 1000)
		var boss = BossBot.new(i + 2000, StringName(boss_name.trim_prefix("bot-"))) if boss_name.begins_with("bot-") else Chief.new(models.bosses[boss_name], i + 2000)
		var cat_was := false
		var boss_was := false
		var caught_at := -1.0
		var dry_at := -1.0
		var last_move := 0.0
		var longest := 0.0
		var ignored := false
		while not run.is_over:
			var c: bool = cat.decide(run, DT)
			var b: bool = boss.decide(run, DT)
			var was := run.boss.phase
			if c and not cat_was and was == P.LECTURE:
				_add(dead, "cat: during the lecture")
			var press := b and not boss_was
			if press:
				presses += 1
				ignored = false
				if was == P.LECTURE:
					_add(dead, "boss: during the lecture")
					ignored = true
				elif was != P.AWAY:
					_add(dead, "boss: still busy")
					ignored = true
				elif not run.boss.ready():
					_add(dead, "boss: just after a look")
					ignored = true
			if run.boss.phase == P.HINT:
				ignored = false # the held press has counted after all
			if b and ignored:
				held_dead += DT
			cat_was = c
			boss_was = b
			run.step(DT, c, b)
			if was == P.HINT and run.boss.phase == P.AWAY:
				_add(dead, "boss: no coffee" if run.boss.cups_left == 0 and b else "boss: a fake too soon")
			if was != P.HINT and run.boss.phase == P.HINT:
				moves += 1
				longest = maxf(longest, run.elapsed - last_move)
				last_move = run.elapsed
			if caught_at < 0.0 and run.strikes > 0:
				caught_at = run.elapsed
			if dry_at < 0.0 and run.boss.cups_left == 0:
				dry_at = run.elapsed
		longest = maxf(longest, run.elapsed - last_move)
		wins += int(run.winner == &"cat")
		fired += int(run.strikes >= tuning.strikes_to_fire)
		fakes += run.boss.fakes
		fun.append(run.score)
		gap.append(longest)
		if caught_at >= 0.0:
			first_catch.append(caught_at)
		if dry_at >= 0.0:
			no_cups.append(run.elapsed - dry_at)
		_add(verdicts, DayStats.verdict(run.score, &"fired" if run.strikes >= tuning.strikes_to_fire else (&"clocked_out" if run.winner == &"cat" else &"under_quota"), run.fired_hour, tuning))
	var n := float(days)
	print("%s vs %s: cat wins %d%%, fired %d%%, median FUN %d (best %d), caught first at %s s" % [cat_name, boss_name, roundi(wins / n * 100), roundi(fired / n * 100), DuelSim.median(fun), fun.max(), _mid(first_catch)])
	print("   boss: %.1f presses a day, %.1f moves, %.1f fakes, longest wait %s s, cups gone in %d%% of days with %s s left; held to no effect %.1f s" % [presses / n, moves / n, fakes / n, _mid(gap), roundi(no_cups.size() / n * 100), _mid(no_cups), held_dead / n])
	print("   unanswered a day: %s" % _shares(dead, n, 1.0, "%.1f"))
	print("   verdicts: %s" % _shares(verdicts, n, 100.0, "%.0f%%"))


func _add(d: Dictionary, key: String) -> void:
	d[key] = d.get(key, 0) + 1


func _mid(values: Array[float]) -> String:
	return "-" if values.is_empty() else "%.1f" % DuelSim.median(values)


func _shares(d: Dictionary, n: float, by: float, form: String) -> String:
	var out: Array[String] = []
	for key: String in d:
		out.append(key + " " + form % (d[key] / n * by))
	return ", ".join(out) if not out.is_empty() else "none"
