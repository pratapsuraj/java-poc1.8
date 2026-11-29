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
