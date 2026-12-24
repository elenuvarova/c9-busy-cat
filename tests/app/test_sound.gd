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


func test_the_loudest_moment_does_not_overload_the_speakers() -> void:
	# The ×5 party with everything a catch or a win can set off at once.
	var s := _sound()
	var second := _sound() # a second one must not stack another limiter
	var limiters := range(AudioServer.get_bus_effect_count(0)).filter(func(i: int) -> bool:
		return AudioServer.get_bus_effect(0, i) is AudioEffectHardLimiter)
	assert_int(limiters.size()).is_equal(1)
	second.volume = 1.0
	var capture := AudioEffectCapture.new()
	capture.buffer_length = 1.0
	AudioServer.add_bus_effect(0, capture)
	s.music(true)
	s.mix(true, 3)
	for sfx: StringName in [&"tap", &"tier_up", &"quota", &"look", &"scratch", &"stamp", &"grumble", &"win"]:
		s.play(sfx)
	await get_tree().create_timer(0.6).timeout
	var peak := 0.0
	for frame in capture.get_buffer(capture.get_frames_available()):
		peak = maxf(peak, maxf(absf(frame.x), absf(frame.y)))
	AudioServer.remove_bus_effect(0, AudioServer.get_bus_effect_count(0) - 1)
	assert_float(peak).is_greater(0.1) # it was heard
	assert_float(peak).is_less_equal(1.0)


## The limiter does not run in a browser, so there the whole mix sits lower: at full
## volume the ×5 party with a catch on top was measured at up to 1.10 of full scale.
func test_the_browser_build_keeps_headroom_instead_of_a_limiter() -> void:
	assert_float(1.10 * db_to_linear(Sound.volume_db(1.0, true))).is_less(0.95)
	assert_float(Sound.volume_db(1.0, false)).is_equal_approx(0.0, 0.001)
	assert_float(Sound.volume_db(0.0, true)).is_equal(Sound.SILENT_DB)
