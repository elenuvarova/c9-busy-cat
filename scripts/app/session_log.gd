class_name SessionLog
extends Object
## Appends one CSV line per finished run (user://sessions.csv) so balance can
## be tuned from real play.

const HEADER := "unix_time,duration_s,score,end_cause,warnings,close_calls,top_tier,mode,winner,looks,taps"


## mode: duel, cat_vs_bot, boss_vs_bot or demo. winner: cat, boss or none.
static func format_row(unix_time: int, run: Run, cause: StringName, mode: StringName) -> String:
	var winner := "none" if run.winner == &"" else String(run.winner)
	return "%d,%.1f,%d,%s,%d,%d,%d,%s,%s,%d,%d" % [unix_time, run.elapsed, run.score, cause, run.strikes, run.stats.close_calls, run.stats.top_tier, mode, winner, run.boss.looks, run.stats.taps]


## Never throws: a booth must keep running even if the disk is read-only.
static func append(path: String, row: String) -> void:
	var is_new := not FileAccess.file_exists(path)
	var f := FileAccess.open(path, FileAccess.READ_WRITE if not is_new else FileAccess.WRITE)
	if f == null:
		push_warning("session log not writable: %s" % path)
		return
	f.seek_end()
	if is_new:
		f.store_line(HEADER)
	f.store_line(row)
	f.close()
