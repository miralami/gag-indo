#!/usr/bin/env bash
# Every spec in eight parts side by side, and selene next to them. Same specs as `lune run tests/run.luau`, in a third of the
# time. Prints only the totals and the failures; exits 1 when anything fails.
cd "$(dirname "$0")/.." || exit 1
out=$(mktemp -d)
pids=()
for part in 1 2 3 4 5 6 7 8; do
	lune run tests/run.luau "--shard=$part/8" >"$out/$part" 2>&1 &
	pids+=($!)
done
selene src >"$out/selene" 2>&1 &
pids+=($!)
code=0
for pid in "${pids[@]}"; do
	wait "$pid" || code=1
done
for part in 1 2 3 4 5 6 7 8; do
	grep -E "tests passed$|FAILED, " "$out/$part" || tail -5 "$out/$part"
	sed -n '/ FAILED, /,$p' "$out/$part" | tail -n +2 | cut -c1-300
done
[ "$(grep -cE '^0 (errors|warnings|parse errors)' "$out/selene")" = 3 ] && echo "selene 0/0/0" || tail -30 "$out/selene"
rm -r "$out"
exit $code
