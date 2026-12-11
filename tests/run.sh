#!/usr/bin/env bash
# Imports the project (builds the class cache on a fresh checkout), runs every test headless and the demo, and fails on
# a failed test, a script error (which aborts a test without failing it) or a demo problem.
# Usage: GODOT=/path/to/godot tests/run.sh
set -u
cd "$(dirname "$0")/.."
GODOT="${GODOT:-godot}"
mkdir -p tmp
"$GODOT" --headless --path . --import > tmp/import.log 2>&1
"$GODOT" --headless --path . --script res://tests/run.gd > tmp/tests.log 2>&1
code=$?
cat tmp/tests.log | grep -E '^(FAIL|RESULT|SCRIPT ERROR)' | cut -c1-300
if grep -q 'SCRIPT ERROR' tmp/tests.log; then code=1; fi
"$GODOT" --headless --path . res://demo/demo.tscn > tmp/demo.log 2>&1
demo=$?
grep -E '^DEMO' tmp/demo.log
if grep -qE '^(SCRIPT )?ERROR' tmp/demo.log; then demo=1; fi
echo "tests exit=$code demo exit=$demo"
[ "$code" -eq 0 ] && [ "$demo" -eq 0 ]
