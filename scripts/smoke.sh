#!/usr/bin/env bash
# One-command smoke test: imports the project, runs every test and the demo, and fails if no test ran.
# GODOT names the engine binary (default: godot on PATH).
set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p tmp
bash tests/run.sh | tee tmp/smoke.log
grep -Eq "RESULT: [1-9][0-9]* tests run, 0 failures" tmp/smoke.log || { rm -f tmp/smoke.log; echo "smoke: tests did not pass or none ran"; exit 1; }
grep -q "^DEMO OK" tmp/smoke.log || { rm -f tmp/smoke.log; echo "smoke: demo did not report OK"; exit 1; }
rm -f tmp/smoke.log
echo "smoke: ok"
