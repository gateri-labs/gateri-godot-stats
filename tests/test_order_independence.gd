extends "res://tests/support/test_case.gd"
## The formula's order independence, over every order: seven records of every operation (the SET on a second stat, so
## it cannot hide the pooled result of the first), applied in all 5040 orders, one source per record and all in one
## source.

func _permutations(items: Array) -> Array:
	if items.size() <= 1:
		return [items.duplicate()]
	var out: Array = []
	for index in items.size():
		var rest := items.duplicate()
		var head: Variant = rest.pop_at(index)
		for tail: Array in _permutations(rest):
			out.append([head] + tail)
	return out


func _records() -> Array:
	var stat := &"cost.fire"
	return [
		GateriStatModifier.make(stat, GateriStatModifier.Op.FLAT, 0.3, &"o:0"),
		GateriStatModifier.make(stat, GateriStatModifier.Op.FLAT, 0.01, &"o:1"),
		GateriStatModifier.make(stat, GateriStatModifier.Op.FLAT, 2.7, &"o:2"),
		GateriStatModifier.make(stat, GateriStatModifier.Op.INCREASED, 0.1, &"o:3"),
		GateriStatModifier.make(stat, GateriStatModifier.Op.MORE, 1.1, &"o:4"),
		GateriStatModifier.make(stat, GateriStatModifier.Op.MORE, 1.3, &"o:5"),
		GateriStatModifier.make(&"cost.ice", GateriStatModifier.Op.SET, 40.0, &"o:6", 2),
	]


func test_all_5040_orders_give_the_same_bits_and_fingerprint() -> void:
	var table: GateriStatTable = FixtureTable.make()
	var reference_bits := PackedByteArray()
	var reference_fingerprint := ""
	var reference_joined := PackedByteArray()
	var count := 0
	for order: Array in _permutations(_records()):
		var block := GateriStatBlock.new(table)
		for record: GateriStatModifier in order:
			var one: Array[GateriStatModifier] = [record]
			block.set_source(record.source, one)
		var bits := var_to_bytes(block.final(&"cost.fire"))
		# Layout B: every record in one source, the list in the permuted order.
		var joined := GateriStatBlock.new(table)
		var joined_records: Array[GateriStatModifier] = []
		for record: GateriStatModifier in order:
			joined_records.append(GateriStatModifier.make(record.stat, record.op, record.value, &"o:joined", record.priority))
		joined.set_source(&"o:joined", joined_records)
		var joined_bits := var_to_bytes(joined.final(&"cost.fire"))
		if count == 0:
			reference_bits = bits
			reference_joined = joined_bits
			reference_fingerprint = block.fingerprint()
		else:
			assert_bool(joined_bits == reference_joined).override_failure_message("order #%d moved the single-source final" % count).is_true()
			assert_bool(bits == reference_bits).override_failure_message("order #%d moved the final" % count).is_true()
			assert_str(block.fingerprint()).override_failure_message("order #%d moved the fingerprint" % count).is_equal(reference_fingerprint)
		count += 1
	assert_int(count).is_equal(5040)
	assert_float(GateriStatBlock.new(table).final(&"cost.fire")).is_equal(25.0)


func test_without_the_set_the_pooled_operations_still_match_a_hand_computed_value() -> void:
	var block := GateriStatBlock.new(FixtureTable.make())
	for record: GateriStatModifier in _records().slice(0, 6):
		var one: Array[GateriStatModifier] = [record]
		block.set_source(record.source, one)
	var expected := (25.0 + ((0.01 + 0.3) + 2.7)) * maxf(0.0, 1.0 + 0.1) * 1.1 * 1.3
	assert_bool(var_to_bytes(block.final(&"cost.fire")) == var_to_bytes(expected)).is_true()


func test_the_same_modifiers_in_one_block_or_split_across_sources_agree_on_the_formula_not_the_source() -> void:
	# Sources are part of the identity (the fingerprint), but not of the result for a sum or a product of one op.
	var table: GateriStatTable = FixtureTable.make()
	var split := GateriStatBlock.new(table)
	var joined := GateriStatBlock.new(table)
	var joined_records: Array[GateriStatModifier] = []
	for record: GateriStatModifier in _records().slice(0, 6):
		var one: Array[GateriStatModifier] = [record]
		split.set_source(record.source, one)
		joined_records.append(GateriStatModifier.make(record.stat, record.op, record.value, &"o:joined"))
	joined.set_source(&"o:joined", joined_records)
	assert_bool(var_to_bytes(split.final(&"cost.fire")) == var_to_bytes(joined.final(&"cost.fire"))).is_true()
	assert_bool(split.fingerprint() != joined.fingerprint()).is_true()
