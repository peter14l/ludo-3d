# Protocol, version 1

Both sides declare `PROTOCOL_VERSION = 1`. A mismatch is rejected with `update_required`.

## RPCs
| Name | Request | Response |
| --- | --- | --- |
| `health` | `{}` | `{"ok":true,"protocol":1}` |
| `create_room` | `{"protocol":1,"blocks":false}` | `{"matchId":"...","code":"K7QM2X"}` |
| `resolve_room` | `{"protocol":1,"code":"K7QM2X"}` | `{"matchId":"..."}` |

Room codes: 6 characters from `23456789ABCDEFGHJKLMNPQRSTUVWXYZ`. Input is case-insensitive. At most 10 failed lookups per user per minute.

## Match messages (JSON)
| Op | Name | Direction | Payload |
| --- | --- | --- | --- |
| 1 | `snapshot` | server | `{"seq","phase","seats","state","deadline"}` |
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

- `phase`: `lobby`, `await_roll`, `await_move`, `ended`.
- `seq` increases with every state change. The server ignores `roll` and `move` carrying a stale `seq`, which makes double taps harmless.
- A snapshot is sent on join, reconnect, turn change and after any rejected message.
- Error codes: `room_not_found`, `room_full`, `not_your_turn`, `bad_request`, `update_required`, `rate_limited`.

## Timing
20 seconds per decision. On timeout the bot plays that decision. A disconnected seat is held until the match ends. If the host leaves the lobby, the next seat becomes host. An empty match closes after 2 minutes.

## Links
`https://<domain>/j/<CODE>` and `ludo3d://j/<CODE>`. On GitHub Pages, before a domain exists, use `?j=<CODE>`.
