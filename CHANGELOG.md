# Changelog

## 1.0.2

- README and store text rewritten in plainer language. The plugin description now says what it is. No code change.

## 1.0.1

- Fixed the limits section of the README. `stacks(id)` and `snapshot()` do read a status's count and remaining time.
- Removed a dead website link from the README.

## 1.0.0

First public release. Class names, method signatures, signals, the snapshot format and the fingerprint are now
stable. A change that breaks them will bump the major version.

- Added `scripts/smoke.sh`, a one-command check that imports the project, runs the tests and the demo, and fails if no
  test ran.
- Release zip now holds only the addon, the licence and the README.

## 0.1.0

First release.

- `GateriStatBlock`: a stat formula that gives the same result in any order (flat, increased and reduced, more and less,
  set by priority, clamp). Sources are replaced as a whole or not at all. It has a snapshot with a SHA-256 fingerprint,
  and a `changed` signal that names only the stats whose values moved.
- `GateriStatTable` and `GateriStatRow`: the stat rows as typed Resources.
- `GateriStatModifier`: one modifier record, a Resource.
- `GateriStatusComponent`: timed, stacking statuses on a fixed step driven by the host tick. Hosts at 30, 60 and
  144 Hz end up with identical state.
- `GateriStatusSpec`, `GateriReaction`, `GateriReactionTable`: elements and reactions as data.
- `GateriStatusState`: one `@export` state Resource per component with `capture()` and `restore()`.
