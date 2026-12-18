# v0.9 release validation evidence

Tested commit: `9c72beb5d9ac1722f243bc54d48dd5e10a6e71fb` (branch `release/v0.9-agent3`, PR #432). All browser evidence is **emulation** (Playwright Chromium/WebKit device profiles); no physical-device testing was performed.

| Check | Command / run | Result |
| --- | --- | --- |
| Godot engine + UI regression | `godot --headless --script res://tests/test_runner.gd` (4.7.2) | 2186 PASS, 0 FAIL (local, commit 66a22e4) |
| Full CI tier (Chromium + WebKit standard and responsive, iPhone WebKit fast, engine, web export) | GitHub Actions run 50398519825, `workflow_dispatch` tier full | all jobs success |
| iPhone WebKit full suite | `npm run test:iphone` (pre-review-fix build) | 33 passed, 3 skipped |
| Guided Lesson browser spec | `tests/web/guided-lesson.spec.cjs` | pass on iPhone 13 landscape WebKit and desktop Chromium |
| Render probe (#236) | `tests/web/render-performance.spec.cjs` | pass; frame pacing recorded per run as attachment (emulated, software rendering) |
| Independent review | subagent review of the integrated diff | 8 findings (2 high); all addressed in 66a22e4 |

Issue coverage: #189 (Guided Lesson UI), #296 (playback preference), #234 (HUD icons, provenance in `assets/ui/README.md`), #236 (probe). Multi-day campaign (#298/#237), settlement management (#336/#410), troop transfers (#293), construction/Tavern (#294) and reports are covered by suites already on main (#431, #423, #425, #421) which pass in the runs above.

Known limits: in the Guided Lesson, Continue executes each step (the highlighted tile is shown; tapping the real control is not wired); #235 decorative polish, #227, #127 and #149 are deferred.
