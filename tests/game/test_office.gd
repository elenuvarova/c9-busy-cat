extends GdUnitTestSuite
## The office draws a run and keeps short-lived labels: banks, close calls, catches.

var office: Office
var run: Run
var tuning: Tuning


func before_test() -> void:
	tuning = Tuning.new()
	run = Run.new(tuning)
	office = auto_free(Office.new())
	add_child(office)
	office.setup(run)


func test_a_bank_floats_its_amount() -> void:
	run.banked.emit(120, 0, -1.0)
	assert_str(office.float_text).is_equal("+120 FUN")


func test_a_close_call_says_phew_with_the_margin() -> void:
	run.banked.emit(150, 50, 0.08)
	assert_str(office.float_text).is_equal("+150 FUN  PHEW! 0.08 s")


func test_a_catch_stamps_the_warning_and_the_line() -> void:
	run.caught_tier = 2 # ×3: chips
	run.caught.emit(340, 1)
	assert_str(office.stamp_text).is_equal("VERBAL WARNING")
	assert_str(office.boss_line).is_equal("Are those MY snacks?")
	assert_str(office.float_text).is_equal("CAUGHT! pot lost: 340")


## The lecture's mouth and pointing hand must stay visible: the warning stamp
## sits below the boss's face and clear of the cat.
func test_the_warning_stamp_leaves_the_boss_face_and_the_cat_clear() -> void:
	assert_float(Office.STAMP_AT.y).is_greater(Office.BOSS_AT.y + Office.HEAD.y + 50)
	assert_float(Office.STAMP_AT.x + 70).is_less(Office.CAT_AT.x - 20)


func test_an_early_release_during_the_turn_is_not_a_phew() -> void:
	run.banked.emit(90, 10, 0.8)
	assert_str(office.float_text).is_equal("+90 FUN")


func test_let_go_hint_shows_until_the_first_safe_release() -> void:
	assert_bool(office.tutorial_done).is_false()
	run.banked.emit(10, 0, -1.0)
	assert_bool(office.tutorial_done).is_false()
	run.banked.emit(30, 5, 0.4)
	assert_bool(office.tutorial_done).is_true()


## Steps the day with the cat tapping six times a second, or sitting still, and the boss away.
func _cat_for(seconds: float, tapping: bool) -> void:
	for i in roundi(seconds * 60.0):
		run.step(1.0 / 60.0, tapping and i % 10 < 5, false)


## A pot is not FUN yet, and a newcomer has to hear what saves it before he loses one.
func test_the_pot_says_how_to_keep_it_until_a_person_has_kept_one() -> void:
	_cat_for(1.0, true)
	assert_int(run.pot.tier()).is_equal(0)
	assert_str(office.pot_label()).is_equal("pot %d – stop to keep it" % roundi(run.pot.pot))
	# A pause after a few taps banks them, but nobody has learnt anything from +24 yet.
	_cat_for(1.0, false)
	assert_int(run.score).is_greater(0)
	_cat_for(2.0, true)
	assert_int(run.pot.tier()).is_equal(1)
	assert_str(office.pot_label()).contains("stop to keep it")
	# A real streak kept: from now on the number is enough.
	_cat_for(1.0, false)
	_cat_for(1.0, true)
	assert_str(office.pot_label()).is_equal("pot %d" % roundi(run.pot.pot))


func test_the_pot_goes_on_saying_it_after_a_catch() -> void:
	run.tier_up.emit(1)
	run.caught.emit(88, 1)
	run.banked.emit(8, 0, -1.0) # the few taps after the lecture
	assert_str(office.pot_label()).contains("stop to keep it")


func test_the_pot_of_a_bot_is_only_a_number_and_teaches_the_person_who_takes_over() -> void:
	office.bot_cat = true
	_cat_for(2.0, true)
	assert_str(office.pot_label()).is_equal("pot %d" % roundi(run.pot.pot))
	_cat_for(1.0, false) # the bot keeps it
	office.bot_cat = false
	assert_str(office.pot_label()).contains("stop to keep it")


