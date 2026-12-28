# Tasks

Each row becomes one GitHub issue. Each should fit in half a day or less; split it if it does not.
D1 is Shreyas, D2 is Niket. M1 rules (weeks 1-2), M2 3D board (3-5), M3 online (6-9), M4 links and web (10-11), M5 polish (12-13), M6 release (14-16).

| ID | Milestone | Owner | Task | Needs | Done when |
| --- | --- | --- | --- | --- | --- |
| T-001 | M1 | D1 | Run bootstrap, confirm both workflows pass | - | Green runs on main |
| T-002 | M1 | D2 | Set up Godot 4.8 and run tests locally | T-001 | Test command exits 0 |
| T-003 | M1 | D2 | GDScript state model and square mapping | T-002 | Unit tests for all four seats |
| T-004 | M1 | D2 | GDScript legal moves | T-003 | Vector legal lists match |
| T-005 | M1 | D2 | GDScript apply move, capture, turn order | T-004 | All vectors pass |
| T-006 | M1 | D2 | GDScript blocks and game end | T-005 | New vectors pass |
| T-007 | M1 | D1 | TypeScript state model and legal moves | T-001 | Vector legal lists match |
| T-008 | M1 | D1 | TypeScript apply move, capture, turn order | T-007 | All vectors pass |
| T-009 | M1 | D1 | TypeScript blocks and game end | T-006, T-008 | Same new vectors pass |
| T-010 | M1 | D2 | Bot move choice | T-005 | One test per priority |
| T-011 | M1 | D1 | LocalSession with the session interface | T-005 | Scripted game reaches ended |
| T-012 | M1 | D2 | Flat debug board for 4 local players | T-011 | A full game can be finished |
| T-020 | M2 | D1 | Board mesh and square positions | T-003 | 52 track, 20 column, 4 yard positions tested |
| T-021 | M2 | D1 | Token mesh with seat shapes | T-020 | Readable in greyscale screenshot |
| T-022 | M2 | D1 | Token hop animation along a path | T-021 | Follows moved signal |
| T-023 | M2 | D1 | Die model that lands on a given value | T-020 | All six values verified |
| T-024 | M2 | D1 | Top-down and angled cameras | T-020 | Board fits both layout sizes |
| T-025 | M2 | D1 | Tap and click token selection | T-022 | Only legal tokens respond |
| T-030 | M2 | D2 | Fonts, theme and tokens | T-002 | Theme applied, licences recorded |
| T-031 | M2 | D2 | Home screen | T-030 | Matches DESIGN.md at both sizes |
| T-032 | M2 | D2 | Match HUD: turn, seats, roll button | T-011, T-030 | Plays offline through the HUD |
| T-033 | M2 | D2 | Result screen and rematch | T-032 | Order shown, rematch works |
| T-040 | M3 | D1 | Shared dev server with HTTPS and deploy workflow | T-001 | health reachable from both laptops |
| T-041 | M3 | D1 | create_room and resolve_room with rate limit | T-040 | Unit tests and CI call pass |
| T-042 | M3 | D1 | Match lobby: join, seats, host, start | T-041 | Two clients appear in snapshot |
| T-043 | M3 | D1 | Match turns: roll, move, stale seq | T-008, T-042 | Scripted match completes in CI |
| T-044 | M3 | D1 | Turn timer and server bot | T-043 | Idle seat is played |
| T-045 | M3 | D1 | Add Nakama Godot SDK and guest sign-in | T-040 | Sign-in works on web build |
| T-046 | M3 | D1 | OnlineSession | T-043, T-045 | Board works unchanged online |
| T-047 | M3 | D1 | Reconnect | T-046 | Reload resumes the same seat |
| T-048 | M3 | D2 | Join and Lobby screens with error states | T-031, T-041 | Every error text reachable |
| T-049 | M3 | D2 | Preset emotes | T-046 | Seen by all players |
| T-050 | M4 | D2 | Link landing page | T-041 | Shows code and downloads |
| T-051 | M4 | D2 | Read room code from web URL | T-048 | Link opens the lobby |
| T-052 | M4 | D1 | Android App Links and desktop ludo3d scheme | T-050 | Tapped link joins room |
| T-053 | M5 | D2 | Sound and haptics with mute | T-032 | Licences recorded |
| T-054 | M5 | D2 | Settings and reduce motion | T-032 | Setting persists |
| T-055 | M5 | D2 | First-game hints | T-032 | A new player finishes unaided |
| T-056 | M5 | D1 | Performance pass on a low-end phone | T-025 | Budget in BLUEPRINT met |
| T-060 | M6 | D1 | iOS export workflow and TestFlight | T-056 | Build installs on a device |
| T-061 | M6 | D2 | Privacy policy and account deletion | T-045 | Policy linked, deletion works |
| T-062 | M6 | D1 | Release signing for Android and macOS | T-056 | Signed artifacts from CI |
| T-063 | M6 | D2 | Closed test and feedback triage | T-062 | Issues filed and ranked |
| T-064 | M7 | Both | 2–6 player Snake & Ladder and in-match game switcher (protocol 2) | T-009 | Both modes play online, vectors pass |
| T-065 | M7 | D2 | Smooth Snake & Ladder tubes, rounded tiles, ladders and trim | T-064 | Continuous smooth-shaded snake meshes |
| T-066 | M7 | D2 | Fix progression wipe on prefs save and split progress.cfg | T-054 | Migration and regression tests pass |
| T-067 | M7 | D1 | Configurable server URL/key and local server script | T-046 | Client connects to any configured Nakama host |
| T-068 | M7 | D1 | Ordered online events, pending-intent retries and reconnect | T-047 | Pawn hops never race the next die roll |
| T-069 | M7 | D2 | Visual level, coin, XP and turn-timer HUD with hover motion | T-066 | Menu shows animated progression and turn countdown |
| T-070 | M7 | D2 | Visual rules legend and reduce-motion setting | T-054, T-055 | First launch shows rules; setting persists |
| T-071 | M7 | D2 | Snake bite and ladder climb token animations | T-064, T-065 | Tokens follow the drawn snake curve or ladder |
| T-072 | M7 | D1 | OnlineSession, event-queue and menu widget tests | T-068 | Packet decode, seq ordering and UI tests pass |
