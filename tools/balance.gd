extends SceneTree
## Prints the duel balance table with the current data/tuning.tres: for each
## cat bot against each boss bot, the cat's share of wins, median FUN and
## catches per day.
## Run: tools/balance.sh [runs] [quota] [--day=SECONDS] [--cups=N]


func _init() -> void:
	var runs := 200
	var tuning: Tuning = load("res://data/tuning.tres")
	var nums: Array[int] = []
	for a in OS.get_cmdline_user_args():
		if a.is_valid_int():
			nums.append(a.to_int())
		elif a.begins_with("--day="):
			tuning.day_length = a.get_slice("=", 1).to_float()
		elif a.begins_with("--cups="):
			tuning.cups = a.get_slice("=", 1).to_int()
	if nums.size() > 0:
		runs = nums[0]
	if nums.size() > 1:
		tuning.quota = nums[1]
	print("day %s, quota %d, %d cups, %d days per cell. Cell: cat wins %% / median FUN / catches" % [
		BoothConfig.length_text(tuning.day_length), tuning.quota, tuning.cups, runs])
	var head := "cat \\ boss"
	for b in BossBot.SKILLS:
		head += "  %-22s" % b
	print(head)
	for c in CatBot.SKILLS:
		var line := "%-10s" % c
		for b in BossBot.SKILLS:
			var r := DuelSim.simulate(tuning, c, b, runs, 1.0 / 30.0)
			line += "  %3.0f %% %6.0f %4.1f      " % [r.cat_wins * 100.0, r.median_score, r.catches]
		print(line)
	quit()
