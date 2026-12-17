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
- Scheduled Full keeps engine/export logs and Playwright diagnostics. On failure it creates or comments on a single open nightly regression issue and includes commits since the last successful main validation as candidates. Failure alone remains diagnostic. After owner confirmation, apply the `release-blocking` issue label; the main-branch Pages promotion job fails while any open issue has that label. Remove the label/close the issue only after the critical regression is resolved. This is a narrow production promotion gate; it does not block routine PR validation or alter the required `validate` status.
- Playwright retains screenshots and traces only for failed cases, allowing startup flakes to be diagnosed without adding retries or routine artifact volume.

## Acceptance benchmark still required

Before merging the tiered implementation, record on GitHub Actions, from equivalent cache states where practical:

1. Median of at least three successful Fast PR runs and the latest-main serial comparison above.
2. An Extended feature run and Full/manual or nightly run, with end-to-end wall time and summed runner minutes.
3. Exact test counts per browser/profile/engine tier and confirmation that Full enumerates every existing automated test.
4. A docs-only PR check and a main Pages deployment gated on aggregate success.
5. Retry/flaky outcomes and cache hit/miss state. The current evidence is insufficient to report reliability or weekly time saved; measure these after repeated production runs, and report PR-update volume over the same period rather than extrapolating one run.

Targets: Fast 2–4 minutes; Extended 5–8 minutes. Full prioritizes coverage and reliability. Parallel jobs may increase summed runner minutes while reducing elapsed time; report both.

## Local Fast smoke evidence

Using the locally exported Godot 4.7.2 build and generated deterministic campaign fixtures, the seven `@fast` standard cases passed in Chromium in 1.7 minutes on a clean rerun (the first combined local run had one transient recruitment-startup failure; running that case alone passed). WebKit passed six and explicitly skipped one case in 1.6 minutes. The runs were serial locally, so these are execution costs, not workflow wall time. This confirms the selectors exercise both engines but is not yet a GitHub Actions tier benchmark. No assertions were weakened and no retry was added.

The first exact-head four-leg Fast run passed in 4:52 wall time / 10.78 runner-minutes, slightly over the 2–4 minute target. Its browser legs passed: standard Chromium 7/7, standard WebKit 6/7 (one existing expected skip), Chromium device smoke 2/4 (two existing project skips), and WebKit device smoke 5/6 (one existing skip). This is not the final DAG: engine tests and the single web export are being split into parallel isolated jobs to overlap engine work with browser validation. The exact-head Full PR run passed in 11:28 / 22.92 runner-minutes before that split; all suites ran, and this is not a final-topology benchmark.

The earlier Extended run selected all Extended tags and took about 14 minutes on the two-browser topology, so it is a broad stress case rather than a representative changed-feature measurement. A feature-group input makes the Extended benchmark reproducible; use a settlement group and the final topology for the next measurement. Three final-topology Fast runs, final-topology Extended/Full timings, flake rate, cache state, docs-only behavior, Pages deployment, and weekly savings remain outstanding.