func test_the_longest_pot_strip_ends_before_the_window_and_the_hold_hint() -> void:
	run.pot.pot = 12880.0
	var strip := Office.note_box(Office.CAPTION_AT, Style.text_width(office.pot_label()))
	assert_str(office.pot_label()).contains("stop to keep it")
	assert_float(strip.end.x).is_less(142.0) # the window's frame, as painted in room.png
	assert_bool(strip.intersects(Office.note_box(Office.HOLD_AT, Style.title_width("HOLD = LOOK")))).is_false()


func test_drawing_a_whole_day_does_not_fail() -> void:
	var cat := CatBot.new(1, &"calm")
	var boss := BossBot.new(1, &"average")
	while not run.is_over:
		run.step(0.1, cat.decide(run, 0.1), boss.decide(run, 0.1))
		office.queue_redraw()
		await get_tree().process_frame


func test_the_hints_go_once_each_side_has_acted() -> void:
	assert_bool(office.cat_started).is_false()
	assert_bool(office.boss_turned).is_false()
	run.step(0.02, true, true)
	assert_bool(office.cat_started).is_true()
	for i in 20:
		run.step(0.02, false, true)
	assert_bool(office.boss_turned).is_true()


func test_reaching_x5_throws_confetti() -> void:
	run.tier_up.emit(2)
	assert_int(office.confetti.size()).is_equal(0)
	run.tier_up.emit(3)
	assert_int(office.confetti.size()).is_greater(0)


func test_confetti_falls_and_is_gone_after_its_time() -> void:
	run.tier_up.emit(3)
	office._process(Office.CONFETTI_TIME + 0.1)
	assert_int(office.confetti.size()).is_equal(0)


func test_a_bank_ends_the_party_in_two_frames() -> void:
	run.tier_up.emit(3)
	run.banked.emit(500, 0, -1.0)
	assert_int(office.confetti.size()).is_equal(0)
	assert_int(office.vanish_frame()).is_equal(0)
	office._process(Office.VANISH_FRAME)
	assert_int(office.vanish_frame()).is_equal(1)
	office._process(Office.VANISH_FRAME)
	assert_int(office.vanish_frame()).is_equal(-1)


func test_a_catch_sweeps_the_confetti_away_without_a_poof() -> void:
	run.tier_up.emit(3)
	run.caught.emit(100, 1)
	assert_int(office.confetti.size()).is_equal(0)
	assert_int(office.vanish_frame()).is_equal(-1)


func test_nothing_shakes_without_a_catch() -> void:
	for i in 30:
		office._process(1.0 / 60.0)
		assert_vector(office.shake_offset()).is_equal(Vector2.ZERO)


func test_a_catch_shakes_at_most_two_pixels_then_settles() -> void:
	run.caught.emit(100, 1)
	var moved := false
	for i in 120:
		office._process(1.0 / 60.0)
		var o := office.shake_offset()
		assert_float(absf(o.x)).is_less_equal(Office.SHAKE_MAX)
		assert_float(absf(o.y)).is_less_equal(Office.SHAKE_MAX)
		moved = moved or o != Vector2.ZERO
	assert_bool(moved).is_true()
	assert_vector(office.shake_offset()).is_equal(Vector2.ZERO)


func test_shake_off_in_the_menu_keeps_the_room_still() -> void:
	office.shake_enabled = false
	run.caught.emit(100, 1)
	for i in 10:
		office._process(1.0 / 60.0)
		assert_vector(office.shake_offset()).is_equal(Vector2.ZERO)


func test_the_stamp_and_a_new_tier_pop_in_and_settle() -> void:
	run.caught.emit(100, 1)
	assert_float(office.stamp_scale()).is_not_equal(1.0)
	run.tier_up.emit(2)
	assert_float(office.tier_scale()).is_not_equal(1.0)
	for i in 60:
		office._process(1.0 / 60.0)
	assert_float(office.stamp_scale()).is_equal(1.0)
	assert_float(office.tier_scale()).is_equal(1.0)


