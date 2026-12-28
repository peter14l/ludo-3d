// Authoritative Nakama match handler for private Ludo rooms.
// Contract: docs/PROTOCOL.md and docs/RULES.md.
// Compiled into one ES5 bundle: no import/export.

const MATCH_MODULE_NAME = "ludo";
const TURN_TIMEOUT_MS = 20000;
const EMPTY_MATCH_CLOSE_MS = 120000;
const MAX_PLAYERS = 6;
const TICK_RATE = 1;

const OP_SNAPSHOT = 1;
const OP_START = 2;
const OP_ROLL = 3;
const OP_ROLLED = 4;
const OP_MOVE = 5;
const OP_MOVED = 6;
const OP_EMOTE = 7;
const OP_ERROR = 8;
const OP_REMATCH = 9;
const OP_VOICE = 10;
const OP_RTC_SIGNAL = 11;
const OP_VIDEO = 12;
const OP_SWITCH_GAME = 13;
const MAX_VOICE_PAYLOAD_BYTES = 16384;
const MAX_SIGNAL_PAYLOAD_BYTES = 32768;
const MAX_VIDEO_PAYLOAD_BYTES = 24576;

interface SeatSlot {
  slot: number;
  seat: number;
  userId: string;
  username: string;
  connected: boolean;
}

interface LudoMatchState {
  code: string;
  blocks: boolean;
  game: string; // "ludo" | "snakes"
  phase: string; // "lobby" | "await_roll" | "await_move" | "ended"
  seq: number;
  hostUserId: string;
  seats: SeatSlot[];
  rules: RulesState | SnakesState | null;
  lastRoll: number;
  lastLegal: number[];
  deadline: number;
  emptySinceMs: number;
}

function findSeatByUser(state: LudoMatchState, userId: string): SeatSlot | null {
  for (let i = 0; i < state.seats.length; i++) {
    if (state.seats[i].userId === userId) {
      return state.seats[i];
    }
  }
  return null;
}

function activeSeatsForCount(count: number): number[] {
  if (count === 2) {
    return [0, 2];
  }
  if (count === 3) {
    return [0, 1, 2];
  }
  if (count === 4) {
    return [0, 1, 2, 3];
  }
  if (count === 5) {
    return [0, 1, 2, 3, 4];
  }
  return [0, 1, 2, 3, 4, 5];
}

function buildSnapshotPayload(state: LudoMatchState): string {
  return JSON.stringify({
    seq: state.seq,
    phase: state.phase,
    game: state.game,
    code: state.code,
    host: state.hostUserId,
    seats: state.seats,
    state: state.rules,
    deadline: state.deadline,
  });
}

function sendError(
  dispatcher: nkruntime.MatchDispatcher,
  presence: nkruntime.Presence,
  code: string,
): void {
  dispatcher.broadcastMessage(OP_ERROR, JSON.stringify({ code: code }), [presence], null, true);
}

function broadcastSnapshot(
  dispatcher: nkruntime.MatchDispatcher,
  state: LudoMatchState,
  targets: nkruntime.Presence[] | null,
): void {
  dispatcher.broadcastMessage(OP_SNAPSHOT, buildSnapshotPayload(state), targets, null, true);
}

function rollDieServer(): number {
  return 1 + Math.floor(Math.random() * 6);
}

function startNewMatchState(state: LudoMatchState, nowMs: number): void {
  const seatNums = activeSeatsForCount(state.seats.length);
  for (let i = 0; i < state.seats.length; i++) {
    state.seats[i].seat = seatNums[i];
  }
  state.rules =
    state.game === "snakes"
      ? createSnakesState(seatNums)
      : createRulesState(seatNums, state.blocks);
  state.phase = "await_roll";
  state.lastRoll = 0;
  state.lastLegal = [];
  state.seq += 1;
  state.deadline = nowMs + TURN_TIMEOUT_MS;
}

