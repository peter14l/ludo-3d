// Pure Snake & Ladder rules supporting 2 to 6 players on a fixed 10x10 board.
// Compiled into one ES5 bundle via tsconfig.json: no import/export.

interface SnakesState {
  players: number[];
  turn: number;
  tokens: { [seat: string]: number[] };
  finished: number[];
}

interface SnakesApplyResult {
  state: SnakesState;
  path: number[];
  jump: string; // "" | "ladder" | "snake"
}

const SNAKES_OFF_BOARD = 0;
const SNAKES_GOAL = 100;

const SNAKES_LADDERS: { [from: string]: number } = {
  "4": 14,
  "9": 31,
  "20": 38,
  "28": 84,
  "40": 59,
  "51": 67,
  "63": 81,
  "71": 91,
};

const SNAKES_HEADS: { [from: string]: number } = {
  "17": 7,
  "54": 34,
  "62": 19,
  "64": 60,
  "87": 24,
  "93": 73,
  "95": 75,
  "99": 78,
};

function createSnakesState(players: number[]): SnakesState {
  const tokens: { [seat: string]: number[] } = {};
  const playersCopy: number[] = [];
  for (let i = 0; i < players.length; i++) {
    playersCopy.push(players[i]);
    tokens[String(players[i])] = [SNAKES_OFF_BOARD];
  }
  return {
    players: playersCopy,
    turn: playersCopy.length > 0 ? playersCopy[0] : 0,
    tokens: tokens,
    finished: [],
  };
}

function isSnakesGameOver(state: SnakesState): boolean {
  return state.players.length > 0 && state.finished.length >= state.players.length;
}

function copySnakesState(state: SnakesState): SnakesState {
  const tokensCopy: { [seat: string]: number[] } = {};
  const keys = Object.keys(state.tokens);
  for (let i = 0; i < keys.length; i++) {
    const key = keys[i];
    tokensCopy[key] = state.tokens[key].slice();
  }
  return {
    players: state.players.slice(),
    turn: state.turn,
    tokens: tokensCopy,
    finished: state.finished.slice(),
  };
}

function nextSnakesSeat(players: number[], current: number): number {
  if (players.length === 0) {
    return current;
  }
  const idx = players.indexOf(current);
  if (idx === -1) {
    return current;
  }
  return players[(idx + 1) % players.length];
}

function buildSnakesFinishedOrder(state: SnakesState, winner: number): number[] {
  const others: { seat: number; pos: number; order: number }[] = [];
  for (let i = 0; i < state.players.length; i++) {
    const s = state.players[i];
    if (s === winner) {
      continue;
    }
    const arr = state.tokens[String(s)];
    const pos = arr && arr.length > 0 ? arr[0] : SNAKES_OFF_BOARD;
    others.push({ seat: s, pos: pos, order: i });
  }
  others.sort(function (a, b): number {
    if (b.pos !== a.pos) {
      return b.pos - a.pos;
    }
    return a.order - b.order;
  });
  const finished: number[] = [winner];
  for (let i = 0; i < others.length; i++) {
    finished.push(others[i].seat);
  }
  return finished;
}

function snakesLegalMoves(state: SnakesState, roll: number): number[] {
  if (isSnakesGameOver(state)) {
    return [];
  }
  const seatTokens = state.tokens[String(state.turn)];
  if (!seatTokens || seatTokens.length === 0) {
    return [];
  }
  const pos = seatTokens[0];
  if (pos === SNAKES_OFF_BOARD) {
    return roll === 6 ? [0] : [];
  }
  if (pos + roll > SNAKES_GOAL) {
    return [];
  }
  return [0];
}

function applySnakesTurn(state: SnakesState, roll: number): SnakesApplyResult {
  const next = copySnakesState(state);
  const path: number[] = [];
  let jump = "";
  if (isSnakesGameOver(next)) {
    return { state: next, path: path, jump: jump };
  }

  const seat = next.turn;
  const seatTokens = next.tokens[String(seat)];
  const pos = seatTokens && seatTokens.length > 0 ? seatTokens[0] : SNAKES_OFF_BOARD;

  if (pos === SNAKES_OFF_BOARD) {
    if (roll === 6) {
      seatTokens[0] = 1;
      path.push(1);
    }
  } else if (pos + roll <= SNAKES_GOAL) {
    let target = pos + roll;
    for (let step = pos + 1; step <= target; step++) {
      path.push(step);
    }
    const targetKey = String(target);
    if (SNAKES_LADDERS[targetKey] !== undefined) {
      target = SNAKES_LADDERS[targetKey];
      path.push(target);
      jump = "ladder";
    } else if (SNAKES_HEADS[targetKey] !== undefined) {
      target = SNAKES_HEADS[targetKey];
      path.push(target);
      jump = "snake";
    }
    seatTokens[0] = target;
  }

  if (seatTokens[0] === SNAKES_GOAL) {
    next.finished = buildSnakesFinishedOrder(next, seat);
    return { state: next, path: path, jump: jump };
  }

  if (roll !== 6) {
    next.turn = nextSnakesSeat(next.players, seat);
  }
  return { state: next, path: path, jump: jump };
}
