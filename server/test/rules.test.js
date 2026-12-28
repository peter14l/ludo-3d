const { test } = require("node:test");
const assert = require("node:assert");
const fs = require("node:fs");
const vm = require("node:vm");
const path = require("node:path");

function loadBundle() {
  const sandbox = {};
  vm.createContext(sandbox);
  vm.runInContext(
    fs.readFileSync(path.join(__dirname, "../build/index.js"), "utf8"),
    sandbox,
  );
  return sandbox;
}

test("all shared rules vectors pass", () => {
  const bundle = loadBundle();
  const vectorsPath = path.join(__dirname, "../../shared/rules-vectors.json");
  const vectors = JSON.parse(fs.readFileSync(vectorsPath, "utf8"));
  assert.ok(Array.isArray(vectors.cases) && vectors.cases.length > 0);

  for (const c of vectors.cases) {
    const legal = Array.from(bundle.legalMoves(c.state, c.roll));
    assert.deepStrictEqual(legal, c.legal, `${c.name}: legal mismatch`);

    if (c.after) {
      const moveIdx = typeof c.move === "number" ? c.move : -1;
      const result = bundle.applyTurn(c.state, c.roll, moveIdx);
      const after = JSON.parse(JSON.stringify(result.state));
      for (const key of Object.keys(c.after)) {
        assert.deepStrictEqual(
          after[key],
          c.after[key],
          `${c.name}: after.${key} mismatch`,
        );
      }
    }
  }
});

test("boardSquare maps all four seats and excludes yard/home column", () => {
  const bundle = loadBundle();
  assert.strictEqual(bundle.boardSquare(0, 0), 0);
  assert.strictEqual(bundle.boardSquare(1, 0), 13);
  assert.strictEqual(bundle.boardSquare(2, 0), 26);
  assert.strictEqual(bundle.boardSquare(3, 0), 39);
  assert.strictEqual(bundle.boardSquare(2, 30), 4);
  assert.strictEqual(bundle.boardSquare(0, -1), -1);
  assert.strictEqual(bundle.boardSquare(0, 51), -1);
});

test("applyTurn does not mutate input state and reports path/captured", () => {
  const bundle = loadBundle();
  const state = {
    players: [0, 2],
    turn: 0,
    tokens: { "0": [28, -1, -1, -1], "2": [4, -1, -1, -1] },
    sixes: 0,
    blocks: false,
    finished: [],
  };
  const result = bundle.applyTurn(state, 2, 0);
  assert.deepStrictEqual(Array.from(result.path), [29, 30]);
  assert.deepStrictEqual(JSON.parse(JSON.stringify(result.captured)), [
    { seat: 2, token: 0 },
  ]);
  assert.strictEqual(state.tokens["2"][0], 4);
});
