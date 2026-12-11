extends "res://tests/support/test_case.gd"
## The table as a Resource: authored rows, problems, a save and load round trip and a block over a loaded table.

const SAVE_PATH := "res://tmp/stat_table_round_trip.tres"


func test_authored_rows_answer_lookups_in_text_order() -> void:
	var table := GateriStatTable.new()
	table.rows = [GateriStatRow.make(&"b", 2.0, 0.0, 9.0), GateriStatRow.make(&"a", 1.0, 0.0, 9.0)]
	assert_array(Array(table.ids())).is_equal(["a", "b"])
	assert_float(table.base_of(&"b")).is_equal(2.0)
	assert_float(table.ceiling_of(&"a")).is_equal(9.0)
	assert_bool(table.has(&"c")).is_false()
	assert_float(table.base_of(&"c")).is_equal(0.0)


func test_unusable_rows_are_ignored_and_named() -> void:
	var table := GateriStatTable.new()
	table.rows = [
		GateriStatRow.make(&"ok", 1.0, 0.0, 2.0),
		GateriStatRow.make(&"ok", 5.0, 0.0, 9.0),
		GateriStatRow.make(&"bad", 5.0, 0.0, 2.0),
		GateriStatRow.make(&"", 0.0, 0.0, 1.0),
		null,
	]
	assert_array(Array(table.ids())).is_equal(["ok"])
	assert_float(table.base_of(&"ok")).is_equal(1.0)
	assert_int(table.problems().size()).is_equal(4)


func test_editing_rows_in_place_needs_invalidate() -> void:
	var table := GateriStatTable.new()
	table.rows = [GateriStatRow.make(&"a", 1.0, 0.0, 9.0)]
	assert_float(table.base_of(&"a")).is_equal(1.0)
	table.rows[0] = GateriStatRow.make(&"a", 3.0, 0.0, 9.0)
	table.invalidate()
	assert_float(table.base_of(&"a")).is_equal(3.0)


func test_a_table_and_a_modifier_survive_a_save_and_load() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://tmp"))
	var table: GateriStatTable = FixtureTable.make()
	assert_int(ResourceSaver.save(table, SAVE_PATH)).is_equal(OK)
	var loaded := ResourceLoader.load(SAVE_PATH, "", ResourceLoader.CACHE_MODE_IGNORE) as GateriStatTable
	assert_object(loaded).is_not_null()
	assert_array(Array(loaded.ids())).is_equal(Array(table.ids()))
	for text in table.ids():
		var id := StringName(text)
		assert_bool(var_to_bytes(loaded.base_of(id)) == var_to_bytes(table.base_of(id))).is_true()
	var modifier := GateriStatModifier.make(&"mana.max", GateriStatModifier.Op.MORE, 1.2, &"gear:ring", 0)
	assert_int(ResourceSaver.save(modifier, SAVE_PATH)).is_equal(OK)
	var back := ResourceLoader.load(SAVE_PATH, "", ResourceLoader.CACHE_MODE_IGNORE) as GateriStatModifier
	assert_bool(back.snapshot() == modifier.snapshot()).is_true()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_PATH))
