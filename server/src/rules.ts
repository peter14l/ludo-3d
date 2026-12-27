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
