const { test } = require("node:test");
const assert = require("node:assert");
const fs = require("node:fs");
const vm = require("node:vm");
const path = require("node:path");

test("health reports protocol 2", () => {
  const sandbox = {};
  vm.createContext(sandbox);
  vm.runInContext(fs.readFileSync(path.join(__dirname, "../build/index.js"), "utf8"), sandbox);
  assert.deepStrictEqual(JSON.parse(sandbox.rpcHealth()), { ok: true, protocol: 2 });
});
