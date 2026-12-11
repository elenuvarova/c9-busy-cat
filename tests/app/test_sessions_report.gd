extends GdUnitTestSuite
## Summarises user://sessions.csv for the playtest check: median run length and score, how runs ended, who won in each mode.


func test_summary_of_three_runs() -> void:
	var csv := "\n".join([
		SessionLog.HEADER,
		"1,60.0,900,under_quota,1,4,3,duel,boss,5,200",
		"2,40.2,120,fired,3,1,1,cat_vs_bot,boss,4,90",
		"3,60.0,1800,clocked_out,0,6,3,duel,cat,6,260",
		"4,60.0,1500,clocked_out,0,6,3",
	])
	var r := SessionsReport.summarise(csv)
	assert_int(r.runs).is_equal(4)
	assert_float(r.median_length).is_equal_approx(60.0, 0.001)
	assert_float(r.median_score).is_equal_approx(1200.0, 0.001)
	assert_dict(r.causes).is_equal({"under_quota": 1, "clocked_out": 2, "fired": 1})
	assert_dict(r.wins).is_equal({"duel": {"boss": 1, "cat": 1}, "cat_vs_bot": {"boss": 1}})


func test_garbage_and_empty_input_give_zero_runs() -> void:
	assert_int(SessionsReport.summarise("").runs).is_equal(0)
	assert_int(SessionsReport.summarise("not,a\ncsv").runs).is_equal(0)
