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
