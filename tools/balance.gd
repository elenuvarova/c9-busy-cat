extends SceneTree
## Prints how the three bots do with the current data/tuning.tres.
## Run: tools/balance.sh [runs]


func _init() -> void:
	var runs := 300
	for a in OS.get_cmdline_user_args():
		if a.is_valid_int():
			runs = a.to_int()
	var tuning: Tuning = load("res://data/tuning.tres")
	print("skill    median FUN   median length   fired")
	for skill in CatBot.SKILLS:
		var r := CatBot.simulate(tuning, skill, runs, 1.0 / 30.0)
		print("%-8s %10.0f %13.1f s %7.0f %%" % [skill, r.median_score, r.median_length, r.fired_share * 100.0])
	quit()
