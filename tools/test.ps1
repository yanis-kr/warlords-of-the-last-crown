 . "$PSScriptRoot/common.ps1"
& $godot --headless --path $repo --editor --import
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
& $godot --headless --path $repo --script res://tests/test_runner.gd
exit $LASTEXITCODE
