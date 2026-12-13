 . "$PSScriptRoot/common.ps1"
if (Test-Path "$repo/build/web") { Remove-Item "$repo/build/web" -Recurse -Force }
New-Item -ItemType Directory -Force -Path "$repo/build/web" | Out-Null
New-Item -ItemType File -Force -Path "$repo/build/.gdignore" | Out-Null
if (Test-Path "$repo/node_modules") { New-Item -ItemType File -Force -Path "$repo/node_modules/.gdignore" | Out-Null }
$commit = git rev-parse HEAD 2>$null
if ($LASTEXITCODE -ne 0) { $commit = 'uncommitted' }
Set-Content -LiteralPath "$repo/build_commit.txt" -Value $commit -Encoding ascii
try {
    node "$repo/tools/run-godot-checked.cjs" $godot --headless --path $repo --editor --import
    if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
    node "$repo/tools/run-godot-checked.cjs" $godot --headless --path $repo --export-release Web "$repo/build/web/index.html"
    if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
    node "$repo/tools/package-web.cjs" "$repo/build/web" $commit
    exit $LASTEXITCODE
} finally { Remove-Item -LiteralPath "$repo/build_commit.txt" -ErrorAction SilentlyContinue }
