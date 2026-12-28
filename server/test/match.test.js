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

function makeFakeNakama() {
  const store = {};
  return {
    binaryToString: (data) => Buffer.from(data).toString("utf8"),
    matchCreate: () => "match-1",
    storageRead: (objs) =>
      objs
        .map((o) => {
          const k = `${o.collection}:${o.key}`;
          return store[k] ? { value: store[k] } : null;
        })
        .filter(Boolean),
    storageWrite: (objs) => {
      for (const o of objs) {
        store[`${o.collection}:${o.key}`] = o.value;
      }
    },
    storageDelete: (objs) => {
      for (const o of objs) {
        delete store[`${o.collection}:${o.key}`];
      }
    },
  };
}

function makeFakeDispatcher() {
  const sent = [];
  return {
    sent,
    broadcastMessage: (opCode, data, presences) => {
      sent.push({
        opCode,
        payload: JSON.parse(data),
        targets: presences ? presences.map((p) => p.userId) : "all",
      });
    },
    matchLabelUpdate: () => {},
  };
}

function msg(sender, opCode, obj) {
  return {
    sender,
    opCode,
    data: Buffer.from(JSON.stringify(obj), "utf8"),
  };
}

test("match lobby join, host transfer, full rejection, and start", () => {
  const b = loadBundle();
  const nk = makeFakeNakama();
  const disp = makeFakeDispatcher();
  let state = b.matchInit(null, null, nk, { code: "K7QM2X", blocks: false }).state;

  const p1 = { userId: "u1", username: "Alice" };
  const p2 = { userId: "u2", username: "Bob" };
  const p3 = { userId: "u3", username: "Cara" };
  const p4 = { userId: "u4", username: "Dan" };
  const p5 = { userId: "u5", username: "Eve" };
  const p6 = { userId: "u6", username: "Fay" };
  const p7 = { userId: "u7", username: "Gus" };

  state = b.matchJoin(null, null, nk, disp, 1, state, [p1, p2]).state;
  assert.strictEqual(state.hostUserId, "u1");
  assert.strictEqual(state.seats.length, 2);

  // Host leaves lobby -> p2 becomes host.
  state = b.matchLeave(null, null, nk, disp, 2, state, [p1]).state;
  assert.strictEqual(state.hostUserId, "u2");

  state = b.matchJoin(null, null, nk, disp, 3, state, [p1, p3, p4, p5, p6]).state;
  assert.strictEqual(state.seats.length, 6);

  const attempt = b.matchJoinAttempt(null, null, nk, disp, 4, state, p7, {});
  assert.strictEqual(attempt.accept, false);
  assert.strictEqual(attempt.rejectMessage, "room_full");

  // Non-host start rejected.
  disp.sent.length = 0;
  state = b.matchLoop(null, null, nk, disp, 5, state, [msg(p1, 2, {})]).state;
  assert.strictEqual(disp.sent[0].opCode, 8);
  assert.strictEqual(disp.sent[0].payload.code, "not_your_turn");

  // Host starts 6-player match (hex mode).
  disp.sent.length = 0;
  state = b.matchLoop(null, null, nk, disp, 6, state, [msg(p2, 2, {})]).state;
  assert.strictEqual(state.phase, "await_roll");
  assert.deepStrictEqual(Array.from(state.rules.players), [0, 1, 2, 3, 4, 5]);
  assert.strictEqual(state.rules.mode, "hex");
});

