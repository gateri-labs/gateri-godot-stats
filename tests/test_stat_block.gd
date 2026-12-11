extends "res://tests/support/test_case.gd"
## The stat evaluator: identity to the bit, order independence, the formula's worked examples, text-ordered ties,
## transactional refusal, snapshot and fingerprint, and change notification.

const FingerprintFixture := preload("res://tests/support/fingerprint_fixture.gd")


func _bytes(value: Variant) -> PackedByteArray:
	return var_to_bytes(value)


func _record(stat_id: StringName, op: int, value: float, source: StringName, priority := 0) -> GateriStatModifier:
	return GateriStatModifier.make(stat_id, op, value, source, priority)


func _records(list: Array) -> Array[GateriStatModifier]:
	var typed: Array[GateriStatModifier] = []
	for record: GateriStatModifier in list:
		typed.append(record)
	return typed


## A one-stat table for the formula's examples.
func _probe(base: float, floor_value := 0.0, ceiling_value := 1000000.0) -> GateriStatBlock:
	var table := GateriStatTable.new()
	assert_bool(table.add(&"probe", base, floor_value, ceiling_value)).is_true()
	return GateriStatBlock.new(table)


func _final_bytes(block: GateriStatBlock, stat_id: StringName) -> PackedByteArray:
	return _bytes(block.final(stat_id))


# --- identity -------------------------------------------------------------------------------------


func test_table_rows_are_ordered_floor_base_ceiling_and_unique() -> void:
	var table := FixtureTable.make()
	var ids := table.ids()
	assert_int(ids.size()).is_equal(FixtureTable.make().rows.size())
	for text in ids:
		var stat_id := StringName(text)
		assert_bool(table.floor_of(stat_id) <= table.base_of(stat_id)).override_failure_message("%s floor > base" % text).is_true()
		assert_bool(table.base_of(stat_id) <= table.ceiling_of(stat_id)).override_failure_message("%s base > ceiling" % text).is_true()
	for index in range(1, ids.size()):
		assert_bool(ids[index - 1] < ids[index]).override_failure_message("ids() is not in text order").is_true()


func test_a_table_refuses_a_base_outside_its_bounds_and_a_duplicate() -> void:
	var table := GateriStatTable.new()
	assert_bool(table.add(&"x", 5.0, 0.0, 10.0)).is_true()
	assert_bool(table.add(&"x", 5.0, 0.0, 10.0)).is_false()
	assert_bool(table.add(&"y", 11.0, 0.0, 10.0)).is_false()
	assert_bool(table.add(&"z", -1.0, 0.0, 10.0)).is_false()
	assert_bool(table.add(&"w", NAN, 0.0, 10.0)).is_false()
	assert_bool(table.has(&"y")).is_false()


func test_a_block_with_no_records_returns_every_base_bit_for_bit() -> void:
	var table := FixtureTable.make()
	var block := GateriStatBlock.new(table)
	for text in table.ids():
		var stat_id := StringName(text)
		assert_bool(_final_bytes(block, stat_id) == _bytes(table.base_of(stat_id))).override_failure_message(
			"%s: final %s is not its base %s" % [text, block.final(stat_id), table.base_of(stat_id)]).is_true()


func test_identity_records_leave_every_row_bit_for_bit_and_emit_nothing() -> void:
	var table := FixtureTable.make()
	var block := GateriStatBlock.new(table)
	var emitted: Array = []
	block.changed.connect(func(ids: PackedStringArray) -> void: emitted.append(ids))
	var records: Array[GateriStatModifier] = []
	for text in table.ids():
		var stat_id := StringName(text)
		records.append(_record(stat_id, GateriStatModifier.Op.FLAT, 0.0, &"id:all"))
		records.append(_record(stat_id, GateriStatModifier.Op.INCREASED, 0.0, &"id:all"))
		records.append(_record(stat_id, GateriStatModifier.Op.REDUCED, 0.0, &"id:all"))
		records.append(_record(stat_id, GateriStatModifier.Op.MORE, 1.0, &"id:all"))
		records.append(_record(stat_id, GateriStatModifier.Op.LESS, 1.0, &"id:all"))
	assert_bool(block.set_source(&"id:all", records)).is_true()
	assert_int(emitted.size()).is_equal(0)
	for text in table.ids():
		var stat_id := StringName(text)
		assert_bool(_final_bytes(block, stat_id) == _bytes(table.base_of(stat_id))).override_failure_message(
			"%s moved under identity records" % text).is_true()


