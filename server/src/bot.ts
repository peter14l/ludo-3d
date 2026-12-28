// Pure server bot matching docs/RULES.md priority:
// 1. capture, 2. reach home, 3. leave yard, 4. safe square or home column, 5. furthest token.
// Compiled into one ES5 bundle: no import/export.

function chooseBotMove(state: RulesState, roll: number, legal: number[]): number {
  const candidates = legal.length > 0 ? legal : legalMoves(state, roll);
  if (candidates.length === 0) {
    return -1;
  }
  if (candidates.length === 1) {
    return candidates[0];
  }

  const seat = state.turn;
  const seatTokens = state.tokens[String(seat)];

  // 1. Capture
  for (let i = 0; i < candidates.length; i++) {
    const tokenIdx = candidates[i];
    const res = applyTurn(state, roll, tokenIdx);
    if (res.captured.length > 0) {
      return tokenIdx;
    }
  }

  // 2. Reach home
  const hexMode = isHexState(state);
  const homeVal = hexMode ? HEX_HOME : HOME;
  const mainLast = hexMode ? HEX_MAIN_LAST : MAIN_LAST;
  for (let i = 0; i < candidates.length; i++) {
    const tokenIdx = candidates[i];
    const progress = seatTokens[tokenIdx];
    if (progress >= 0 && progress + roll === homeVal) {
      return tokenIdx;
    }
  }

  // 3. Leave the yard
  for (let i = 0; i < candidates.length; i++) {
    const tokenIdx = candidates[i];
    if (seatTokens[tokenIdx] === YARD) {
      return tokenIdx;
    }
  }

  // 4. Safe square or home column
  for (let i = 0; i < candidates.length; i++) {
    const tokenIdx = candidates[i];
    const progress = seatTokens[tokenIdx];
    const target = progress === YARD ? 0 : progress + roll;
    if (target > mainLast || isSafeSquare(boardSquare(seat, target, hexMode), hexMode)) {
      return tokenIdx;
    }
  }

  // 5. Furthest token
  let bestIdx = candidates[0];
  let bestProgress = seatTokens[bestIdx];
  for (let i = 1; i < candidates.length; i++) {
    const tokenIdx = candidates[i];
    const progress = seatTokens[tokenIdx];
    if (progress > bestProgress) {
      bestProgress = progress;
      bestIdx = tokenIdx;
    }
  }
  return bestIdx;
}
