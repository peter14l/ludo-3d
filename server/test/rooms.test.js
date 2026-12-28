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

test("create_room and resolve_room round-trip case-insensitively", () => {
  const bundle = loadBundle();
  const ctx = { userId: "u1" };
  const created = JSON.parse(
    bundle.rpcCreateRoom(ctx, null, null, JSON.stringify({ protocol: 1, blocks: false })),
  );
  assert.match(created.code, /^[23456789ABCDEFGHJKLMNPQRSTUVWXYZ]{6}$/);
  assert.ok(typeof created.matchId === "string" && created.matchId.length > 0);

  const resolved = JSON.parse(
    bundle.rpcResolveRoom(
      { userId: "u2" },
      null,
      null,
      JSON.stringify({ protocol: 1, code: created.code.toLowerCase() }),
    ),
  );
  assert.strictEqual(resolved.matchId, created.matchId);
});

test("protocol mismatch is rejected with update_required", () => {
  const bundle = loadBundle();
  const resCreate = JSON.parse(
    bundle.rpcCreateRoom({ userId: "u1" }, null, null, JSON.stringify({ protocol: 99 })),
  );
  assert.strictEqual(resCreate.error, "update_required");

  const resResolve = JSON.parse(
    bundle.rpcResolveRoom({ userId: "u1" }, null, null, JSON.stringify({ protocol: 99, code: "ABCDEF" })),
  );
  assert.strictEqual(resResolve.error, "update_required");
});

test("resolve_room rate-limits after 10 failed lookups per user per minute", () => {
  const bundle = loadBundle();
  const ctx = { userId: "spammer" };
  for (let i = 0; i < 10; i++) {
    const res = JSON.parse(
      bundle.rpcResolveRoom(ctx, null, null, JSON.stringify({ protocol: 1, code: "ZZZZZZ" })),
    );
    assert.strictEqual(res.error, "room_not_found");
  }
  const blocked = JSON.parse(
    bundle.rpcResolveRoom(ctx, null, null, JSON.stringify({ protocol: 1, code: "ZZZZZZ" })),
  );
  assert.strictEqual(blocked.error, "rate_limited");
});
