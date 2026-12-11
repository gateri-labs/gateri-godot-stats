extends RefCounted
## Specs, a reaction table and a component the status tests share. Two elements, "fire" and "ice", and a third that has
## no reaction, so a test can tell "no pair" from "pair".

static func burn() -> GateriStatusSpec:
	var spec := GateriStatusSpec.new()
	spec.id = &"burn"
	spec.element = &"fire"
	spec.duration = 4.0
	spec.max_stacks = 3
	spec.tick_interval = 0.5
	spec.tick_damage_per_stack = 2.0
	spec.tags = [&"elemental", &"damage_over_time"]
	return spec


static func chill() -> GateriStatusSpec:
	var spec := GateriStatusSpec.new()
	spec.id = &"chill"
	spec.element = &"ice"
	spec.duration = 3.5
	spec.movement_multiplier = 0.62
	spec.tags = [&"elemental", &"slow"]
	return spec


static func venom() -> GateriStatusSpec:
	var spec := GateriStatusSpec.new()
	spec.id = &"venom"
	spec.element = &"toxin"
	spec.duration = 2.0
	spec.tick_interval = 1.0
	spec.tick_damage_per_stack = 1.0
	return spec


static func reactions() -> GateriReactionTable:
	var table := GateriReactionTable.new()
	table.reactions = [GateriReaction.make(&"steam", &"burn", &"chill", {"damage": 30.0, "radius": 3.5})]
	return table


## A component not in any tree, advanced by hand at `rate` host ticks per second.
static func component(rate := 60) -> GateriStatusComponent:
	var node := GateriStatusComponent.new()
	node.auto_advance = false
	node.host_rate = rate
	node.specs = [burn(), chill(), venom()]
	node.reactions = reactions()
	return node