# --- order independence ---------------------------------------------------------------------------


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


## The same records applied in arrival order, the way an unsorted evaluator would.
func _naive(base: float, ordered: Array) -> float:
	var flat := 0.0
	var pool := 0.0
	var product := 1.0
	for record: GateriStatModifier in ordered:
		match record.op:
			GateriStatModifier.Op.FLAT:
				flat += record.value
			GateriStatModifier.Op.INCREASED:
				pool += record.value
			GateriStatModifier.Op.REDUCED:
				pool -= record.value
			_:
				product *= record.value
	return (base + flat) * maxf(0.0, 1.0 + pool) * product


func _mixed_sets() -> Array:
	var stat_id := &"cost.fire"
	return [
		[
			_record(stat_id, GateriStatModifier.Op.FLAT, 0.3, &"perm:0"),
			_record(stat_id, GateriStatModifier.Op.FLAT, 0.01, &"perm:1"),
			_record(stat_id, GateriStatModifier.Op.FLAT, 2.7, &"perm:2"),
			_record(stat_id, GateriStatModifier.Op.INCREASED, 0.1, &"perm:3"),
			_record(stat_id, GateriStatModifier.Op.MORE, 1.1, &"perm:4"),
			_record(stat_id, GateriStatModifier.Op.MORE, 1.3, &"perm:5"),
		],
		[
			_record(stat_id, GateriStatModifier.Op.MORE, 1.05, &"perm:0"),
			_record(stat_id, GateriStatModifier.Op.MORE, 1.1, &"perm:1"),
			_record(stat_id, GateriStatModifier.Op.MORE, 1.2, &"perm:2"),
			_record(stat_id, GateriStatModifier.Op.LESS, 0.7, &"perm:3"),
			_record(stat_id, GateriStatModifier.Op.INCREASED, 0.35, &"perm:4"),
			_record(stat_id, GateriStatModifier.Op.REDUCED, 0.15, &"perm:5"),
		],
	]


func test_the_fixture_is_sensitive_to_arrival_order() -> void:
	# An unsorted evaluator must give different bits for some orders of these records, or the permutation test below
	# could pass against an evaluator that never sorted.
	var base := FixtureTable.make().base_of(&"cost.fire")
	for set_index in _mixed_sets().size():
		var seen := {}
		for order: Array in _permutations(_mixed_sets()[set_index]):
			seen[_bytes(_naive(base, order))] = true
		assert_bool(seen.size() > 1).override_failure_message("set %d does not expose an unsorted sum" % set_index).is_true()


