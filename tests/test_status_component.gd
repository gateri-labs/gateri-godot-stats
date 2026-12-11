extends "res://tests/support/test_case.gd"
## Timed statuses: stacking, expiry, periodic effects, element and reaction data, refusal, capture and restore, and
## the fixed step that gives one result at any host rate.

const StatusFixture := preload("res://tests/support/status_fixture.gd")


func _free(node: Node) -> void:
	node.free()


func test_a_spec_validates_its_bounds() -> void:
	assert_bool(StatusFixture.burn().validate().is_empty()).is_true()
	var bad := StatusFixture.burn()
	bad.id = &""
	bad.duration = 0.0
	bad.tick_interval = 0.01
	bad.tick_heal_per_stack = 1.0
	bad.tags = [&"x", &"x", &""]
	assert_int(bad.validate().size()).is_equal(6)
	var component := StatusFixture.component()
	assert_bool(component.apply_status(bad)).is_false()
	assert_bool(component.apply_status(null)).is_false()
	_free(component)


func test_reapplying_stacks_to_the_cap_and_refreshes() -> void:
	var component := StatusFixture.component()
	var applied: Array = []
	component.status_applied.connect(func(id: StringName, stacks: int) -> void: applied.append([id, stacks]))
	for _i in 4:
		assert_bool(component.apply_status(StatusFixture.burn())).is_true()
	assert_int(component.stacks(&"burn")).is_equal(3)
	assert_array(applied).is_equal([[&"burn", 1], [&"burn", 2], [&"burn", 3], [&"burn", 3]])
	component.advance(60)
	assert_float(component.snapshot().entry_for(&"burn").remaining).is_approx(3.0)
	component.apply_status(StatusFixture.burn())
	assert_float(component.snapshot().entry_for(&"burn").remaining).is_equal(4.0)
	_free(component)


func test_a_status_expires_and_announces_it_once() -> void:
	var component := StatusFixture.component()
	var removed: Array = []
	component.status_removed.connect(func(id: StringName, reason: StringName) -> void: removed.append([id, reason]))
	component.apply_status(StatusFixture.chill())
	component.advance(60)
	component.advance(60)
	component.advance(60)
	assert_bool(component.has_status(&"chill")).is_true()
	component.advance(30)
	assert_bool(component.has_status(&"chill")).is_false()
	assert_array(removed).is_equal([[&"chill", &"expired"]])
	_free(component)


func test_a_periodic_status_ticks_per_stack_with_attribution() -> void:
	var component := StatusFixture.component()
	var damage: Array = []
	var effects: Array = []
	component.damage_tick.connect(func(amount: float) -> void: damage.append(amount))
	component.periodic_effect.connect(func(effect: GateriPeriodicEffect) -> void: effects.append(effect))
	component.apply_status(StatusFixture.burn(), GateriStatusAttribution.make(&"a", &"swing", 7))
	component.apply_status(StatusFixture.burn(), GateriStatusAttribution.make(&"b", &"spell", 9))
	component.advance(30)
	assert_array(damage).is_equal([4.0])
	assert_int(effects.size()).is_equal(2)
	assert_str(String(effects[0].source_id)).is_equal("a")
	assert_str(String(effects[1].source_id)).is_equal("b")
	assert_str(String(effects[0].instigator_id)).is_equal("a")
	assert_int(effects[1].cause_instance).is_equal(9)
	assert_str(String(effects[0].effect_occurrence_id)).is_equal("status:burn:application:1/tick:1/stack:0/damage")
	assert_float(effects[0].amount).is_equal(2.0)
	_free(component)


func test_an_element_applies_the_spec_that_names_it() -> void:
	var component := StatusFixture.component()
	assert_object(component.apply_element(&"toxin")).is_equal(null)
	assert_bool(component.has_status(&"venom")).is_true()
	assert_object(component.apply_element(&"unknown")).is_equal(null)
	assert_int(component.state.statuses.size()).is_equal(1)
	assert_float(component.snapshot().entry_for(&"venom").remaining).is_approx(2.0)
	component.apply_element(&"toxin", 0.0)
	assert_int(component.stacks(&"venom")).is_equal(1)
	_free(component)


