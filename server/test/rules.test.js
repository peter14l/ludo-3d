const { test } = require("node:test");
const assert = require("node:assert");
const fs = require("node:fs");
const vm = require("node:vm");
const path = require("node:path");

const BUILD = path.join(__dirname, "../build/index.js");
const VECTORS = path.join(__dirname, "../../shared/rules-vectors.json");

function loadModule() {
  const sandbox = {};
  vm.createContext(sandbox);
  vm.runInContext(fs.readFileSync(BUILD, "utf8"), sandbox);
  return sandbox;
}

function vectors() {
  return JSON.parse(fs.readFileSync(VECTORS, "utf8")).cases;
}

// Values built inside the vm realm have a different Array/Object prototype.
function plain(value) {
  return JSON.parse(JSON.stringify(value));
}

test("shared vectors: legal lists match", () => {
  const rules = loadModule();
  for (const vector of vectors()) {
    const result = rules.rulesRoll(vector.state, vector.roll);
    assert.deepStrictEqual(plain(result.legal), vector.legal, vector.name);
  }
});

test("shared vectors: roll-only state transitions match", () => {
  const rules = loadModule();
  for (const vector of vectors()) {
    if (vector.move !== undefined) continue;
    const result = rules.rulesRoll(vector.state, vector.roll);
    for (const key of Object.keys(vector.after)) {
      assert.deepStrictEqual(plain(result.state[key]), vector.after[key], `${vector.name}: ${key}`);
    }
  }
});

test("board square mapping for all four seats", () => {
  const rules = loadModule();
  for (let seat = 0; seat < 4; seat++) {
    for (let progress = 0; progress <= 50; progress++) {
      assert.strictEqual(rules.rulesBoardSquare(seat, progress), (seat * 13 + progress) % 52);
    }
    assert.strictEqual(rules.rulesBoardSquare(seat, -1), -1);
    assert.strictEqual(rules.rulesBoardSquare(seat, 51), -1);
    assert.strictEqual(rules.rulesBoardSquare(seat, 56), -1);
  }
});

test("yard opens only on a six and home column needs an exact roll", () => {
  const rules = loadModule();
  const state = {
    players: [0, 2],
    turn: 0,
    tokens: { 0: [-1, 50, 55, 56], 2: [-1, -1, -1, -1] },
    sixes: 0,
    blocks: false,
    finished: [],
  };
  assert.deepStrictEqual(plain(rules.rulesRoll(state, 5).legal), [1]);
  assert.deepStrictEqual(plain(rules.rulesRoll(state, 6).legal), [0, 1]);
  assert.deepStrictEqual(plain(rules.rulesRoll(state, 1).legal), [1, 2]);
  assert.deepStrictEqual(plain(rules.rulesRoll(state, 2).legal), [1]);
});

test("a six with no legal moves keeps the turn and its six count", () => {
  const rules = loadModule();
  const state = {
    players: [0, 2],
    turn: 0,
    tokens: { 0: [56, 56, 55, 55], 2: [-1, -1, -1, -1] },
    sixes: 0,
    blocks: false,
    finished: [],
  };
  const result = rules.rulesRoll(state, 6);
  assert.deepStrictEqual(plain(result.legal), []);
  assert.strictEqual(result.state.turn, 0);
  assert.strictEqual(result.state.sixes, 1);
});

test("rulesRoll does not mutate the input state", () => {
  const rules = loadModule();
  const vector = vectors()[1];
  const before = JSON.stringify(vector.state);
  rules.rulesRoll(vector.state, vector.roll);
  assert.strictEqual(JSON.stringify(vector.state), before);
});

test("invalid rolls produce no legal moves", () => {
  const rules = loadModule();
  const state = vectors()[1].state;
  for (const roll of [0, 7, -1, 1.5]) {
    assert.deepStrictEqual(plain(rules.rulesRoll(state, roll).legal), []);
  }
});

test("shared vectors: applied moves match", () => {
  const rules = loadModule();
  let checked = 0;
  for (const vector of vectors()) {
    if (vector.move === undefined) continue;
    checked++;
    const result = rules.rulesApplyRoll(vector.state, vector.roll, vector.move);
    assert.deepStrictEqual(plain(result.legal), vector.legal, `${vector.name}: legal`);
    for (const key of Object.keys(vector.after)) {
      assert.deepStrictEqual(plain(result.state[key]), vector.after[key], `${vector.name}: ${key}`);
    }
  }
  assert.ok(checked >= 4, "expected move vectors");
});

test("illegal token indices do not move anything", () => {
  const rules = loadModule();
  const vector = vectors()[4];
  for (const token of [-1, 1, 4, 99]) {
    const result = rules.rulesApplyRoll(vector.state, vector.roll, token);
    assert.deepStrictEqual(plain(result.state), plain(rules.rulesRoll(vector.state, vector.roll).state));
  }
});

test("finishing the last opponent ends the game and appends the final seat", () => {
  const rules = loadModule();
  const vector = vectors().find((c) => c.name === "exact roll reaches home and finishes");
  const result = rules.rulesApplyRoll(vector.state, vector.roll, vector.move);
  assert.deepStrictEqual(plain(result.state.finished), [0, 2]);
});

test("a six keeps the turn and increments sixes after moving", () => {
  const rules = loadModule();
  const state = {
    players: [0, 1, 2],
    turn: 0,
    tokens: { 0: [5, -1, -1, -1], 1: [-1, -1, -1, -1], 2: [-1, -1, -1, -1] },
    sixes: 0,
    blocks: false,
    finished: [],
  };
  const result = rules.rulesApplyRoll(state, 6, 0);
  assert.strictEqual(result.state.turn, 0);
  assert.strictEqual(result.state.sixes, 1);
  assert.strictEqual(result.state.tokens[0][0], 11);
});

test("capture sends every opponent token on that square back to the yard", () => {
  const rules = loadModule();
  const state = {
    players: [0, 1, 2],
    turn: 0,
    tokens: { 0: [28, -1, -1, -1], 1: [17, 17, -1, -1], 2: [4, -1, -1, -1] },
    sixes: 0,
    blocks: false,
    finished: [],
  };
  const result = rules.rulesApplyRoll(state, 2, 0);
  assert.strictEqual(result.state.turn, 0);
  assert.deepStrictEqual(plain(result.state.tokens[1]), [-1, -1, -1, -1]);
  assert.deepStrictEqual(plain(result.state.tokens[2]), [-1, -1, -1, -1]);
});

test("a finished seat does not end a three-player game early", () => {
  const rules = loadModule();
  const state = {
    players: [0, 1, 2],
    turn: 0,
    tokens: { 0: [54, 56, 56, 56], 1: [-1, -1, -1, -1], 2: [-1, -1, -1, -1] },
    sixes: 0,
    blocks: false,
    finished: [],
  };
  const result = rules.rulesApplyRoll(state, 2, 0);
  assert.deepStrictEqual(plain(result.state.finished), [0]);
  assert.strictEqual(result.state.turn, 1);
});

test("rulesApplyRoll does not mutate the input state", () => {
  const rules = loadModule();
  const vector = vectors()[5];
  const before = JSON.stringify(vector.state);
  rules.rulesApplyRoll(vector.state, vector.roll, vector.move);
  assert.strictEqual(JSON.stringify(vector.state), before);
});