func test_every_permutation_of_six_mixed_records_gives_identical_bytes() -> void:
	var table := FixtureTable.make()
	var stat_id := &"cost.fire"
	for set_index in _mixed_sets().size():
		var set: Array = _mixed_sets()[set_index]
		# Layout A: one source per record, applied in the permuted order.
		# Layout B: all six in one source, the list in the permuted order.
		var reference_a := PackedByteArray()
		var reference_b := PackedByteArray()
		var reference_fingerprint_b := ""
		var count := 0
		for order: Array in _permutations(set):
			var many := GateriStatBlock.new(table)
			for record: GateriStatModifier in order:
				assert_bool(many.set_source(record.source, _records([record]))).is_true()
			var single_records: Array[GateriStatModifier] = []
			for record: GateriStatModifier in order:
				single_records.append(_record(record.stat, record.op, record.value, &"perm:one"))
			var one := GateriStatBlock.new(table)
			assert_bool(one.set_source(&"perm:one", single_records)).is_true()
			if count == 0:
				reference_a = _final_bytes(many, stat_id)
				reference_b = _final_bytes(one, stat_id)
				reference_fingerprint_b = one.fingerprint()
			else:
				assert_bool(_final_bytes(many, stat_id) == reference_a).override_failure_message(
					"set %d layout A differs for arrival order #%d" % [set_index, count]).is_true()
				assert_bool(_final_bytes(one, stat_id) == reference_b).override_failure_message(
					"set %d layout B differs for arrival order #%d" % [set_index, count]).is_true()
				assert_str(one.fingerprint()).override_failure_message(
					"set %d layout B fingerprint differs for arrival order #%d" % [set_index, count]).is_equal(reference_fingerprint_b)
				assert_bool(many.fingerprint() == _fingerprint_of_first(set, table)).override_failure_message(
					"set %d fingerprint differs for arrival order #%d" % [set_index, count]).is_true()
			count += 1
		assert_int(count).is_equal(720)


func _fingerprint_of_first(set: Array, table: GateriStatTable) -> String:
	var block := GateriStatBlock.new(table)
	for record: GateriStatModifier in set:
		block.set_source(record.source, _records([record]))
	return block.fingerprint()


# --- the formula ----------------------------------------------------------------------------------


func test_the_worked_examples_of_the_modifier_contract() -> void:
	var mana := _probe(100.0)
	mana.set_source(&"w:a", _records([
		_record(&"probe", GateriStatModifier.Op.FLAT, 100.0, &"w:a"),
		_record(&"probe", GateriStatModifier.Op.INCREASED, 1.0, &"w:a"),
	]))
	mana.set_source(&"w:b", _records([_record(&"probe", GateriStatModifier.Op.INCREASED, 1.0, &"w:b")]))
	assert_float(mana.final(&"probe")).is_equal(600.0)
	var more := _probe(100.0)
	more.set_source(&"w:a", _records([
		_record(&"probe", GateriStatModifier.Op.FLAT, 100.0, &"w:a"),
		_record(&"probe", GateriStatModifier.Op.MORE, 2.0, &"w:a"),
	]))
	more.set_source(&"w:b", _records([_record(&"probe", GateriStatModifier.Op.MORE, 2.0, &"w:b")]))
	assert_float(more.final(&"probe")).is_equal(800.0)
	var stamina_cost := _probe(10.0)
	stamina_cost.set_source(&"w:a", _records([_record(&"probe", GateriStatModifier.Op.REDUCED, 0.5, &"w:a")]))
	assert_float(stamina_cost.final(&"probe")).is_equal(5.0)
	var mana_cost := _probe(20.0)
	mana_cost.set_source(&"w:a", _records([_record(&"probe", GateriStatModifier.Op.INCREASED, 0.1, &"w:a")]))
	assert_float(mana_cost.final(&"probe")).is_equal(22.0)


func test_less_multiplies_by_its_factor_and_reduced_cannot_pass_zero() -> void:
	var block := _probe(10.0)
	block.set_source(&"l:a", _records([_record(&"probe", GateriStatModifier.Op.LESS, 0.7, &"l:a")]))
	assert_bool(_final_bytes(block, &"probe") == _bytes((10.0 + 0.0) * maxf(0.0, 1.0 + 0.0) * 0.7)).is_true()
	block.set_source(&"l:a", _records([_record(&"probe", GateriStatModifier.Op.REDUCED, 3.0, &"l:a")]))
	assert_float(block.final(&"probe")).is_equal(0.0)


