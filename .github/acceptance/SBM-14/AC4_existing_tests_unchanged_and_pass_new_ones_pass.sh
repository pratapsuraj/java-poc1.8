#!/usr/bin/env bash
# AC4 Existing tests unchanged and pass; new ones pass. Card SBM-14.
# "Unchanged": the guard, on this repository's base against HEAD, finds no existing test changed, removed or ignored.
# "Pass": the pipeline's java job and SBM-2's ac4 job (every existing test class reports, none fails, at most the
# 2 HBase tests skip); "new ones pass": AC1 to AC3 in the same run. This script checks the first and that those jobs are wired.
. "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
base="${1:-origin/main}"
ci="${2:-.github/workflows/ci.yml}"

git rev-parse --verify -q "$base" >/dev/null || { echo "FAIL AC4 base $base not found (check out with fetch-depth: 0)"; exit 1; }
mb="$(git merge-base "$base" HEAD)"
out="$("$PY" "$guard" --base "$mb" --head HEAD 2>&1)"; rc=$?
if [ $rc -eq 0 ] && grep -Eq '^ok existing tests: [1-9][0-9]* on base, 0 changed, 0 removed, 0 ignored' <<<"$out"; then
  echo "ok   AC4 no existing test changed, removed or ignored against $base ($(grep '^ok existing tests:' <<<"$out"))"
else
  echo "FAIL AC4 the guard on $base..HEAD (exit $rc)"; sed 's/^/       | /' <<<"$out"; fail=1
fi
for want in 'mvn -B clean test' 'AC4_passes_running_every_existing_test.sh' 'SBM-14/AC1_' 'SBM-14/AC2_' 'SBM-14/AC3_'; do
  if grep -qF -- "$want" "$ci"; then echo "ok   AC4 pipeline runs $want"; else echo "FAIL AC4 pipeline does not run $want"; fail=1; fi
done
exit $fail
