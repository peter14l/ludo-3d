// Pure Ludo rules supporting both classic 4-seat (52-square cross)
// and 6-seat (78-square hexagonal) boards.
// Compiled into one ES5 bundle via tsconfig.json: no import/export.

interface RulesState {
  players: number[];
  turn: number;
  tokens: { [seat: string]: number[] };
  sixes: number;
  blocks: boolean;
  finished: number[];
  mode?: string;
}

interface CaptureRecord {
  seat: number;
  token: number;
}

interface ApplyResult {
  state: RulesState;
  path: number[];
  captured: CaptureRecord[];
}

const TRACK_LENGTH = 52;
const MAIN_LAST = 50;
const HOME = 56;
const HEX_TRACK_LENGTH = 78;
const HEX_MAIN_LAST = 76;
const HEX_HOME = 82;
const YARD = -1;
const SAFE_SQUARES: number[] = [0, 8, 13, 21, 26, 34, 39, 47];
const HEX_SAFE_SQUARES: number[] = [0, 8, 13, 21, 26, 34, 39, 47, 52, 60, 65, 73];

function isHexState(state: RulesState): boolean {
  if (state.mode === "hex") {
    return true;
  }
  if (state.players.length > 4) {
    return true;
  }
  for (let i = 0; i < state.players.length; i++) {
    if (state.players[i] >= 4) {
      return true;
    }
  }
  return false;
}

function createRulesState(players: number[], blocks: boolean): RulesState {
  const tokens: { [seat: string]: number[] } = {};
  const playersCopy: number[] = [];
  let useHex = players.length > 4;
  for (let i = 0; i < players.length; i++) {
    playersCopy.push(players[i]);
    tokens[String(players[i])] = [YARD, YARD, YARD, YARD];
    if (players[i] >= 4) {
      useHex = true;
    }
  }
  const st: RulesState = {
    players: playersCopy,
    turn: playersCopy.length > 0 ? playersCopy[0] : 0,
    tokens: tokens,
    sixes: 0,
    blocks: blocks,
    finished: [],
  };
  if (useHex) {
    st.mode = "hex";
  }
  return st;
}

function boardSquare(seat: number, progress: number, hexMode?: boolean): number {
  const mainLast = hexMode ? HEX_MAIN_LAST : MAIN_LAST;
  const trackLen = hexMode ? HEX_TRACK_LENGTH : TRACK_LENGTH;
  if (progress < 0 || progress > mainLast) {
    return -1;
  }
  return (seat * 13 + progress) % trackLen;
}

function isSafeSquare(square: number, hexMode?: boolean): boolean {
  return (hexMode ? HEX_SAFE_SQUARES : SAFE_SQUARES).indexOf(square) !== -1;
}

function isGameOver(state: RulesState): boolean {
  return state.players.length > 0 && state.finished.length >= state.players.length;
}

function copyRulesState(state: RulesState): RulesState {
  const tokensCopy: { [seat: string]: number[] } = {};
  const keys = Object.keys(state.tokens);
  for (let i = 0; i < keys.length; i++) {
    const key = keys[i];
    tokensCopy[key] = state.tokens[key].slice();
  }
  const copy: RulesState = {
    players: state.players.slice(),
    turn: state.turn,
    tokens: tokensCopy,
    sixes: state.sixes,
    blocks: state.blocks,
    finished: state.finished.slice(),
  };
  if (state.mode) {
    copy.mode = state.mode;
  }
  return copy;
}

function opponentBlockSquares(state: RulesState, seat: number, hexMode: boolean): number[] {
  const result: number[] = [];
  if (!state.blocks) {
    return result;
  }
  for (let i = 0; i < state.players.length; i++) {
    const other = state.players[i];
    if (other === seat) {
      continue;
    }
    const counts: { [sq: string]: number } = {};
    const otherTokens = state.tokens[String(other)];
    for (let j = 0; j < otherTokens.length; j++) {
      const sq = boardSquare(other, otherTokens[j], hexMode);
      if (sq < 0) {
        continue;
      }
      const key = String(sq);
      counts[key] = (counts[key] || 0) + 1;
    }
    const sqKeys = Object.keys(counts);
    for (let j = 0; j < sqKeys.length; j++) {
      const sqNum = Number(sqKeys[j]);
      if (counts[sqKeys[j]] >= 2 && result.indexOf(sqNum) === -1) {
        result.push(sqNum);
      }
    }
  }
  return result;
}

