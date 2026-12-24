extends GdUnitTestSuite
## Booth settings: sensible defaults, steps stay in range, the file round-trips
## and a broken file falls back to defaults. (Adapted from Quack.)

const PATH := "user://test_booth.cfg"


func after_test() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path(PATH))


func test_defaults_suit_a_booth() -> void:
	var c := BoothConfig.new()
	assert_float(c.day_length).is_equal(60.0)
	assert_bool(c.toggle_boss).is_false()
	assert_bool(c.fullscreen).is_true()


func test_day_length_steps_through_the_allowed_lengths() -> void:
	var c := BoothConfig.new()
	for i in 5:
		c.step_day_length(1)
	assert_float(c.day_length).is_equal(90.0)
	for i in 5:
		c.step_day_length(-1)
	assert_float(c.day_length).is_equal(45.0)
	assert_str(BoothConfig.length_text(90.0)).is_equal("1:30")


func test_screen_stays_within_the_monitors() -> void:
	var c := BoothConfig.new()
	c.step_screen(1, 2)
	c.step_screen(1, 2)
	assert_int(c.screen).is_equal(1)
	c.step_screen(1, 1)
	assert_int(c.screen).is_equal(0)


func test_file_round_trips() -> void:
	var c := BoothConfig.new()
	c.toggle_boss = true
	c.day_length = 75.0
	c.screen = 1
	c.fullscreen = false
	assert_int(c.save(PATH)).is_equal(OK)
	var back := BoothConfig.load_from(PATH)
	assert_bool(back.toggle_boss).is_true()
	assert_float(back.day_length).is_equal(75.0)
	assert_int(back.screen).is_equal(1)
	assert_bool(back.fullscreen).is_false()


func test_missing_or_broken_file_gives_defaults() -> void:
	assert_float(BoothConfig.load_from("user://no_such_booth.cfg").day_length).is_equal(60.0)
	var f := FileAccess.open(PATH, FileAccess.WRITE)
	f.store_string("this is not [a config")
	f.close()
	assert_bool(BoothConfig.load_from(PATH).fullscreen).is_true()


func test_bad_values_are_pulled_back_into_range() -> void:
	var f := ConfigFile.new()
	f.set_value("booth", "day_length", 999.0)
	f.set_value("booth", "toggle_boss", "yes")
	f.set_value("booth", "screen", -3)
	f.set_value("booth", "fullscreen", 0)
	f.save(PATH)
	var c := BoothConfig.load_from(PATH)
	assert_float(c.day_length).is_equal(60.0)
	assert_bool(c.toggle_boss).is_false()
	assert_int(c.screen).is_equal(0)
	assert_bool(c.fullscreen).is_true()


func test_window_mode_only_changes_in_desktop_builds() -> void:
	var full := DisplayServer.WINDOW_MODE_FULLSCREEN
	var windowed := DisplayServer.WINDOW_MODE_WINDOWED
	assert_int(BoothConfig.window_mode(true, true, false)).is_equal(full)
	assert_int(BoothConfig.window_mode(false, true, false)).is_equal(windowed)
	assert_int(BoothConfig.window_mode(true, false, false)).is_equal(-1)
	assert_int(BoothConfig.window_mode(true, true, true)).is_equal(-1)


func test_volume_and_music_survive_a_save() -> void:
	var path := "user://test_booth_sound.cfg"
	var c := BoothConfig.new()
	c.volume = 0.3
	c.music = false
	c.save(path)
	var back := BoothConfig.load_from(path)
	assert_float(back.volume).is_equal_approx(0.3, 0.001)
	assert_bool(back.music).is_false()
	DirAccess.remove_absolute(path)


## A power cut during a save: the old file is still whole, or (on Windows, which deletes it
## before the new one moves in) the new one waits beside it.
func test_a_save_cut_off_loses_no_setting() -> void:
	var path := "user://test_booth_cut.cfg"
	var c := BoothConfig.new()
	c.volume = 0.3
	assert_int(c.save(path)).is_equal(OK)
	assert_bool(FileAccess.file_exists(path + ".tmp")).is_false()
	var half := FileAccess.open(path + ".tmp", FileAccess.WRITE)
	half.store_string("[booth]\n\ntoggle_bo")
	half.close()
	assert_float(BoothConfig.load_from(path).volume).is_equal_approx(0.3, 0.001)
	c.volume = 0.5
	assert_int(c.save(path)).is_equal(OK)
	assert_float(BoothConfig.load_from(path).volume).is_equal_approx(0.5, 0.001)
	DirAccess.rename_absolute(path, path + ".tmp")
	assert_float(BoothConfig.load_from(path).volume).is_equal_approx(0.5, 0.001)
	DirAccess.remove_absolute(path + ".tmp")


## The new file is written beside the old one: a save that fails has not touched the old.
func test_a_save_that_cannot_be_written_leaves_the_old_file() -> void:
	var path := "user://test_booth_kept.cfg"
	var c := BoothConfig.new()
	c.volume = 0.3
	assert_int(c.save(path)).is_equal(OK)
	DirAccess.make_dir_absolute(path + ".tmp")
	c.volume = 0.5
	assert_int(c.save(path)).is_not_equal(OK)
	assert_float(BoothConfig.load_from(path).volume).is_equal_approx(0.3, 0.001)
	DirAccess.remove_absolute(path + ".tmp")
	DirAccess.remove_absolute(path)
