extends GdUnitTestSuite
## Sound: effects by name, and one party loop in two mixes played in sync.

const NAMES := [&"tap", &"tier_up", &"bank", &"phew", &"hm", &"sneeze", &"yawn", &"turn", &"look",
	&"scratch", &"stamp", &"grumble", &"quota", &"day_over", &"fired", &"win", &"confirm"]


func _sound() -> Sound:
	var s: Sound = auto_free(Sound.new())
	add_child(s)
	return s


func test_every_sound_file_exists() -> void:
	for n in NAMES:
		assert_bool(ResourceLoader.exists(Sound.SFX_DIR + String(n) + ".wav")).override_failure_message(String(n)).is_true()
	assert_bool(ResourceLoader.exists(Sound.MUSIC_FULL)).is_true()
	assert_bool(ResourceLoader.exists(Sound.MUSIC_MUFFLED)).is_true()


func test_played_names_are_recorded() -> void:
	var s := _sound()
	s.play(&"tap")
	s.play(&"no_such_sound")
	assert_array(s.played).contains_exactly([&"tap", &"no_such_sound"])


func test_working_hears_the_muffled_mix_and_partying_the_full_one() -> void:
	var s := _sound()
	s.music(true)
	s.mix(false, 0)
	assert_float(s.full_level()).is_less(s.muffled_level())
	s.mix(true, 0)
	var x1 := s.full_level()
	assert_float(x1).is_greater(s.muffled_level())
	s.mix(true, 3)
	assert_float(s.full_level()).is_greater(x1)


func test_music_off_in_the_menu_keeps_it_silent() -> void:
	var s := _sound()
	s.music_enabled = false
	s.music(true)
	assert_bool(s.music_playing()).is_false()


func test_volume_zero_mutes_and_full_is_unchanged() -> void:
	assert_float(Sound.volume_db(0.0)).is_less(-60.0)
	assert_float(Sound.volume_db(1.0)).is_equal_approx(0.0, 0.001)
