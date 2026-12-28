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

test("snakes rules match shared vectors", () => {
  const b = loadBundle();
  const vectorsPath = path.join(__dirname, "../../shared/snakes-vectors.json");
  const vectors = JSON.parse(fs.readFileSync(vectorsPath, "utf8"));

  for (const c of vectors.cases) {
    const res = b.applySnakesTurn(c.state, c.roll);
    assert.deepStrictEqual(Array.from(res.path), c.path, `${c.name}: path mismatch`);
    assert.strictEqual(res.jump, c.jump, `${c.name}: jump mismatch`);
    if (c.after.turn !== undefined) {
      assert.strictEqual(res.state.turn, c.after.turn, `${c.name}: turn mismatch`);
    }
    if (c.after.tokens !== undefined) {
      assert.deepStrictEqual(
        JSON.parse(JSON.stringify(res.state.tokens)),
        c.after.tokens,
        `${c.name}: tokens mismatch`,
      );
    }
    if (c.after.finished !== undefined) {
      assert.deepStrictEqual(
        Array.from(res.state.finished),
        c.after.finished,
        `${c.name}: finished mismatch`,
      );
    }
  }
});

test("snakes supports 2 to 6 players with 1 token per seat", () => {
  const b = loadBundle();
  const st = b.createSnakesState([0, 1, 2, 3, 4, 5]);
  assert.strictEqual(st.players.length, 6);
  for (let s = 0; s < 6; s++) {
    assert.deepStrictEqual(Array.from(st.tokens[String(s)]), [0]);
  }
  assert.strictEqual(b.isSnakesGameOver(st), false);
});
