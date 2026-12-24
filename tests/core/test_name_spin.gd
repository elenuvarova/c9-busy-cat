extends GdUnitTestSuite
## Three letters with one button: hold and the letter spins, let go and after
## name_lock seconds untouched it is set and the next one starts.

const DT := 1.0 / 100.0

var tuning: Tuning
var spin: NameSpin


func before_test() -> void:
	tuning = Tuning.new()
	spin = NameSpin.new(tuning)
	spin.tick(DT, false) # the button starts up


func _for(seconds: float, held: bool) -> bool:
	var done := false
	var t := 0.0
	while t < seconds - 0.00001:
		done = spin.tick(DT, held) or done
		t += DT
	return done


func _letter() -> String:
	return spin.name()[spin.slot]


func test_holding_spins_one_letter_every_step() -> void:
	_for(0.42, true)
	assert_str(_letter()).is_equal("D")


func test_letting_go_sets_the_letter_after_the_lock_time() -> void:
	_for(0.42, true)
	_for(tuning.name_lock - 0.05, false)
	assert_int(spin.slot).is_equal(0)
	_for(0.1, false)
	assert_int(spin.slot).is_equal(1)
	assert_str(spin.name().substr(0, 1)).is_equal("D")


func test_z_wraps_to_a() -> void:
	_for(tuning.name_step * 25 + 0.001, true)
	assert_str(_letter()).is_equal("Z")
	_for(tuning.name_step, true)
	assert_str(_letter()).is_equal("A")


func test_a_press_before_the_lock_restarts_the_countdown() -> void:
	_for(0.15, true)
	_for(1.0, false)
	_for(0.05, true)
	_for(1.0, false)
	assert_int(spin.slot).is_equal(0)
	assert_float(spin.lock_progress()).is_between(0.8, 0.85)


func test_no_press_no_lock() -> void:
	_for(5.0, false)
	assert_int(spin.slot).is_equal(0)
	assert_float(spin.lock_progress()).is_equal(0.0)


func test_a_button_held_from_the_last_screen_spins_nothing_until_let_go() -> void:
	spin = NameSpin.new(tuning)
	_for(1.0, true)
	assert_str(_letter()).is_equal("A")
	_for(0.1, false)
	_for(0.14, true)
	assert_str(_letter()).is_equal("B")


func test_three_letters_finish_the_name() -> void:
	var done := false
	for letters in [0.14, 0.28, 0.0]:
		_for(maxf(letters, DT), true)
		done = _for(tuning.name_lock + 0.05, false)
	assert_bool(done).is_true()
	assert_str(spin.name()).is_equal("BCA")


func test_the_same_name_by_presses_with_hold_toggle() -> void:
	var toggle := HoldToggle.new()
	toggle.enabled = true
	var press := func(held_for: float) -> void:
		spin.tick(DT, toggle.filter(true))
		_for_filtered(toggle, held_for - DT)
		spin.tick(DT, toggle.filter(true))
		toggle.filter(false)
	press.call(0.42)
	_for_filtered(toggle, tuning.name_lock + 0.05)
	assert_int(spin.slot).is_equal(1)
	assert_str(spin.name().substr(0, 1)).is_equal("D")


func _for_filtered(toggle: HoldToggle, seconds: float) -> void:
	var t := 0.0
	while t < seconds - 0.00001:
		spin.tick(DT, toggle.filter(false))
		t += DT


## The person can only stop at a letter they have seen: a hitch, or a browser that draws three
## frames a second, never jumps over one.
func test_a_long_frame_turns_one_letter_only() -> void:
	spin.tick(1.0, true)
	assert_str(_letter()).is_equal("B")
	spin.tick(DT, true)
	assert_str(_letter()).is_equal("B")


func test_every_letter_is_shown_at_three_frames_a_second() -> void:
	var seen := ""
	for i in 25:
		spin.tick(1.0 / 3.0, true)
		seen += _letter()
	assert_str(seen).is_equal("BCDEFGHIJKLMNOPQRSTUVWXYZ")
