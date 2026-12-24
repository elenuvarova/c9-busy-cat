extends GdUnitTestSuite
## A second copy, written at once, for a page closed before the browser wrote the file.

const FakeWebCopy := preload("res://tests/core/fake_web_copy.gd")
const PATH := "user://test_copy_scores.json"
const CFG := "user://test_copy_booth.cfg"

var copy: FakeWebCopy


func before_test() -> void:
	copy = FakeWebCopy.new()
	_clean()


func after_test() -> void:
	_clean()


func _clean() -> void:
	for f in DirAccess.get_files_at("user://"):
		if f.begins_with("test_copy_"):
			DirAccess.remove_absolute(ProjectSettings.globalize_path("user://" + f))


func _scores() -> Scores:
	var scores := Scores.new()
	scores.path = PATH
	scores.copies = copy
	scores.load_table()
	return scores


func _names(scores: Scores) -> Array:
	return scores.table.top(10).map(func(r: Dictionary) -> String: return r["name"])


func _write(path: String, text: String) -> void:
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string(text)
	file.close()


func _table(names: Array) -> String:
	var table := ScoreTable.new()
	for i in names.size():
		table.submit(names[i], 10 + i, 1000)
	return table.to_json()


## What a page closed at once leaves behind: the file as it was before the last saves.
func _lose_writes(before: String) -> void:
	for suffix in ["", ".tmp", ".bak"]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(PATH + suffix))
	if not before.is_empty():
		_write(PATH, before)


## A file's time is in whole seconds.
func _wait_past_the_copy() -> void:
	OS.delay_msec(1100)


func test_a_name_survives_though_its_file_was_never_written() -> void:
	_scores().submit("ABC", 10)
	_lose_writes("")
	assert_array(_names(_scores())).is_equal(["ABC"])


func test_a_name_survives_over_the_file_from_before_it() -> void:
	_scores().submit("ABC", 10)
	var before := FileAccess.get_file_as_string(PATH)
	_scores().submit("DEF", 20)
	_lose_writes(before)
	assert_array(_names(_scores())).is_equal(["DEF", "ABC"])


func test_a_reset_is_not_undone_by_the_old_file() -> void:
	var scores := _scores()
	scores.submit("ABC", 10)
	var before := FileAccess.get_file_as_string(PATH)
	scores.reset()
	_lose_writes(before)
	assert_array(_names(_scores())).is_empty()


func test_a_file_with_no_copy_is_read_as_before() -> void:
	_write(PATH, _table(["OLD"]))
	assert_array(_names(_scores())).is_equal(["OLD"])


func test_a_file_written_after_the_copy_wins() -> void:
	_scores().submit("ABC", 10)
	_wait_past_the_copy()
	_write(PATH, _table(["NEW"])) # by a version without copies
	assert_array(_names(_scores())).is_equal(["NEW"])


func test_a_save_left_in_tmp_after_the_copy_wins_too() -> void:
	_scores().submit("ABC", 10)
	_wait_past_the_copy()
	_write(PATH + ".tmp", _table(["TMP"]))
	assert_array(_names(_scores())).is_equal(["TMP"])


func test_a_damaged_copy_leaves_the_file_and_its_fallbacks_as_they_were() -> void:
	_scores().submit("ABC", 10)
	var key: String = copy.items.keys()[0] if not copy.items.is_empty() else "none"
	assert_bool(copy.items.has(key)).is_true()
	for damage in ["", "{", "[1]", '{"at":9999999999}', '{"at":"x","text":"y"}',
			'{"at":9999999999,"text":"{broken"}', '{"at":9999999999,"text":7}', "\\\"ü\u2028"]:
		copy.items[key] = damage
		assert_array(_names(_scores())).override_failure_message(damage).is_equal(["ABC"])


func test_a_full_storage_keeps_no_older_copy() -> void:
	var scores := _scores()
	scores.submit("ABC", 10)
	copy.full = true
	scores.submit("DEF", 20)
	assert_dict(copy.items).is_empty()
	assert_array(_names(_scores())).is_equal(["DEF", "ABC"])


