extends GdUnitTestSuite
## The soak run: a booth player goes through cycle after cycle of the real
## Main while node and object counts are sampled at the same point of every
## cycle. (Adapted from Quack.)

const LOG := "user://test_soak.log"
const SCORES := "user://test_soak_cats.json"
const BOSSES := "user://test_soak_bosses.json"
const SESSIONS := "user://test_soak_sessions.csv"
const BOOTH := "user://test_soak_booth.cfg"


func _sample(run: int, nodes: int, objects: int, orphans := 0) -> Dictionary:
	return {"run": run, "nodes": nodes, "objects": objects, "orphans": orphans, "resources": 40, "memory": 52428800, "seconds": 12.5}


func after_test() -> void:
	get_tree().paused = false
	for path in [LOG, SCORES, SCORES + ".tmp", BOSSES, BOSSES + ".tmp", SESSIONS, BOOTH]:
		for ending in ["", ".bak", ".tmp"]:
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path + ending))


func test_equal_first_and_last_samples_are_clean() -> void:
	assert_array(Soak.leaks([_sample(1, 57, 900)], _sample(1000, 57, 900))).is_empty()


func test_grown_nodes_are_named() -> void:
	var found := Soak.leaks([_sample(1, 57, 900)], _sample(1000, 60, 900))
	assert_array(found).is_equal(PackedStringArray(["nodes 57 -> 60"]))


func test_grown_objects_and_orphans_are_named() -> void:
	var found := Soak.leaks([_sample(1, 57, 900, 0)], _sample(1000, 57, 1900, 3))
	assert_array(found).is_equal(PackedStringArray(["objects 900 -> 1900", "orphans 0 -> 3"]))


func test_warm_up_caches_are_not_a_leak() -> void:
	# Sounds load the first time they play, so early runs climb a little.
	var warm_up := [_sample(1, 57, 1732), _sample(100, 57, 1745)]
	assert_array(Soak.leaks(warm_up, _sample(1000, 57, 1745))).is_empty()
	assert_array(Soak.leaks(warm_up, _sample(1000, 57, 1746))).is_equal(PackedStringArray(["objects 1745 -> 1746"]))


func test_warm_up_is_the_first_half_of_the_runs() -> void:
	# A rare sound may first play after run 100; a real leak keeps growing,
	# so the second half must stay at or below the first half's peak.
	var all: Array[Dictionary] = []
	for run in [1, 100, 200, 300, 400, 500, 600, 700, 800, 900, 1000]:
		all.append(_sample(run, 57, 900))
	assert_array(Soak.warm_up(all, 1000).map(func(s: Dictionary) -> int: return s["run"])).is_equal([1, 100, 200, 300, 400, 500])
	assert_array(Soak.warm_up(all.slice(0, 2), 3).map(func(s: Dictionary) -> int: return s["run"])).is_equal([1])


func test_one_late_sound_then_flat_is_clean() -> void:
	# The 8 Dec soak: 1743 at run 100, 1744 from run 200 to 1000.
	var all: Array[Dictionary] = [_sample(1, 18, 1738), _sample(100, 18, 1743)]
	for run in [200, 300, 400, 500, 600, 700, 800, 900, 1000]:
		all.append(_sample(run, 18, 1744))
	assert_array(Soak.leaks(Soak.warm_up(all, 1000), all[-1])).is_empty()


## The counts of the 3000-run soak of 23 Dec: they tremble by two objects and do not grow.
func test_a_count_that_trembles_is_not_a_leak_and_a_slow_one_is() -> void:
	var tremble := [1742, 1835, 1837, 1835, 1837, 1835, 1835, 1836, 1835, 1836, 1834, 1837, 1835, 1834, 1837, 1837,
		1836, 1835, 1835, 1836, 1834, 1835, 1835, 1835, 1836, 1835, 1837, 1835, 1835, 1837, 1838]
	var still: Array[Dictionary] = []
	var leaking: Array[Dictionary] = []
	for i in tremble.size():
		still.append(_sample(maxi(i * 100, 1), 16, tremble[i]))
		leaking.append(_sample(maxi(i * 100, 1), 16, tremble[i] + i)) # one object lost in 100 runs
	assert_array(Soak.leaks(Soak.warm_up(still, 3000), Soak.settled(still.slice(16)))).is_empty()
	assert_array(Soak.leaks(Soak.warm_up(leaking, 3000), Soak.settled(leaking.slice(16)))).is_not_empty()


