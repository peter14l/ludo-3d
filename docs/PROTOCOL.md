# Protocol, version 2

Both sides declare `PROTOCOL_VERSION = 2`. A mismatch is rejected with `update_required`.

## RPCs
| Name | Request | Response |
| --- | --- | --- |
| `health` | `{}` | `{"ok":true,"protocol":2}` |
| `create_room` | `{"protocol":2,"blocks":false,"game":"ludo"}` | `{"matchId":"...","code":"K7QM2X"}` |
| `resolve_room` | `{"protocol":2,"code":"K7QM2X"}` | `{"matchId":"..."}` |

`game` is `"ludo"` (default) or `"snakes"`.

Room codes: 6 characters from `23456789ABCDEFGHJKLMNPQRSTUVWXYZ`. Input is case-insensitive. At most 10 failed lookups per user per minute.

## Match messages (JSON)
| Op | Name | Direction | Payload |
| --- | --- | --- | --- |
| 1 | `snapshot` | server | `{"seq","phase","game","seats","state","deadline"}` |
| 2 | `start` | client (host) | `{}` |
| 3 | `roll` | client | `{"seq"}` |
| 4 | `rolled` | server | `{"seq","seat","value","legal"}` |
| 5 | `move` | client | `{"seq","token"}` |
| 6 | `moved` | server | `{"seq","seat","token","path","captured"}` |
| 7 | `emote` | both | `{"id","seat"}` |
| 8 | `error` | server | `{"code"}` |
| 9 | `rematch` | client | `{}` |
| 10 | `voice` | both (unreliable) | `{"seat","pcm"}` (8-bit ~16 kHz mono base64) |
| 11 | `rtc_signal` | both (targeted) | `{"targetSeat","fromSeat","kind","data"}` (WebRTC SDP/ICE) |
| 12 | `video` | both (unreliable) | `{"seat","jpg"}` (compact ~120x120 JPEG base64, ~7 fps) |
| 13 | `switch_game` | client (host) | `{"game":"ludo"|"snakes"}` |

- `phase`: `lobby`, `await_roll`, `await_move`, `ended`.
- `game`: `ludo` or `snakes`. In `snakes`, rolling automatically applies the single-token move and emits `rolled`, `moved`, and `snapshot` in sequence.
- `switch_game`: host-only; switches the room's `game`. In `lobby`, updates the room and broadcasts `snapshot`. In an active or ended match, restarts immediately with a fresh state for the new game.
- `seq` increases with every state change. The server ignores `roll` and `move` carrying a stale `seq`, which makes double taps harmless.
- A snapshot is sent on join, reconnect, turn change and after any rejected message.
- Error codes: `room_not_found`, `room_full`, `not_your_turn`, `bad_request`, `update_required`, `rate_limited`.

## Timing
20 seconds per decision. On timeout the bot plays that decision. A disconnected seat is held until the match ends. If the host leaves the lobby, the next seat becomes host. An empty match closes after 2 minutes.

## Links
`https://<domain>/j/<CODE>` and `ludo3d://j/<CODE>`. On GitHub Pages, before a domain exists, use `?j=<CODE>`.