func test_a_pair_of_statuses_reacts_either_way_round_and_consumes_both() -> void:
	for first: StringName in [&"fire", &"ice"]:
		var second: StringName = &"ice" if first == &"fire" else &"fire"
		var component := StatusFixture.component()
		var announced: Array = []
		var removed: Array = []
		component.reaction_triggered.connect(func(reaction: GateriReaction) -> void: announced.append(reaction))
		component.status_removed.connect(func(id: StringName, reason: StringName) -> void: removed.append([id, reason]))
		component.apply_element(first)
		var reaction := component.apply_element(second)
		assert_object(reaction).is_not_null()
		assert_str(String(reaction.id)).is_equal("steam")
		assert_float(reaction.payload["damage"]).is_equal(30.0)
		assert_int(announced.size()).is_equal(1)
		assert_int(component.state.statuses.size()).is_equal(0)
		assert_array(removed).is_equal([[&"burn" if first == &"fire" else &"chill", &"reaction"]])
		_free(component)


func test_a_user_defined_element_and_reaction_work_with_no_code_change() -> void:
	var component := GateriStatusComponent.new()
	component.auto_advance = false
	var frost := GateriStatusSpec.new()
	frost.id = &"frostbite"
	frost.element = &"cold"
	var scorch := GateriStatusSpec.new()
	scorch.id = &"scorch"
	scorch.element = &"heat"
	component.specs = [frost, scorch]
	var table := GateriReactionTable.new()
	table.reactions = [GateriReaction.make(&"crack", &"scorch", &"frostbite")]
	component.reactions = table
	component.apply_element(&"heat")
	assert_str(String(component.apply_element(&"cold").id)).is_equal("crack")
	assert_array(Array(table.problems())).is_empty()
	_free(component)


func test_a_reaction_table_names_its_problems_and_breaks_a_tie_by_text() -> void:
	var table := GateriReactionTable.new()
	table.reactions = [
		GateriReaction.make(&"zeta", &"a", &"b"),
		GateriReaction.make(&"alpha", &"b", &"a"),
		GateriReaction.make(&"self", &"a", &"a"),
	]
	assert_int(table.problems().size()).is_equal(2)
	assert_str(String(table.find(&"a", &"b").id)).is_equal("alpha")
	assert_object(table.find(&"a", &"a")).is_equal(null)
	assert_object(table.find(&"a", &"c")).is_equal(null)


func test_a_different_definition_for_an_active_id_is_refused() -> void:
	var component := StatusFixture.component()
	assert_bool(component.apply_status(StatusFixture.burn())).is_true()
	var stronger := StatusFixture.burn()
	stronger.tick_damage_per_stack = 9.0
	assert_bool(component.apply_status(stronger)).is_false()
	assert_int(component.stacks(&"burn")).is_equal(1)
	_free(component)


func test_the_active_status_limit_refuses_a_new_id() -> void:
	var component := StatusFixture.component()
	component.max_active_statuses = 1
	assert_bool(component.apply_status(StatusFixture.burn())).is_true()
	assert_bool(component.apply_status(StatusFixture.chill())).is_false()
	assert_bool(component.apply_status(StatusFixture.burn())).is_true()
	_free(component)


func test_the_component_keeps_its_own_copy_of_a_spec() -> void:
	var component := StatusFixture.component()
	var spec := StatusFixture.chill()
	component.apply_status(spec)
	spec.movement_multiplier = 0.1
	assert_float(component.movement_multiplier()).is_equal(0.62)
	_free(component)