func test_hours_mode_samples_often_enough_to_compare_halves() -> void:
	# At normal speed two hours are only ~45 runs; sampling every 100 would
	# leave the first run alone against the last one.
	assert_int(Soak.sample_interval(0.0)).is_equal(100)
	assert_int(Soak.sample_interval(2.0)).is_equal(5)


func test_hours_mode_keeps_its_own_log() -> void:
	# A fast soak started meanwhile must not wipe a long run's log.
	assert_str(Soak.log_for(0.0)).is_equal("user://soak.log")
	assert_str(Soak.log_for(2.0)).is_equal("user://soak_hours.log")


func test_log_line_has_every_count() -> void:
	var line := Soak.format_sample(_sample(100, 57, 900, 0))
	assert_str(line).is_equal("run=100 nodes=57 objects=900 orphans=0 resources=40 memory_mb=50.0 seconds=12.5")


func test_log_line_adds_frame_times_when_measured() -> void:
	var s := _sample(3, 57, 900)
	s["frame_avg_ms"] = 16.71
	s["frame_max_ms"] = 21.04
	s["long_frames"] = 2
	assert_str(Soak.format_sample(s)).ends_with(" frame_avg_ms=16.7 frame_max_ms=21.0 long_frames=2")


func test_arguments_choose_runs_or_hours() -> void:
	assert_dict(Soak.parse_args(PackedStringArray([]))).is_equal({"runs": 1000, "hours": 0.0})
	assert_dict(Soak.parse_args(PackedStringArray(["--runs=25"]))).is_equal({"runs": 25, "hours": 0.0})
	assert_dict(Soak.parse_args(PackedStringArray(["--hours=2"]))).is_equal({"runs": 1000, "hours": 2.0})


func test_three_fast_runs_finish_and_write_the_log() -> void:
	var soak: Soak = auto_free(Soak.new())
	soak.runs_target = 3
	soak.sample_every = 1
	soak.log_path = LOG
	soak.scores_path = SCORES
	soak.bosses_path = BOSSES
	soak.sessions_path = SESSIONS
	soak.booth_path = BOOTH
	soak.quit_when_done = false
	add_child(soak)
	await assert_signal(soak).wait_until(120000).is_emitted("finished")
	assert_int(soak.runs_done).is_equal(3)
	assert_int(soak.samples.size()).is_equal(3)
	assert_int(soak.samples[0]["run"]).is_equal(1)
	assert_int(soak.samples[2]["run"]).is_equal(3)
	# The soak plays on its own files, never on the booth's real scores and settings.
	assert_str(soak.main.cats.path).is_equal(SCORES)
	assert_str(soak.main.bosses.path).is_equal(BOSSES)
	assert_str(soak.main.booth_path).is_equal(BOOTH)
	assert_bool(FileAccess.file_exists(SESSIONS)).is_true()
	# Every cycle was a real duel day, logged.
	var days := FileAccess.get_file_as_string(SESSIONS).strip_edges().split("\n").size() - 1
	assert_int(days).is_equal(3)
	assert_str(FileAccess.get_file_as_string(SESSIONS)).contains(",duel,")
	var text := FileAccess.get_file_as_string(LOG)
	assert_int(text.count("run=")).is_equal(3)
	assert_bool(text.contains("RESULT")).is_true()


## A short soak needs samples too: with one at run 1 and one at the end, the sounds
## loaded in between passed for a leak.
func test_a_short_soak_samples_often_enough_to_tell_loading_from_a_leak() -> void:
	assert_int(Soak.sample_interval(0.0, 1000)).is_equal(100)
	assert_int(Soak.sample_interval(0.0, 200)).is_equal(20)
	assert_int(Soak.sample_interval(0.0, 20)).is_equal(2)
	assert_int(Soak.sample_interval(0.0, 3)).is_equal(1)
	assert_int(Soak.sample_interval(2.0, 1000)).is_equal(5)


## The last sound loads at about day 18, so twenty days cannot tell a leak from loading.
func test_a_very_short_soak_does_not_judge_leaks() -> void:
	assert_bool(Soak.can_judge_leaks(0.0, 20)).is_false()
	assert_bool(Soak.can_judge_leaks(0.0, 60)).is_true()
	assert_bool(Soak.can_judge_leaks(1.0, 20)).is_true()


