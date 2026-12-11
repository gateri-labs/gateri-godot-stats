extends RefCounted
## A block built from sources whose ids are interned in a chosen order. Its fingerprint must not depend on that order.

static func fingerprint(reversed: bool) -> String:
	var order := ["a", "b", "c"]
	if reversed:
		order.reverse()
	var ids := {}
	for suffix: String in order:
		ids[suffix] = StringName(String("fp:") + suffix)
	var block := GateriStatBlock.new(preload("res://tests/support/fixture_table.gd").make())
	for suffix: String in order:
		var source: StringName = ids[suffix]
		var records: Array[GateriStatModifier] = [
			GateriStatModifier.make(&"mana.max", GateriStatModifier.Op.FLAT, 10.0 + float(suffix.unicode_at(0) - 97), source),
			GateriStatModifier.make(&"cost.fire", GateriStatModifier.Op.MORE, 1.1, source),
			GateriStatModifier.make(&"stamina.regen", GateriStatModifier.Op.SET, 30.0, source, 1),
		]
		block.set_source(source, records)
	return block.fingerprint()
