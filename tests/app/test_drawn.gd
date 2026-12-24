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
	func _draw_side(at: Vector2, side: String, lines: Array, joined: bool, press: String) -> void:
		cards[side] = [at, lines]
		written[side] = []
		_side = side
		super(at, side, lines, joined, press)
		_side = ""
	## side -> [words, where, colour, width] as really asked of the two card writers; "" for
	## what stands on no card.
	var written := {}
	var _side := ""
	func _draw_title() -> void:
		written[""] = []
		super()
	func _draw_demo() -> void:
		written[""] = []
		super()
	func _card_title(pos: Vector2, s: String, color: Color, width: float) -> void:
		written[_side].append([s, pos, color, width])
		super(pos, s, color, width)
	func _card_text(pos: Vector2, s: String, color: Color, width: float) -> void:
		written[_side].append([s, pos, color, width])
		super(pos, s, color, width)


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


## A first tap that is a catch: the lecture follows, and the cat's button does nothing in it.
func test_no_tap_hint_over_a_cat_being_told_off() -> void:
	var office := _spy()
	var run := office.run
	for i in 120:
		run.step(DT, false, true)
		if run.boss.sees():
			break
	assert_bool(run.boss.sees()).is_true()
	run.step(DT, true, true)
	assert_int(run.boss.phase).is_equal(P.LECTURE)
	await _drawn(office)
	assert_bool(office.notes.has("TAP!")).is_false()
	# The lecture over and he has turned back: nothing counted yet, so the hint returns.
	for i in 400:
		if run.boss.phase != P.LECTURE and not run.boss.sees() and run.boss.tell_left() < 0.0:
			break
		run.step(DT, false, false)
	await _drawn(office)
	assert_bool(office.notes.has("TAP!")).is_true()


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


func _title() -> MainSpy:
	var main := MainSpy.new()
	main.session_path = FILES[0]
	main.cats_path = FILES[1]
	main.bosses_path = FILES[2]
	main.booth_path = FILES[3]
	auto_free(main)
	add_child(main)
	return main


func test_the_title_draws_its_cards_with_todays_quota_side_by_side() -> void:
	var main := _title()
	main.tick(DT, false, false)
	await get_tree().process_frame
	await get_tree().process_frame
	assert_array(main.cards["CAT >"][1]).is_equal(Main.side_cards(main.tuning_now().quota)[&"cat"])
	assert_array(main.cards["< BOSS"][1]).is_equal(Main.side_cards(main.tuning_now().quota)[&"boss"])
	assert_float(main.cards["CAT >"][0].y).is_equal(main.cards["< BOSS"][0].y)


## Each card's words in reading order, one under another and inside the card.
func _assert_card(main: MainSpy, side: String, words: Array, colors: Array) -> void:
	var at: Vector2 = main.cards[side][0]
	var rows: Array = main.written[side]
	assert_array(rows.map(func(r: Array) -> String: return r[0])).is_equal(words)
	assert_array(rows.map(func(r: Array) -> Color: return r[2])).is_equal(colors)
	var above := at.y
	for r in rows:
		var pos: Vector2 = r[1]
		assert_float(pos.x).is_equal(at.x) # centred over the card's own width
		assert_float(r[3]).is_equal(Main.CARD.x)
		assert_float(pos.y).is_greater_equal(above + 10.0)
		assert_float(pos.y).is_less_equal(at.y + Main.CARD.y - 4.0)
		above = pos.y


func test_each_card_writes_its_own_rules_in_order_inside_the_card() -> void:
	var main := _title()
	main.set_process(false)
	main.tick(DT, false, false)
	await _drawn_main(main)
	var goal := "%d FUN by 18:00" % main.tuning_now().quota
	# What to press stands there all the time: half a second on, half a second off was how a
	# newcomer missed it.
	main.web = true
	main.touch = false
	for at: float in [0.1, 0.6]:
		main.flow.screen_time = at
		await _drawn_main(main)
		_assert_card(main, "< BOSS", ["< BOSS", "HOLD = look", "TAP = bluff", "3 catches / low FUN", "press Z to start"],
			[Style.INK, Style.INK, Style.INK, Style.CALM, Style.DANGER])
		_assert_card(main, "CAT >", ["CAT >", "TAP = party", "stop if he looks", goal, "press M to start"],
			[Style.INK, Style.INK, Style.INK, Style.CALM, Style.DANGER])
	assert_float(main.cards["< BOSS"][0].x + Main.CARD.x).is_less(main.cards["CAT >"][0].x)


