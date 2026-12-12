# Development instructions

Work from GitHub issues with clear acceptance criteria; keep changes small and focused. Keep deterministic game state and rules separate from rendering and UI. Test gameplay rules automatically, never bypass failures, and provide implementation and validation evidence in pull requests. Do not claim mobile validation without actual device testing. Maintain web and mobile compatibility. Prefer data-driven definitions for future units, buildings, maps and factions, and reproducible simulations. Avoid unnecessary dependencies and premature optimization. Never publish to commercial stores automatically. Paid services, commercial publication, and architecture outside the authorized goal require separate owner authorization. See docs/architecture.md and docs/development.md.

Use project documentation as the source of truth: [LORE.md](docs/LORE.md) owns mythology and the [TAD](docs/TAD.md) governs gameplay rules. Resolve in-scope discrepancies using the approved TAD, existing decisions, and independent review; do not add gameplay systems to support lore. Keep player-facing text organized for future localization, and start with static art and simple transitions. Record provenance and licensing for artwork. The game title is a working title pending trademark clearance.

## Shared issue ownership

GitHub is the coordination record. Run `gh api user --jq .login` before claiming work. `yanis-kr` is Agent 1 (`agent:1`) and `janiskr` is Agent 2 (`agent:2`). At the start of every resumed session, review outstanding PRs before claiming new issues. Prioritize integration over new development. Review open issues, assignees, ownership labels, and dependencies before selecting the highest-priority eligible issue.

Every substantive task needs an issue. Before implementation, assign the issue to yourself, add your ownership label and `in-progress`, and remove `agent-ready`. Re-read the issue and confirm its sole agent owner and assignee match your identity. If both agents make a simultaneous initial claim, Agent 1 keeps the claim and Agent 2 removes its own assignment and label. Established ownership can change only after an explicit handover recorded in the issue. Agents may integrate another agent’s in-scope PR under the owner’s standing delegation, preserving original issue assignments, ownership labels, and authorship. Preserve ownership during interruptions and keep the final ownership label when an issue closes.

Record blockers and the condition for resuming in the issue, apply `blocked`, and select other eligible work. Apply `needs-review` when there is evidence or a PR to review. The label alone does not require human approval. See [the development workflow](docs/development.md#autonomous-development) for status transitions, branches, validation, and handoff notes.

Normally keep at most one active implementation PR per agent and avoid stacking unless technically necessary.

## Independent review and playable releases

Before merging each substantive PR or accepting a substantive design change, spawn a separate reviewing subagent to act on the owner's behalf. Give it the current diff, the linked issue and the governing design rules. Record the reviewed commit, findings, resolutions and verdict in GitHub. Send substantive revisions back for review. The implementing agent owns integration and verifies required checks on the final head.

Proceed autonomously on in-scope implementation, design, integration and GitHub Pages releases. Use the independent review in place of routine owner approval. Keep provisional decisions documented and reversible when practical. Merge eligible PRs after review and green required checks, and verify the deployed build. Continue until a playable build is ready before requesting owner feedback. Track physical-device checks and timed human playtests separately and only mark them passed after they are performed.
