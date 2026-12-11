extends Node2D
## Stats and statuses on primitives, no assets. A unit has three stats. Three modifiers are applied to a second,
## identical block in the opposite order, and both blocks show the same final bits. Fire and ice statuses (keys F and
## I, and a script at fixed ticks) tick damage, slow the unit and react into a burst when they meet.
##
## Headless, it runs `HEADLESS_TICKS` simulation ticks and quits, printing `DEMO OK` or the first problem.

const HEADLESS_TICKS := 300
const HOST_RATE := 60
const UNIT_CENTER := Vector2(320.0, 200.0)

var table := GateriStatTable.new()
var block: GateriStatBlock
var mirror: GateriStatBlock
var status := GateriStatusComponent.new()
var health := 100.0
var tick := 0
var burst_ticks_left := 0
var log_lines: Array[String] = []
var problems: Array[String] = []
var label := Label.new()
## Set by tests that advance the demo by hand instead of the physics tick.
var manual := false


func _ready() -> void:
	_build_stats()
	_build_statuses()
	label.position = Vector2(16.0, 16.0)
	add_child(label)
	add_child(status)
	set_physics_process(not manual)
	_refresh()


## Advances the whole demo by `count` simulation ticks.
func simulate(count: int) -> void:
	for _i in count:
		_step()


func _physics_process(_delta: float) -> void:
	_step()
	if DisplayServer.get_name() == "headless" and tick >= HEADLESS_TICKS:
		_finish()


func _unhandled_key_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	match key.keycode:
		KEY_F:
			status.apply_element(&"fire")
		KEY_I:
			status.apply_element(&"ice")


func _draw() -> void:
	# The unit: a body whose size follows the final health.max, a bar for current health and a ring while a burst plays.
	var width := block.final(&"health.max") * 0.6 if block != null else 60.0
	draw_rect(Rect2(UNIT_CENTER - Vector2(width * 0.5, 40.0), Vector2(width, 80.0)), _tint(), true)
	var bar := Rect2(UNIT_CENTER + Vector2(-60.0, 54.0), Vector2(120.0, 8.0))
	draw_rect(bar, Color(0.2, 0.2, 0.2))
	var fraction := clampf(health / maxf(1.0, block.final(&"health.max")), 0.0, 1.0) if block != null else 1.0
	draw_rect(Rect2(bar.position, Vector2(bar.size.x * fraction, bar.size.y)), Color(0.3, 0.85, 0.35))
	if burst_ticks_left > 0:
		draw_arc(UNIT_CENTER, 50.0 + float(30 - burst_ticks_left) * 2.0, 0.0, TAU, 48, Color(1.0, 0.9, 0.4), 3.0)


func _build_stats() -> void:
	table.add(&"health.max", 100.0, 1.0, 10000.0)
	table.add(&"speed", 200.0, 0.0, 1000.0)
	table.add(&"damage", 10.0, 0.0, 1000.0)
	block = GateriStatBlock.new(table)
	mirror = GateriStatBlock.new(table)
	block.changed.connect(func(_ids: PackedStringArray) -> void: _refresh())
	# Three modifiers from three sources. `block` takes them in one order, `mirror` in the reverse.
	var ring := GateriStatModifier.make(&"damage", GateriStatModifier.Op.FLAT, 5.0, &"gear:ring")
	var rune := GateriStatModifier.make(&"damage", GateriStatModifier.Op.INCREASED, 0.25, &"gear:rune")
	var oath := GateriStatModifier.make(&"damage", GateriStatModifier.Op.MORE, 1.5, &"gear:oath")
	for record: GateriStatModifier in [ring, rune, oath]:
		block.set_source(record.source, [record] as Array[GateriStatModifier])
	for record: GateriStatModifier in [oath, rune, ring]:
		mirror.set_source(record.source, [record] as Array[GateriStatModifier])
	if not GateriStatBlock.same_bits(block.final(&"damage"), mirror.final(&"damage")):
		problems.append("the two orders gave different damage")
	# (10 + 5) * (1 + 0.25) * 1.5
	if block.final(&"damage") != 28.125:
		problems.append("damage is %s, not 28.125" % block.final(&"damage"))
	if block.fingerprint() != mirror.fingerprint():
		problems.append("the two orders gave different fingerprints")


func _build_statuses() -> void:
	status.auto_advance = false
	status.host_rate = HOST_RATE
	var burn := GateriStatusSpec.new()
	burn.id = &"burn"
	burn.element = &"fire"
	burn.duration = 4.0
	burn.max_stacks = 3
	burn.tick_interval = 0.5
	burn.tick_damage_per_stack = 2.0
	var chill := GateriStatusSpec.new()
	chill.id = &"chill"
	chill.element = &"ice"
	chill.duration = 3.5
	chill.movement_multiplier = 0.62
	status.specs = [burn, chill]
	var table_of_reactions := GateriReactionTable.new()
	table_of_reactions.reactions = [GateriReaction.make(&"steam_burst", &"burn", &"chill", {"damage": 20.0})]
	status.reactions = table_of_reactions
	status.damage_tick.connect(func(amount: float) -> void: health = maxf(0.0, health - amount))
	status.reaction_triggered.connect(_on_reaction)
	status.changed.connect(func(_snapshot: GateriStatusSnapshot) -> void: _refresh())


func _on_reaction(reaction: GateriReaction) -> void:
	health = maxf(0.0, health - float(reaction.payload.get("damage", 0.0)))
	burst_ticks_left = 30
	log_lines.append("tick %d: %s for %s" % [tick, reaction.id, reaction.payload.get("damage", 0.0)])


func _step() -> void:
	tick += 1
	match tick:
		30, 45:
			status.apply_element(&"fire")
		150:
			status.apply_element(&"fire")
		180:
			status.apply_element(&"ice")
	status.advance(1)
	if burst_ticks_left > 0:
		burst_ticks_left -= 1
	_refresh()


func _tint() -> Color:
	if status.has_status(&"chill"):
		return Color(0.45, 0.7, 1.0)
	if status.has_status(&"burn"):
		return Color(1.0, 0.5, 0.25)
	return Color(0.7, 0.7, 0.75)


func _refresh() -> void:
	if block == null or not is_node_ready():
		return
	var lines: Array[String] = [
		"tick %d   health %.1f / %.0f   speed %.1f" % [tick, health, block.final(&"health.max"),
			block.final(&"speed") * status.movement_multiplier()],
		"damage %.3f from ring, rune, oath (same in reverse order: %.3f)" % [block.final(&"damage"), mirror.final(&"damage")],
		"statuses: %s   keys F fire, I ice" % ", ".join(_status_names()),
	]
	lines.append_array(log_lines)
	label.text = "\n".join(lines)
	queue_redraw()


func _status_names() -> PackedStringArray:
	var names := PackedStringArray()
	for entry in status.snapshot().entries:
		names.append("%s x%d (%.1fs)" % [entry.id, entry.stacks, entry.remaining])
	return names


func _finish() -> void:
	if health >= 100.0:
		problems.append("no damage was dealt")
	if log_lines.is_empty():
		problems.append("the reaction never fired")
	if problems.is_empty():
		print("DEMO OK: %d ticks, health %.1f, %s" % [tick, health, "; ".join(log_lines)])
		get_tree().quit(0)
	else:
		printerr("DEMO FAILED: ", "; ".join(problems))
		get_tree().quit(1)
