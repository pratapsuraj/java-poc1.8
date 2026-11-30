#!/usr/bin/env bash
# AC3 With a person's agreement such a change passes. Card SBM-14. The person agrees by adding the label
# existing-tests-change-agreed to the pull request (answer to SBM-Q26, item 2).
# Part 1: the guard, given the agreement, passes the changes AC1 fails and still names each one.
# Part 2: the pipeline turns the label, added by a person's account, into that agreement, and re-runs when it is added or removed.
. "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
C=com.example.fx.CalcTest
A=com.example.fx.AggTest
wf="${1:-.github/workflows/existing-tests.yml}"

e_changed() { sed -i 's/assertEquals(2, base + 1)/assertEquals(3, base + 1)/' "$J/CalcTest.java"; }
e_removed() { git rm -q "$J/OtherTest.java"; }
e_ignored() { sed -i 's/@Test def braced/@org.junit.Ignore @Test def braced/' "$S/AggTest.scala"; }
e_all()     { e_changed; e_removed; e_ignored; }

run_case agreed-changed e_changed --agreed; expect AC3 "agreed: changed test passes, named" agreed "changed:$C#addsOne"
run_case agreed-removed e_removed --agreed; expect AC3 "agreed: removed test passes, named" agreed "removed:com.example.fx.OtherTest#otherWorks"
run_case agreed-ignored e_ignored --agreed; expect AC3 "agreed: ignored test passes, named" agreed "ignored:$A#braced"
run_case agreed-all e_all --agreed;         expect AC3 "agreed: three findings pass, each named" agreed "changed:$C#addsOne" "removed:com.example.fx.OtherTest#otherWorks" "ignored:$A#braced"
run_case not-agreed e_all;                  expect AC3 "without the agreement the same change fails" fail "changed:$C#addsOne"

check() { # description, extended regex
  if grep -Eq -- "$2" "$wf" 2>/dev/null; then echo "ok   AC3 $1"; else echo "FAIL AC3 $1"; fail=1; fi
}
[ -f "$wf" ] || echo "FAIL AC3 $wf does not exist"
check "the guard runs on pull requests"                 '^[[:space:]]*pull_request:'
check "it re-runs when a label is added"                '\blabeled\b'
check "it re-runs when a label is removed"              '\bunlabeled\b'
check "it reads the label existing-tests-change-agreed" 'existing-tests-change-agreed'
check "it checks who added the label (a User account)"  'issues/.*/events'
check "it accepts only a person's account"              '"User"|User'
check "it passes the agreement to the guard"            'existing_tests_guard\.py.*--agreed|--agreed'
check "it runs the guard"                               'existing_tests_guard\.py'
exit $fail
