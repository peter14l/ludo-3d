# ludo-3d (working title)

A 3D Ludo game for Windows, macOS, Linux, Android, iOS and the web, with private cross-platform rooms joined by code or link.

Status: scaffold. The rules, board and online play are not built yet. See [docs/TASKS.md](docs/TASKS.md).

## Read in this order
1. [AGENTS.md](AGENTS.md): how to work in this repo (people and coding agents)
2. [docs/BLUEPRINT.md](docs/BLUEPRINT.md): what we are building and how it fits together
3. [docs/RULES.md](docs/RULES.md), [docs/PROTOCOL.md](docs/PROTOCOL.md), [docs/DESIGN.md](docs/DESIGN.md)
4. [docs/WORKFLOW.md](docs/WORKFLOW.md): branches, CI, testing without local builds
5. Your prompt in [docs/prompts](docs/prompts)

## Layout
| Path | Contents |
| --- | --- |
| `client/` | Godot 4.8 project (GDScript) |
| `server/` | Nakama runtime module (TypeScript) |
| `shared/` | Rules test vectors used by both |
| `scripts/` | Repository setup |

## First-time setup
One person runs `scripts/bootstrap-repo.sh` once. See [docs/WORKFLOW.md](docs/WORKFLOW.md).
