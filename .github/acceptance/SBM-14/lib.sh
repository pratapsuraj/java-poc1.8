#!/usr/bin/env bash
# Shared by SBM-14's acceptance tests. Each case builds a throwaway git repository from the fixtures
# (a base commit tagged "base"), applies one edit as the "pull request", commits it and runs the guard
# on base against HEAD. The fixtures end in .txt so Maven, SBM-2's ac4 job and the real guard never see them.
set -u
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
guard="$here/existing_tests_guard.py"

pick_python() {
  local p
  for p in python3 python; do
    if command -v "$p" >/dev/null 2>&1 && "$p" -c 'import sys; sys.exit(0 if sys.version_info >= (3, 8) else 1)' >/dev/null 2>&1; then
      echo "$p"; return
    fi
  done
  echo python3
}
PY="${PYTHON:-$(pick_python)}"

tmproot="$(mktemp -d)"
trap 'rm -rf "$tmproot"' EXIT
J=common/src/test/java/com/example/fx
S=spark-job/src/test/scala/com/example/fx
fail=0
out=""
rc=0

new_repo() { # <name>: sets $repo, a repository with the fixtures committed and tagged base
  repo="$tmproot/$1"
  mkdir -p "$repo/$J" "$repo/$S"
  cp "$here/fixtures/CalcTest.java.txt" "$repo/$J/CalcTest.java"
  cp "$here/fixtures/OtherTest.java.txt" "$repo/$J/OtherTest.java"
  cp "$here/fixtures/AggTest.scala.txt" "$repo/$S/AggTest.scala"
  git -C "$repo" init -q
  git -C "$repo" config user.name sbm14
  git -C "$repo" config user.email sbm14@example.invalid
  git -C "$repo" config core.autocrlf false
  git -C "$repo" add -A
  git -C "$repo" commit -q -m base
  git -C "$repo" tag base
}

run_case() { # <name> <edit function> [guard options...]: sets $out and $rc
  local name="$1" edit="$2"; shift 2
  new_repo "$name"
  (cd "$repo" && "$edit")
  git -C "$repo" add -A
  git -C "$repo" commit -q --allow-empty -m head
  out="$(cd "$repo" && "$PY" "$guard" --base base --head HEAD "$@" 2>&1)"
  rc=$?
}

# expect <AC> <label> <want: fail|pass|agreed> [kind:id | !id]...
#   fail:   exit not 0, a "FAIL existing tests:" summary, and a "FAIL <kind> ... <id>" line for each kind:id
#   pass:   exit 0, an "ok existing tests:" summary, no FAIL line
#   agreed: exit 0, an "ok existing tests:" summary with "agreed by label", an "agreed <kind> ... <id>" line for each kind:id
#   !id:    the id is named nowhere in the output
expect() {
  local ac="$1" label="$2" want="$3" ok=1 arg kind id prefix
  shift 3
  case "$want" in
    fail)   [ "$rc" -ne 0 ] || ok=0; grep -q '^FAIL existing tests:' <<<"$out" || ok=0; prefix=FAIL ;;
    pass)   [ "$rc" -eq 0 ] || ok=0; grep -q '^ok existing tests:' <<<"$out" || ok=0
            ! grep -q '^FAIL' <<<"$out" || ok=0; prefix=FAIL ;;
    agreed) [ "$rc" -eq 0 ] || ok=0; grep -q '^ok existing tests:.*agreed by label' <<<"$out" || ok=0
            ! grep -q '^FAIL' <<<"$out" || ok=0; prefix=agreed ;;
  esac
  for arg in "$@"; do
    case "$arg" in
      !*) id="${arg#!}"; ! grep -qF -- "$id" <<<"$out" || ok=0 ;;
      *)  kind="${arg%%:*}"; id="${arg#*:}"
          grep "^$prefix $kind " <<<"$out" | grep -qF -- "$id" || ok=0 ;;
    esac
  done
  if [ $ok -eq 1 ]; then
    echo "ok   $ac $label"
  else
    echo "FAIL $ac $label (exit $rc)"; sed 's/^/       | /' <<<"$out"; fail=1
  fi
}