func test_a_fired_cat_walks_from_his_desk_to_the_door() -> void:
	assert_bool(office.leaving()).is_false()
	run._finish(&"fired")
	office._process(tuning.catch_freeze)
	assert_bool(office.leaving()).is_true()
	assert_vector(office.exit_at()).is_equal(Office.CAT_AT)
	office._process(Office.EXIT_TIME / 2.0)
	assert_float(office.exit_at().x).is_between(Office.EXIT_TO.x + 1.0, Office.CAT_AT.x - 1.0)
	office._process(Office.EXIT_TIME)
	assert_vector(office.exit_at()).is_equal(Office.EXIT_TO)


func test_a_day_that_ends_otherwise_has_no_walk_out() -> void:
	run._finish(&"clocked_out")
	assert_bool(office.leaving()).is_false()


func test_a_catch_with_an_empty_pot_says_only_caught() -> void:
	office._on_caught(0, 1)
	assert_str(office.float_text).is_equal("CAUGHT!")


func test_a_bot_side_says_how_to_take_it_over_by_key_or_by_touch() -> void:
	assert_str(Office.bot_tag(&"boss", false)).is_equal("BOSS: bot. press Z to play")
	assert_str(Office.bot_tag(&"cat", false)).is_equal("CAT: bot. press M to play")
	assert_str(Office.bot_tag(&"cat", true)).is_equal("CAT: bot. tap this side to play")
	# Two gamepads: the free one belongs to this side. One: its hand does.
	assert_str(Office.bot_tag(&"boss", false, true)).is_equal("BOSS: bot. press Z or its gamepad to play")
	assert_str(Office.bot_tag(&"boss", false, true, true)).is_equal("BOSS: bot. press Z or the D-pad to play")
	assert_str(Office.bot_tag(&"cat", false, true, true)).is_equal("CAT: bot. press M or gamepad A to play")
	# A booth has two buttons and no letters.
	assert_str(Office.bot_tag(&"boss", false, false, false, false)).is_equal("BOSS: bot. press the left button to play")
	assert_str(Office.bot_tag(&"cat", false, false, false, false)).is_equal("CAT: bot. press the right button to play")
	assert_str(Office.bot_tag(&"boss", false, true, true, false)).is_equal("BOSS: bot. press the D-pad to play")
	assert_str(Office.bot_tag(&"cat", false, true, true, false)).is_equal("CAT: bot. press gamepad A to play")
	# With a gamepad each, "the left button" would be one of a dozen in the hand.
	assert_str(Office.bot_tag(&"boss", false, true, false, false)).is_equal("BOSS: bot. take the left gamepad to play")
	assert_str(Office.bot_tag(&"cat", false, true, false, false)).is_equal("CAT: bot. take the right gamepad to play")


## The title's cards and the join screen: one short line, true for whoever stands there.
func test_a_card_names_the_key_the_button_the_gamepad_or_the_place_to_tap() -> void:
	# side, touch, a pad plays it, the pad is shared, letters (a browser) -> what the card says
	var cases := [
		[&"boss", false, false, false, true, "press Z to start"],
		[&"cat", false, false, false, true, "press M to start"],
		# In a browser the keys go on working beside any gamepad.
		[&"boss", false, true, false, true, "Z or pad to start"],
		[&"cat", false, true, false, true, "M or pad to start"],
		[&"boss", false, true, true, true, "Z or D-pad to start"],
		[&"cat", false, true, true, true, "M or pad A to start"],
		[&"cat", false, false, true, true, "press M to start"], # the one pad is out
		[&"boss", true, false, false, true, "tap here to start"],
		[&"cat", true, false, false, true, "tap here to start"],
		# A booth has two buttons and no letters, or gamepads.
		[&"boss", false, false, false, false, "left button to start"],
		[&"cat", false, false, false, false, "right button to start"],
		[&"boss", false, true, false, false, "left pad to start"],
		[&"cat", false, true, false, false, "right pad to start"],
		[&"boss", false, true, true, false, "D-pad to start"],
		[&"cat", false, true, true, false, "gamepad A to start"],
	]
	for c: Array in cases:
		assert_str(Office.start_tag(c[0], "start", c[1], c[2], c[3], c[4])).is_equal(c[5])
		var join := Office.start_tag(c[0], "join", c[1], c[2], c[3], c[4])
		assert_str(join).is_equal(str(c[5]).replace("start", "join"))
		for line: String in [c[5], join]:
			# The card's paper has a 3 px edge on both sides.
			assert_float(Style.text_width(line)).override_failure_message(line).is_less_equal(Main.CARD.x - 6.0)


