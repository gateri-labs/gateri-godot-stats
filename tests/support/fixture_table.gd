extends RefCounted
## The stat table the tests share: a spread of bases and bounds that exposes arrival-order and rounding differences.

static func make() -> GateriStatTable:
	var table := GateriStatTable.new()
	for row: Array in [
		[&"health.max", 100.0, 1.0, 1000000.0],
		[&"mana.max", 100.0, 1.0, 1000000.0],
		[&"stamina.regen", 32.0, 0.0, 1000000.0],
		[&"drain.rate", 9.0, 0.0, 1000000.0],
		[&"reserve.min", 8.0, 0.0, 1000000.0],
		[&"cost.fire", 25.0, 0.0, 1000000.0],
		[&"cost.ice", 24.0, 0.0, 1000000.0],
		[&"cost.shock", 30.0, 0.0, 1000000.0],
	]:
		table.add(row[0], row[1], row[2], row[3])
	return table