func test_multipliers_combine_over_statuses_and_clamp() -> void:
	var component := StatusFixture.component()
	component.apply_status(StatusFixture.chill())
	var slower := StatusFixture.venom()
	slower.movement_multiplier = 0.5
	slower.incoming_damage_multiplier = 10.0
	component.apply_status(slower)
	assert_float(component.movement_multiplier()).is_equal(0.62 * 0.5)
	assert_float(component.incoming_damage_multiplier()).is_equal(10.0)
	component.max_combined_multiplier = 4.0
	assert_float(component.incoming_damage_multiplier()).is_equal(4.0)
	_free(component)


func test_tags_find_and_cleanse() -> void:
	var component := StatusFixture.component()
	component.apply_status(StatusFixture.burn())
	component.apply_status(StatusFixture.chill())
	component.apply_status(StatusFixture.venom())
	assert_bool(component.has_status_tag(&"slow")).is_true()
	assert_int(component.remove_statuses_with_tag(&"elemental", &"cleanse")).is_equal(2)
	assert_bool(component.has_status(&"venom")).is_true()
	assert_int(component.remove_statuses_with_tag(&"", &"cleanse")).is_equal(0)
	_free(component)


func test_changed_carries_a_typed_snapshot_in_id_order() -> void:
	var component := StatusFixture.component()
	var seen: Array = []
	component.changed.connect(func(snapshot: GateriStatusSnapshot) -> void: seen.append(snapshot))
	component.apply_status(StatusFixture.venom())
	component.apply_status(StatusFixture.burn())
	assert_int(seen.size()).is_equal(2)
	var last: GateriStatusSnapshot = seen[1]
	assert_str(String(last.entries[0].id)).is_equal("burn")
	assert_str(String(last.entries[1].id)).is_equal("venom")
	assert_int(last.entry_for(&"burn").max_stacks).is_equal(3)
	assert_bool(last.has(&"chill")).is_false()
	_free(component)


func test_capture_and_restore_share_nothing_and_resume_identically() -> void:
	var component := StatusFixture.component()
	component.apply_status(StatusFixture.burn(), GateriStatusAttribution.make(&"a"))
	component.apply_status(StatusFixture.burn(), GateriStatusAttribution.make(&"b"))
	component.apply_status(StatusFixture.chill())
	component.advance(25)
	var captured := component.capture()
	var fingerprint := component.fingerprint()
	component.advance(40)
	component.apply_status(StatusFixture.venom())
	assert_bool(component.fingerprint() != fingerprint).is_true()
	# The capture is untouched by the live state moving on.
	assert_int((captured.statuses[&"burn"] as GateriStatusEntry).stacks).is_equal(2)
	assert_bool(captured.statuses[&"burn"].spec != component.state.statuses[&"burn"].spec).is_true()
	var later := StatusFixture.component()
	later.restore(captured)
	assert_str(later.fingerprint()).is_equal(fingerprint)
	# A restored component advances to the same bits as the original did.
	var fresh := StatusFixture.component()
	fresh.apply_status(StatusFixture.burn(), GateriStatusAttribution.make(&"a"))
	fresh.apply_status(StatusFixture.burn(), GateriStatusAttribution.make(&"b"))
	fresh.apply_status(StatusFixture.chill())
	fresh.advance(25)
	later.advance(35)
	fresh.advance(35)
	assert_str(later.fingerprint()).is_equal(fresh.fingerprint())
	assert_int(later.state.accumulator_units).is_equal(fresh.state.accumulator_units)
	_free(component)
	_free(later)
	_free(fresh)


func test_reset_returns_a_new_state() -> void:
	var component := StatusFixture.component()
	component.apply_status(StatusFixture.burn())
	component.advance(7)
	component.reset_statuses()
	assert_int(component.state.statuses.size()).is_equal(0)
	assert_int(component.state.application_serial).is_equal(0)
	assert_int(component.state.accumulator_units).is_equal(0)
	_free(component)