func test_holding_with_no_cups_left_says_out_of_coffee() -> void:
	run.boss.cups_left = 0
	for i in 30:
		run.step(1.0 / 60.0, false, true)
	run.step(1.0 / 60.0, false, false)
	assert_str(office.boss_line).is_equal(Office.OUT_OF_COFFEE)
	assert_int(run.boss.looks).is_equal(0)


func test_a_speech_bubble_sits_over_the_boss_and_points_at_him() -> void:
	var tip := Office.BOSS_AT + Office.HEAD + Office.MOUTH
	for line in Gags.NOTHING_SEEN + Gags.CAUGHT_LINES + [Office.OUT_OF_COFFEE, "?", "…"]:
		var box := Office.bubble_box(tip, Style.text_width(line))
		assert_bool(Rect2(0, Hud.HEIGHT, 320, 180 - Hud.HEIGHT).encloses(box)).override_failure_message(line).is_true()
		assert_float(box.end.y).is_less_equal(tip.y - Office.TAIL + 0.01)
		assert_bool(box.position.x <= tip.x and tip.x <= box.end.x).override_failure_message(line).is_true()
		assert_bool(box.intersects(Office.BOARD)).override_failure_message(line).is_false()
		assert_float(box.size.x).is_greater_equal(Style.text_width(line) + 2.0 * Office.BUBBLE_PAD - 1.0)


func test_a_bubble_near_the_edge_stays_on_screen() -> void:
	var box := Office.bubble_box(Vector2(316, 30), 120.0)
	assert_float(box.end.x).is_less_equal(318.0)
	assert_float(box.position.y).is_greater_equal(Hud.HEIGHT + 2.0)


## Every reversal of the picture under a pixel is half a flash; WCAG 2.3.1 allows three flashes a second.
func test_a_catch_jolts_the_room_once_and_never_trembles() -> void:
	run.caught.emit(100, 1)
	var turns := 0
	var way := 0.0
	var was := 0.0
	for i in 60:
		office._process(1.0 / 60.0)
		var y := office.shake_offset().length()
		if y != was and signf(y - was) != way:
			way = signf(y - was)
			turns += 1
		was = y
	assert_int(turns).is_less_equal(2)


func test_the_stamp_comes_down_and_does_not_bounce() -> void:
	run.caught.emit(100, 1)
	var was := office.stamp_scale()
	assert_float(was).is_greater(1.0)
	for i in 60:
		office._process(1.0 / 60.0)
		assert_float(office.stamp_scale()).is_less_equal(was)
		was = office.stamp_scale()
	assert_float(was).is_equal(1.0)


func test_the_edge_a_jolt_uncovers_has_the_colour_of_the_top_strip() -> void:
	var behind: Color = ProjectSettings.get_setting("rendering/environment/defaults/default_clear_color")
	assert_str(behind.to_html(false)).is_equal(Style.INK.to_html(false))


func test_a_newcomer_under_a_look_reads_stop_even_after_the_tutorial() -> void:
	office.tutorial_done = true
	assert_bool(office.shows_stop()).is_false()
	while run.boss.phase != BossMove.Phase.LOOK:
		run.step(1.0 / 60.0, false, true)
	assert_bool(office.shows_stop()).is_false()
	run.spare_newcomer()
	assert_bool(office.shows_stop()).is_true()


