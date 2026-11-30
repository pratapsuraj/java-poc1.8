# SBM-13 Make the Java tests independent of run order (isolation fix)

Slice of card SBM-6, split by a person after six build/review cycles (SBM-6 is blocked: "Split into SBM-13 and SBM-14 ... person agreed"). This slice is SBM-6's former AC1 to AC3; the frozen-list AC4 check is left out and is card SBM-14's. Branch `card/SBM-13`, from `main` at fef951a. SBM-6's detail: `docs/cards/SBM-6.md` on branch `card/SBM-6`, pull request #8.

## Assess, the card lead, 2026-11-29

### Where the application sits

| What | Value |
|---|---|
| Application folder | `workflow-app/` (the order dependence); `common/` and `spark-job/` are in the same Maven build |
| Test command (the pipeline's, job `java`) | `mvn -B clean test -Dsurefire.rerunFailingTestsCount=2 -Dsurefire.runOrder=alphabetical`, repository root, JDK 8 |
| Also runs the tests | job `sbm7-acceptance`: `mvn -B package -Dsurefire.rerunFailingTestsCount=2 -Dsurefire.runOrder=alphabetical` |
| The failing pair | `mvn -B test -pl workflow-app -am -DfailIfNoTests=false -Dtest=WebConfigTest,SalesBatchProcessTest -Dsurefire.runOrder=reversealphabetical -Djava.io.tmpdir=<new empty folder>` |
| Local JDK | Corretto 1.8.0_512, Maven 3.9.16, Windows 11 |

### Baseline (before any change)

`mvn -B clean test -Dsurefire.rerunFailingTestsCount=2 -Dsurefire.runOrder=alphabetical` on `main` fef951a, fresh `java.io.tmpdir`: **81 run, 79 pass, 0 fail, 2 skipped** (the two HBase tests). `common` 33/0/0, `spark-job` 7/0/2, `workflow-app` 41/0/0. BUILD SUCCESS, no test passed only on a retry. Log: `C:\Work\javapoc1.8-programme\.prime\tmp\SBM-13\baseline-main.log`.

### What the change would really do: runs in other orders, today's main

Scripts are the commands above; logs in `C:\Work\javapoc1.8-programme\.prime\tmp\SBM-13\`. Inputs: 3 runs, each in a new empty temp folder. Differences from the baseline: 1 group.

1. **The order dependence is still on main.** `WebConfigTest` then `SalesBatchProcessTest`: `approvedBatchIsPublished` errors with `NoSuchFileException ...\tmpdir-pair\sales-batch-test-reports\report-20261113.csv` (`main-pair.log`). Same cause as SBM-6's Assess: the cached Spring context is built without `report.dir`.
- Not a difference: the whole `workflow-app` suite in reverse alphabetical order passes, 41/0/0 (`main-reverse.log`), because `WorkflowServerTest` runs first and sets `report.dir` JVM-wide. So reverse order alone does not show the fault; random orders that start the Spring classes with `WebConfigTest` or `DataControllerTest` do (SBM-6's AC2 picks such seeds).

### Change map

Everything is on `card/SBM-6` already (built, reviewed clean twice for this part, pipeline green on 5a164f4, run 46223247716). This slice carries it to `main` without the AC4 check:

- Carry, unchanged: `workflow-app/src/test/java/com/example/salesbatch/workflow/TestInfraConfig.java` (test context owns a fresh report folder, `publishDelegate` bean), set-up/clean-up changes in `BatchControllerTest`, `BatchControllerUploadTest`, `SalesBatchProcessTest`, `WorkflowServerTest`; `.github/scripts/java_run_order.py`; `ci.yml` (`java` and `sbm7-acceptance` jobs to `runOrder=random`, the run-order and no-retry step).
- Carry, cut: `RunOrderAcceptanceTest.java` keeps AC1 to AC3 and their helpers (lines 1-136, 165-277 on `card/SBM-6`); drop `AC4_existingTestStepsAndAssertionsAreUnchanged` (line 139), the `Fingerprints` class (lines 278 on) and `src/test/resources/acceptance/SBM-6-existing-test-methods.txt`.
- Not carried: the deletion of SBM-2's old `AC3_no_existing_source_test_or_build_file_changes.sh` (no longer run by the pipeline; deleting it is not this slice's).
- Open (Plan's question, item 3): SBM-7's `AC4_existing_tests_unchanged_and_versions_unchanged.sh` fails any pull request that changes an existing test file; this slice changes four. SBM-6 trimmed it by the person's answer SBM-Q23; its new comment names SBM-6's AC4 test, which this slice does not carry.
- Entry points: the test classes above, `TestInfraConfig`, `ci.yml`. No production code changes.

### Change readiness

`prime:change-readiness`'s script needs Python 3.12; this machine has 3.11.9 (same as SBM-6). Judged by hand on its rules: test code and pipeline only; the change has been built, reviewed and run green on `card/SBM-6`; the check that tells the difference exists (the failing pair above, SBM-6's AC2). Verdict: **proceed with review**.

### Slice

One slice a person can try: "the Java tests pass in any order on a clean machine, and the pipeline runs them in random order". A person agreed the split (SBM-6, SBM-13, SBM-14). Order: this slice first; SBM-14 then replaces the guard on existing tests.

### Decisions for Plan, with proposed defaults

1. **Criteria.** Default: SBM-6's AC1 to AC3 word for word, plus the rule that existing test classes change set-up and clean-up only (SBM-Q8, which the card's description repeats).
2. **How to build it.** Default: Test design commits `RunOrderAcceptanceTest` with AC1 to AC3 only (from `card/SBM-6`, AC4 parts removed) before any build; Build then brings over the rest of the change map. Pull request #8 is left to the person (close it, or keep it until SBM-14).
3. **SBM-7's "no existing test file changed" check.** Default: trim it as SBM-6 did (person's answer SBM-Q23), in its own commit, keeping the Java 8 and EMR version checks; its comment says existing test steps are guarded by review until SBM-14 lands. Alternative: keep it and merge with that job red.

### Exit criteria

- Branch exists and is linked: `card/SBM-13` pushed, linked on the card.
- Application folder and its test command: above.
- Tests passing before the change: 79 of 81, 2 skipped, 0 failed.
- One slice: yes, and a person agreed the split.

## Plan, the card lead, 2026-11-29

### Design

SBM-6's design, unchanged for this part (`docs/cards/SBM-6.md`, "Design" and "Design review", branch `card/SBM-6`): the test Spring context owns a new empty report folder (`TestInfraConfig` beans `testReportDir` and `publishDelegate`), the test classes drop the JVM-wide `report.dir` set-up, `SalesBatchProcessTest` empties the context's folder before each test, and the pipeline runs the tests in random order with a step that prints the order and fails on any test that passed only on a retry. The blind reviewer read it clean twice and the pipeline ran it green (run 46223247716). What this slice changes from it:

1. `RunOrderAcceptanceTest` without AC4: no `AC4_existingTestStepsAndAssertionsAreUnchanged`, no `Fingerprints` class, no `SBM-6-existing-test-methods.txt`. AC1 to AC3 and their helpers (child JVM, manifest-only classpath jar, risky-seed choice) as on `card/SBM-6` at e671d97.
2. SBM-7's `AC4_existing_tests_unchanged_and_versions_unchanged.sh`: trimmed as on SBM-6 (b7d6da3) if the person agrees (question item 3), its comment changed so it no longer names SBM-6's AC4 test.
3. SBM-2's old AC3 script stays (not run by the pipeline; deleting it is not this slice's).

### Roadmap

Test design:
1. Commit `workflow-app/src/test/java/com/example/salesbatch/workflow/RunOrderAcceptanceTest.java` (AC1 to AC3, from `card/SBM-6` with the AC4 parts removed) before any build. Open the draft pull request and link it.
2. Pipeline on that commit: AC2 fails (an order that starts the Spring classes with `WebConfigTest` or `DataControllerTest`, `NoSuchFileException`) and AC3 fails (`runOrder=alphabetical` in `ci.yml`). AC1 passes before the fix (kept behaviour: `WorkflowServerTest` runs first in reverse order, Assess's `main-reverse.log`); its sensitivity comes through AC2.

Build:
3. Take from `card/SBM-6`: `TestInfraConfig.java`, `BatchControllerTest.java`, `BatchControllerUploadTest.java`, `SalesBatchProcessTest.java`, `WorkflowServerTest.java`, `.github/scripts/java_run_order.py`; `ci.yml`'s `java` and `sbm7-acceptance` changes (without SBM-6's note about deleting SBM-2's script).
4. Item 3's answer on SBM-7's check, own commit.
5. Local: Assess's failing pair passes; `RunOrderAcceptanceTest` passes; full `mvn -B clean test -Dsurefire.runOrder=random` in a new temp folder: 81 existing tests plus 3 new, 2 HBase skipped.
6. Sensitivity: remove the `publishDelegate` bean and restore the `@BeforeClass` blocks, AC2 fails; put `runOrder=alphabetical` back, AC3 fails.
7. Set-up-only rule: `git diff main -- '*/src/test/*'` shows no change inside an existing `@Test` method.
8. Push; pipeline green; pull request ready.

### Decisions I took

- Carry the files from `card/SBM-6` rather than redesign: they are reviewed and green, and the split asked only for the AC4 check to go (SA-3).

### Design review

Gap: this session has no tool to start a helper with fresh context (as in SBM-6's sessions). The design is SBM-6's, which the blind reviewer read three times; its findings were all on AC4 and the retry step, and the last two reviews of the rest found nothing.

### Checkpoint

- Asked SBM-Q25 (criteria, carry SBM-6's fix, SBM-7's test-file check), defaults as in Assess's decisions. The card waits in Plan.
- Next, after the answer: copy the criteria word for word into the card's description, move to Ready for test design, then Test design per roadmap steps 1 and 2.

### The person's answer (SBM-Q25, 2026-11-29, all defaults)

Criteria, word for word, now also in the card's description:

- **AC1** Java tests pass in reverse alphabetical order from a temp folder free of earlier reports.
- **AC2** They pass in random order (three seeds) from such a folder.
- **AC3** The pipeline runs them in no fixed order and passes.
- Existing test classes change set-up and clean-up only.

Item 2: build by carrying SBM-6's reviewed, green fix and its AC1 to AC3 tests, without the frozen-list check; pull request #8 is the person's to close or keep. Item 3: trim SBM-7's `AC4_existing_tests_unchanged_and_versions_unchanged.sh` as on SBM-6 (b7d6da3), keeping its Java 8 and EMR version checks; its comment says existing test steps are guarded by review until SBM-14. Design item 2 and roadmap step 4 are settled by this.

### Exit criteria

- Numbered criteria written by a person: AC1 to AC3 and the set-up-only rule, the person's answer to SBM-Q25, in the card's description.
- Design and roadmap committed on `card/SBM-13`: sections "Design" and "Roadmap" above (41ca16d), and this section.
- Helper with fresh context read the design: **gap**, not met. This session (a workflow subagent) has no tool to start a helper, as in SBM-6's sessions. What stands in for it: the design is SBM-6's, which SBM-6's blind reviewer read three times, all findings resolved there (`docs/cards/SBM-6.md`, "Design review", branch `card/SBM-6`); the only change here is removing the AC4 check, which takes code out and adds none. The blind reviewer at Review reads the built change with fresh context.

## Test design, the card lead, 2026-11-29

### What I did

- Committed `workflow-app/src/test/java/com/example/salesbatch/workflow/RunOrderAcceptanceTest.java` (7ce5c31) before any build: SBM-6's file at e671d97 with `AC4_existingTestStepsAndAssertionsAreUnchanged`, the `Fingerprints` class and their four imports removed, and the class comment naming SBM-13 and SBM-Q25. `git diff --no-index` against SBM-6's file: 3 lines added (the comment, a section heading), 173 removed, nothing else changed. No test resource carried (`SBM-6-existing-test-methods.txt` is not on this branch).
- Draft pull request #10, linked on the card: https://github.com/pratapsuraj/java-poc1.8/pull/10

### Criteria and their tests

| Criterion | Test | Before the fix |
|---|---|---|
| AC1 reverse alphabetical, fresh temp folder | `AC1_javaTestsPassInReverseAlphabeticalOrderFromAFreshTempFolder` | passes (kept behaviour; `WorkflowServerTest` runs first in reverse order and sets `report.dir` JVM-wide, Assess's `main-reverse.log`). Its sensitivity comes through AC2, which runs the same child JVM in risky orders |
| AC2 random, three seeds, fresh temp folders | `AC2_javaTestsPassInRandomOrderForThreeSeedsFromFreshTempFolders` | fails: seeds 2, 3, 6 chosen; seed 2 order starts with `DataControllerTest`, `SalesBatchProcessTest.approvedBatchIsPublished` cannot find `report-20261113.csv` |
| AC3 pipeline in no fixed order | `AC3_pipelineRunsTheJavaTestsInNoFixedOrder` | fails: `ci.yml` runs `-Dsurefire.runOrder=alphabetical` |
| Existing test classes change set-up and clean-up only | no automated test in this slice (the frozen list is SBM-14's, SBM-Q25 item 3); checked at Build by `git diff main` on the four classes and by review | n/a |

### Proof

- Local, main's code with the new test (`mvn -B test -pl workflow-app -am -DfailIfNoTests=false -Dtest=RunOrderAcceptanceTest`, fresh temp folder): 3 run, AC2 and AC3 fail, AC1 passes. Log `C:\Work\javapoc1.8-programme\.prime\tmp\SBM-13\td-before-fix.log`.
- Pipeline on 7ce5c31, run 46278053709 (https://github.com/pratapsuraj/java-poc1.8/actions/runs/46278053709): job `java` fails with 44 run in `workflow-app`, 2 failures, AC2 and AC3 (each also failing its two reruns); every other test passes. `sbm7-acceptance` fails at its packaging step for the same two tests, and `ac4` (which needs every existing test to pass) fails after it; `ui` and `acceptance` pass. Log of the java job: `td-pipeline-java.log` beside the one above.

### Exit criteria

- Every criterion has an acceptance test whose name starts with its number: AC1 to AC3 yes; the set-up-only rule is unnumbered and is checked at Build and Review (above).
- Tests committed before any build, draft pull request linked: 7ce5c31, pull request #10.
- Pipeline on that commit shows the new tests failing: run 46278053709, AC2 and AC3 fail; AC1 passes before the fix by design (kept behaviour).

## Build, the card lead, 2026-11-29

### What I did

- e30a652: carried from `card/SBM-6` (e671d97), unchanged: `TestInfraConfig.java`, `BatchControllerTest.java`, `BatchControllerUploadTest.java`, `SalesBatchProcessTest.java`, `WorkflowServerTest.java`, `.github/scripts/java_run_order.py`; `ci.yml`'s `java` job (random order, log kept, run-order and no-retry step) and `sbm7-acceptance` (random order). SBM-6's edit to the comment about SBM-2's old script was not carried; that script stays.
- 7674d0b: SBM-7's `AC4_existing_tests_unchanged_and_versions_unchanged.sh` trimmed as on SBM-6 (SBM-Q25 item 3): the file-level check is gone, the Java 8 and EMR 5.36 checks stay, and the comment names SBM-13, SBM-Q25 and SBM-14 instead of SBM-6's AC4 test. Run locally: `ok AC4 Java 8 and EMR 5.36 versions unchanged`.
- Correction to Assess: five existing test files change, not four. `TestInfraConfig.java` already existed on main and gains the report-folder beans.

### Proof

| Criterion | Test | Result |
|---|---|---|
| AC1 | `AC1_javaTestsPassInReverseAlphabeticalOrderFromAFreshTempFolder` | passes, pipeline and local |
| AC2 | `AC2_javaTestsPassInRandomOrderForThreeSeedsFromFreshTempFolders` (seeds 2, 3, 6) | passes, pipeline and local; failed on 7ce5c31 before the fix |
| AC3 | `AC3_pipelineRunsTheJavaTestsInNoFixedOrder` | passes; the pipeline itself ran in random order and is green |
| Set-up and clean-up only | `git diff main` of the five existing test files | only `@BeforeClass`/`@Before` set-up blocks, imports and a field change; no `@Test` method touched. SBM-7's file-level guard is trimmed by the person's answer; review guards the rest until SBM-14 |

- Pipeline on 7674d0b, run 46278940466 (https://github.com/pratapsuraj/java-poc1.8/actions/runs/46278940466): every job passes (`java`, `sbm7-acceptance`, `ac4`, `ui`, `acceptance`). `java`: common 33/0/0, spark-job 7 run 2 skipped (HBase), workflow-app 44/0/0 (41 existing plus 3 new), BUILD SUCCESS; the run-order step prints the order and "Tests that passed only on a retry: None". Log `C:\Work\javapoc1.8-programme\.prime\tmp\SBM-13\build-pipeline-java.log`.
- Local, `mvn -B clean test -Dsurefire.runOrder=random`, fresh temp folder: same counts, BUILD SUCCESS (`build-full-random.log`). Assess's failing pair (`WebConfigTest` then `SalesBatchProcessTest`, fresh temp folder): 10/0/0 (`build-pair.log`).
- Sensitivity: the acceptance tests were run on main's code with the fix absent (Test design, 7ce5c31, run 46278053709): AC2 fails with the report not found, AC3 fails on `runOrder=alphabetical`. Removing the fix is exactly that state, so no separate copy was needed.
- Existing tests unchanged in behaviour: 81 existing tests run as at baseline (79 pass, 2 skipped), now in random order.

### Exit criteria

- Pipeline on the latest commit passes, acceptance tests unchanged since 7ce5c31: yes for 7674d0b; this card-file commit's run is read before the move (below).
- Pull request ready for review: #10.

## Verify, Verify, 2026-11-30

Source-blind: I read the card, this file's earlier sections, the pipeline's results and logs, the test reports, `ci.yml` only as a whole-file revert target, and the list of changed files; not the change's source. Scratch and logs: `C:\Work\javapoc1.8-programme\.prime\tmp\SBM-13\` (`verify-*`, `sens-*`).

### Criteria, tests and pipeline runs

Pull request #10, head c70b5d2 (the latest commit on `card/SBM-13` when read). Green run: 46280152967 (https://github.com/pratapsuraj/java-poc1.8/actions/runs/46280152967), all five jobs pass. Red run: 46278053709 (https://github.com/pratapsuraj/java-poc1.8/actions/runs/46278053709) on 7ce5c31, tests before the fix.

| Criterion | Test (`RunOrderAcceptanceTest`) | Red run 46278053709 | Green run 46280152967 |
|---|---|---|---|
| AC1 reverse alphabetical, fresh temp folder | `AC1_javaTestsPassInReverseAlphabeticalOrderFromAFreshTempFolder` | passed (kept behaviour, by design) | passed |
| AC2 random, three seeds, fresh temp folders | `AC2_javaTestsPassInRandomOrderForThreeSeedsFromFreshTempFolders` | failed (seed 2, report not found) | passed |
| AC3 pipeline in no fixed order | `AC3_pipelineRunsTheJavaTestsInNoFixedOrder` | failed (`runOrder=alphabetical`) | passed; the `java` job ran in random order (order printed) |
| Existing test classes change set-up and clean-up only | no test in this slice (SBM-14's); read by the blind reviewer | n/a | n/a |

The green run's test report (artifact `java-test-reports`) lists the three AC test cases with no failure, flaky or rerun entry; the run-order step prints "Tests that passed only on a retry: None". workflow-app 44/0/0, common 33/0/0, spark-job 7 run, 2 skipped (HBase).

### Side-by-side, main fef951a against head c70b5d2

Fresh clones, each run in a new empty `java.io.tmpdir`, `mvn -B clean test`, no retries, JDK Corretto 1.8.0_512 on Windows (platform charset Cp1252, locale en_IN). Script `verify-sbs.sh`, compare `compare.py`, summary `verify-sbs-summary.txt`.

| Run | Tests | Result |
|---|---|---|
| main, alphabetical | 81 | 79 pass, 2 skipped |
| head, alphabetical | 84 | 82 pass, 2 skipped |
| head, reverse alphabetical | 84 | 82 pass, 2 skipped |
| head, random | 84 | 82 pass, 2 skipped |
| main, alphabetical, ISO-8859-1 and Arabic (Egypt) locale | 81 | 79 pass, 2 skipped |
| head, random, ISO-8859-1 and Arabic (Egypt) locale | 84 | 82 pass, 2 skipped |

Differences, per test case and status: one group in every pair, the three new AC tests (absent on main, pass on head). Every existing test has the same status on both sides, in every order and environment. No production code changes (changed files: test classes under `src/test`, `ci.yml`, `.github/scripts/java_run_order.py`, SBM-7's check script, this file), so the built jars and the public API are the same code as main: the artifact and API sweeps have nothing to compare. No known-differences ledger is needed: the only difference is the new tests, which the criteria ask for.

### Sensitivity check

`prime-sensitivity` could not be run in this session (the plugin's scripts need a person's approval here); done by hand in fresh copies of head, recipes below.

| Mutant | Recipe | Test | Result |
|---|---|---|---|
| Fix removed | the five set-up files (`TestInfraConfig`, `BatchControllerTest`, `BatchControllerUploadTest`, `SalesBatchProcessTest`, `WorkflowServerTest`) back to main's (`git checkout fef951a -- ...`) | AC2 | KILLED: seed 2 fails (`sens-fix.log`); AC1 and AC3 pass, as expected |
| Fix removed, ordering change | as above, and `WorkflowServerTest` deleted so reverse order starts the Spring classes with `WebConfigTest` | AC1 | KILLED (`sens-ac1.log`) |
| Control for the line above | head with `WorkflowServerTest` deleted, fix kept | AC1 | passes (`sens-ctrl.log`): the kill is the fix's absence, not the deletion |
| Pipeline order fixed | `ci.yml` back to main's | AC3 | KILLED: "the Java test step does not run in random order" (`sens-ci.log`) |

Every acceptance test fails for at least one mutant. No mutation testing in this project.

### Verdicts

- This verifier: PASS. Every criterion's test passed in the pipeline on the latest commit, the side-by-side run agrees, the sensitivity check is done.
- Second verifier (Sonnet): **gap, not run**. This session (a workflow subagent) has no tool to start another agent, as in this card's earlier stages. It is recorded on the card's comment.

### Notes and gaps

- The blind reviewer's note stands: the AC child JVM passes a test that fails once then passes on retry, which the pipeline's step would catch. Not a criterion failure; this run saw no retried test.
- `ApprovalRaceAcceptanceTest` uses a fixed, uncleaned temp folder (older than this change, reviewer's note); it passed in every run here.
- The pipeline run on this card-file commit is read before the move.
- Pull request #8 is still the person's to close or keep.

### Exit criteria

- Every criterion's test passed in the pipeline on the latest commit: yes, run 46280152967 on c70b5d2; this commit's run read before the move.
- The evidence comment lists criterion, test, run and result, and links the red run: this section, linked from the comment, red run 46278053709.
