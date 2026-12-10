# Development

Godot 4.7.2 Standard and matching 4.7.2.stable export templates are required. Install the VS Code Godot Tools extension and configure its editor path in VS Code user settings to the Godot executable if it is not on PATH. Open the folder in VS Code, and `project.godot` in Godot. Use the PowerShell commands in the README; override the console executable with `$env:GODOT_BIN` if needed. For VS Code debugging, configure the extension's executable path and use the included launch configuration.

`tests/test_runner.gd` is a deliberately lightweight equivalent to GUT for this small project: each check records failures and exits nonzero. Add deterministic checks there or replace it with a pinned framework when complexity warrants it. CI logs are uploaded as an artifact. The export preset disables mobile texture compression because the POC has no texture assets; revisit imports and export settings when assets are introduced.
