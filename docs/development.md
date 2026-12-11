# Development

Godot 4.7.2 Standard and matching 4.7.2.stable export templates are required. Install the VS Code Godot Tools extension and configure its editor path in VS Code user settings to the Godot executable if it is not on PATH. Open the folder in VS Code, and `project.godot` in Godot. Use the PowerShell commands in the README; override the console executable with `$env:GODOT_BIN` if needed. For VS Code debugging, configure the extension's executable path and use the included launch configuration.

`tests/test_runner.gd` is a deliberately lightweight equivalent to GUT for this small project: each check records failures and exits nonzero. Add deterministic checks there or replace it with a pinned framework when complexity warrants it. CI logs are uploaded as an artifact. The export preset disables mobile texture compression because the POC has no texture assets; revisit imports and export settings when assets are introduced.

## Autonomous development

Start from the [shared ownership rules](../AGENTS.md#shared-issue-ownership). Keep the TAD tracker and linked GitHub issues current. Use these labels on issues:

| Label | Meaning |
| --- | --- |
| `agent:1`, `agent:2` | The owning agent. Keep the label on completed issues for history. |
| `agent-ready` | The issue is unowned and ready to claim. |
| `in-progress` | The owner is implementing or validating the issue. |
| `needs-review` | A PR or other evidence is ready for review. |
| `blocked` | The issue records what must happen before work or release can continue. A draft can still be ready for review. |

For a ready issue, use one edit and read it back before starting work. Set the three variables for your issue and authenticated identity.

```sh
gh issue edit "$issue" --add-assignee "$login" --add-label "$owner_label" --add-label in-progress --remove-label agent-ready
gh issue view "$issue" --json assignees,labels,state
```

Once the status changes, remove `in-progress` when implementation or validation has stopped. Keep the assignee and ownership label while waiting for a review, a blocker, or the next session. On completion, clear transient workflow labels and keep the final ownership label.

Start independent work from freshly fetched `origin/main` and use a separate feature branch and PR. Identify any required unmerged PRs in the issue and PR, and use a stacked base only when that dependency is necessary. Fetch and synchronize with the target branch before final validation and merge. Follow the existing required checks and release approvals, and verify any resulting deployment. Fetch and review assignments, dependencies, and open PRs again after each merge before claiming a new issue.

Keep recovery notes in the issue or linked PR. Include the current branch or PR, acceptance criteria with evidence, remaining work, blockers with links and resume conditions, and the next action. Use GitHub comments for handovers, overlap warnings, and release coordination.
