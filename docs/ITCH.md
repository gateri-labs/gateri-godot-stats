# itch.io page copy: Gateri Stats 1.0.2

**Title:** Gateri Stats for Godot 4

**Short line:** A stat and status-effect library for Godot 4 that adds up to the same number every time.

**Kind:** Tool (downloadable addon). **Price:** Free. **Licence:** MIT. **Engine:** Godot 4.7.

## Body

Gateri Stats is a stat and status-effect library for Godot 4. Add modifiers to a stat and the final number comes out the same whatever order you added them in, on any machine and at any frame rate.

### What it does

Say you have a base damage of 10, a +5 ring, a +25% rune and a x1.5 oath. You get 28.125 whichever you equip first. Modifiers are sorted by the name of their source before they're applied, so arrival order never matters. And arrival order is the thing that differs between a fresh run, a loaded save and a replay.

### Using it

```gdscript
var table := GateriStatTable.new()
table.add(&"damage", 10.0, 0.0, 1000.0)      # id, base, minimum, maximum
var block := GateriStatBlock.new(table)

block.set_source(&"gear:ring", [GateriStatModifier.make(&"damage", GateriStatModifier.Op.FLAT, 5.0, &"gear:ring")] as Array[GateriStatModifier])
block.set_source(&"gear:rune", [GateriStatModifier.make(&"damage", GateriStatModifier.Op.INCREASED, 0.25, &"gear:rune")] as Array[GateriStatModifier])
block.set_source(&"gear:oath", [GateriStatModifier.make(&"damage", GateriStatModifier.Op.MORE, 1.5, &"gear:oath")] as Array[GateriStatModifier])
print(block.final(&"damage"))                # 28.125, whichever order the three arrived in
```

Stats and modifiers are Resources, so you edit them in the inspector. Each stat has a base value, a minimum and a maximum. A modifier can be flat, increased or reduced, more or less, or a set value with a priority.

Gear, buffs and talents are named sources that you add or remove in one call. If a source names a stat that doesn't exist, or has a malformed modifier, nothing is applied and you're told why.

### Status effects

Status effects have a duration, stacks and optional damage or healing over time. They count whole steps of simulated time and never read the clock. The default is 10 steps a second, so 30, 60 and 144 FPS give the same burns, and timing is accurate to one step. If your game has hitstop or slow motion, turn off the automatic stepping and advance the statuses from your own tick.

Reactions are data too. Fire plus ice gives steam, and a reaction carries whatever you attach to it. What happens next is up to your game.

You can capture and restore the state for saves and replays. A SHA-256 fingerprint of a snapshot tells you whether two runs match.

### What it can't do

It keeps the numbers and nothing else. Current values like health aren't tracked, so keep those in your own code and clamp them against the stat's maximum. There are no editor screens beyond the inspector, and nothing goes over a network.

Two calls are missing in 1.0. There's nothing that reads the time left on one status, though `snapshot()` lists every active status with its remaining time. There's also nothing that sets a stat's value directly, so you change it through a modifier. We'll add both later.

### What you need

The repository has a small demo and 47 tests. Neither is in the download.

Tested on Godot 4.7.2. Free under the MIT licence, and commercial use is fine.

## Tags

godot, godot4, gdscript, addon, tool, stats, buffs, status-effects, determinism, rpg, open-source

## Files

`gateri-godot-stats-1.0.2.zip`: the addon, the licence and the README. Banner and cover art: see the shared toolkit
banners folder (a Stats-specific cover is still to be made).
