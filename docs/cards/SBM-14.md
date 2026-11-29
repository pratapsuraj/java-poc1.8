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

### Checkpoint

- Learned: the frozen-list check exists only on `card/SBM-6`; `main` guards existing tests with SBM-7's file-level script, which SBM-13 trims. A method-level base-against-head check passes every past card and sees the edits the line-334 matcher missed (probe in `.prime/tmp/SBM-14/`).
- Next, after the answer: copy the criteria onto the card's description word for word; write the design and a roadmap of five steps or fewer here (check as a script in `.github/acceptance/SBM-14/`, a step in the `acceptance` job, agreement read from the pull request); fresh-context helper reads it; then Test design.
