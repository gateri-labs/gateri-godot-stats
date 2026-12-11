![Gateri Stats: Gateri tools for Godot 4](docs/media/banner.png)

# Gateri Stats for Godot 4

[itch.io](https://ITCH_USER.itch.io/gateri-stats) · [Godot Asset Library](https://godotengine.org/asset-library/asset/ASSET_LIBRARY_ID_STATS) · [Docs](docs/HOW_IT_WORKS.md) · [Issues](https://github.com/gateri-labs/gateri-godot-stats/issues) · MIT licence

**A stat and status-effect library for Godot 4 that adds up to the same number every time.**

You add modifiers to a stat and the final number comes out the same whatever order you added them in, on any machine and at any frame rate.

Say a sword adds 5 damage, a rune adds 25% and a blessing multiplies everything by 1.5. If the answer depends on which one you equipped first, you have a bug. So do you if a loaded save comes back slightly different, or a replay drifts because a status ticked a frame early. Gateri Stats puts every modifier through one formula in a fixed order, and it sorts modifiers by the name of their source first, so the order they arrived in is thrown away.

![The included demo: a grey unit with a health bar takes burn damage, ice meets fire and a yellow steam burst rings the unit, while the text above reads damage 28.125 from ring, rune, oath, the same in reverse order](docs/media/demo-fire-and-ice.gif)

*The included demo, recorded as it runs. The damage line applies the same three modifiers in both orders and gets 28.125 both times. Fire burns, ice arrives and they react into a steam burst.*

It's free, MIT licensed and written in GDScript. It needs nothing but Godot 4.7.

## What's in it

Stats are Resources, so you edit them in the inspector. Each one has a base value, a minimum and a maximum. A modifier can be flat, increased or reduced, more or less, or a set value with a priority.

Flat bonuses add up. The percentage ones add together and apply once. The multipliers multiply.

Gear, buffs and talents are named sources. You add or remove one in a single call. If a source names a stat that doesn't exist, or has a malformed modifier, nothing changes and you're told why.

Status effects have a duration, stacks and optional damage or healing over time.

Reactions are data. Fire plus ice gives steam, or whatever you define, and a reaction carries whatever you attach to it. Your game decides what to do with it. Signals tell you when a tick lands and when a status changes.

You can capture and restore the state for saves and replays. A SHA-256 fingerprint of a snapshot tells you whether two runs match.

## A quick example

```gdscript
var table := GateriStatTable.new()
table.add(&"damage", 10.0, 0.0, 1000.0)      # id, base, minimum, maximum
var block := GateriStatBlock.new(table)

block.set_source(&"gear:ring", [GateriStatModifier.make(&"damage", GateriStatModifier.Op.FLAT, 5.0, &"gear:ring")] as Array[GateriStatModifier])
block.set_source(&"gear:rune", [GateriStatModifier.make(&"damage", GateriStatModifier.Op.INCREASED, 0.25, &"gear:rune")] as Array[GateriStatModifier])
block.set_source(&"gear:oath", [GateriStatModifier.make(&"damage", GateriStatModifier.Op.MORE, 1.5, &"gear:oath")] as Array[GateriStatModifier])
print(block.final(&"damage"))                # 28.125, whichever order the three arrived in
```

That's (10 + 5) x 1.25 x 1.5 = 28.125.

## Status effects and reactions

```gdscript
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
chill.movement_multiplier = 0.62

var reactions := GateriReactionTable.new()
reactions.reactions = [GateriReaction.make(&"steam", &"burn", &"chill", {"damage": 30.0})]

var statuses := GateriStatusComponent.new()
statuses.specs = [burn, chill]
statuses.reactions = reactions
add_child(statuses)                # steps itself on the physics tick
statuses.apply_element(&"fire")
statuses.apply_element(&"ice")     # fire meets ice: you get the "steam" reaction, and both statuses are used up
```

The reaction here carries 30 damage. What happens on screen is up to your code.

## Time and equipping

Statuses never read the clock. They count whole steps of simulated time, 10 a second by default, and a status ends on the first step at or after its duration.

30, 60 and 144 FPS give the same burns and the same reactions. Timing is accurate to one step, so raise the step rate if you need it finer. If your game has hitstop or slow motion, switch off the automatic stepping and advance the statuses from your own tick.

Equipping is all or nothing.

## What it can't do

It keeps the numbers and nothing else. It doesn't track current values like health, so keep that in your own code and clamp it against the stat's maximum. It has no editor screens of its own. You edit specs, reactions and tables in the inspector. It captures and restores state, but it doesn't send anything over a network.

Two calls are missing in 1.0. There's nothing that reads the time left on one status. `stacks(id)` gives the count, and `snapshot()` lists every active status with its `remaining` time. There's also nothing that sets a value directly, so you change it through a modifier. We'll add both later.

## Get started

1. Get the add-on: search **Gateri Stats** in the editor's AssetLib tab, or download the zip from itch.io, or clone this repository. Copy `addons/gateri_stats/` into your project's `addons/` folder.
2. The classes work straight away. Enabling the plugin in Project Settings is optional.

The exact formula, the ordering rules, the timing model and the save format are in
[docs/HOW_IT_WORKS.md](docs/HOW_IT_WORKS.md).

## Try the demo and the tests

Open `demo/demo.tscn` and press F and I to apply fire and ice yourself. To run the 47 tests and the demo headless:

```
GODOT=/path/to/godot tests/run.sh
```

Or run `bash scripts/smoke.sh`.

The demo is built from plain shapes, with no third-party assets.

## Status and licence

Version 1.0.2, tested on Godot 4.7.2. Names, signals and the save format are stable. The [changelog](CHANGELOG.md)
will say when anything changes. If you find a bug or need something it doesn't do, open an issue on GitHub.

MIT licence, in `LICENSE`. Commercial use is fine. Made by Gateri.