## tools/soak.sh with a stand-in for Godot that only prints `says`: its exit code.
func _soak_sh(says: String, args: Array[String]) -> int:
	var fake := ProjectSettings.globalize_path("user://fake_godot.sh")
	var f := FileAccess.open(fake, FileAccess.WRITE)
	f.store_string("#!/bin/bash\ncase \"$*\" in *--import*) exit 0 ;; esac\nprintf '%s\\n' \"$FAKE_SAYS\"\n")
	f.close()
	FileAccess.set_unix_permissions(fake, FileAccess.UNIX_READ_OWNER | FileAccess.UNIX_WRITE_OWNER | FileAccess.UNIX_EXECUTE_OWNER)
	var all: Array[String] = ["GODOT_BIN=" + fake, "FAKE_SAYS=" + says, "bash", ProjectSettings.globalize_path("res://tools/soak.sh")]
	all.append_array(args)
	var out := []
	var code := OS.execute("env", all, out, true)
	DirAccess.remove_absolute(fake)
	return code


## "Clean" must be said, not assumed.
func test_the_soak_script_passes_only_a_game_that_reports_clean() -> void:
	if OS.get_name() == "Windows":
		return # a bash script
	var known := "ERROR: Remote Debugger: Unable to connect to host '127.0.0.1:0'.\nERROR: The remote port number must be between 1 and 65535 (inclusive).\n"
	assert_int(_soak_sh(known + "START\nRESULT clean after 5 runs\nERROR: 2 resources still in use at exit (run with --verbose for details).", ["5"])).is_equal(0)
	assert_int(_soak_sh("START\nrun=1 nodes=17", ["5"])).is_equal(1) # it quit half-way
	assert_int(_soak_sh("START\nERROR: Node not found: \"x\"\nRESULT clean after 5 runs", ["5"])).is_equal(1)


func test_a_big_monkey_batch_in_which_nobody_is_caught_fails() -> void:
	if OS.get_name() == "Windows":
		return
	assert_int(_soak_sh("RESULT clean seed=1 cycles=50 fired=3 looks=200 fakes=9", ["--monkey", "2", "50"])).is_equal(0)
	assert_int(_soak_sh("RESULT clean seed=1 cycles=50 fired=0 looks=200 fakes=9", ["--monkey", "2", "50"])).is_not_equal(0)
	assert_int(_soak_sh("RESULT clean seed=1 cycles=50 fired=3 looks=0 fakes=9", ["--monkey", "2", "50"])).is_not_equal(0)
	assert_int(_soak_sh("RESULT clean seed=1 cycles=3 fired=0 looks=9 fakes=9", ["--monkey", "1", "3"])).is_equal(0) # too few days to tell


## tools/test.sh with a mistyped path ran nothing, and its exit code still said green.
func test_the_test_script_fails_on_a_path_that_is_not_there() -> void:
	if OS.get_name() == "Windows":
		return # a bash script
	var script := ProjectSettings.globalize_path("res://tools/test.sh")
	var out := []
	assert_int(OS.execute("env", ["GODOT_BIN=/usr/bin/true", "bash", script, "res://tests/none.gd"], out, true)).is_not_equal(0)
	assert_int(OS.execute("env", ["GODOT_BIN=/usr/bin/true", "bash", script, "res://tests/app/test_soak.gd"], out, true)).is_equal(0)
	assert_int(OS.execute("env", ["GODOT_BIN=/usr/bin/true", "bash", script], out, true)).is_equal(0)


class Words extends Node2D:
	var text := ""

	func _draw() -> void:
		Style.text(self, Vector2(0, 20), text)
		Style.title(self, Vector2(0, 40), text)
		Style.typed(self, Vector2(0, 60), text)


## The engine keeps the last words each font has drawn, and an object for every sound still
## playing: both come and go by themselves, and a soak of 100 days called that a leak.
func test_words_drawn_and_sounds_still_playing_are_not_counted() -> void:
	var soak: Soak = auto_free(Soak.new())
	soak.log_path = LOG
	soak.scores_path = SCORES
	soak.bosses_path = BOSSES
	soak.sessions_path = SESSIONS
	soak.booth_path = BOOTH
	soak.quit_when_done = false
	add_child(soak)
	soak.set_process(false) # no days: only the two counts
	var words: Words = auto_free(Words.new())
	add_child(words)
	words.text = "09:00" # every font has drawn something, as after the first day
	words.queue_redraw()
	await soak._count()
	await soak._count() # the very first count leaves one object of its own behind
	for i in 10:
		words.text = "day %d" % i
		words.queue_redraw()
		await get_tree().process_frame
		await get_tree().process_frame
	soak.main.sound.play(&"win")
	soak.main.sound.play(&"fired")
	await soak._count()
	assert_int(soak.samples[2]["objects"]).is_equal(soak.samples[1]["objects"])
