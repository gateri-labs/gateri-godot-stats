extends SceneTree
## Prints the fingerprint of the interning fixture; run in a fresh process by the fingerprint test.

func _init() -> void:
	var reversed := "reversed" in OS.get_cmdline_user_args()
	print("FP:", preload("res://tests/support/fingerprint_fixture.gd").fingerprint(reversed))
	quit(0)