func test_floor_and_ceiling_clamp_the_result() -> void:
	var block := _probe(10.0, 4.0, 50.0)
	block.set_source(&"c:a", _records([_record(&"probe", GateriStatModifier.Op.MORE, 100.0, &"c:a")]))
	assert_float(block.final(&"probe")).is_equal(50.0)
	block.set_source(&"c:a", _records([_record(&"probe", GateriStatModifier.Op.MORE, 0.01, &"c:a")]))
	assert_float(block.final(&"probe")).is_equal(4.0)
	block.clear_source(&"c:a")
	assert_float(block.final(&"probe")).is_equal(10.0)


func test_set_ties_break_by_source_text_whatever_order_the_names_were_interned() -> void:
	# Intern the later-sorting name first: ordering the StringNames themselves would put it first (lowest address), so
	# a comparator that does not take text applies "tie_a" last and the answer flips.
	var late := StringName(String("tie_src_") + "z")
	var early := StringName(String("tie_src_") + "a")
	var block := _probe(10.0)
	block.set_source(late, _records([_record(&"probe", GateriStatModifier.Op.SET, 7.0, late, 1)]))
	block.set_source(early, _records([_record(&"probe", GateriStatModifier.Op.SET, 3.0, early, 1)]))
	assert_float(block.final(&"probe")).is_equal(7.0)
	# A higher priority applies later whatever the names.
	block.set_source(early, _records([_record(&"probe", GateriStatModifier.Op.SET, 3.0, early, 2)]))
	assert_float(block.final(&"probe")).is_equal(3.0)


func test_sources_come_back_in_text_order() -> void:
	var late := StringName(String("order_src_") + "z")
	var early := StringName(String("order_src_") + "a")
	var block := _probe(1.0)
	block.set_source(late, _records([_record(&"probe", GateriStatModifier.Op.FLAT, 1.0, late)]))
	block.set_source(early, _records([_record(&"probe", GateriStatModifier.Op.FLAT, 1.0, early)]))
	assert_array(Array(block.sources())).is_equal([String(early), String(late)])


# --- transactions, snapshot, fingerprint -----------------------------------------------------------


func test_a_refused_set_source_leaves_the_block_unchanged_and_silent() -> void:
	var table := FixtureTable.make()
	var block := GateriStatBlock.new(table)
	assert_bool(block.set_source(&"t:a", _records([_record(&"mana.max", GateriStatModifier.Op.FLAT, 10.0, &"t:a")]))).is_true()
	var emitted: Array = []
	block.changed.connect(func(ids: PackedStringArray) -> void: emitted.append(ids))
	var before_snapshot := _bytes(block.snapshot())
	var before_final := _final_bytes(block, &"mana.max")
	var good := _record(&"health.max", GateriStatModifier.Op.FLAT, 5.0, &"t:a")
	var refusals := [
		[good, _record(&"mana.max", GateriStatModifier.Op.FLAT, NAN, &"t:a")],
		[good, _record(&"no.such.stat", GateriStatModifier.Op.FLAT, 1.0, &"t:a")],
		[good, _record(&"mana.max", GateriStatModifier.Op.FLAT, 1.0, &"t:other")],
		[good, _record(&"mana.max", GateriStatModifier.Op.MORE, -1.0, &"t:a")],
		[good, _record(&"mana.max", 99, 1.0, &"t:a")],
		[good, null],
	]
	for refusal: Array in refusals:
		assert_bool(block.set_source(&"t:a", _records(refusal))).is_false()
		assert_bool(block.last_refusal.is_empty()).is_false()
		assert_bool(_bytes(block.snapshot()) == before_snapshot).override_failure_message("snapshot moved: " + block.last_refusal).is_true()
		assert_bool(_final_bytes(block, &"mana.max") == before_final).is_true()
		assert_float(block.final(&"health.max")).is_equal(100.0)
	assert_int(emitted.size()).is_equal(0)
	assert_bool(block.set_source(&"t:a", _records([good]))).is_true()
	assert_str(block.last_refusal).is_empty()
	assert_float(block.final(&"health.max")).is_equal(105.0)