function executeRoll(
  state: LudoMatchState,
  dispatcher: nkruntime.MatchDispatcher,
  value: number,
  nowMs: number,
): void {
  if (!state.rules || state.phase !== "await_roll") {
    return;
  }
  const seat = state.rules.turn;

  if (state.game === "snakes") {
    const snakesRules = state.rules as SnakesState;
    const legalSnakes = snakesLegalMoves(snakesRules, value);
    state.lastRoll = value;
    state.lastLegal = [];
    state.seq += 1;
    dispatcher.broadcastMessage(
      OP_ROLLED,
      JSON.stringify({ seq: state.seq, seat: seat, value: value, legal: legalSnakes }),
      null,
      null,
      true,
    );
    const sRes = applySnakesTurn(snakesRules, value);
    state.rules = sRes.state;
    if (sRes.path.length > 0) {
      state.seq += 1;
      dispatcher.broadcastMessage(
        OP_MOVED,
        JSON.stringify({
          seq: state.seq,
          seat: seat,
          token: 0,
          path: sRes.path,
          captured: [],
        }),
        null,
        null,
        true,
      );
    }
    if (isSnakesGameOver(sRes.state)) {
      state.phase = "ended";
      state.deadline = 0;
    } else {
      state.phase = "await_roll";
      state.deadline = nowMs + TURN_TIMEOUT_MS;
    }
    state.seq += 1;
    broadcastSnapshot(dispatcher, state, null);
    return;
  }

  const ludoRules = state.rules as RulesState;
  const legal = legalMoves(ludoRules, value);
  state.lastRoll = value;
  state.lastLegal = legal.slice();
  state.seq += 1;

  dispatcher.broadcastMessage(
    OP_ROLLED,
    JSON.stringify({ seq: state.seq, seat: seat, value: value, legal: legal }),
    null,
    null,
    true,
  );

  if (legal.length === 0) {
    const res = applyTurn(ludoRules, value, -1);
    state.rules = res.state;
    state.lastLegal = [];
    if (isGameOver(res.state)) {
      state.phase = "ended";
      state.deadline = 0;
    } else {
      state.phase = "await_roll";
      state.deadline = nowMs + TURN_TIMEOUT_MS;
    }
    state.seq += 1;
    broadcastSnapshot(dispatcher, state, null);
  } else {
    state.phase = "await_move";
    state.deadline = nowMs + TURN_TIMEOUT_MS;
  }
}

function executeMove(
  state: LudoMatchState,
  dispatcher: nkruntime.MatchDispatcher,
  tokenIdx: number,
  nowMs: number,
): boolean {
  if (!state.rules || state.phase !== "await_move" || state.game === "snakes") {
    return false;
  }
  if (state.lastLegal.indexOf(tokenIdx) === -1) {
    return false;
  }
  const ludoRules = state.rules as RulesState;
  const seat = ludoRules.turn;
  const res = applyTurn(ludoRules, state.lastRoll, tokenIdx);
  state.rules = res.state;
  state.lastLegal = [];
  state.seq += 1;

  dispatcher.broadcastMessage(
    OP_MOVED,
    JSON.stringify({
      seq: state.seq,
      seat: seat,
      token: tokenIdx,
      path: res.path,
      captured: res.captured,
    }),
    null,
    null,
    true,
  );

  if (isGameOver(res.state)) {
    state.phase = "ended";
    state.deadline = 0;
  } else {
    state.phase = "await_roll";
    state.deadline = nowMs + TURN_TIMEOUT_MS;
  }
  state.seq += 1;
  broadcastSnapshot(dispatcher, state, null);
  return true;
}

function safeParseJson(data: string): { [key: string]: unknown } | null {
  try {
    const parsed: unknown = data ? JSON.parse(data) : {};
    if (parsed !== null && typeof parsed === "object" && !Array.isArray(parsed)) {
      return parsed as { [key: string]: unknown };
    }
    return null;
  } catch (_e) {
    return null;
  }
}

function matchInit(
  _ctx: nkruntime.Context,
  _logger: nkruntime.Logger,
  _nk: nkruntime.Nakama,
  params: { [key: string]: unknown },
): { state: LudoMatchState; tickRate: number; label: string } {
  const code = typeof params["code"] === "string" ? String(params["code"]) : "";
  const blocks = params["blocks"] === true;
  const game = normalizeGameType(params["game"]);
  const state: LudoMatchState = {
    code: code,
    blocks: blocks,
    game: game,
    phase: "lobby",
    seq: 1,
    hostUserId: "",
    seats: [],
    rules: null,
    lastRoll: 0,
    lastLegal: [],
    deadline: 0,
    emptySinceMs: Date.now(),
  };
  return {
    state: state,
    tickRate: TICK_RATE,
    label: JSON.stringify({ code: code, phase: "lobby", game: game }),
  };
}

