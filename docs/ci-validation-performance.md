# CI validation performance

## Baseline

Run [50117199172](https://github.com/yanis-kr/warlords-of-the-last-crown/actions/runs/50117199172) took 20:01 end to end. At that revision, browser work was reported at roughly 17.5 minutes across the campaign, profile and map suites (about 88%); the Playwright commands used one worker.

The newer successful main run [50127360965](https://github.com/yanis-kr/warlords-of-the-last-crown/actions/runs/50127360965) took 10:26 for validation. Its combined browser setup and suites step took 8:53. Dependency readiness took 5 seconds, Godot and templates 26 seconds, import and engine tests 42 seconds, export 3 seconds, and fixtures 1 second. Main uploaded Pages and deployed in another 18 seconds. The actual workflow state is the baseline for comparison because it includes the latest merged checks.

## Why the workflow was serial

The standard Playwright command explicitly selected one worker; both profile configurations also set `workers: 1`. The local server in `tests/web/server.cjs` has process-wide mutable `legacy` state controlled by `/deploy` and `/reset`, which the service-worker migration tests use. Running those tests concurrently against one server can change which HTML or worker script another context receives. Browser-context storage is isolated, but server fixture state is not.

The workflow therefore keeps one worker within each browser suite. It runs Chromium and WebKit in separate jobs, each with its own server process and workspace, then splits the mobile/profile projects by browser. This permits cross-browser parallelism without changing test assertions or sharing mutable fixture state.

## Validation design

- `build-and-engine` runs the dependency readiness check, imports/tests the project, exports the game once, creates deterministic saves, and uploads that exact SHA export and fixtures for browser jobs. The main-branch Pages artifact comes from the same export.
- `browser-tests` uses a Chromium/WebKit matrix. Each leg runs every existing standard test for its browser and the existing matching profile and map-profile projects. The artifact SHA is checked before tests start.
- `validate` remains the sole aggregate required status. It succeeds only when change classification, engine/export/fixture work and both browser matrix legs succeed. The only exception is an explicitly classified documentation-only pull request, where runtime jobs are expected to be skipped.
- Documentation-only classification is a fail-closed allowlist of `docs/**` and top-level project documentation files. Empty or unrecognized changes require full validation. Pushes, manual runs and any runtime/tooling/workflow changes run the full gate.
- Same-PR runs supersede older runs using the PR number. Main and manual production runs are not canceled in progress; their existing branch concurrency group allows an active production deployment to finish.
- Godot, npm and browser download caches are keyed by tool/browser versions or lockfile state. A cache miss changes setup time only, never whether a test runs.

## Benchmark record

Complete after the pull request has run on GitHub Actions. Record wall-clock validation time, summed runner minutes across jobs, cache-hit/miss state, all job conclusions, and compared test/project counts for the base and proposed workflow. Include a docs-only PR demonstration and verify that a main deployment still depends on the aggregate gate before merge.

The target is 5–8 minutes for a normal PR. If runner-minute use rises, report the increase alongside the wall-time reduction and keep all existing coverage and required checks intact.
