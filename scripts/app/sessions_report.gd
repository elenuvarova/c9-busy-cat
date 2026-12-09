class_name SessionsReport
extends Object
## Summarises the run log for the playtest check (docs/playtest.md).


static func summarise(csv: String) -> Dictionary:
	var lengths: Array[float] = []
	var scores: Array[float] = []
	var causes := {}
	for line in csv.split("\n"):
		var cols := line.strip_edges().split(",")
		if cols.size() < 7 or not cols[0].is_valid_int():
			continue
		lengths.append(cols[1].to_float())
		scores.append(cols[2].to_float())
		causes[cols[3]] = causes.get(cols[3], 0) + 1
	return {runs = lengths.size(), median_length = CatBot._median(lengths), median_score = CatBot._median(scores), causes = causes}