func test_the_whiteboard_word_is_in_the_middle_of_the_board() -> void:
	var line := Office.board_line()
	assert_float(line.get_center().x).is_equal(Office.BOARD.get_center().x)


## "+112" rises for as long as it shows; it must not climb onto the caption above it.
func test_the_floating_number_never_covers_the_caption() -> void:
	var caption := Office.note_box(Office.CAPTION_AT, 100.0)
	run.banked.emit(112, 0, -1.0)
	while office._float_left > 0.0:
		assert_bool(Office.note_box(office.float_at(), 30.0).intersects(caption)).is_false()
		office._process(0.1)
	run.freeze_left = tuning.catch_freeze
	run.caught.emit(40, 1)
	assert_bool(Office.note_box(office.float_at(), 100.0).intersects(Office.BOARD)).is_false()
	while office._float_left > 0.0:
		assert_bool(Office.note_box(office.float_at(), 60.0).intersects(caption)).is_false()
		run.freeze_left = maxf(run.freeze_left - 0.1, 0.0)
		office._process(0.1)


## The demo is where a passer-by first meets the boss's button.
func test_the_hold_hint_is_clear_of_the_demo_strip_and_the_bubbles() -> void:
	var hint := Office.note_box(Office.HOLD_AT, Style.title_width("HOLD = LOOK"))
	assert_bool(hint.intersects(preload("res://scripts/app/main.gd").DEMO_STRIP)).is_false()
	assert_bool(hint.intersects(Office.bubble_box(Office.BOSS_AT + Office.HEAD + Office.MOUTH, Style.text_width("?")))).is_false()


func test_the_boss_does_not_stare_at_the_chair_of_a_cat_who_has_left() -> void:
	run.boss.phase = BossMove.Phase.LOOK
	assert_bool(office.shows_sight()).is_true()
	run._finish(&"fired")
	office._process(tuning.catch_freeze)
	assert_bool(office.shows_sight()).is_false()


## The third catch gets its stamp and its freeze like the first two; then he walks.
func test_the_third_catch_holds_the_stamp_before_the_cat_walks() -> void:
	run.strikes = tuning.strikes_to_fire - 1
	run.pot.tap()
	run._catch()
	assert_bool(run.is_over).is_true()
	assert_bool(office.leaving()).is_false()
	assert_bool(office.shows_stamp()).is_true()
	assert_str(office.stamp_text).is_equal("FIRED")
	assert_str(office.cat_pose()).is_equal("cat_caught")
	assert_str(office.boss_pose()).is_equal("boss_angry")
	office._process(tuning.catch_freeze)
	assert_bool(office.leaving()).is_true()
	assert_bool(office.shows_stamp()).is_false()


func test_out_of_coffee_says_what_still_works() -> void:
	assert_str(Office.OUT_OF_COFFEE).contains("TAP = bluff")


func test_the_top_strip_names_the_quota_without_touching_the_bar_or_the_clock() -> void:
	assert_str(Hud.fun_text(745, 1650)).is_equal("FUN 745/1650 ")
	var width := Style.mono().get_string_size(Hud.fun_text(9999, 2480), HORIZONTAL_ALIGNMENT_LEFT, -1, Style.MONO_SIZE).x
	assert_float(320.0 - width).is_greater(Hud.BAR.end.x + 8.0)
	var clock := Style.mono().get_string_size("18:00", HORIZONTAL_ALIGNMENT_LEFT, -1, Style.MONO_SIZE).x
	assert_float(Hud.BAR.position.x).is_greater(160.0 + clock / 2.0 + 2.0)