function matchJoinAttempt(
  _ctx: nkruntime.Context,
  _logger: nkruntime.Logger,
  _nk: nkruntime.Nakama,
  _dispatcher: nkruntime.MatchDispatcher,
  _tick: number,
  state: LudoMatchState,
  presence: nkruntime.Presence,
  _metadata: { [key: string]: unknown },
): { state: LudoMatchState; accept: boolean; rejectMessage?: string } {
  const existing = findSeatByUser(state, presence.userId);
  if (existing) {
    return { state: state, accept: true };
  }
  if (state.phase !== "lobby") {
    return { state: state, accept: false, rejectMessage: "room_full" };
  }
  if (state.seats.length >= MAX_PLAYERS) {
    return { state: state, accept: false, rejectMessage: "room_full" };
  }
  return { state: state, accept: true };
}

function matchJoin(
  _ctx: nkruntime.Context,
  _logger: nkruntime.Logger,
  _nk: nkruntime.Nakama,
  dispatcher: nkruntime.MatchDispatcher,
  _tick: number,
  state: LudoMatchState,
  presences: nkruntime.Presence[],
): { state: LudoMatchState } {
  for (let i = 0; i < presences.length; i++) {
    const p = presences[i];
    const existing = findSeatByUser(state, p.userId);
    if (existing) {
      existing.connected = true;
    } else if (state.phase === "lobby" && state.seats.length < MAX_PLAYERS) {
      state.seats.push({
        slot: state.seats.length,
        seat: state.seats.length,
        userId: p.userId,
        username: p.username || "Player",
        connected: true,
      });
      if (!state.hostUserId) {
        state.hostUserId = p.userId;
      }
    }
  }
  state.emptySinceMs = 0;
  state.seq += 1;
  broadcastSnapshot(dispatcher, state, null);
  return { state: state };
}

function matchLeave(
  _ctx: nkruntime.Context,
  _logger: nkruntime.Logger,
  _nk: nkruntime.Nakama,
  dispatcher: nkruntime.MatchDispatcher,
  _tick: number,
  state: LudoMatchState,
  presences: nkruntime.Presence[],
): { state: LudoMatchState } {
  for (let i = 0; i < presences.length; i++) {
    const existing = findSeatByUser(state, presences[i].userId);
    if (existing) {
      existing.connected = false;
    }
  }

  let anyConnected = false;
  let nextHost = "";
  for (let i = 0; i < state.seats.length; i++) {
    if (state.seats[i].connected) {
      anyConnected = true;
      if (!nextHost) {
        nextHost = state.seats[i].userId;
      }
    }
  }

  if (state.phase === "lobby") {
    const remaining: SeatSlot[] = [];
    for (let i = 0; i < state.seats.length; i++) {
      if (state.seats[i].connected) {
        const s = state.seats[i];
        s.slot = remaining.length;
        s.seat = remaining.length;
        remaining.push(s);
      }
    }
    state.seats = remaining;
    state.hostUserId = nextHost;
  } else if (state.hostUserId && nextHost) {
    const hostSlot = findSeatByUser(state, state.hostUserId);
    if (!hostSlot || !hostSlot.connected) {
      state.hostUserId = nextHost;
    }
  }

  if (!anyConnected && state.emptySinceMs === 0) {
    state.emptySinceMs = Date.now();
  }
  state.seq += 1;
  broadcastSnapshot(dispatcher, state, null);
  return { state: state };
}

