# Workflow

## One-time setup (Dev 1)
1. Install Git and the GitHub CLI. On Windows, run scripts in Git Bash.
2. `gh auth login` then `gh auth refresh -s workflow`
3. From the project folder:
   `NIKET_GH=<his-username> bash scripts/bootstrap-repo.sh`
   Add `VISIBILITY=public` for free Actions minutes and branch protection without a paid plan. The code is then visible to everyone.

Private repositories on GitHub Free have limited Actions minutes and no branch protection. The GitHub Student Developer Pack includes Pro, which covers both. Check current limits.

## Daily loop
1. Pick your lowest-numbered unblocked issue.
2. `git switch main && git pull`, then branch.
3. Work with your agent using your prompt in `docs/prompts`.
4. Push early and open a draft PR. CI is the build machine.
5. Green CI, other dev approves, squash merge.

## What runs where
| Workflow | When | Does |
| --- | --- | --- |
| `ci.yml` | every PR and push to main | client tests, server tests, Nakama boot check |
| `build.yml` | main, or started by hand | web, Windows, Linux, macOS, Android artifacts; Pages preview |

Try a branch build: `gh workflow run build.yml --ref <branch>`, then `gh run watch`, then `gh run download`.
Read a failure: `gh run view --log-failed`.

## Testing without building locally
- UI and gameplay: the Pages preview (main) or the web artifact from a branch.
- Android: download the APK artifact and install it.
- Online play: needs a running server. CI only proves it boots. T-040 sets up a shared dev server.
- The Godot editor still runs locally for scene work. That is editing, not building.

## Secrets
Stored with `gh secret set`, never in files. Release signing keys are added only when we reach release.