func test_a_blocked_storage_leaves_the_file_to_do_it() -> void:
	copy.blocked = true
	_scores().submit("ABC", 10)
	assert_array(_names(_scores())).is_equal(["ABC"])


func test_an_unwritable_file_still_has_its_copy() -> void:
	var scores := _scores()
	scores.path = "user://test_copy_no_such_folder/scores.json"
	scores.submit("ABC", 10)
	var again := Scores.new()
	again.path = scores.path
	again.copies = copy
	again.load_table()
	assert_array(_names(again)).is_equal(["ABC"])


func test_each_board_has_its_own_copy() -> void:
	_scores().submit("ABC", 10)
	var other := Scores.new()
	other.path = "user://test_copy_bosses.json"
	other.copies = copy
	other.load_table()
	assert_array(_names(other)).is_empty()


func test_quotes_backslashes_and_unicode_come_back_as_they_went() -> void:
	var text := "a \"b\" 'c' \\d \n ü 猫 \u2028 </script>"
	copy.keep(CFG, text)
	assert_str(copy.newer(CFG)).is_equal(text)


func test_a_setting_survives_over_the_file_from_before_it() -> void:
	var booth := BoothConfig.new()
	booth.day_length = 75.0
	booth.save(CFG, copy)
	var before := FileAccess.get_file_as_string(CFG)
	booth.day_length = 90.0
	booth.save(CFG, copy)
	_write(CFG, before)
	assert_float(BoothConfig.load_from(CFG, copy).day_length).is_equal(90.0)


func test_a_setting_saved_after_the_copy_wins() -> void:
	var booth := BoothConfig.new()
	booth.day_length = 75.0
	booth.save(CFG, copy)
	_wait_past_the_copy()
	_write(CFG, "[booth]\n\nday_length=45.0\n")
	assert_float(BoothConfig.load_from(CFG, copy).day_length).is_equal(45.0)


func test_a_damaged_copy_of_the_settings_leaves_the_file() -> void:
	var booth := BoothConfig.new()
	booth.day_length = 75.0
	booth.save(CFG, copy)
	var key: String = copy.items.keys()[0] if not copy.items.is_empty() else "none"
	assert_bool(copy.items.has(key)).is_true()
	for damage in ["{", '{"at":9999999999,"text":""}', '{"at":9999999999,"text":"hello"}']:
		copy.items[key] = damage
		assert_float(BoothConfig.load_from(CFG, copy).day_length).override_failure_message(damage).is_equal(75.0)


## The clock is set back an hour, a name is signed and the page closed before the file is written:
## the file from before still carries the later time.
func test_a_clock_set_back_does_not_let_the_old_file_win() -> void:
	_scores().submit("ABC", 10)
	copy.clock_moved = -3600
	DirAccess.make_dir_absolute(PATH + ".tmp") # this save cannot reach the file
	_scores().submit("DEF", 20)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(PATH + ".tmp"))
	assert_array(_names(_scores())).is_equal(["DEF", "ABC"])


## Two tabs of one browser share localStorage, and each has the table it loaded.
func test_a_name_signed_in_one_tab_is_not_lost_to_the_other() -> void:
	var first := _scores()
	var second := _scores()
	first.submit("ABC", 10)
	assert_int(second.submit("DEF", 20)).is_equal(1)
	assert_array(_names(second)).is_equal(["DEF", "ABC"])
	assert_array(_names(_scores())).is_equal(["DEF", "ABC"])


func test_the_table_the_screens_hold_takes_the_other_tabs_names() -> void:
	var first := _scores()
	var second := _scores()
	var shown := second.table
	first.submit("ABC", 10)
	second.submit("DEF", 20)
	assert_object(second.table).is_same(shown)


func test_outside_a_browser_nothing_is_kept() -> void:
	var real := WebCopy.new()
	real.keep(PATH, "text")
	assert_str(real.newer(PATH)).is_empty()