function matchLoop(
  _ctx: nkruntime.Context,
  _logger: nkruntime.Logger,
  nk: nkruntime.Nakama,
  dispatcher: nkruntime.MatchDispatcher,
  _tick: number,
  state: LudoMatchState,
  messages: nkruntime.MatchMessage[],
): { state: LudoMatchState } | null {
  const nowMs = Date.now();

  if (state.emptySinceMs > 0 && nowMs - state.emptySinceMs >= EMPTY_MATCH_CLOSE_MS) {
    if (state.code) {
      deleteRoomCode(nk, state.code);
    }
    return null;
  }

  for (let i = 0; i < messages.length; i++) {
    const msg = messages[i];
    const sender = msg.sender;
    const slot = findSeatByUser(state, sender.userId);
    if (!slot) {
      sendError(dispatcher, sender, "bad_request");
      continue;
    }
    const raw = nk && nk.binaryToString ? nk.binaryToString(msg.data) : "";
    const payload = safeParseJson(raw);
    if (!payload) {
      sendError(dispatcher, sender, "bad_request");
      broadcastSnapshot(dispatcher, state, [sender]);
      continue;
    }

    if (msg.opCode === OP_START) {
      if (state.phase !== "lobby" || sender.userId !== state.hostUserId || state.seats.length < 2) {
        sendError(dispatcher, sender, sender.userId !== state.hostUserId ? "not_your_turn" : "bad_request");
        broadcastSnapshot(dispatcher, state, [sender]);
        continue;
      }
      startNewMatchState(state, nowMs);
      dispatcher.matchLabelUpdate(JSON.stringify({ code: state.code, phase: state.phase, game: state.game }));
      broadcastSnapshot(dispatcher, state, null);
    } else if (msg.opCode === OP_ROLL) {
      if (typeof payload["seq"] !== "number") {
        sendError(dispatcher, sender, "bad_request");
        broadcastSnapshot(dispatcher, state, [sender]);
        continue;
      }
      if (payload["seq"] !== state.seq) {
        broadcastSnapshot(dispatcher, state, [sender]);
        continue;
      }
      if (state.phase !== "await_roll" || !state.rules || state.rules.turn !== slot.seat) {
        sendError(dispatcher, sender, "not_your_turn");
        broadcastSnapshot(dispatcher, state, [sender]);
        continue;
      }
      executeRoll(state, dispatcher, rollDieServer(), nowMs);
    } else if (msg.opCode === OP_MOVE) {
      if (typeof payload["seq"] !== "number" || typeof payload["token"] !== "number") {
        sendError(dispatcher, sender, "bad_request");
        broadcastSnapshot(dispatcher, state, [sender]);
        continue;
      }
      if (payload["seq"] !== state.seq) {
        broadcastSnapshot(dispatcher, state, [sender]);
        continue;
      }
      if (state.phase !== "await_move" || !state.rules || state.rules.turn !== slot.seat) {
        sendError(dispatcher, sender, "not_your_turn");
        broadcastSnapshot(dispatcher, state, [sender]);
        continue;
      }
      if (!executeMove(state, dispatcher, payload["token"] as number, nowMs)) {
        sendError(dispatcher, sender, "bad_request");
        broadcastSnapshot(dispatcher, state, [sender]);
      }
    } else if (msg.opCode === OP_EMOTE) {
      const emoteId = typeof payload["id"] === "string" ? String(payload["id"]) : "";
      if (!emoteId || emoteId.length > 24) {
        sendError(dispatcher, sender, "bad_request");
        continue;
      }
      dispatcher.broadcastMessage(
        OP_EMOTE,
        JSON.stringify({ id: emoteId, seat: slot.seat }),
        null,
        null,
        true,
      );
    } else if (msg.opCode === OP_VOICE) {
      if (raw.length === 0 || raw.length > MAX_VOICE_PAYLOAD_BYTES) {
        continue;
      }
      const audioData = typeof payload["pcm"] === "string" ? String(payload["pcm"]) : "";
      if (!audioData || audioData.length > MAX_VOICE_PAYLOAD_BYTES) {
        continue;
      }
      // Relay low-latency voice chunk to all other connected seats (unreliable = true).
      dispatcher.broadcastMessage(
        OP_VOICE,
        JSON.stringify({ seat: slot.seat, pcm: audioData }),
        null,
        sender,
        false,
      );
    } else if (msg.opCode === OP_RTC_SIGNAL) {
      if (raw.length === 0 || raw.length > MAX_SIGNAL_PAYLOAD_BYTES) {
        continue;
      }
      const targetSeat = payload["targetSeat"];
      const kind = typeof payload["kind"] === "string" ? String(payload["kind"]) : "";
      const sigData = typeof payload["data"] === "string" ? String(payload["data"]) : "";
      if (typeof targetSeat !== "number" || !kind || !sigData) {
        continue;
      }
      // Route SDP/ICE strictly to the requested peer seat.
      let targetSlot: SeatSlot | null = null;
      for (let sIdx = 0; sIdx < state.seats.length; sIdx++) {
        if (state.seats[sIdx].seat === targetSeat && state.seats[sIdx].connected) {
          targetSlot = state.seats[sIdx];
          break;
        }
      }
      if (!targetSlot) {
        continue;
      }
      const targetPresence: nkruntime.Presence = {
        userId: targetSlot.userId,
        sessionId: "",
        username: targetSlot.username,
        node: "",
      };
      dispatcher.broadcastMessage(
        OP_RTC_SIGNAL,
        JSON.stringify({
          fromSeat: slot.seat,
          kind: kind,
          data: sigData,
        }),
        [targetPresence],
        sender,
        true,
      );
    } else if (msg.opCode === OP_VIDEO) {
      if (raw.length === 0 || raw.length > MAX_VIDEO_PAYLOAD_BYTES) {
        continue;
      }
      const jpgData = typeof payload["jpg"] === "string" ? String(payload["jpg"]) : "";
      if (!jpgData || jpgData.length > MAX_VIDEO_PAYLOAD_BYTES) {
        continue;
      }
      // Relay compact webcam JPEG frame to other seats (unreliable = true, low latency).
      dispatcher.broadcastMessage(
        OP_VIDEO,
        JSON.stringify({ seat: slot.seat, jpg: jpgData }),
        null,
        sender,
        false,
      );
    } else if (msg.opCode === OP_SWITCH_GAME) {
      if (sender.userId !== state.hostUserId) {
        sendError(dispatcher, sender, "not_your_turn");
        broadcastSnapshot(dispatcher, state, [sender]);
        continue;
      }
      const nextGame = payload["game"];
      if (nextGame !== "ludo" && nextGame !== "snakes") {
        sendError(dispatcher, sender, "bad_request");
        broadcastSnapshot(dispatcher, state, [sender]);
        continue;
      }
      state.game = nextGame;
      if (state.phase === "lobby") {
        state.seq += 1;
      } else {
        startNewMatchState(state, nowMs);
      }
      dispatcher.matchLabelUpdate(JSON.stringify({ code: state.code, phase: state.phase, game: state.game }));
      broadcastSnapshot(dispatcher, state, null);
    } else if (msg.opCode === OP_REMATCH) {
      if (state.phase !== "ended" || state.seats.length < 2) {
        sendError(dispatcher, sender, "bad_request");
        broadcastSnapshot(dispatcher, state, [sender]);
        continue;
      }
      startNewMatchState(state, nowMs);
      dispatcher.matchLabelUpdate(JSON.stringify({ code: state.code, phase: state.phase, game: state.game }));
      broadcastSnapshot(dispatcher, state, null);
    } else {
      sendError(dispatcher, sender, "bad_request");
    }
  }

  // Server timeout bot plays idle decisions after 20 seconds.
  if (
    (state.phase === "await_roll" || state.phase === "await_move") &&
    state.deadline > 0 &&
    nowMs >= state.deadline &&
    state.rules
  ) {
    if (state.phase === "await_roll") {
      executeRoll(state, dispatcher, rollDieServer(), nowMs);
    } else if (state.phase === "await_move" && state.game !== "snakes") {
      const choice = chooseBotMove(state.rules as RulesState, state.lastRoll, state.lastLegal);
      if (choice >= 0) {
        executeMove(state, dispatcher, choice, nowMs);
      }
    }
  }

  return { state: state };
}

function matchTerminate(
  _ctx: nkruntime.Context,
  _logger: nkruntime.Logger,
  nk: nkruntime.Nakama,
  _dispatcher: nkruntime.MatchDispatcher,
  _tick: number,
  state: LudoMatchState,
  _graceSeconds: number,
): { state: LudoMatchState } | null {
  if (state.code) {
    deleteRoomCode(nk, state.code);
  }
  return { state: state };
}

function matchSignal(
  _ctx: nkruntime.Context,
  _logger: nkruntime.Logger,
  _nk: nkruntime.Nakama,
  _dispatcher: nkruntime.MatchDispatcher,
  _tick: number,
  state: LudoMatchState,
  _data: string,
): { state: LudoMatchState; data?: string } | null {
  return { state: state };
}
