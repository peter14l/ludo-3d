# AGENTS.md

Instructions for any coding agent working in this repository. Humans follow them too.

## Project
3D Ludo with private online rooms across desktop, mobile and web. Godot 4.8 client, Nakama 3.43.1 server with a TypeScript module.

## Before changing anything
1. Read `docs/BLUEPRINT.md`.
2. Read the doc for your area: `docs/RULES.md`, `docs/PROTOCOL.md` or `docs/DESIGN.md`.
3. Take exactly one task from `docs/TASKS.md` (one GitHub issue). Restate its "Done when" line and list the files you will touch.

## Invariants (never break these)
- The server owns game state and rolls the dice. Clients send intentions and animate results.
- Rules code is pure: no nodes, no randomness, no network, no clock. The die value is an input.
- `shared/rules-vectors.json` is the contract between GDScript and TypeScript rules. Change behaviour by changing RULES.md, the vectors and both implementations in one PR.
- A protocol change updates PROTOCOL.md and `PROTOCOL_VERSION` on both sides.
- No money features: no stakes, entry fees or cash prizes.

## Where code goes
| Path | Owner |
| --- | --- |
| `client/scripts/rules`, `client/scripts/bots`, `client/scripts/ui`, `client/scenes/ui`, `client/theme` | Dev 2 |
| `server/`, `client/scripts/net`, `client/scenes/board`, `.github/` | Dev 1 |
| `shared/`, `docs/` | Both; the other dev reviews |

Do not edit the other owner's paths unless the task says so.

## Commands
Run only the fast checks locally. Builds and exports happen in GitHub Actions.

| Check | Command |
| --- | --- |
| Client tests | `godot --headless --path client --script res://tests/run_tests.gd` |
| Server typecheck, build, tests | `cd server && npm ci && npm test` |

Never run platform exports or a local Docker stack unless a human asks.

## Code style
- GDScript: static types everywhere, `snake_case` files and functions, `PascalCase` classes, one responsibility per script, signals upward and calls downward.
- TypeScript: `strict`, no `any`. The server builds with `tsc` into one file, so **no `import` or `export`**. Declare top-level functions and list new files in `server/tsconfig.json`.
- UI colours, sizes and durations come from `client/theme/tokens.gd`. No literals in scenes or scripts.
- Player-facing text follows the writing rules in DESIGN.md.

## Quality bar
- Every behaviour change has a test, or the PR says why it cannot.
- No placeholder screens, dead buttons, `TODO` without an issue number, commented-out code or unused files.
- No new dependency or asset without stating its licence in the PR (assets go in `docs/ASSETS.md`).
- Do not invent APIs. If unsure about a Godot 4.8 or Nakama call, check the official docs and link them in the PR.
- Never weaken or delete a test to make CI pass.
- Never commit secrets, keystores or certificates.

## Delivery
Branch `<type>/T-000-short-name`, small commits (`feat:`, `fix:`, `test:`, `docs:`, `ci:`), one task per PR, under about 300 changed lines. Fill in the PR template. Merge only when CI is green and the other dev has approved.

## Stop and ask a human when
The task conflicts with these docs, needs a paid service or secret, deletes data, or the same CI failure survives two fix attempts.