## "Out of coffee. TAP = bluff" must not hide the "?" of the very bluff it asks for.
func test_a_bluff_right_after_out_of_coffee_shows_its_question_mark() -> void:
	run.boss.cups_left = 0
	for i in 30:
		run.step(1.0 / 60.0, false, true)
	run.step(1.0 / 60.0, false, false)
	assert_str(office.boss_says()).is_equal(Office.OUT_OF_COFFEE)
	run.step(1.0 / 60.0, false, true)
	assert_int(run.boss.phase).is_equal(BossMove.Phase.HINT)
	assert_str(office.boss_says()).is_equal("?")
	run.step(1.0 / 60.0, false, false)
	assert_str(office.boss_says()).is_equal("…")


func test_the_first_hint_leaves_the_wall_clock_free() -> void:
	var box := Office.note_box(Office.TAP_AT, Style.title_width("TAP!"))
	assert_float(box.position.y).is_greater_equal(Office.CLOCK_AT.y + 15.0)


func test_the_operator_menu_names_every_key_it_needs() -> void:
	for key in ["arrows", "enter", "esc"]:
		assert_str(OperatorMenuView.HELP).contains(key)
	assert_float(Style.text_width(OperatorMenuView.HELP)).is_less(212.0)


## The warning sits under the title and above the first row, with all rows (desktop) or
## two fewer (browser).
func test_the_unsaved_warning_fits_and_covers_nothing() -> void:
	var font := Style.small()
	for unsaved in [[true, false], [false, true], [true, true]]:
		assert_float(Style.text_width(OperatorMenuView.unsaved_text(unsaved[0], unsaved[1]))).is_between(1.0, 212.0)
	assert_str(OperatorMenuView.unsaved_text(false, false)).is_empty()
	var y := OperatorMenuView.UNSAVED_Y
	assert_float(y - font.get_ascent(Style.TEXT_SIZE) * 0.8).is_greater_equal(OperatorMenuView.TITLE_Y)
	for rows in [OperatorMenu.Item.size(), OperatorMenu.Item.size() - 2]:
		var first_row_highlight := OperatorMenuView.rows_top(rows) - 9.0
		assert_float(y + font.get_descent(Style.TEXT_SIZE)).is_less_equal(first_row_highlight)


## A boss wins two ways; the card names both.
func test_the_boss_card_names_both_ways_to_win_and_fits() -> void:
	for held in [false, true]:
		var card: Array = Main.side_cards(2480, held)[&"boss"]
		assert_str(card[-1]).is_equal("3 catches / low FUN")
		for line: String in card:
			assert_float(Style.text_width(line)).override_failure_message(line).is_less(94.0)


func test_a_turn_called_off_gets_no_remark_about_what_he_saw() -> void:
	for i in 24:
		run.step(1.0 / 60.0, false, true)
	run.step(1.0 / 60.0, false, false)
	assert_int(run.boss.phase).is_equal(BossMove.Phase.RETURN)
	assert_int(run.boss.looks).is_equal(0)
	assert_str(office.boss_says()).is_equal("")


## With "press = hold" one tap is a long press, so it takes two for a bluff.
func test_out_of_coffee_with_press_is_hold_asks_for_two_taps() -> void:
	office.press_is_hold = true
	run.boss.cups_left = 0
	for i in 30:
		run.step(1.0 / 60.0, false, true)
	assert_str(office.boss_says()).is_equal("Out of coffee. TAP TAP = bluff")
	var tip := Office.BOSS_AT + Office.HEAD + Office.MOUTH
	var box := Office.bubble_box(tip, Style.text_width(office.boss_says()))
	assert_bool(Rect2(0, Hud.HEIGHT, 320, 180 - Hud.HEIGHT).encloses(box)).is_true()
	assert_bool(box.intersects(Office.BOARD)).is_false()


## The longest caption is a mug's; the hint next to it must leave every word readable.
func test_the_hold_hint_covers_no_work_caption_and_no_clock() -> void:
	for words in ["HOLD = LOOK", "TAP = LOOK"]:
		var hint := Office.note_box(Office.HOLD_AT, Style.title_width(words))
		for caption: String in Gags.WORK_POSES:
			assert_bool(hint.intersects(Office.note_box(Office.CAPTION_AT, Style.text_width(caption)))).is_false()
		assert_float(hint.end.x).is_less_equal(Office.CLOCK_AT.x - 14.0)


