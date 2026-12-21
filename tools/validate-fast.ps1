# Fast pre-PR validation: build the web export, generate fixtures, run the iPhone @fast browser tests.
# Run this before opening a pull request. The full suites (npm run test:iphone)
# run on the nightly schedule in CI and on demand.
. "$PSScriptRoot/common.ps1"
& "$PSScriptRoot/build-web.ps1"
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
New-Item -ItemType Directory -Force -Path "$repo/build/test-fixtures" | Out-Null
$fixtures = @(
    @('generate_browser_campaign_save.gd', 'route-consent.save'),
    @('generate_browser_persistent_attack_save.gd', 'persistent-attack-day-stop.save')
)
foreach ($fixture in $fixtures) {
    node "$repo/tools/run-godot-checked.cjs" $godot --headless --path $repo --script "res://tests/fixtures/$($fixture[0])" -- "$repo/build/test-fixtures/$($fixture[1])"
    if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
}
node "$repo/tools/run-godot-checked.cjs" $godot --headless --path $repo --script res://tests/fixtures/generate_browser_presentation_saves.gd -- "$repo/build/test-fixtures"
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
npm run test:iphone:fast
exit $LASTEXITCODE
