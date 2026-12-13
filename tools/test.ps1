 . "$PSScriptRoot/common.ps1"
node "$repo/tools/run-godot-checked.cjs" $godot --headless --path $repo --editor --import
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
node "$repo/tools/run-godot-checked.cjs" $godot --headless --path $repo --script res://tests/test_runner.gd
exit $LASTEXITCODE