func test_a_caller_editing_its_record_after_set_source_changes_nothing() -> void:
	var block := _probe(10.0)
	var record := _record(&"probe", GateriStatModifier.Op.FLAT, 5.0, &"e:a")
	block.set_source(&"e:a", _records([record]))
	record.value = 500.0
	assert_float(block.final(&"probe")).is_equal(15.0)


func test_a_snapshot_round_trips_to_identical_finals_snapshot_and_fingerprint() -> void:
	var table := FixtureTable.make()
	var block := GateriStatBlock.new(table)
	block.set_source(&"r:b", _records([
		_record(&"mana.max", GateriStatModifier.Op.FLAT, 20.0, &"r:b"),
		_record(&"cost.ice", GateriStatModifier.Op.MORE, 0.8, &"r:b"),
		_record(&"stamina.regen", GateriStatModifier.Op.SET, 40.0, &"r:b", 3),
	]))
	block.set_source(&"r:a", _records([_record(&"mana.max", GateriStatModifier.Op.INCREASED, 0.35, &"r:a")]))
	var fresh := GateriStatBlock.new(table)
	assert_bool(fresh.restore(block.snapshot())).is_true()
	assert_bool(_bytes(fresh.snapshot()) == _bytes(block.snapshot())).is_true()
	assert_str(fresh.fingerprint()).is_equal(block.fingerprint())
	for text in table.ids():
		assert_bool(_final_bytes(fresh, StringName(text)) == _final_bytes(block, StringName(text))).override_failure_message(text).is_true()
	# Through a variant round trip too (what a save would do).
	var revived := GateriStatBlock.new(table)
	assert_bool(revived.restore(bytes_to_var(var_to_bytes(block.snapshot())))).is_true()
	assert_str(revived.fingerprint()).is_equal(block.fingerprint())
	# Restore replaces every source, and a different set has a different fingerprint.
	assert_bool(fresh.restore(GateriStatBlock.new(table).snapshot())).is_true()
	assert_array(Array(fresh.sources())).is_empty()
	assert_bool(fresh.fingerprint() != block.fingerprint()).is_true()
	assert_float(fresh.final(&"mana.max")).is_equal(100.0)


func test_a_malformed_snapshot_is_refused_whole() -> void:
	var table := FixtureTable.make()
	var block := GateriStatBlock.new(table)
	block.set_source(&"m:a", _records([_record(&"mana.max", GateriStatModifier.Op.FLAT, 20.0, &"m:a")]))
	var before := _bytes(block.snapshot())
	var good: Dictionary = block.snapshot()
	var bad_row: Dictionary = (good.duplicate(true))
	bad_row["sources"]["m:b"] = [{"stat": "mana.max", "op": 0, "value": 1.0, "source": "m:b"}]
	var wrong_stat: Dictionary = good.duplicate(true)
	wrong_stat["sources"]["m:b"] = [_record(&"nope", GateriStatModifier.Op.FLAT, 1.0, &"m:b").snapshot()]
	for bad: Variant in [bad_row, wrong_stat, {"version": 99, "sources": {}}, "text", {}, null]:
		assert_bool(block.restore(bad)).is_false()
		assert_bool(_bytes(block.snapshot()) == before).is_true()
	assert_float(block.final(&"mana.max")).is_equal(120.0)


