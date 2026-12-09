extends GdUnitTestSuite
## Summarises user://sessions.csv for the playtest check: median run length and score, how runs ended.


func test_summary_of_three_runs() -> void:
	var csv := "\n".join([
		SessionLog.HEADER,
		"1,81.0,900,clocked_out,1,4,3",
		"2,40.2,120,fired,3,1,1",
		"3,81.0,1500,clocked_out,0,6,3",
	])
	var r := SessionsReport.summarise(csv)
	assert_int(r.runs).is_equal(3)
	assert_float(r.median_length).is_equal_approx(81.0, 0.001)
	assert_float(r.median_score).is_equal_approx(900.0, 0.001)
	assert_dict(r.causes).is_equal({"clocked_out": 2, "fired": 1})


func test_garbage_and_empty_input_give_zero_runs() -> void:
	assert_int(SessionsReport.summarise("").runs).is_equal(0)
	assert_int(SessionsReport.summarise("not,a\ncsv").runs).is_equal(0)