test("match enforces turn order, stale seq, reconnect, emote, and timeout bot", () => {
  const b = loadBundle();
  const nk = makeFakeNakama();
  const disp = makeFakeDispatcher();
  let state = b.matchInit(null, null, nk, { code: "AB23CD", blocks: false }).state;

  const p1 = { userId: "u1", username: "Alice" };
  const p2 = { userId: "u2", username: "Bob" };
  state = b.matchJoin(null, null, nk, disp, 1, state, [p1, p2]).state;
  state = b.matchLoop(null, null, nk, disp, 2, state, [msg(p1, 2, {})]).state;
  assert.strictEqual(state.phase, "await_roll");
  assert.deepStrictEqual(Array.from(state.rules.players), [0, 2]);

  // Wrong turn rejected.
  disp.sent.length = 0;
  state = b.matchLoop(null, null, nk, disp, 3, state, [msg(p2, 3, { seq: state.seq })]).state;
  assert.strictEqual(disp.sent[0].opCode, 8);
  assert.strictEqual(disp.sent[0].payload.code, "not_your_turn");

  // Stale seq ignored (sends snapshot, no roll).
  const beforeSeq = state.seq;
  disp.sent.length = 0;
  state = b.matchLoop(null, null, nk, disp, 4, state, [msg(p1, 3, { seq: beforeSeq - 1 })]).state;
  assert.strictEqual(state.seq, beforeSeq);
  assert.strictEqual(disp.sent[0].opCode, 1);

  // Reconnect holds exact same seat.
  state = b.matchLeave(null, null, nk, disp, 5, state, [p2]).state;
  const rejoinAttempt = b.matchJoinAttempt(null, null, nk, disp, 6, state, p2, {});
  assert.strictEqual(rejoinAttempt.accept, true);
  state = b.matchJoin(null, null, nk, disp, 7, state, [p2]).state;
  assert.strictEqual(state.seats[1].userId, "u2");
  assert.strictEqual(state.seats[1].connected, true);

  // Emote broadcasts seat.
  disp.sent.length = 0;
  state = b.matchLoop(null, null, nk, disp, 8, state, [msg(p2, 7, { id: "gg" })]).state;
  assert.strictEqual(disp.sent[0].opCode, 7);
  assert.deepStrictEqual(disp.sent[0].payload, { id: "gg", seat: 2 });

  // Voice chunk relays sender seat and pcm.
  disp.sent.length = 0;
  state = b.matchLoop(null, null, nk, disp, 9, state, [msg(p2, 10, { pcm: "AAAA" })]).state;
  assert.strictEqual(disp.sent[0].opCode, 10);
  assert.deepStrictEqual(disp.sent[0].payload, { seat: 2, pcm: "AAAA" });

  // WebRTC signal routes strictly to targetSeat.
  disp.sent.length = 0;
  state = b.matchLoop(null, null, nk, disp, 10, state, [
    msg(p2, 11, { targetSeat: 0, kind: "offer", data: "sdp-offer" }),
  ]).state;
  assert.strictEqual(disp.sent[0].opCode, 11);
  assert.deepStrictEqual(Array.from(disp.sent[0].targets), ["u1"]);
  assert.deepStrictEqual(disp.sent[0].payload, { fromSeat: 2, kind: "offer", data: "sdp-offer" });

  // Compact webcam video frame relays sender seat and jpg.
  disp.sent.length = 0;
  state = b.matchLoop(null, null, nk, disp, 11, state, [
    msg(p2, 12, { jpg: "/9j/4AAQ" }),
  ]).state;
  assert.strictEqual(disp.sent[0].opCode, 12);
  assert.deepStrictEqual(disp.sent[0].payload, { seat: 2, jpg: "/9j/4AAQ" });

  // Timeout forces server bot roll.
  state.deadline = Date.now() - 1000;
  disp.sent.length = 0;
  state = b.matchLoop(null, null, nk, disp, 12, state, []).state;
  assert.ok(disp.sent.some((m) => m.opCode === 4));
});

test("chooseBotMove matches priority order", () => {
  const b = loadBundle();
  const state = {
    players: [0, 2],
    turn: 0,
    tokens: { 0: [54, 28, -1, 10], 2: [4, -1, -1, -1] },
    sixes: 0,
    blocks: false,
    finished: [],
  };
  assert.strictEqual(b.chooseBotMove(state, 2, [0, 1, 3]), 1);
});

test("match switches cleanly between ludo and snakes for up to 6 players", () => {
  const b = loadBundle();
  const nk = makeFakeNakama();
  const disp = makeFakeDispatcher();
  let state = b.matchInit(null, null, nk, { code: "SNK234", blocks: false, game: "ludo" }).state;

  const p1 = { userId: "u1", username: "Alice" };
  const p2 = { userId: "u2", username: "Bob" };
  state = b.matchJoin(null, null, nk, disp, 1, state, [p1, p2]).state;
  assert.strictEqual(state.game, "ludo");

  // Non-host cannot switch game.
  disp.sent.length = 0;
  state = b.matchLoop(null, null, nk, disp, 2, state, [msg(p2, 13, { game: "snakes" })]).state;
  assert.strictEqual(state.game, "ludo");
  assert.strictEqual(disp.sent[0].opCode, 8);
  assert.strictEqual(disp.sent[0].payload.code, "not_your_turn");

  // Host switches to snakes in lobby.
  disp.sent.length = 0;
  state = b.matchLoop(null, null, nk, disp, 3, state, [msg(p1, 13, { game: "snakes" })]).state;
  assert.strictEqual(state.game, "snakes");
  assert.strictEqual(disp.sent[0].opCode, 1);
  assert.strictEqual(disp.sent[0].payload.game, "snakes");

  // Start snakes match -> 1 token per seat starting at 0.
  state = b.matchLoop(null, null, nk, disp, 4, state, [msg(p1, 2, {})]).state;
  assert.strictEqual(state.phase, "await_roll");
  assert.deepStrictEqual(Array.from(state.rules.tokens["0"]), [0]);
  assert.deepStrictEqual(Array.from(state.rules.tokens["2"]), [0]);

  // Roll in snakes auto-resolves without entering await_move.
  disp.sent.length = 0;
  state = b.matchLoop(null, null, nk, disp, 5, state, [msg(p1, 3, { seq: state.seq })]).state;
  assert.strictEqual(state.phase, "await_roll");
  assert.ok(disp.sent.some((m) => m.opCode === 4));
  assert.ok(disp.sent.some((m) => m.opCode === 1));

  // Host switches back to ludo mid-match -> resets immediately to fresh ludo match.
  disp.sent.length = 0;
  state = b.matchLoop(null, null, nk, disp, 6, state, [msg(p1, 13, { game: "ludo" })]).state;
  assert.strictEqual(state.game, "ludo");
  assert.strictEqual(state.phase, "await_roll");
  assert.deepStrictEqual(Array.from(state.rules.tokens["0"]), [-1, -1, -1, -1]);
});