func test_advance_refuses_a_count_longer_than_a_second_or_negative() -> void:
	var component := StatusFixture.component(60)
	component.apply_status(StatusFixture.chill())
	assert_bool(component.advance(61)).is_false()
	assert_bool(component.advance(-1)).is_false()
	assert_float(component.snapshot().entry_for(&"chill").remaining).is_approx(3.5)
	assert_bool(component.advance(60)).is_true()
	_free(component)


## The same simulated time at three host rates, in the chunk sizes a host might use.
func _run_at(rate: int, seconds_sixths: int, chunk: int) -> Dictionary:
	var component := StatusFixture.component(rate)
	# A lambda captures a local by value, so the counters live in a dictionary.
	var counters := {"damage": 0.0, "effects": 0}
	component.damage_tick.connect(func(amount: float) -> void: counters["damage"] += amount)
	component.periodic_effect.connect(func(_effect: GateriPeriodicEffect) -> void: counters["effects"] += 1)
	component.apply_status(StatusFixture.burn(), GateriStatusAttribution.make(&"a"))
	component.apply_status(StatusFixture.burn(), GateriStatusAttribution.make(&"b"))
	component.apply_status(StatusFixture.chill())
	component.apply_status(StatusFixture.venom())
	var total := rate * seconds_sixths / 6
	var done := 0
	while done < total:
		var count := mini(chunk, total - done)
		component.advance(count)
		done += count
	var result := {
		"fingerprint": component.fingerprint(),
		"damage": counters["damage"],
		"effects": counters["effects"],
		"bank": float(component.state.accumulator_units) / float(rate),
		"left": component.state.statuses.size(),
	}
	component.free()
	return result


func test_the_status_step_is_identical_at_30_60_and_144_hz() -> void:
	# 6 sixths = 1 s. Ends mid-step (13/6 s, 25/6 s) and past every expiry (30/6 s).
	for sixths in [6, 13, 15, 25, 30, 45]:
		var reference := _run_at(60, sixths, 1)
		assert_bool(reference["damage"] > 0.0 and reference["effects"] > 0).override_failure_message("the reference run ticked nothing").is_true()
		for rate in [30, 144]:
			for chunk in [1, 5, 7]:
				var other := _run_at(rate, sixths, chunk)
				assert_str(other["fingerprint"]).override_failure_message(
					"%d sixths at %d Hz chunk %d: statuses differ" % [sixths, rate, chunk]).is_equal(reference["fingerprint"])
				assert_float(other["damage"]).is_equal(reference["damage"])
				assert_int(other["effects"]).is_equal(reference["effects"])
				assert_int(other["left"]).is_equal(reference["left"])
				assert_bool(absf(other["bank"] - reference["bank"]) < 1e-12).override_failure_message(
					"%d sixths at %d Hz: bank %s vs %s" % [sixths, rate, other["bank"], reference["bank"]]).is_true()
	assert_int(_run_at(144, 30, 1)["left"]).is_equal(0)


func test_the_step_rate_is_configurable() -> void:
	var component := StatusFixture.component(60)
	component.step_rate = 20
	component.apply_status(StatusFixture.venom())
	var effects: Array = []
	component.periodic_effect.connect(func(effect: GateriPeriodicEffect) -> void: effects.append(effect))
	component.advance(60)
	assert_int(effects.size()).is_equal(1)
	assert_float(component.snapshot().entry_for(&"venom").remaining).is_approx(1.0)
	_free(component)


func test_changing_the_host_rate_keeps_the_banked_time() -> void:
	var component := StatusFixture.component(60)
	component.advance(5)
	assert_int(component.state.accumulator_units).is_equal(50)
	component.host_rate = 30
	component.advance(0)
	assert_int(component.state.accumulator_units).is_equal(25)
	assert_int(component.state.accumulator_rate).is_equal(30)
	_free(component)


func test_the_component_drives_itself_from_the_physics_tick() -> void:
	var component := StatusFixture.component(60)
	component.auto_advance = true
	component.apply_status(StatusFixture.chill())
	component._physics_process(1.0 / 60.0)
	assert_int(component.state.accumulator_units).is_equal(10)
	_free(component)
