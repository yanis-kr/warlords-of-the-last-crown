# CI validation tiers and performance

## Current baseline evidence

- Original successful run [50117199172](https://github.com/yanis-kr/warlords-of-the-last-crown/actions/runs/50117199172) took about 20 minutes end to end; the reported browser work was about 17.5 minutes (roughly 88%) with Playwright running serially.
- Successful run [50127360965](https://github.com/yanis-kr/warlords-of-the-last-crown/actions/runs/50127360965) on the earlier main revision took 10:26 validation, including 8:53 for its combined browser suites; engine import/tests took 42 seconds, Godot/template installation 26 seconds, export 3 seconds and fixtures 1 second. This revision predated merged PR #379.
- Same-main serial comparison [50136467838](https://github.com/yanis-kr/warlords-of-the-last-crown/actions/runs/50136467838) completed successfully at the current base. It took 20:01 end to end and 20.0 runner minutes: 50 standard browser cases (47 passed, 3 skipped) in 11.1m, 10 startup-profile cases (7 passed, 3 skipped) in 1.8m, and 10 map-profile cases (5 passed, 5 skipped) in 4.3m. The browser job took 18:20. Godot install plus import/engine/export/fixtures took about 1:32. This includes merged #379 and is the valid before measurement.
- The first parallel workflow trial ran [50133118395](https://github.com/yanis-kr/warlords-of-the-last-crown/actions/runs/50133118395) in 9:37 total / 15.87 summed runner minutes, but was invalid as an acceptance benchmark: a Chromium profile project name was wrong, so Chromium profile and map acceptance did not run. WebKit completed. No coverage-equivalent speedup is claimed from that run.

## Test inventory and selection

The browser corpus is purpose-tagged by behavior, not classified by filename. Current Full coverage executes 25 standard cases in each of Chromium and WebKit (50 total); five startup/safe-area profiles and five responsive map profiles, each with two cases (10 cases per profile file). The completed baseline had 59 passes and 11 intentional skips across its 70 enumerated browser cases. Standard tests run with one worker against a per-job local server. Keep that limit: `tests/web/server.cjs` exposes mutable deployment/reset state for service-worker migration tests, so same-process parallel workers can affect each other's responses. The matrix uses four isolated jobs (Chromium/WebKit × standard/responsive), with one worker and a separate local server per runner. This overlaps profiles with standard cases without sharing mutable state.

The Godot runner is a monolithic engine acceptance suite and is not safely split by filename. It remains mandatory for every game-code tier and full on nightly/manual/major-risk changes. A new test file or any change under `tests/**` forces Full, ensuring tests cannot be added outside validation. No suite is removed from Full.

## Tier policy

| Tier | Trigger | Validation |
| --- | --- | --- |
| Fast | Every non-documentation PR update | Static/classifier checks, dependency readiness, Godot import/engine/save compatibility, one web export and deterministic fixtures, tagged startup/save/turn/combat/recruitment/transfer/navigation smoke in Chromium and WebKit, plus phone/tablet/desktop startup profiles. |
| Extended | A single, explicitly mapped presentation component | Fast plus matching tagged feature regressions and responsive smoke profiles. Responsive map profiles run for settlement and movement changes, where map hit-target and gesture evidence is relevant. |
| Full | Main, nightly, manual dispatch, tests/engine/contracts/save/assets/shared UI/CI/infrastructure, unknown files or multiple feature groups | Every existing automated engine and browser test, all configured Chromium and WebKit profiles, no grep or project filtering beyond the browser-specific matrix. |
| Docs | Only `docs/**` and the explicit top-level project documentation allowlist | Classifier tests and the aggregate; runtime jobs must be skipped. Mixed, empty, renamed/unknown or unrecognized path lists fail closed to Full. |

Feature mapping is deliberately small and explicit. Shared orchestration/layout, engine, scenes, assets, test, workflow, dependency, save, project configuration, unknown and cross-feature changes require Full. A mapping uncertainty must choose Full. Tests are selected by `@fast`, `@extended`, and feature tags such as `@combat`, `@settlement`, `@army`, `@movement`, `@reports`, and `@mobile`; selection is independent of spec filenames.

## Isolation, artifacts and merge safety

- Godot engine validation and web export/fixture generation start in parallel in isolated jobs. Each job imports assets independently; there is still exactly one web export and deterministic fixture package per commit. Each isolated browser job verifies the artifact's recorded SHA before testing. Main Pages deployment consumes the same validated export.
- The four Chromium/WebKit × standard/responsive jobs install/cache their own browser binaries and share only the immutable, commit-scoped build artifact. No browser sharding is performed against a shared mutable server. Extended map profiles are limited to settlement/movement paths; other feature groups receive their tagged regressions and responsive smoke coverage.
- Godot and Playwright caches affect setup only. Keys include the pinned Godot version, runner OS, browser and npm lockfile; cache misses never skip validation.
- Same-PR updates cancel only older runs for that PR. Main/manual production runs are not canceled in progress.
- `validate` is the single required aggregate. It checks exact results: Docs requires engine, export and browser jobs to be `skipped`; Fast/Extended/Full require engine validation, web export and all four browser matrix legs to be `success`; missing/unknown tiers or cancelled/failed jobs fail the gate.
- Scheduled Full keeps engine/export logs and Playwright diagnostics. On failure it creates or comments on a single open nightly regression issue and includes commits since the last successful main validation as candidates. Failure alone remains diagnostic. After owner confirmation, apply the `deploy-blocking` issue label; the main-branch Pages promotion job fails while any open issue has that label. Remove the label/close the issue only after the critical regression is resolved. The separate `release-blocking` label marks product-acceptance items (such as the owner's physical-device acceptance #463): it gates declaring a release product-ready, never Pages deployment for owner testing. This is a narrow production promotion gate; it does not block routine PR validation or alter the required `validate` status.
- Playwright retains screenshots and traces only for failed cases, allowing startup flakes to be diagnosed without adding retries or routine artifact volume.

## GitHub Actions benchmarks

| Measurement | Before | Tiered workflow, commit `7c1c67d` |
| --- | --- | --- |
| Latest-main Full wall / runner time | 20:01 / 20.00 min ([50136467838](https://github.com/yanis-kr/warlords-of-the-last-crown/actions/runs/50136467838)) | 10:39 / 25.20 min ([50148207813](https://github.com/yanis-kr/warlords-of-the-last-crown/actions/runs/50148207813)) |
| Fast wall median / runner median | No prior tier | 3:48 / 11.93 min across three successful dispatch runs ([50148245993](https://github.com/yanis-kr/warlords-of-the-last-crown/actions/runs/50148245993), [50149102770](https://github.com/yanis-kr/warlords-of-the-last-crown/actions/runs/50149102770), [50149942670](https://github.com/yanis-kr/warlords-of-the-last-crown/actions/runs/50149942670)); individual wall times 3:36, 3:48 and 3:54 |
| Extended settlement execution / runner time | No prior tier | 6:48 from first job start / 19.33 min ([50150129930](https://github.com/yanis-kr/warlords-of-the-last-crown/actions/runs/50150129930)); the run's end-to-end elapsed time was 9:44 because it waited 2:56 behind a previous manual run |

The Full wall time fell by 9:22 (46.8%) while summed runner time rose by 5.20 minutes (26.0%). Full retained all 70 browser test instances: Chromium standard 25 passed; WebKit standard 22 passed/3 expected skips; startup profiles 7 passed/3 expected skips; map profiles 5 passed/5 expected skips. Total: 59 passed, 11 existing project/browser skips. Engine validation and the single export both passed.

Each Fast run selected seven standard cases in each browser and startup smoke across the configured profiles: Chromium standard 7/7, WebKit standard 6 passed/1 expected skip, Chromium profiles 2 passed/2 project skips, and WebKit profiles 5 passed/1 project skip. All three Fast runs passed, with no retry policy enabled and no test failures.

The settlement Extended run passed its three tagged feature cases in each browser, alongside Fast smoke and responsive map acceptance. Chromium executed four map-profile instances (2 passed/2 expected skips); WebKit executed six (3 passed/3 expected skips). The active workflow time met the 5–8 minute target; the reported end-to-end time includes manual-run queueing.

On the seven-day baseline window, 32 successful PR validation runs on other branches had a median elapsed time of 11:34. If all 32 future runs were Fast, applying the 3:48 median implies an illustrative upper-bound saving of about 4.1 elapsed hours per week. If all were Extended at 6:48 active time, the comparable estimate is about 2.5 hours. Actual savings depend on the Full/Extended/Fast/docs mix and queueing; the sample was not retroactively classified by diff, so these are scenarios, not measured realized savings.

Targets: Fast 2–4 minutes; Extended 5–8 minutes. Full prioritizes coverage and reliability. Parallel jobs lower elapsed time at the cost of additional runner minutes. Godot and npm caches were hits in the sampled Fast runs; Playwright setup completed on every run. No automated retries were introduced.

## Local Fast smoke evidence

Using the locally exported Godot 4.7.2 build and generated deterministic campaign fixtures, the seven `@fast` standard cases passed in Chromium in 1.7 minutes on a clean rerun (the first combined local run had one transient recruitment-startup failure; running that case alone passed). WebKit passed six and explicitly skipped one case in 1.6 minutes. The runs were serial locally, so these are execution costs, not workflow wall time. This confirms the selectors exercise both engines but is not yet a GitHub Actions tier benchmark. No assertions were weakened and no retry was added.

The earlier two-browser Fast run, pre-overlap, passed in 5:14 / 7.39 runner-minutes. The first four-leg run then passed in 4:52 / 10.78 runner-minutes; the engine/export split at `7c1c67d` brought the repeated Fast median to 3:48. The first broad Extended run selected every Extended tag and is not used for the changed-feature target; the final benchmark above used the settlement group.

Classifier unit tests verify documentation-only allowlists and fail-closed behavior. A manual `docs-check` dispatch exercises the aggregate's expected skipped-job state. A real docs-only PR run and the post-merge main Pages deployment remain the final hosted acceptance checks.

## Pre-merge Extended gate (v0.11)

Pull requests run the `@fast` browser suite only. That missed regressions on screens the fast suite never opens: a shared-control change (#492) and a layout change (#491) merged green and then failed the Extended suite at deploy time. A pull request that changes `scripts/ui/`, `scenes/`, `assets/` or `tests/web/` now also runs the Extended groups before merge: the matching group when the classifier selected one (`extended` tier), otherwise all `@extended` tests. Docs-only and engine-only (`scripts/core/`) pull requests keep the fast suite alone. The aggregate `validate` gate fails if this job fails and accepts it being skipped. The same job runs one product acceptance spec, `combat-preview` on the iPhone 14 profile: an outdated check in it once went unnoticed until a run against the live site (#562). The classifier output is `run_extended`; it is unit tested in `tests/ci-scope.test.cjs`.
