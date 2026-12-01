# SBM-14 Replace the frozen-list test check with a lasting one

Card: SBM-14 on Relay (project SBM). Slice of SBM-6, split by a person (SBM-6 "split of SBM-6, agreed"; SBM-13 is the other slice, the run-order fix without its AC4). Branch `card/SBM-14`, from `main` at fef951a. Related risks: SBM-12 (each card adds a no-test-file-change check that fails the next card), SBM-8 (SBM-2's no-change check). SBM-6's detail: `docs/cards/SBM-6.md` on `card/SBM-6`, pull request #8.

## Assess, the card lead, 2026-11-29

### What the card asks

The person's instruction on SBM-6 (its last "Reply from the person"): drop the frozen-list AC4 check at `RunOrderAcceptanceTest.java:139` (on `card/SBM-6`; compares every existing `@Test` method with SHA-256 hashes frozen at `main` 5a91d26 in `SBM-6-existing-test-methods.txt`), keep only checks that guard behaviour, so a later card can legitimately edit an existing test; and fix the matcher at line 334 (only sees lines that start with `@Test`, so `@org.junit.Test` or `@Ignore @Test` on one line are not listed). The frozen-list check is not on `main` and not on `card/SBM-13`; it lives only on `card/SBM-6`. So this card builds the lasting check new, it does not edit an existing one on `main`.

### Where the application sits

| What | Value |
|---|---|
| Folders the change lands in | `.github/workflows/ci.yml` (one new step or job) and a new check under `.github/acceptance/SBM-14/` or a test under `workflow-app/src/test/`; reads the test sources of `common/`, `spark-job/`, `workflow-app/` (and possibly `ui/src/**/*.spec.ts`) |
| Test command (the pipeline's) | `mvn -B clean test -Dsurefire.rerunFailingTestsCount=2 -Dsurefire.runOrder=alphabetical` from the repository root, JDK 8 (`ci.yml`, job `java`); acceptance scripts run as `bash .github/acceptance/...` in jobs `acceptance`, `ac4`, `sbm7-acceptance` |
| UI | `ui/`, `npx ng test --watch=false --browsers=ChromeHeadless`; untouched unless the check covers UI specs (Plan item 3) |
| Local JDK | Corretto 1.8.0_512, Maven 3.9.16, Windows 11 |

### Baseline (before any change)

- Pipeline on `main` fef951a, run 46216362627 (https://github.com/pratapsuraj/java-poc1.8/actions/runs/46216362627), success: Java `common` 33/0/0, `spark-job` 7/0/2 skipped, `workflow-app` 41/0/0: **81 run, 79 pass, 0 fail, 2 skipped** (the HBase tests). Same in `sbm7-acceptance`.
- Local, same command at fef951a: `common` 33/0/0, `spark-job` 7/0/2 skipped, `workflow-app` 41/0/0, **81 run, 79 pass, 0 fail, 2 skipped**, BUILD SUCCESS. Log: `C:\Work\javapoc1.8-programme\.prime\tmp\SBM-14\baseline-fef951a.log`.

### Change map

- Today's guards on existing tests:
  - `main`: SBM-7's `.github/acceptance/SBM-7/AC4_existing_tests_unchanged_and_versions_unchanged.sh` fails any pull request that modifies, deletes or renames a file under `*/src/test/*` or `ui/src/*.spec.ts` (file level), plus Java 8 / EMR 5.36 version checks. Called from `ci.yml` job `sbm7-acceptance`, last step.
  - `card/SBM-13` (and `card/SBM-6`) trim that script to its version checks (person's answers SBM-Q23, SBM-Q25). Once SBM-13 merges, `main` has no guard on existing test steps at all; this card supplies the lasting one.
  - SBM-2's `ac4` job (`AC4_passes_running_every_existing_test.sh`) fails when more than the 2 HBase tests are skipped, which catches an added `@Ignore`.
- Entry points: `ci.yml` (jobs `acceptance`, `sbm7-acceptance`), the pull request's base (`github.base_ref`, checked out with `fetch-depth: 0`), the pull request's labels or reviews if agreement is read from GitHub (Plan item 2).
- 81 existing test methods (Java and Scala) in 19 files across three modules (`git grep -c @Test -- '*/src/test/*'`).
- No production code changes.

### What the change would really do: past cards against a method-level check

The card keeps behaviour (no product code changes), so the useful side-by-side is the check itself, old guard against a lasting one, over the real changes this programme has made. Probe: `methods_diff.py` (a prototype matcher: any `@Test`, `@org.junit.Test`, other annotations on the same line, method to its closing brace, comments and whitespace ignored), base against head per card. Scripts and output: `C:\Work\javapoc1.8-programme\.prime\tmp\SBM-14\` (`methods_diff.py`, `sbs-SBM-5.txt`, `sbs-SBM-6.txt`, `sbs-SBM-7.txt`, `sbs-SBM-13.txt`, `probe_sensitivity.py`, `probe-sensitivity.txt`).

Inputs: 4 card changes (SBM-5 and SBM-7 merges, SBM-6 and SBM-13 branches against `main`). Differences between the file-level guard and a method-level one: 1 group.

1. **Set-up changes allowed by a person.** SBM-6 and SBM-13 modify five existing test files (`BatchControllerTest`, `BatchControllerUploadTest`, `SalesBatchProcessTest`, `TestInfraConfig`, `WorkflowServerTest`), set-up and fields only. The file-level guard fails both (it did, SBM-Q23); the method-level probe finds **0 of 17** test methods in those files changed and passes. SBM-5 and SBM-7 change no existing test file; both guards pass.

Sensitivity of the probe on `SalesBatchProcessTest` (7 methods found): a changed assertion, `@org.junit.Ignore @Test` on one line, `@org.junit.Test`, and a removed `@Test` are each seen; a whitespace-only change is not. So a method-level check sees the edits the line-334 matcher missed, and lets through the set-up changes a person allowed.

### Change readiness

`prime:change-readiness` could not run: its `change.py` does not parse on this machine's Python 3.11.9 (f-string with a backslash, line 812; needs 3.12), the same gap as SBM-6. Judged by hand on its rules: pipeline and test-support code only; no product code; the covering check is the pipeline itself plus a sensitivity check on the new guard; reversible by one commit. Verdict: **proceed with review**.

### Slice

One slice a person can try: "open a pull request that changes an existing test's assertion and the pipeline goes red naming the method; change only set-up code, or get a person's agreement, and it goes green". Small: one check (about 150 lines) and one pipeline step, within the programme's slice limits (`.prime/facts.md`). A person already agreed the split that made this card. Not split further.

Order with SBM-13: independent branches from `main`. If this card does not touch SBM-7's script, the two do not conflict; whichever merges second leaves `main` with SBM-7's version checks plus this lasting guard.

### Decisions for Plan, with proposed defaults

1. **What "unchanged" means.** Default: per pull request, every `@Test` method (Java, Scala) that exists on the base keeps its text (comments and whitespace ignored) and is not removed; set-up methods, fields, helpers and new tests are free. Alternative: SBM-6's frozen list kept, renewed by each card that has leave (the blind reviewer's objection stands).
2. **How a person's agreement is given.** Default: a pull request label (for example `existing-tests-changed-agreed`) that a person adds; the check names each changed method and passes only with the label. Alternatives: a person's approving review; or a file listing the agreed methods in the pull request (an agent could write it, so weaker).
3. **Scope.** Default: Java and Scala tests in the three modules, as SBM-6's AC4; UI `*.spec.ts` left to SBM-7's file-level check until SBM-13 trims it, then uncovered (note for the person). Alternative: include UI `it(...)` blocks now.
4. **Where it runs.** Default: a bash-plus-small-script step in the `acceptance` job (no Maven needed, pull requests only, base `origin/${{ github.base_ref }}`); this card leaves SBM-7's script alone so it does not conflict with SBM-13.

### Exit criteria

| Criterion | How it holds |
|---|---|
| The card's branch exists and is linked from the card | `card/SBM-14` pushed to origin from `main` fef951a, linked on the card (branch link). |
| The application's folder and its own test command are on the card | "Where the application sits" above. |
| How many tests pass before the change | 79 of 81, 2 skipped (pipeline run 46216362627; local run above). |
| One slice a person can try, or a person agreed its slices | One slice (above); the split that made it was a person's. |

Standing answers used: SA-2 (existing tests stay unchanged: this card's whole subject), SA-3 (tool choice and the change-readiness gap recorded here, not asked).

## Plan, the card lead, 2026-11-29

Question SBM-Q26 asked on the card (criteria, how a person agrees, UI spec tests), defaults from "Decisions for Plan" above; the card waits in Plan. Assess items 1 and 4 are folded into the proposed criteria and the design; they are not asked separately.

### Checkpoint (superseded by the section below)

- Learned: the frozen-list check exists only on `card/SBM-6`; `main` guards existing tests with SBM-7's file-level script, which SBM-13 trims. A method-level base-against-head check passes every past card and sees the edits the line-334 matcher missed (probe in `.prime/tmp/SBM-14/`).

## Plan, the card lead, 2026-11-30

### Criteria (the person's, SBM-Q26, answered 2026-11-30 with the defaults; copied word for word onto the card's description)

- AC1 A pull request that changes, removes or ignores an existing Java or Scala test, however annotated, fails the pipeline naming each.
- AC2 Set-up, helper or new-test changes pass.
- AC3 With a person's agreement such a change passes.
- AC4 Existing tests unchanged and pass; new ones pass.

Item 2 (how a person agrees): a label a person adds to the pull request. Item 3 (UI spec tests): left out; once SBM-13 lands the UI `*.spec.ts` files have no guard on existing tests (recorded here for the person, not built).

### Design

One check, `existing_tests_guard.py` (Python 3, standard library only, runs on 3.8 and later: the runner's 3.12 and this machine's 3.11), in `.github/acceptance/SBM-14/`, run by a new workflow on pull requests.

1. **Inputs.** `existing_tests_guard.py --base <rev> --head <rev> [--agreed]`. It reads, at both revisions, every file under `*/src/test/java/**/*.java` and `*/src/test/scala/**/*.scala` with `git show` (no checkout). On a pull request the base is `git merge-base origin/<base_ref> HEAD`.
2. **What a test is.** A member carrying an annotation whose last name part is exactly `Test`, written any way: `@Test`, `@Test(timeout = 180000)`, `@org.junit.Test`, `@org.junit.jupiter.api.Test`, on its own line or after other annotations on the same line, before `def` (Scala) or a Java method. Not `@TestConfiguration`, `@TestPropertySource` and the like. Comments are removed first and strings are kept (Java `"..."`, `'.'`; Scala `"""..."""` too), so an `@Test` inside a comment or string is not a test.
3. **A test's text.** From the start of its whole annotation and modifier block (annotations on earlier lines count, so `@Ignore` on the line above `@Test` is part of the test) to the end of its body: a braced body to its matching brace; a Scala expression body (`@Test def x(): Unit = assertRejected(...)`, three tests in `SalesAggregatorUsageTest`) to the start of the next member or the class's closing brace. Compared with all whitespace and comments removed. (The Assess probe took the next `{` for expression bodies; that is the bug this rule fixes.)
4. **Identity.** `package.Class#method` (with the enclosing class name, so a file moved without renaming the class still matches; a renamed class or method counts as removed). A nested class is `Outer$Inner`. A name appearing twice in one class (overloads) is keyed with its order of appearance. In Scala, `'` opens a character literal only in the forms `'x'` and `'\x'` (a Scala 2 symbol such as `'foo` is not a quote), so it cannot swallow the rest of the file.
5. **Findings, each named on its own line** as `FAIL changed|removed|ignored <path> <Class#method>`:
   - ignored: `@Ignore` or `@Disabled` (any spelling) added to the test or to the class holding it (class-level annotations of classes with existing tests are compared too);
   - changed: otherwise, the test's text differs (body, its own annotations, `@Test(timeout=...)` changed);
   - removed: on the base, not on the head (file deleted, method deleted, `@Test` taken off).
   Anything else is free: set-up methods (`@Before`, `@BeforeClass`, `@After`...), fields, helpers, imports, new tests, new files (AC2).
6. **Agreement (AC3).** With `--agreed` the same findings are printed as `agreed ...` and the exit is 0; without, any finding exits 1. Every run ends with one summary line: `ok|FAIL existing tests: N on base, N changed, N removed, N ignored[, agreed by label]`.
7. **Pipeline.** New workflow `.github/workflows/existing-tests.yml`, so that adding a label re-runs only this check, not the Maven and UI jobs: `on: pull_request: types [opened, synchronize, reopened, labeled, unlabeled]`; `permissions: contents read, issues read, pull-requests read`; checkout with `fetch-depth: 0`; `concurrency: existing-tests-<pull request number>, cancel-in-progress` so a label added mid-run leaves only the newest result. The checkout of a pull request is GitHub's merge commit, so `merge-base origin/<base_ref> HEAD` is the base tip and a test changed on `main` after the branch forked is not blamed on the pull request. One step works out agreement: the pull request carries label `existing-tests-change-agreed` **and** the last `labeled` event for it (`gh api --paginate repos/$REPO/issues/$N/events`) was by an account of type `User`, not a bot or the Actions token; then runs the guard with `--agreed` or without. Not on push to `main` (agreement lives on a pull request; a push to `main` comes from a merged pull request already checked). The label is created in the repository in Build (`gh label create`), which is not an agreement.
8. **Acceptance job.** `sbm14-acceptance` in `ci.yml`, like SBM-7's: runs `.github/acceptance/SBM-14/AC1_...sh` to `AC4_...sh`. AC1 to AC3 build throwaway git repositories under `$RUNNER_TEMP` (or `mktemp -d`) from a fixture base (a Java test class with set-up, helper and `@Test` methods; a Scala class with braced and one-line tests) and a head per case, and run the guard on them. AC4 reads this card's own pull request: the guard on base against `HEAD` reports 0 changed, removed or ignored, and the `java` and `ac4` jobs (every existing test passes, at most the 2 HBase tests skipped) are the rest.
9. **Left alone.** SBM-7's file-level script and its `ci.yml` step (SBM-13 trims it; touching it here would make the two branches conflict). No product code, no existing test file.

### Roadmap

1. **Test design.** Fixtures and `AC1_..._fails_naming_each.sh`, `AC2_..._set_up_helper_or_new_test_changes_pass.sh`, `AC3_..._with_agreement_passes.sh`, `AC4_..._existing_tests_unchanged_and_pass.sh` in `.github/acceptance/SBM-14/`; the `sbm14-acceptance` job in `ci.yml`. AC1 cases, one per finding: changed assertion (Java), changed one-line Scala test, `@Ignore` on the line above, `@org.junit.Ignore @Test` on one line, `@org.junit.Test` changed, `@Test` removed, method deleted, file deleted, class-level `@Ignore`; each must name its `Class#method`. AC2 cases: `@Before` changed, field and helper changed, import added, new test added, new test file, whitespace and comment only. Commit, draft pull request, pipeline red (guard missing).
2. **Build the guard** (design 1 to 6), until AC1 to AC3 pass locally (`bash .github/acceptance/SBM-14/AC*.sh`, Git Bash).
3. **Workflow** `existing-tests.yml` (design 7) and the label; pipeline on the pull request green, the guard's own run on it reporting 0 findings (AC4).
4. **Proof beyond the fixtures.** Run the guard over the four past cards (SBM-5, SBM-6, SBM-7, SBM-13) as Assess did, expecting 0 findings on each; a sensitivity check (break the annotation-block rule and the Scala expression-body rule in a scratch copy, AC1 must go red). Results into the card file.
5. **Card file**, ready for review.

### Decisions I took, and why

- Separate workflow for the live guard, so adding the label re-runs one short job instead of the whole Maven and UI build, and SBM-2's AC1 check on `ci.yml`'s triggers is untouched.
- Python, standard library: the check parses text; bash would be fragile, and a Maven module would make the check wait on a build.
- Set-up and helper changes pass even though they can change what a test does: AC2 says so. A set-up change that makes tests skip is still caught by SBM-2's `ac4` job (at most 2 skipped).
- Standing answers used: SA-2 (existing tests stay unchanged), SA-3 (tooling chosen here, not asked).

### Review of the design

A helper with fresh context could not be started from this session: the run gives the card lead no subagent tool, and starting a separate `claude -p` reviewer needs a person's approval the run cannot give. Recorded as a gap; the blind reviewer at Review reads the built change cold. In its place the card lead read the design against the criteria, the pipeline and the tests on `main`, case by case. Findings and how each is resolved:

1. Scala symbol literals (`'foo`) would be read as an unclosed character literal and hide later tests. Resolved: design 4.
2. Nested test classes had no identity. Resolved: design 4 (`Outer$Inner`).
3. The issue events list is paged; the last `labeled` event could sit on page two. Resolved: design 7 (`--paginate`).
4. A label added while a run is going could leave a stale red run beside a green one. Resolved: design 7 (concurrency per pull request).
5. The merge checkout: comparing against the branch point instead of the base tip would blame the pull request for tests `main` changed since. Resolved: design 7 explains why `merge-base origin/<base_ref> HEAD` on the merge commit is the base tip.
6. A test hidden by renaming its class or file so Surefire no longer runs it, or by a Surefire exclude in a pom. Answered: a renamed class is "removed" (design 4); a pom exclude leaves an existing class without a report, which SBM-2's `ac4` job already fails.
7. A set-up change that makes tests skip (an `Assume` in `@Before`). Answered: allowed by AC2 as set-up; SBM-2's `ac4` job fails it past 2 skipped.
8. Who adds the label. Answered: see gaps; raised as a risk.

### Gaps recorded for the person

- **Who adds the label.** The check can tell a person's account from a bot or the Actions token, but not a person from an agent driving that person's own `gh` login, which is how agents work here (solo mode). Keeping agents from adding `existing-tests-change-agreed` is Prime's guard's job, outside this card; raised as a risk on the card.
- **A label stays on.** Once added, the label also covers changes pushed after it. The guard prints the methods it agreed on every run, so the person can see what the label covers.
- **Until SBM-13 merges**, `main` still runs SBM-7's file-level step, which fails any change to an existing test file, set-up included; AC2's pass shows in the real pipeline only after that.
- **UI spec tests** unguarded once SBM-13 lands (the person's answer, item 3).

## Test design, the card lead, 2026-11-30

Acceptance tests in `.github/acceptance/SBM-14/`, one script per criterion, each name starting with its number, run by the new `sbm14-acceptance` job in `ci.yml`:

| Criterion | Script | What it checks |
|---|---|---|
| AC1 | `AC1_changed_removed_or_ignored_existing_test_fails_naming_each.sh` | 15 cases on throwaway repositories built from `fixtures/` (Java and Scala; `@Test`, `@Test(timeout)`, `@org.junit.Test`, nested class, `@Ignore` above, inline and on the class, `@Test` taken off, method and file deleted, one-line, braced and last Scala tests, three findings at once). Each must exit non-zero, end `FAIL existing tests:`, and name each test as `FAIL <changed\|removed\|ignored> <path> package.Class#method`; the one-line Scala cases also check the neighbouring tests are not named. |
| AC2 | `AC2_set_up_helper_or_new_test_changes_pass.sh` | 9 cases: `@Before`, helper, field and import, new test in an existing class, new file, whitespace and comments (with an `@Test` inside a comment), Scala set-up and symbol literal, new Scala test at the class's end, all at once. Each must exit 0 with `ok existing tests:` and no FAIL line. |
| AC3 | `AC3_with_a_persons_agreement_such_a_change_passes.sh` | With `--agreed`, changed, removed and ignored tests pass and are each named as `agreed ...`; without it the same change fails. Then `existing-tests.yml`: runs on pull requests, re-runs on `labeled` and `unlabeled`, reads `existing-tests-change-agreed`, checks the labeller through the issue events and a `User` account, and passes `--agreed` to the guard. |
| AC4 | `AC4_existing_tests_unchanged_and_pass_new_ones_pass.sh` | The guard on this repository, base against `HEAD`: `0 changed, 0 removed, 0 ignored` with at least one test on the base; `ci.yml` runs `mvn -B clean test`, SBM-2's every-existing-test check and AC1 to AC3. |

The fixtures end in `.txt` so Maven, SBM-2's `ac4` job (which lists `*/src/test/java/*.java` holding `@Test`) and the real guard never take them for tests of this repository; `.gitattributes` keeps them LF so the `sed` edits match on Windows too.

Local run before any build (Git Bash, Python 3.11): AC1 fails all 15 cases, the guard `existing_tests_guard.py` does not exist yet (exit 2, "can't open file").

Pipeline on aceb2b1 (run 46378902999, https://github.com/pratapsuraj/java-poc1.8/actions/runs/46378902999): `sbm14-acceptance` red in all four steps, each for the missing guard (`python3: can't open file .../existing_tests_guard.py`); `java`, `ui`, `acceptance`, `ac4` green. Draft pull request #11, https://github.com/pratapsuraj/java-poc1.8/pull/11.

Gap: no fresh-context helper for this stage either (same reason as Plan); the acceptance tests were checked against the person's criteria by the card lead.

## Build, the card lead, 2026-11-30

Built `.github/acceptance/SBM-14/existing_tests_guard.py` (design 1 to 6, plus `--repo` to run it on another repository) and `.github/workflows/existing-tests.yml` (design 7). Created the label `existing-tests-change-agreed` in the repository (creating it is not agreeing; only a person adds it to a pull request). The acceptance tests are unchanged since aceb2b1.

### Local results (Git Bash, Python 3.11)

- AC1 15 of 15, AC2 9 of 9, AC3 13 of 13 (5 guard cases, 8 workflow checks). AC4 runs in the pipeline (it needs the checkout as the current folder).
- The guard on this branch against `origin/main`: `ok existing tests: 81 on base, 0 changed, 0 removed, 0 ignored` (81 matches the method count in Assess).

### Past cards through the guard

| Change | Base, head | Result |
|---|---|---|
| SBM-5 (pull request #7) | `0ba05f1^1`, `0ba05f1` | 67 on base, 0 changed, 0 removed, 0 ignored |
| SBM-7 (pull request #9) | `fef951a^1`, `fef951a` | 81 on base, 0, 0, 0 |
| SBM-6 branch (set-up changes a person allowed) | `fef951a`, `origin/card/SBM-6` | 81 on base, 0, 0, 0 |
| SBM-13 branch (same) | `fef951a`, `origin/card/SBM-13` | 81 on base, 0, 0, 0 |

As in Assess: the guard passes every past change, including the two the file-level check failed for set-up changes a person allowed.

### Sensitivity

Scratch copies in `C:\Work\javapoc1.8-programme\.prime\tmp\SBM-14\sens1\`, each with one rule broken, AC1 and AC2 run against them:

1. Annotation block not extended to the lines above `@Test`: AC1 goes red on "@Ignore added on the line above @Test" and "@Ignore added on the class" (both pass, exit 0). The rest stay green.
2. Scala expression bodies end at the next `{` (the Assess probe's rule): AC1 goes red on "changed braced Scala test" and "changed last one-line Scala test before the class's end". AC2 stays green.

So the tests see each rule the design adds over the Assess probe.

### Pipeline on 3412061

- `ci` run 46380402633 (https://github.com/pratapsuraj/java-poc1.8/actions/runs/46380402633), success: `sbm14-acceptance` AC1 to AC4 green (AC4: `81 on base, 0 changed, 0 removed, 0 ignored`); `ac4` Java 81 run, 0 failed, 0 errors, 2 skipped (the HBase tests), UI 25 of 25; `java`, `ui`, `acceptance`, `sbm7-acceptance` green.
- `existing-tests` run 46380402798 (https://github.com/pratapsuraj/java-poc1.8/actions/runs/46380402798), success: the guard on this pull request, no label, `81 on base, 0 changed, 0 removed, 0 ignored`.
- Acceptance tests unchanged since aceb2b1 (`git diff --stat aceb2b1 HEAD`: only the guard, the workflow and this file).

### Exit criteria

| Criterion | How it holds |
|---|---|
| The pipeline on the latest commit passes, the acceptance tests unchanged | The runs above (and the same on the commit that adds this section; see the pull request's checks). |
| The pull request is ready for review | #11 marked ready. |

### Not shown in a real pipeline, for Verify

- The label path end to end (a person adds `existing-tests-change-agreed`, the `existing-tests` run re-runs and passes a change AC1 would fail) needs a person to add the label, which an agent must not do. AC3 proves the guard's half on fixtures and the workflow's wiring by reading it. Verify can show it on a throwaway pull request that changes an assertion: red without the label, green after a person adds it.
- Until SBM-13 merges, SBM-7's file-level step on `main` still fails any change to an existing test file, set-up included.

## Build (after blind review), the card lead, 2026-11-30

The blind reviewer sent the card back with two findings (comment on the card, 10:14). Both fixed; the acceptance tests are unchanged since aceb2b1.

### Finding 1: whitespace inside a string literal was ignored

`existing_tests_guard.py` stripped every whitespace character from a test's text, literals included, so `"Hello World"` to `"HelloWorld"` passed. Now `strip()` also returns which characters belong to a string or character literal, and `normalize()` keeps whitespace inside literals as it is. Outside literals whitespace is dropped, or kept as one space between two word characters (so `a b` and `ab` no longer compare equal either).

### Finding 2: a pull request could switch the guard off by editing it

- The guard names a change or removal of its own files (`existing_tests_guard.py`, `existing-tests.yml`) as `FAIL guard <path>`, which needs the same agreement label as a changed test. Adding them (this pull request) is free.
- The workflow runs the guard script from the base branch, not the pull request's copy (it falls back to the pull request's copy only while the base has none, which is this pull request).
- The workflow also runs on `pull_request_target`, which GitHub takes from the base branch, so a pull request that edits or deletes `existing-tests.yml` still meets the base's workflow and the base's script, which fails it. That run never runs or builds the pull request's code (it reads blobs with git), does not keep the token in the checkout, and its token is read-only. On this pull request it does not run yet: the base has no workflow until this merges.

### Proof

- AC1 15 of 15, AC2 9 of 9, AC3 13 of 13 locally on the fixed guard; the guard on this branch against `fef951a` (merge-base with `main`): `ok existing tests: 81 on base, 0 changed, 0 removed, 0 ignored`.
- Scratch check of both findings, `C:\Work\javapoc1.8-programme\.prime\tmp\SBM-14\review_fixes_check.sh` (10 cases: space removed or added inside a string, a char literal changed, layout outside strings, the script edited or deleted, the workflow edited or deleted, the same with agreement, another workflow edited): 10 of 10 on the fixed guard.
- Sensitivity: the same check on the guard at a5327dc fails 7 of 10 (both string-space cases and all five guard-file cases pass there, exit 0), so the check sees both fixes.
- Pipeline on the new commit: see the pull request's checks; run links in the done comment.

### Gaps

- A pull request can still change `ci.yml` and drop the `sbm14-acceptance` job; that is the acceptance tests, guarded by the review, not by this guard.
- The `pull_request_target` path is shown only after merge. Verify can show it on a throwaway pull request that deletes `existing-tests.yml`: the base's run fails, naming it.
- AC4 calls the guard without the label, so a later pull request a person agreed to (or one that edits the guard) turns AC4 red. That was so before the review too; a later card that edits the guard updates AC4 with a person's agreement.

## Build (after second blind review), the card lead, 2026-12-01

The second blind review (comment on the card, 2026-11-30 11:26) sent the card back with two findings in `.github/workflows/existing-tests.yml`. Both fixed; only that workflow and this file change, the acceptance tests and the guard script are unchanged.

### Finding 1: the label outlived the commit it was given for

Agreement now covers the commit it was given on:

- A new job `agreement` decides it, and is the only job with a write token (`issues: write`, `pull-requests: write`), used only to take the label off. It checks nothing out and runs nothing from the pull request. The guard job stays read-only.
- On `synchronize` (a push) or `reopened` with the label on, the job removes the label and does not count it; the run says a person adds it again to agree to the new commit.
- The label is read from the pull request as it is now (`issues/N/labels`), not from the event's payload, and counts only if the run's commit (`github.event.pull_request.head.sha`) is still the pull request's head, so re-running an old `labeled` run after a push does not count it.
- The `User`-account check on the last `labeled` event stays.
- The `pull_request_target` run checks the event's head commit, not whatever `refs/pull/N/head` points to when it runs.

Why not the reviewer's other option (label counts only if added after the head commit's date): a commit's date is written by whoever makes the commit, so it can be set to any time.

### Finding 2: the `pull_request_target` fetch had no credentials

The fetch of `refs/pull/N/head` now passes the run's read-only token for that one command (`git -c http.https://github.com/.extraheader=AUTHORIZATION: basic ...`), as `actions/checkout` does, so it works on a private repository too; the checkout still keeps no token. The repository is public today (`gh repo view`: PUBLIC).

### Proof

- AC1 15 of 15, AC2 9 of 9, AC3 13 of 13 locally (Git Bash, Python 3.11; `C:\Work\javapoc1.8-programme\.prime\tmp\SBM-14\run_ac.sh`); the workflow parses as YAML with jobs `agreement` and `existing-tests`.
- Scratch check of the agreement step, `C:\Work\javapoc1.8-programme\.prime\tmp\SBM-14\agreement_check.sh` (runs the step's own script from the workflow with a fake `gh`; 7 cases: labelled by a person on the head, by a bot, no label, push after the label, reopened with the label, stale run after a push, label removed since the event). New workflow 7 of 7 (`agreement-new.txt`).
- Sensitivity: the same check on the workflow at c5298af fails 3 of 7 (`agreement-old.txt`): push after the label, reopened with the label and a stale run all count as agreed there, which is the reviewer's finding.
- Pipeline on the new commit: see the pull request's checks; run links in the done comment.

### Gaps

- The label removal, the stale-run check and the authenticated fetch run only on GitHub, and the `pull_request_target` path only after merge; what is shown here is the step's script on a fake `gh`. Verify can show it on a throwaway pull request: a person labels a changed assertion (green), then a push (label removed, red).
- In a pull request from a fork, the `pull_request` run's token is read-only and cannot remove the label; it still does not count it on a push, and once the guard is on `main` the `pull_request_target` run removes it. (Superseded by the section below: nothing is removed any more.)

## Build (after third blind review), the card lead, 2026-12-01

The third blind review (comment on the card, 2026-12-01 04:27) sent the card back with three findings. All three fixed; the acceptance tests are unchanged since aceb2b1 (`git diff --stat aceb2b1 HEAD` on the four scripts and the fixtures: empty).

### Finding 1: agreement could still outlive its commit (removal could be cancelled, or fail on a fork)

The label is no longer removed. It counts only if a person added it after the pull request's head became the run's commit, by GitHub's own clock, as the reviewer proposed:

- `run-name` now carries the action, the pull request and its head commit (`existing-tests <action> pr <N> <sha>`), so the agreement step can list this workflow's runs and find the latest `opened`, `synchronize` or `reopened` run for the pull request (of the run's own event kind). A run's record has no action field, and a `pull_request_target` run's `head_sha` is the base branch's, hence the name. On `pull_request_target` the name comes from the base branch's workflow, so a pull request cannot forge it.
- Agreement needs: the label on now; the run's commit still the head; that latest run is for the head commit (so a push that made no run, `[skip ci]`, is not missed); the label's last `labeled` event later than that run's `created_at` (both GitHub timestamps; a commit's own date is not used, since its author sets it); that event by a `User` account.
- A cancelled run still has its record and its time, so the cancel race in the finding no longer matters; with nothing removed, a fork's read-only token no longer matters either. The agreement job is now read-only (`actions`, `issues`, `pull-requests`, `contents`: read).
- After a push, a person takes the label off and adds it again; the run says so.

### Finding 2: non-UTF-8 bytes read as equal

`git()` decodes with `surrogateescape` instead of `replace`, so two different bytes that are not UTF-8 stay different; the summary prints with `backslashreplace` so such text cannot stop the guard.

### Finding 3: non-ASCII test paths were never guarded

`ls-tree` and `diff --name-status` now run with `-z` and are split on NUL, so a path is never quoted (`core.quotePath`) and a test file such as `CaféTest.java` is read.

### Proof

- AC1 15 of 15, AC2 9 of 9, AC3 13 of 13 locally (Git Bash, Python 3.11; `C:\Work\javapoc1.8-programme\.prime\tmp\SBM-14\run_ac.sh`); the workflow parses with jobs `agreement` and `existing-tests`; the guard on this branch against `fef951a` (merge-base with `main`): `ok existing tests: 81 on base, 0 changed, 0 removed, 0 ignored`.
- Agreement step, `C:\Work\javapoc1.8-programme\.prime\tmp\SBM-14\agreement_check3.sh` (the step's own script with a fake `gh`; 12 cases: labelled after the push, by a bot, no label, push after the label with its run cancelled, the same on a fork, reopened after the label, stale run, label removed, push with no run, force push back to an older commit, label added again after a push, label in the same second as the push). New workflow 12 of 12 (`agreement3-new.txt`). Sensitivity: the workflow at 2bfc4e1 fails 5 of 12 (`agreement3-old.txt`): the cancelled-run case (the reviewer's), reopened, no-run push, force push back and same-second all count as agreed there.
- Guard, `C:\Work\javapoc1.8-programme\.prime\tmp\SBM-14\review3_guard_check.sh` (non-ASCII path with a changed test, a change between two non-UTF-8 bytes, an unchanged non-UTF-8 test, an ASCII change): new guard 4 of 4 (`review3-new.txt`); the guard at 2bfc4e1 fails 2 of 4 (`review3-old.txt`): the non-ASCII file is not seen (`0 on base`) and the byte change passes.
- Pipeline on the new commit: see the pull request's checks; run links in the done comment.

### Gaps

- The runs listing, the timestamps and `run-name` are shown only on a fake `gh`; on GitHub they run on this pull request's `pull_request` runs, and the `pull_request_target` path only after merge. Verify can show it on a throwaway pull request: a person labels a changed assertion (green), then a push (red until a person removes and adds the label again).
- A push whose commit message holds `[skip ci]` makes no run of this workflow at all, so the check is missing rather than red; whether a missing check blocks merging is the repository's branch protection, outside this card.
