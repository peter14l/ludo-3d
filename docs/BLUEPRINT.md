# Blueprint

## Product
A tabletop-feeling 3D Ludo you can start with friends in under a minute: create a room, send a link, play. Success for version 1: 10 people outside the team finish a cross-platform match without help.

### In version 1
2 to 4 players; private rooms (6-character code and link); pass-and-play; bots; reconnect; rematch; preset emotes; guest sign-in.

### Not in version 1
Public matchmaking, friends list, leaderboards, voice or free-text chat, shop, ads, power-ups.

## Targets
| Platform | Delivery | Built by |
| --- | --- | --- |
| Web | GitHub Pages | `build.yml` |
| Android | APK artifact, later Play | `build.yml` |
| Windows, Linux, macOS | Zip artifacts, later itch.io | `build.yml` |
| iOS | Later (needs Apple Developer membership and a macOS runner) | T-060 |

## Architecture
```mermaid
flowchart LR
  C[Godot clients] -- HTTPS and WebSocket --> N[Nakama]
  N --> M[Match module: rules and dice]
  N --> D[(PostgreSQL)]
  L[Link page /j/CODE] --> C
```

### Client layers
| Layer | Folder | May depend on |
| --- | --- | --- |
| Rules (pure) | `scripts/rules` | nothing |
| Bots | `scripts/bots` | rules |
| Session: one interface, `LocalSession` or `OnlineSession` | `scripts/net` | rules, bots, Nakama SDK |
| Board (3D) | `scenes/board` | session signals |
| UI | `scenes/ui`, `scripts/ui` | session signals, theme |

Board and UI never compute rules. They render what the session emits, so offline and online share one presentation.

### Session interface
- Calls: `start()`, `roll()`, `move(token)`, `leave()`
- Signals: `state_changed(state)`, `rolled(seat, value, legal)`, `moved(seat, token, path, captured)`, `ended(order)`, `failed(code)`

## Decisions
| Decision | Reason |
| --- | --- |
| Godot 4.8, GDScript | Free, exports to every target, C# complicates web and iOS |
| Compatibility renderer | Required for web, safest on low-end phones |
| Dual graphics profile (Forward+ desktop, Compatibility web/mobile) | Full RTX lighting (SSAO, SSIL, SSR, SDFGI, DOF) on desktop while keeping web and mobile builds compatible |
| Nakama 3.43.1 with TypeScript | Authoritative matches, maintained Godot SDK |
| Rules written twice, tested against one vector file | Offline play needs no server |
| Server dice | Fairness and sync |

Add a row when a decision changes. Do not rewrite history silently.

## Performance budget
| Measure | Limit |
| --- | --- |
| Frame rate on a low-end Android phone | 60 fps target, never below 30 |
| Web download | under 25 MB compressed |
| Triangles on screen | under 60,000 |
| Texture size | 1024 px maximum |

## Security
Validate every client message (seat, turn, phase, payload shape). Rate-limit joins. Room codes expire when the match ends. Default server keys are for local and CI use only and must be replaced before any public deployment.

## Privacy
Guest ID and display name only. No contacts, location or advertising IDs. A privacy policy and account deletion ship before store release.
