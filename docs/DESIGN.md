# Design

## Idea
A well-made wooden board game on a dark table. The board and pieces carry the colour; the interface stays quiet. The one memorable moment is the die landing.

## Tokens (mirrored in `client/theme/tokens.gd`)
| Name | Hex | Use |
| --- | --- | --- |
| table | #1F2A44 | Background |
| board | #F4F6F8 | Board surface, panels |
| ink | #171C28 | Text on light |
| red | #C83C32 | Seat 0, circle |
| green | #1F7A52 | Seat 1, triangle |
| yellow | #F2B21B | Seat 2, square |
| blue | #2860C4 | Seat 3, diamond |

Every seat has a shape as well as a colour. Check contrast (4.5:1 for text) before adding any pairing.

## Type
Bricolage Grotesque for titles and the room code, Atkinson Hyperlegible Next for everything else (both SIL OFL, bundled in the project, T-030). Scale: 14, 18, 24, 32, 48.

## Layout
8 px spacing grid. Touch targets at least 48 px. Respect safe areas. Design at 390x844 first, then 1280x720. Portrait: board above, controls in the lower third. Landscape: board left, controls right.

```
Home                     Lobby                      Match
+--------------------+   +--------------------+     +--------------------+
| Ludo               |   | Back          Room |     | Menu    Niket's turn|
|                    |   |      K7QM2X        |     |                    |
|    [board, idle]   |   | [Copy] [Share link]|     |      [ board ]     |
|                    |   | (o) You      host  |     |                    |
| [Play with friends]|   | (^) Waiting...     |     | (o)  (^)  (#)  (<>)|
| [Join with a code] |   |                    |     |      [ die ]       |
| [Play on this      |   | [Start game]       |     |    Roll the die    |
|  device]           |   |                    |     |                    |
+--------------------+   +--------------------+     +--------------------+
```

Screens: Home, Join, Lobby, Match, Result, Settings. Each needs default, loading, error and offline states where they apply.

## Motion
Only in response to events. Token hop 140 ms per square, die 700 ms, panels 180 ms. A "Reduce motion" setting removes camera moves and shortens the rest.

## Writing
Sentence case, plain verbs, no exclamation marks in errors. A button says what happens ("Start game", not "OK").

| Situation | Text |
| --- | --- |
| Bad code | No room with that code. Check it with your friend. |
| Full | This room already has 4 players. |
| Dropped | Connection lost. Reconnecting... |
| Old version | Update the game to join this room. |

## Do not ship
Gradient washes, glows, glass blur, identical rounded cards for everything, emoji as icons, stock or unlicensed art, fake player counts, spinners with no timeout, any control that does nothing.

## Review
Every UI PR includes screenshots at both sizes (take them from the web preview or the CI artifact) and checks keyboard focus, colour-blind readability and reduced motion.