## "types furiously" is a lie while he is told off, fired or on his way out.
func test_the_work_caption_shows_only_while_he_pretends_to_work() -> void:
	assert_bool(office.shows_work()).is_true()
	run.pot.tap()
	assert_bool(office.shows_work()).is_false()
	run._catch()
	assert_bool(office.shows_work()).is_false()
	run.freeze_left = 0.0
	assert_int(run.boss.phase).is_equal(BossMove.Phase.LECTURE)
	assert_bool(office.shows_work()).is_false()
	run._finish(&"fired")
	assert_bool(office.shows_work()).is_false()
	office._process(tuning.catch_freeze + 0.1)
	assert_bool(office.leaving()).is_true()
	assert_bool(office.shows_work()).is_false()


func _boss_button(down: bool, frames := 1) -> void:
	for i in frames:
		run.step(1.0 / 60.0, false, down)


## The line is for somebody who held with no cups. A tap that only met the bluff's
## cooldown did what the line asks for, so it must not be told to do it.
func test_a_tap_inside_the_bluffs_cooldown_with_no_cups_says_nothing() -> void:
	for toggle: bool in [false, true]:
		run = Run.new(tuning)
		office = auto_free(Office.new())
		add_child(office)
		office.setup(run)
		office.press_is_hold = toggle
		run.boss.cups_left = 0
		_boss_button(true, 3)
		_boss_button(false, 60) # the bluff, and back to AWAY
		assert_int(run.boss.fakes).is_equal(1)
		_boss_button(true, 3)
		_boss_button(false)
		assert_int(run.boss.phase).is_equal(BossMove.Phase.AWAY)
		assert_int(run.boss.fakes).is_equal(1)
		assert_str(office.boss_says()).override_failure_message("toggle %s: %s" % [toggle, office.boss_says()]).is_equal("")


## A slow browser gives the run at most max_step a frame, so the lecture takes longer by the
## clock on the wall. The words about it have to last as long: the line, the stamp and
## "CAUGHT!" were gone with the cat's button still off.
func test_on_slow_frames_the_words_of_a_catch_last_as_long_as_the_lecture() -> void:
	const SLOW := 0.133 # 7.5 frames a second
	_boss_button(true, 75) # hint, turn and into the look
	assert_bool(run.boss.sees()).is_true()
	run.step(1.0 / 60.0, true, true)
	assert_int(run.boss.phase).is_equal(BossMove.Phase.LECTURE)
	var frames := 0
	while run.boss.phase == BossMove.Phase.LECTURE and frames < 200:
		assert_str(office.boss_says()).is_equal(office.boss_line)
		assert_bool(office.shows_stamp()).is_true()
		assert_float(office.get("_float_left")).is_greater(0.0)
		run.step(SLOW, false, false)
		office._process(SLOW)
		frames += 1
		if run.boss.phase != BossMove.Phase.LECTURE:
			break
	assert_int(frames).is_greater(50)


## The ear that drops at a takeover was not held out: nothing to say about an empty cup.
func test_an_ear_dropped_by_a_takeover_says_nothing_about_coffee() -> void:
	run.boss.cups_left = 0
	run.step(1.0 / 60.0, false, true)
	assert_int(run.boss.phase).is_equal(BossMove.Phase.HINT)
	run.take_over_boss()
	assert_str(office.boss_says()).is_empty()


## The bot's streak was banked: a few taps of the person who took over have not learnt it.
func test_a_streak_the_bot_banked_does_not_count_for_the_next_one() -> void:
	office.bot_cat = true
	_cat_for(2.0, true)
	_cat_for(1.0, false)
	office.bot_cat = false
	_cat_for(0.5, true)
	_cat_for(1.0, false) # the person banks a few taps
	_cat_for(0.5, true)
	assert_str(office.pot_label()).contains("stop to keep it")
