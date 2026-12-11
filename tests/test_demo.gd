extends "res://tests/support/test_case.gd"
## The demo scene builds and runs 300 ticks with the behaviour it describes.

func test_the_demo_runs_300_ticks() -> void:
	var demo: Node = load("res://demo/demo.tscn").instantiate()
	demo.manual = true
	Engine.get_main_loop().root.add_child(demo)
	await Engine.get_main_loop().process_frame
	demo.simulate(300)
	assert_int(demo.tick).is_equal(300)
	assert_int(demo.problems.size()).is_equal(0)
	assert_bool(demo.health < 100.0).is_true()
	assert_int(demo.log_lines.size()).is_equal(1)
	assert_float(demo.block.final(&"damage")).is_equal(28.125)
	assert_bool(demo.status.state.statuses.is_empty()).is_true()
	demo.free()
