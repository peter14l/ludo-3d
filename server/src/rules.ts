// Pure Ludo rules. Contract: docs/RULES.md and shared/rules-vectors.json.
// No imports or exports: tsc concatenates all files into one Nakama module.

interface RuleState {
  players: number[];
  turn: number;
  tokens: Record<number, number[]>;
  sixes: number;
  blocks: boolean;
  finished: number[];
}

interface RollResult {
  state: RuleState;
  legal: number[];
}

const RULES_SAFE_SQUARES: number[] = [0, 8, 13, 21, 26, 34, 39, 47];

function rulesBoardSquare(seat: number, progress: number): number {
  if (progress < 0 || progress > 50) return -1;
  return (seat * 13 + progress) % 52;
}

function rulesCloneState(state: RuleState): RuleState {
  const tokens: Record<number, number[]> = {};
  for (const key in state.tokens) {
    if (Object.prototype.hasOwnProperty.call(state.tokens, key)) {
      tokens[Number(key)] = state.tokens[Number(key)].slice();
    }
  }
  return {
    players: state.players.slice(),
    turn: state.turn,
    tokens: tokens,
    sixes: state.sixes,
    blocks: state.blocks,
    finished: state.finished.slice(),
  };
}

function rulesNextUnfinishedSeat(state: RuleState, from: number): number {
  const start = state.players.indexOf(from);
  if (start === -1) return from;
  for (let offset = 1; offset <= state.players.length; offset++) {
    const seat = state.players[(start + offset) % state.players.length];
    if (state.finished.indexOf(seat) === -1) return seat;
  }
  return from;
}

function rulesLegalTokens(state: RuleState, roll: number): number[] {
  const legal: number[] = [];
  if (state.finished.indexOf(state.turn) !== -1) return legal;
  const own: number[] = state.tokens[state.turn];
  if (!own || own.length !== 4) return legal;
  for (let i = 0; i < own.length; i++) {
    const progress = own[i];
    if (progress === 56) continue;
    if (progress === -1) {
      if (roll === 6) legal.push(i);
    } else if (progress + roll <= 56) {
      legal.push(i);
    }
  }
  return legal;
}

function rulesRoll(state: RuleState, roll: number): RollResult {
  const next = rulesCloneState(state);
  if (roll !== Math.floor(roll) || roll < 1 || roll > 6) {
    return { state: next, legal: [] };
  }
  next.sixes = roll === 6 ? state.sixes + 1 : 0;
  const legal = next.sixes === 3 ? [] : rulesLegalTokens(next, roll);
  if (legal.length === 0) {
    // Three sixes pass the turn; a 6 with no other legal move keeps it.
    if (next.sixes === 3 || roll !== 6) {
      next.sixes = 0;
      next.turn = rulesNextUnfinishedSeat(next, next.turn);
    }
  }
  return { state: next, legal };
}

function rulesApplyRoll(state: RuleState, roll: number, token?: number): RollResult {
  const result = rulesRoll(state, roll);
  const next = result.state;
  if (token === undefined || result.legal.indexOf(token) === -1) return result;

  const seat = next.turn;
  const from = next.tokens[seat][token];
  const dest = from === -1 ? 0 : from + roll;
  next.tokens[seat][token] = dest;

  let captured = false;
  if (dest >= 0 && dest <= 50) {
    const square = rulesBoardSquare(seat, dest);
    if (RULES_SAFE_SQUARES.indexOf(square) === -1) {
      for (let o = 0; o < next.players.length; o++) {
        const opponent = next.players[o];
        if (opponent === seat || next.finished.indexOf(opponent) !== -1) continue;
        const opponentTokens = next.tokens[opponent];
        for (let t = 0; t < opponentTokens.length; t++) {
          if (rulesBoardSquare(opponent, opponentTokens[t]) === square) {
            opponentTokens[t] = -1;
            captured = true;
          }
        }
      }
    }
  }

  let allHome = true;
  for (let t = 0; t < next.tokens[seat].length; t++) {
    if (next.tokens[seat][t] !== 56) {
      allHome = false;
      break;
    }
  }
  if (allHome && next.finished.indexOf(seat) === -1) next.finished.push(seat);

  let lastUnfinished = -1;
  let unfinishedCount = 0;
  for (let p = 0; p < next.players.length; p++) {
    if (next.finished.indexOf(next.players[p]) === -1) {
      unfinishedCount++;
      lastUnfinished = next.players[p];
    }
  }
  if (unfinishedCount === 1 && lastUnfinished !== -1) next.finished.push(lastUnfinished);

  const keepTurn = !allHome && (roll === 6 || captured);
  if (!keepTurn) {
    next.sixes = 0;
    next.turn = rulesNextUnfinishedSeat(next, seat);
  }
  return { state: next, legal: result.legal };
}
