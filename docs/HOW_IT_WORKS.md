# How it works

The exact rules behind the stats and statuses. For the short version, see the [README](../README.md).

## Stat blocks

A table is a Resource with `GateriStatRow` rows in `rows`. You can edit it in the inspector and save it. A modifier
is a Resource too.

A source is a named set of modifiers. `set_source` replaces the whole set in one step. If any record is malformed,
names an unknown stat or belongs to another source, it returns false, changes nothing, and `last_refusal` says why.

`clear_source`, `replace_prefixed`, `snapshot`, `restore` and `fingerprint` are there for layers, saves and replays.
The fingerprint is the SHA-256 of the snapshot. `changed(ids)` names only the stats whose final value changed, in
text order.

## The formula

Per stat, with every record walked sorted by (source text, op, value):

```
flat  = sum of FLAT
pool  = sum of INCREASED - sum of REDUCED
prod  = product of MORE, then product of LESS
v     = (base + flat) * max(0, 1 + pool) * prod
v     = value of the last SET, ordered by (priority, source text, value)
final = clamp(v, floor, ceiling)
```

MORE and LESS carry the factor itself (1.2, 0.7). INCREASED and REDUCED carry the fraction (0.1 is +10%). With no
records the result is `(base + 0.0) * 1.0 * 1.0`, which is exactly the base.

Records are sorted by text. Sorting StringNames directly orders them by memory address, which differs between runs.
Sorting by text gives a bit-identical result in any order and any process.

## Statuses and reactions

Elements and reactions are data. Define your own specs and `GateriReaction` pairs. A reaction's `payload` is yours, and
the component never reads it. `damage_tick`, `healing_tick` and `periodic_effect` (one `GateriPeriodicEffect` per stack,
attributed through `GateriStatusAttribution`) report periodic effects. `changed` carries a `GateriStatusSnapshot`.

## Time

The component reads no clock. Logic runs in whole steps of `1 / step_rate` seconds (default 10 Hz). The host calls
`advance(host_ticks)` once per simulation tick, or leaves `auto_advance` on. Progress toward the next step is
counted in whole host ticks. `host_rate` sets how many there are per second, and 0 follows
`Engine.physics_ticks_per_second`. The same simulated time gives bit-identical statuses at 30, 60 or 144 Hz. Set `auto_advance = false` and call `advance()` from your own tick for
hitstop or slow motion.

## State

`capture()` returns a `GateriStatusState`, a Resource with only `@export` fields, copied with `duplicate(true)`.
`restore()` takes one back and emits no signals. `Resource.duplicate()` copies only `@export` properties, so a plain
`var` in a state class would stay at its default in a capture.
