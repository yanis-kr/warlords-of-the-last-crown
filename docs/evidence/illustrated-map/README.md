# Deployed illustrated-map evidence

These controlled Playwright captures exercise the production export at build `4f2c365abd10b069d5b7dd0bc8f398e95a302116`. The harness asserted the live `version.json` commit before loading the game. The files show the same seed-42 fixture at 844 × 390, 390 × 844 and 1280 × 720 Chromium viewport sizes. They are browser-emulated screenshots, not physical-device captures.

The custom save places original forest, hill, mountain, water, road and bridge artwork around a Human hero and a known neutral encounter. The visible-to-explored edge also shows the existing fog treatment. This fixture is generated from the engine's existing targeted-attack fixture, changes only saved terrain and encounter data, round-trips through `CampaignSave`, and is injected into the browser's isolated IndexedDB by the existing campaign-fixture helper. It is not a normal campaign or a gameplay-rule change.

The exact deployed browser run completed with no page errors, console errors, failed requests or HTTP error responses. The existing [terrain and map interaction acceptance suite](../../../tests/test_runner.gd) covers the renderer's established knowledge and input contracts; this evidence adds a composed browser view for the already merged art.

## Reproduce

From the repository root, after importing the project with Godot 4.7.2 and installing the locked Node dependencies with `npm ci`:

```powershell
$fixture = Join-Path (Resolve-Path 'build/test-fixtures').Path 'illustrated-map.save'
godot --headless --path . --script res://tests/fixtures/generate_browser_illustrated_map_save.gd -- $fixture
$env:WARLORDS_WEB_URL = 'https://yanis-kr.github.io/warlords-of-the-last-crown/'
$env:WARLORDS_EXPECTED_SHA = '4f2c365abd10b069d5b7dd0bc8f398e95a302116'
node tests/tools/capture_deployed_map_evidence.cjs build/test-fixtures/illustrated-map.save docs/evidence/illustrated-map
```

The capture tool reuses `tests/web/helpers/campaign-fixture.cjs` and the project's Playwright dependency. It does not add another browser runner.
