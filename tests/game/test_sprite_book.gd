extends GdUnitTestSuite
## The sprite table matches the files on disk, and frames are picked right.


func test_every_pose_with_a_file_has_a_strip_of_the_right_width() -> void:
	for pose in SpriteBook.POSES:
		var row: Dictionary = SpriteBook.POSES[pose]
		if not row.has("file"):
			continue
		var path: String = SpriteBook.DIR + row.file
		assert_bool(ResourceLoader.exists(path)).override_failure_message("missing " + path).is_true()
		var tex: Texture2D = load(path)
		assert_int(tex.get_width() % int(row.frames)).override_failure_message(path).is_equal(0)


func test_every_stand_in_ends_at_real_art() -> void:
	for pose in SpriteBook.POSES:
		assert_str(SpriteBook.resolve(pose)).override_failure_message(pose).is_not_equal("")


func test_no_sprite_file_is_left_out_of_the_table() -> void:
	var known := {}
	for row in SpriteBook.POSES.values():
		if row.has("file"):
			known[row.file] = true
	for file in SpriteBook.PROPS.values():
		known[file] = true
	for row in SpriteBook.FRAMES.values():
		known[row.file] = true
	for file in DirAccess.get_files_at(SpriteBook.DIR):
		if file.ends_with(".png"):
			assert_bool(known.has(file)).override_failure_message("not in SpriteBook: " + file).is_true()


func test_a_loop_wraps_by_time() -> void:
	assert_int(SpriteBook.frame_index(&"cat_party", 0.0)).is_equal(0)
	assert_int(SpriteBook.frame_index(&"cat_party", 0.35)).is_equal(3)
	assert_int(SpriteBook.frame_index(&"cat_party", 0.85)).is_equal(0)


func test_a_turn_follows_progress_from_first_to_last_frame() -> void:
	assert_int(SpriteBook.frame_index(&"boss_turn", 9.0, 0.0)).is_equal(0)
	assert_int(SpriteBook.frame_index(&"boss_turn", 9.0, 0.5)).is_equal(3)
	assert_int(SpriteBook.frame_index(&"boss_turn", 9.0, 1.0)).is_equal(6)


func test_an_unknown_pose_has_no_art() -> void:
	assert_str(SpriteBook.resolve(&"cat_moonwalk")).is_equal("")


func test_a_loop_can_step_one_frame_per_event() -> void:
	for step in 20:
		var t := SpriteBook.time_for_frame(&"cat_party", step)
		assert_int(SpriteBook.frame_index(&"cat_party", t)).is_equal(step % 8)


func test_grey_mode_draws_no_sprites() -> void:
	var canvas: Node2D = auto_free(Node2D.new())
	SpriteBook.grey = true
	assert_bool(SpriteBook.draw(canvas, &"cat_party", Vector2.ZERO, 0.0)).is_false()
	assert_bool(SpriteBook.draw_prop(canvas, &"room", Vector2.ZERO)).is_false()
	SpriteBook.grey = false


func test_every_frame_has_its_file_and_a_middle_to_stretch() -> void:
	for frame in SpriteBook.FRAMES:
		var row: Dictionary = SpriteBook.FRAMES[frame]
		var path: String = SpriteBook.DIR + row.file
		assert_bool(ResourceLoader.exists(path)).override_failure_message("missing " + path).is_true()
		var tex: Texture2D = load(path)
		var m: Vector4i = row.margin # left, top, right, bottom
		assert_bool(m.x + m.z < tex.get_width() and m.y + m.w < tex.get_height()).override_failure_message(frame).is_true()


func test_a_frame_stretches_round_any_text_or_falls_back() -> void:
	var canvas: Node2D = auto_free(Node2D.new())
	assert_bool(SpriteBook.draw_frame(canvas, &"no_such_frame", Rect2(0, 0, 40, 12))).is_false()
	SpriteBook.grey = true
	assert_bool(SpriteBook.draw_frame(canvas, &"bubble", Rect2(0, 0, 40, 12))).is_false()
	SpriteBook.grey = false


func test_the_sign_here_flag_and_the_rosette_are_props() -> void:
	assert_bool(SpriteBook.PROPS.has(&"sign_here")).is_true()
	assert_bool(SpriteBook.PROPS.has(&"rosette")).is_true()


func test_the_fishbowl_is_a_prop() -> void:
	assert_bool(SpriteBook.PROPS.has(&"fishbowl")).is_true()
