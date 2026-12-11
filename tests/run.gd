extends SceneTree
## Headless test runner: `godot --headless --path . --script res://tests/run.gd`. Runs every `tests/test_*.gd`, calling
## each `test_*` method on a fresh instance, and exits 0 when all pass, 1 otherwise. Pass `-- <substring>` to run only
## the matching test names.

func _initialize() -> void:
	var filter := ""
	var user_args := OS.get_cmdline_user_args()
	if not user_args.is_empty():
		filter = user_args[0]
	var scripts := PackedStringArray()
	for file in DirAccess.get_files_at("res://tests"):
		if file.begins_with("test_") and file.ends_with(".gd"):
			scripts.append(file)
	scripts.sort()
	var ran := 0
	var failed := PackedStringArray()
	for file in scripts:
		var script := load("res://tests/" + file) as GDScript
		if script == null:
			failed.append("%s: does not load" % file)
			continue
		var names := PackedStringArray()
		for method in script.get_script_method_list():
			if String(method["name"]).begins_with("test_") and (filter.is_empty() or filter in String(method["name"])):
				names.append(method["name"])
		names.sort()
		for test_name in names:
			var case: RefCounted = script.new()
			case.current = "%s::%s" % [file, test_name]
			# A test may await (a frame, a signal); awaiting a plain function returns at once.
			await case.call(test_name)
			ran += 1
			for message in case.failures:
				failed.append(message)
				printerr("FAIL ", message)
	print("RESULT: %d tests run, %d failures" % [ran, failed.size()])
	quit(1 if not failed.is_empty() or ran == 0 else 0)
