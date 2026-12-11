extends RefCounted
## Base of every test script: assertions with the fluent shape `assert_int(x).is_equal(3)`, failure collection and the
## fixture table. A failed assertion records its message and the test carries on, so one run lists every failure.

const FixtureTable := preload("res://tests/support/fixture_table.gd")

## "script::test: message", filled by the runner and read by it afterwards.
var failures: PackedStringArray = []
var current := ""


class Check extends RefCounted:
	var _case: RefCounted
	var _actual: Variant
	var _message := ""

	func _init(case: RefCounted, actual: Variant) -> void:
		_case = case
		_actual = actual

	func override_failure_message(message: String) -> Check:
		_message = message
		return self

	func is_true() -> void:
		_expect(_actual is bool and _actual, "expected true, got %s" % str(_actual))

	func is_false() -> void:
		_expect(_actual is bool and not _actual, "expected false, got %s" % str(_actual))

	func is_equal(expected: Variant) -> void:
		# Exact: floats compare by value, so a drift in the last bit fails.
		_expect(typeof(_actual) == typeof(expected) and _actual == expected, "expected %s, got %s" % [str(expected), str(_actual)])

	func is_approx(expected: float) -> void:
		_expect(_actual is float and is_equal_approx(_actual, expected), "expected about %s, got %s" % [str(expected), str(_actual)])

	func is_empty() -> void:
		_expect(_actual != null and _actual.is_empty(), "expected empty, got %s" % str(_actual))

	func is_not_null() -> void:
		_expect(_actual != null, "expected a value, got null")

	func _expect(ok: bool, text: String) -> void:
		if not ok:
			_case.call("fail", _message if not _message.is_empty() else text)


func assert_bool(value: Variant) -> Check:
	return Check.new(self, value)


func assert_int(value: Variant) -> Check:
	return Check.new(self, value)


func assert_float(value: Variant) -> Check:
	return Check.new(self, value)


func assert_str(value: Variant) -> Check:
	return Check.new(self, value)


func assert_array(value: Variant) -> Check:
	return Check.new(self, value)


func assert_object(value: Variant) -> Check:
	return Check.new(self, value)


func fail(message: String) -> void:
	failures.append("%s: %s" % [current, message])
