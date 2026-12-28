# Rules specification

The single source of truth for both implementations.

## Model
- Seats: 0 red, 1 green, 2 yellow, 3 blue, clockwise. Two players use seats 0 and 2. Three use 0, 1, 2.
- Each seat has 4 tokens. A token is an integer `progress`:

| progress | Where |
| --- | --- |
| -1 | Yard |
| 0 to 50 | Main track (52 squares, indices 0 to 51) |
| 51 to 55 | Own home column |
| 56 | Home |

- Board square for progress 0 to 50: `(seat * 13 + progress) % 52`.
- Safe squares: 0, 8, 13, 21, 26, 34, 39, 47.
- State: `players`, `turn`, `tokens`, `sixes`, `blocks`, `finished`.

## A turn, given a roll `r`
1. If `r` is 6, add 1 to `sixes`, otherwise set it to 0.
2. If `sixes` is 3, nothing moves and the turn passes.
3. Legal tokens: in the yard only when `r` is 6 (moves to 0); otherwise `progress + r <= 56`; never a token at 56.
4. If none are legal: a 6 keeps the turn, anything else passes it.
5. Move the chosen token.
6. Capture: if it lands on the main track on a non-safe square, every opponent token on that square returns to -1.
7. The turn stays if `r` is 6, something was captured, or the moved token reaches home (`56` classic / `82` hex), unless that seat now has all 4 tokens home.
8. Passing the turn resets `sixes` to 0 and goes to the next seat in `players` that is not in `finished`.

## Blocks (room setting, default off)
When on, two or more tokens of one seat on a main-track square form a block. Other seats cannot land on or pass through it.

## End
A seat with all tokens at 56 is appended to `finished`. The game ends when one unfinished seat remains; it is appended last.

## Bots
Pick the first that applies: capture, reach home, leave the yard, move onto a safe square or home column, advance the furthest token.

## Vector format (`shared/rules-vectors.json`)
Each case has a `state`, a `roll`, the expected `legal` token indices and, when `move` is present, the expected `after` values. Only the keys listed in `after` are compared.
