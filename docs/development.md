# Development

Godot 4.7.2 Standard and matching 4.7.2.stable export templates are required. Install the VS Code Godot Tools extension and configure its editor path in VS Code user settings to the Godot executable if it is not on PATH. Open the folder in VS Code, and `project.godot` in Godot. Use the PowerShell commands in the README; override the console executable with `$env:GODOT_BIN` if needed. For VS Code debugging, configure the extension's executable path and use the included launch configuration.

`tests/test_runner.gd` is a deliberately lightweight equivalent to GUT for this small project: each check records failures and exits nonzero. Add deterministic checks there or replace it with a pinned framework when complexity warrants it. CI logs are uploaded as an artifact. The export preset disables mobile texture compression because the POC has no texture assets; revisit imports and export settings when assets are introduced.

## Autonomous development

Start from the [shared ownership rules](../AGENTS.md#shared-issue-ownership). On every resumed session, fetch and review outstanding PRs, dependencies, CI results, and issue comments before claiming new issues. Prioritize integration over new development. Keep epics #225 and #226 and linked GitHub issues current; #14 is a historical evidence index. Use these labels on issues:

| Label | Meaning |
| --- | --- |
| `agent:1`, `agent:2` | The owning agent. Keep the label on completed issues for history. |
| `agent-ready` | The issue is unowned and ready to claim. |
| `in-progress` | The owner is implementing or validating the issue. |
| `needs-review` | A PR or other evidence is ready for review. The label alone does not require human approval. |
| `blocked` | The issue records what must happen before work or release can continue. A draft can still be ready for review. |

For a ready issue, use one edit and read it back before starting work. Set the three variables for your issue and authenticated identity.

```sh
gh issue edit "$issue" --add-assignee "$login" --add-label "$owner_label" --add-label in-progress --remove-label agent-ready
gh issue view "$issue" --json assignees,labels,state
```

Once the status changes, remove `in-progress` when implementation or validation has stopped. Keep the assignee and ownership label while waiting for a review, a blocker, or the next session. On completion, clear transient workflow labels and keep the final ownership label.

Normally keep at most one active implementation PR per agent. Start independent work from freshly fetched origin/main.
Name dependencies in the issue and PR. Use a stacked base only when a dependency is necessary. Synchronize with the
target branch before final validation.

Spawn an independent reviewing subagent for each substantive PR or design change. Give it the issue, current diff and
acceptance criteria. Resolve findings and request another review after substantive changes. Record the final reviewed
commit and verdict. In-scope decisions use this review in place of routine owner approval. Merge eligible PRs after the
required checks pass. Verify and record the exact Pages deployment. Review assignments, dependencies and open PRs
after each merge before claiming a new issue.

Continue autonomously through the highest-priority eligible issue in the assigned epic. On a technical blocker, record the resume condition and select another independent issue. After every merge reevaluate dependent issue readiness and update epic progress. Use automated CI, local web export and exact deployed Pages browser checks for engineering acceptance. Physical-device checks, human sessions, subjective approval and human balance calibration belong in optional non-blocking #227; mark them passed only when actually performed. Emulated profiles are not physical-device evidence.

Keep recovery notes in the issue or linked PR. Include the current branch or PR, acceptance criteria with evidence, remaining work, blockers with links and resume conditions, and the next action. Use GitHub comments for handovers, overlap warnings, and release coordination.

Under the owner's standing delegation, an agent may synchronize, resolve conflicts, validate, and merge another agent’s PR. Preserve the original issue assignment, ownership label, and commit authorship. For a stack, merge in dependency order, retarget each dependent PR after its predecessor lands, and preserve branches while any dependent PR still requires them. Record integration decisions and validation evidence in GitHub comments.

Post-merge dependency reevaluation automation is tracked in #239; until it is implemented, perform and record this reevaluation after each merge.

## Browser profile smoke

After `tools/build-web.ps1`, install the browser suite (`npm ci` and `npx playwright install chromium webkit`) and run `npm run test:profiles`. The existing suite separately covers local legacy-worker migration. The profile smoke uses phone-sized WebKit in portrait and landscape, iPad-sized WebKit, Android Chromium and desktop Chromium; it captures screenshots and browser errors under `test-results`. These are browser emulations, not physical device tests.

To check an exact deployed Pages build in PowerShell, set `$env:WARLORDS_WEB_URL` to the deployed game root and `$env:WARLORDS_EXPECTED_SHA` to the full expected commit, then run `npm run test:profiles`. The test verifies the manifest before opening the game. Remove those environment variables to return to local-export mode. The smoke currently covers startup and browser layout only; #237 tracks full gameplay and visual-regression coverage.