function legalMoves(state: RulesState, roll: number): number[] {
  const legal: number[] = [];
  if (isGameOver(state)) {
    return legal;
  }
  const nextSixes = roll === 6 ? state.sixes + 1 : 0;
  if (nextSixes >= 3) {
    return legal;
  }
  const hexMode = isHexState(state);
  const mainLast = hexMode ? HEX_MAIN_LAST : MAIN_LAST;
  const homeVal = hexMode ? HEX_HOME : HOME;
  const seat = state.turn;
  const seatTokens = state.tokens[String(seat)];
  const blocked = opponentBlockSquares(state, seat, hexMode);
  for (let i = 0; i < seatTokens.length; i++) {
    const progress = seatTokens[i];
    if (progress === homeVal) {
      continue;
    }
    if (progress === YARD) {
      if (roll !== 6) {
        continue;
      }
      if (blocked.indexOf(boardSquare(seat, 0, hexMode)) === -1) {
        legal.push(i);
      }
      continue;
    }
    const target = progress + roll;
    if (target > homeVal) {
      continue;
    }
    if (blocked.length > 0) {
      let isBlocked = false;
      const checkEnd = target < mainLast ? target : mainLast;
      for (let step = progress + 1; step <= checkEnd; step++) {
        if (blocked.indexOf(boardSquare(seat, step, hexMode)) !== -1) {
          isBlocked = true;
          break;
        }
      }
      if (isBlocked) {
        continue;
      }
    }
    legal.push(i);
  }
  return legal;
}

function nextUnfinishedSeat(players: number[], finished: number[], current: number): number {
  if (players.length === 0) {
    return current;
  }
  const idx = players.indexOf(current);
  if (idx === -1) {
    return current;
  }
  for (let offset = 1; offset <= players.length; offset++) {
    const candidate = players[(idx + offset) % players.length];
    if (finished.indexOf(candidate) === -1) {
      return candidate;
    }
  }
  return current;
}

function allHome(seatTokens: number[], homeVal: number): boolean {
  for (let i = 0; i < seatTokens.length; i++) {
    if (seatTokens[i] !== homeVal) {
      return false;
    }
  }
  return true;
}

function applyTurn(state: RulesState, roll: number, tokenIndex: number): ApplyResult {
  const next = copyRulesState(state);
  const path: number[] = [];
  const captured: CaptureRecord[] = [];
  if (isGameOver(next)) {
    return { state: next, path: path, captured: captured };
  }

  const hexMode = isHexState(next);
  const homeVal = hexMode ? HEX_HOME : HOME;
  const seat = next.turn;
  const nextSixes = roll === 6 ? next.sixes + 1 : 0;
  if (nextSixes >= 3) {
    next.sixes = 0;
    next.turn = nextUnfinishedSeat(next.players, next.finished, seat);
    return { state: next, path: path, captured: captured };
  }

  next.sixes = nextSixes;
  const legal = legalMoves(state, roll);
  if (legal.length === 0) {
    if (roll !== 6) {
      next.sixes = 0;
      next.turn = nextUnfinishedSeat(next.players, next.finished, seat);
    }
    return { state: next, path: path, captured: captured };
  }

  if (legal.indexOf(tokenIndex) === -1) {
    return { state: next, path: path, captured: captured };
  }

  const seatTokens = next.tokens[String(seat)];
  const oldProgress = seatTokens[tokenIndex];
  const newProgress = oldProgress === YARD ? 0 : oldProgress + roll;
  seatTokens[tokenIndex] = newProgress;

  if (oldProgress === YARD) {
    path.push(0);
  } else {
    for (let step = oldProgress + 1; step <= newProgress; step++) {
      path.push(step);
    }
  }

  let capturedAny = false;
  const landedSq = boardSquare(seat, newProgress, hexMode);
  if (landedSq >= 0 && !isSafeSquare(landedSq, hexMode)) {
    for (let i = 0; i < next.players.length; i++) {
      const other = next.players[i];
      if (other === seat) {
        continue;
      }
      const otherTokens = next.tokens[String(other)];
      for (let ti = 0; ti < otherTokens.length; ti++) {
        if (boardSquare(other, otherTokens[ti], hexMode) === landedSq) {
          otherTokens[ti] = YARD;
          capturedAny = true;
          captured.push({ seat: other, token: ti });
        }
      }
    }
  }

  if (allHome(seatTokens, homeVal) && next.finished.indexOf(seat) === -1) {
    next.finished.push(seat);
    const unfinished: number[] = [];
    for (let i = 0; i < next.players.length; i++) {
      const candidate = next.players[i];
      if (next.finished.indexOf(candidate) === -1) {
        unfinished.push(candidate);
      }
    }
    if (unfinished.length === 1) {
      next.finished.push(unfinished[0]);
    }
  }

  const seatFinished = next.finished.indexOf(seat) !== -1;
  const reachedHome = newProgress === homeVal;
  const keepTurn = (roll === 6 || capturedAny || reachedHome) && !seatFinished;
  if (!keepTurn && !isGameOver(next)) {
    next.sixes = 0;
    next.turn = nextUnfinishedSeat(next.players, next.finished, seat);
  }

  return { state: next, path: path, captured: captured };
}
