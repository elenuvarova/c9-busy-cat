class_name SessionsReport
extends Object
## Summarises the run log for the playtest check (docs/playtest.md).


static func summarise(csv: String) -> Dictionary:
	var lengths: Array[float] = []
	var scores: Array[float] = []
	var causes := {}
	## mode → {cat, boss, none}
	var wins := {}
	for line in csv.split("\n"):
		var cols := line.strip_edges().split(",")
		if cols.size() < 7 or not cols[0].is_valid_int():
			continue
		lengths.append(cols[1].to_float())
		scores.append(cols[2].to_float())
		causes[cols[3]] = causes.get(cols[3], 0) + 1
		if cols.size() >= 9:
			var by_mode: Dictionary = wins.get(cols[7], {})
			by_mode[cols[8]] = by_mode.get(cols[8], 0) + 1
			wins[cols[7]] = by_mode
	return {runs = lengths.size(), median_length = DuelSim.median(lengths), median_score = DuelSim.median(scores), causes = causes, wins = wins}
