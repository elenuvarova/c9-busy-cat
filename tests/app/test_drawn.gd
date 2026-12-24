extends GdUnitTestSuite
## What the game really draws and hears, not only what its helpers answer: each test here
## fails for a fault that the rest of the suite let through on 24 Dec 2026.

const DT := 1.0 / 60.0
const P = BossMove.Phase
const FILES := ["user://qa_s.csv", "user://qa_c.json", "user://qa_b.json", "user://qa_o.cfg"]


## Records what Office's _draw really asks for.
class OfficeSpy extends Office:
	var notes := {}
	var stamped := false
	var asked := {}
	func _draw() -> void:
		notes = {}
		stamped = false
		asked = {}
		super()
	func _note(at: Vector2, s: String, color: Color, big := false) -> void:
		notes[s] = at
		super(at, s, color, big)
	func stamp_scale() -> float:
		stamped = true
		return super()
	func cat_pose() -> StringName:
		asked["cat"] = true
		return super()
	func boss_pose() -> StringName:
		asked["boss"] = asked.get("boss", 0) + 1
		return super()
	func shows_sight() -> bool:
		asked["sight"] = true
		return super()


class MainSpy extends Main:
	var cards := {}
	func _draw_side(at: Vector2, side: String, lines: Array, joined: bool, blink: bool) -> void:
		cards[side] = [at, lines]
		super(at, side, lines, joined, blink)


func _spy() -> OfficeSpy:
	var run := Run.new(Tuning.new())
	var office: OfficeSpy = auto_free(OfficeSpy.new())
	add_child(office)
	office.setup(run)
	return office


func _drawn(office: Office) -> void:
	office.queue_redraw()
	await get_tree().process_frame
	await get_tree().process_frame


func test_the_third_catch_is_drawn_with_its_stamp_and_no_bot_strips() -> void:
	var office := _spy()
	office.bot_cat = true
	office.bot_boss = true
	office.run.strikes = office.run.tuning.strikes_to_fire
	office.stamp_text = "FIRED"
	office.run._finish(&"fired")
	await _drawn(office)
	assert_bool(office.stamped).is_true()
	assert_bool(office.asked.has("cat") and office.asked.has("boss") and office.asked.has("sight")).is_true()
	assert_int(office.asked.get("boss", 0)).is_equal(2) # _draw_boss and shows_sight
	assert_array(office.notes.keys().filter(func(s: String) -> bool: return s.contains("bot."))).is_empty()


func test_labels_are_written_where_their_constants_say() -> void:
	var office := _spy()
	office.bot_cat = true
	office.touch = false
	await _drawn(office)
	assert_bool(office.notes.has("HOLD = LOOK")).is_true()
	assert_vector(office.notes.get("HOLD = LOOK", Vector2.ZERO)).is_equal(Office.HOLD_AT)
	assert_vector(office.notes.get(office.work_pose, Vector2.ZERO)).is_equal(Office.CAPTION_AT)
	var tag := Office.bot_tag(&"cat", false, Controls.has_pad(&"cat"), Controls.shared_pad(), OS.has_feature("web"))
	assert_bool(office.notes.has(tag)).is_true()
	office.bot_cat = false
	office.bot_boss = true
	await _drawn(office)
	assert_bool(office.notes.has(Office.bot_tag(&"boss", false, Controls.has_pad(&"boss"), Controls.shared_pad(), OS.has_feature("web")))).is_true()


func test_the_float_stands_still_while_the_stamp_comes_down() -> void:
	var office := _spy()
	office.float_text = "CAUGHT!"
	office._float_left = 0.5
	office.run._finish(&"fired")
	office.run.freeze_left = 0.0
	assert_vector(office.float_at()).is_equal(Vector2(4, 61))


func test_out_of_coffee_stays_for_a_whole_line() -> void:
	var office := _spy()
	office.run.boss.cups_left = 0
	for i in 40:
		office.run.boss.step(DT, true)
	assert_str(office.boss_line).is_equal(Office.OUT_OF_COFFEE)
	assert_float(office._line_left).is_greater(Office.LINE_TIME - 0.5)


func test_a_press_while_he_turns_back_waits_too() -> void:
	var boss := Boss.new(Tuning.new())
	for i in 90:
		boss.step(DT, true)
	for i in 200:
		if boss.phase == P.RETURN:
			break
		boss.step(DT, false)
	assert_int(boss.phase).is_equal(P.RETURN)
	for i in 240:
		boss.step(DT, true)
		if boss.phase == P.TURN:
			break
	assert_int(boss.phase).is_equal(P.TURN)


func test_every_letter_a_hint_or_the_readme_names_counts_by_its_print() -> void:
	assert_array(Controls.LETTERS).contains([KEY_Z, KEY_A, KEY_M, KEY_L])


func test_the_title_draws_its_cards_with_todays_quota_side_by_side() -> void:
	var main := MainSpy.new()
	main.session_path = FILES[0]
	main.cats_path = FILES[1]
	main.bosses_path = FILES[2]
	main.booth_path = FILES[3]
	auto_free(main)
	add_child(main)
	main.tick(DT, false, false)
	await get_tree().process_frame
	await get_tree().process_frame
	assert_array(main.cards["CAT >"][1]).is_equal(Main.side_cards(main.tuning_now().quota)[&"cat"])
	assert_array(main.cards["< BOSS"][1]).is_equal(Main.side_cards(main.tuning_now().quota)[&"boss"])
	assert_float(main.cards["CAT >"][0].y).is_equal(main.cards["< BOSS"][0].y)


func test_the_demo_strip_leaves_the_hud_in_view() -> void:
	assert_float(Main.DEMO_STRIP.position.y).is_greater_equal(float(Hud.HEIGHT))


## A gamepad that was seen and is gone leaves its side to the key or button: the strip
## must not send a player to a pad that is not plugged in.
func test_a_bot_strip_names_a_gamepad_only_while_that_side_has_one() -> void:
	var take_left := "BOSS: bot. take the left gamepad to play"
	var take_right := "CAT: bot. take the right gamepad to play"
	var left := "BOSS: bot. press the left button to play"
	var right := "CAT: bot. press the right button to play"
	var shared_boss := "BOSS: bot. press the D-pad to play"
	var shared_cat := "CAT: bot. press gamepad A to play"
	# Each story: the pads connected, one step after another, and what the last step reads.
	var stories := {
		"no pads": [[[]], left, right],
		"one shared pad": [[[0]], shared_boss, shared_cat],
		"the shared pad gone": [[[0], []], left, right],
		"two pads": [[[0, 1]], take_left, take_right],
		"two seen, the boss's gone": [[[0, 1], [1]], left, take_right],
		"two seen, the cat's gone": [[[0, 1], [0]], take_left, right],
		"two seen, both gone": [[[0, 1], []], left, right],
		"the boss's back": [[[0, 1], [1], [0, 1]], take_left, take_right],
		"the cat's back": [[[0, 1], [0], [0, 1]], take_left, take_right],
	}
	var office := _spy()
	office.touch = false
	office.bot_boss = true
	office.bot_cat = true
	for story: String in stories:
		Controls.forget_pads()
		for pads: Array in stories[story][0]:
			Controls.ensure(pads)
		await _drawn(office)
		var tags := office.notes.keys().filter(func(s: String) -> bool: return s.contains("bot."))
		assert_array(tags).override_failure_message("%s: %s" % [story, tags]).contains_exactly_in_any_order([stories[story][1], stories[story][2]])
		for tag: String in tags:
			assert_float(Style.text_width(tag)).override_failure_message(tag).is_less_equal(312.0)
	Controls.forget_pads()
	Controls.ensure([])