func test_the_fingerprint_is_independent_of_how_ids_were_interned() -> void:
	# Intern the ids in opposite orders inside one process, then in two fresh processes.
	var forward_fp: String = FingerprintFixture.fingerprint(false)
	assert_int(forward_fp.length()).is_equal(64)
	assert_str(FingerprintFixture.fingerprint(true)).is_equal(forward_fp)
	for reversed in [false, true]:
		var output: Array = []
		var args := PackedStringArray(["--headless", "--path", ProjectSettings.globalize_path("res://"),
			"--script", "res://tests/support/fingerprint_probe.gd", "--", "reversed" if reversed else "forward"])
		var code := OS.execute(OS.get_executable_path(), args, output)
		assert_int(code).is_equal(0)
		assert_bool(output.size() == 1 and ("FP:" + forward_fp) in String(output[0])).override_failure_message(
			"fresh process (reversed=%s) printed %s" % [reversed, str(output)]).is_true()
	# Same records, other arrival order, same bits.
	var table := FixtureTable.make()
	var forward := GateriStatBlock.new(table)
	var backward := GateriStatBlock.new(table)
	var rows := {}
	for suffix in ["a", "b", "c"]:
		var source := StringName(String("fp:") + suffix)
		rows[suffix] = [source, _records([_record(&"mana.max", GateriStatModifier.Op.FLAT, 1.0, source)])]
	for suffix in ["a", "b", "c"]:
		forward.set_source(rows[suffix][0], rows[suffix][1])
	for suffix in ["c", "b", "a"]:
		backward.set_source(rows[suffix][0], rows[suffix][1])
	assert_str(forward.fingerprint()).is_equal(backward.fingerprint())


# --- change notification --------------------------------------------------------------------------


func test_changed_names_only_the_stats_whose_bits_moved_in_text_order() -> void:
	var block := GateriStatBlock.new(FixtureTable.make())
	var emitted: Array = []
	block.changed.connect(func(ids: PackedStringArray) -> void: emitted.append(Array(ids)))
	# Moves two stats; listed in reverse text order on purpose.
	block.set_source(&"n:a", _records([
		_record(&"drain.rate", GateriStatModifier.Op.FLAT, 1.0, &"n:a"),
		_record(&"cost.fire", GateriStatModifier.Op.MORE, 0.9, &"n:a"),
		_record(&"mana.max", GateriStatModifier.Op.MORE, 1.0, &"n:a"),
	]))
	assert_array(emitted).is_equal([["cost.fire", "drain.rate"]])
	# Same source, one record changed and the others identical: only that stat is named.
	emitted.clear()
	block.set_source(&"n:a", _records([
		_record(&"cost.fire", GateriStatModifier.Op.MORE, 0.9, &"n:a"),
		_record(&"drain.rate", GateriStatModifier.Op.FLAT, 2.0, &"n:a"),
		_record(&"mana.max", GateriStatModifier.Op.MORE, 1.0, &"n:a"),
	]))
	assert_array(emitted).is_equal([["drain.rate"]])
	# A record that does not move the bits names nothing, and neither does re-sending the same set.
	emitted.clear()
	block.set_source(&"n:a", _records([
		_record(&"cost.fire", GateriStatModifier.Op.MORE, 0.9, &"n:a"),
		_record(&"drain.rate", GateriStatModifier.Op.FLAT, 2.0, &"n:a"),
		_record(&"mana.max", GateriStatModifier.Op.MORE, 1.0, &"n:a"),
	]))
	block.set_source(&"n:b", _records([_record(&"reserve.min", GateriStatModifier.Op.FLAT, 0.0, &"n:b")]))
	assert_array(emitted).is_empty()
	# Clearing a source names what it had moved.
	assert_bool(block.clear_source(&"n:a")).is_true()
	assert_array(emitted).is_equal([["cost.fire", "drain.rate"]])
	assert_bool(block.clear_source(&"n:a")).is_false()


func test_a_change_hidden_by_the_ceiling_names_nothing() -> void:
	var table := GateriStatTable.new()
	table.add(&"probe", 10.0, 0.0, 10.0)
	var block := GateriStatBlock.new(table)
	var emitted: Array = []
	block.changed.connect(func(ids: PackedStringArray) -> void: emitted.append(ids))
	block.set_source(&"h:a", _records([_record(&"probe", GateriStatModifier.Op.FLAT, 50.0, &"h:a")]))
	assert_int(emitted.size()).is_equal(0)


# --- the player's table equals its sources -----------------------------------------------------------


## The value the shipped scene gives `node_name.property`. Read from the instantiated node, not the scene's stored
## properties: the engine's own save drops a value equal to the script default, so "stored" and "set" differ by