## On a phone the card itself is inside its player's half of the screen, so "here" is true.
func test_on_a_touch_screen_each_card_is_the_place_to_tap() -> void:
	var main := _title()
	main.set_process(false)
	main.touch = true
	main.tick(DT, false, false)
	await _drawn_main(main)
	for side: String in ["< BOSS", "CAT >"]:
		assert_str(main.written[side].back()[0]).is_equal("tap here to start")
	assert_float(main.cards["< BOSS"][0].x + Main.CARD.x).is_less_equal(160.0)
	assert_float(main.cards["CAT >"][0].x).is_greater_equal(160.0)
	main.tick(DT, false, true) # the boss joins
	await _drawn_main(main)
	assert_str(main.written["CAT >"].back()[0]).is_equal("tap here to join")
	assert_array(_off_card(main)).contains_exactly(["second player? tap now  3"])


func test_the_demo_says_all_the_time_how_to_play() -> void:
	var main := _title()
	main.set_process(false)
	while main.flow.screen_time < main.tuning_now().attract_title_time + 0.1:
		main.tick(DT, false, false)
	var colours := []
	for i in 4:
		main.touch = i >= 2
		assert_int(main.flow.attract_phase()).is_equal(BoothFlow.AttractPhase.DEMO)
		await _drawn_main(main)
		assert_array(_off_card(main)).contains_exactly(["DEMO – tap to play" if main.touch else "DEMO – press to play"])
		colours.append(main.written[""][0][2])
		for j in 30:
			main.tick(DT, false, false)
	# What catches the eye is the colour; both of them read well on paper.
	assert_array(colours).contains_exactly([Style.DANGER, Style.INK, Style.DANGER, Style.INK])
	# The caption at the bottom tells the demo's story; the pot's strip next to this one is short.
	assert_str(main._office.pot_label()).is_equal("pot %d" % roundi(main.run.pot.pot))


## A gamepad that is in is named on the cards, the shared one by the hand that plays.
func test_the_cards_name_the_gamepad_that_is_in() -> void:
	var main := _title()
	main.set_process(false)
	main.web = true
	main.touch = false
	Controls.forget_pads()
	Controls.ensure([0])
	await _drawn_main(main)
	var tags := [main.written["< BOSS"].back()[0], main.written["CAT >"].back()[0]]
	Controls.forget_pads()
	Controls.ensure([])
	assert_array(tags).contains_exactly(["Z or D-pad to start", "M or pad A to start"])


## The words on the screen that stand on neither card.
func _off_card(main: MainSpy) -> Array:
	return main.written[""].map(func(r: Array) -> String: return r[0])


func test_while_joining_each_card_says_ready_or_what_to_press() -> void:
	var main := _title()
	main.set_process(false)
	main.web = true
	main.touch = false
	main.tick(DT, false, false)
	main.tick(DT, false, true) # the boss joins
	assert_int(main.screen).is_equal(BoothFlow.Screen.JOIN)
	var goal := "%d FUN by 18:00" % main.tuning_now().quota
	for at: float in [0.1, 0.6]:
		main.flow.screen_time = at
		await _drawn_main(main)
		_assert_card(main, "< BOSS", ["< BOSS", "HOLD = look", "TAP = bluff", "3 catches / low FUN", "READY"],
			[Style.ACCENT_TEXT, Style.INK, Style.INK, Style.CALM, Style.ACCENT_TEXT])
		_assert_card(main, "CAT >", ["CAT >", "TAP = party", "stop if he looks", goal, "press M to join"],
			[Style.INK, Style.INK, Style.INK, Style.CALM, Style.DANGER])
		assert_array(_off_card(main)).contains_exactly(["second player? press now  3"])


func _drawn_main(main: Main) -> void:
	main._overlay.queue_redraw()
	await get_tree().process_frame
	await get_tree().process_frame


func test_the_hud_is_given_the_days_own_quota() -> void:
	var office := _spy()
	office.run.tuning.quota = 1234
	office.run.score = 56
	await _drawn(office)
	assert_str(office.hud_fun).is_equal("FUN 56/1234 ")


func test_an_empty_board_is_drawn_with_its_way_in() -> void:
	var cats := ScoreTable.new()
	var bosses := ScoreTable.new()
	var canvas: Node2D = auto_free(Node2D.new())
	var notes := []
	canvas.draw.connect(func() -> void: notes.append(DayBoard.paint(canvas, cats, bosses, 0)))
	add_child(canvas)
	await get_tree().process_frame
	await get_tree().process_frame
	assert_str(str(notes.back())).is_equal("reach the quota to sign here")
	cats.submit("MIA", 2410, 1)
	canvas.queue_redraw()
	await get_tree().process_frame
	await get_tree().process_frame
	assert_str(str(notes.back())).is_equal("")


func test_in_a_browser_the_bot_strips_name_the_keys() -> void:
	var office := _spy()
	office.web = true
	office.touch = false
	office.bot_boss = true
	office.bot_cat = true
	await _drawn(office)
	var strips := office.notes.keys().filter(func(s: String) -> bool: return s.contains("bot."))
	assert_int(strips.size()).is_equal(2)
	for s: String in strips:
		assert_str(s).contains("press Z" if s.begins_with("BOSS") else "press M")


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
