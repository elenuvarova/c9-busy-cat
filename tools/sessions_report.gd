extends SceneTree
## Prints the playtest summary of user://sessions.csv (or a path given after --).


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	var path := args[0] if args.size() > 0 else "user://sessions.csv"
	var r := SessionsReport.summarise(FileAccess.get_file_as_string(path))
	print("%s\nruns %d, median length %.1f s, median FUN %.0f, ended: %s" % [ProjectSettings.globalize_path(path), r.runs, r.median_length, r.median_score, r.causes])
	for mode in r.wins:
		print("  %-12s wins: %s" % [mode, r.wins[mode]])
	quit()
