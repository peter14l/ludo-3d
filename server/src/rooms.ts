// Private room code registry backed by Nakama storage (cross-VM safe)
// with in-memory fallback for unit tests. Contract: docs/PROTOCOL.md.
// Compiled into one ES5 bundle: no import/export.

const ROOM_CODE_ALPHABET = "23456789ABCDEFGHJKLMNPQRSTUVWXYZ";
const ROOM_CODE_LENGTH = 6;
const MAX_FAILED_LOOKUPS_PER_MIN = 10;
const RATE_WINDOW_MS = 60000;
const ROOM_STORAGE_COLLECTION = "ludo_rooms";
const SYSTEM_USER_ID = "00000000-0000-0000-0000-000000000000";

interface RoomRecord {
  matchId: string;
  code: string;
  blocks: boolean;
  game: string;
  createdAtMs: number;
}

const roomsByCode: { [code: string]: RoomRecord } = {};
const failedLookupsByUser: { [userId: string]: number[] } = {};

function generateRoomCode(): string {
  let code = "";
  for (let i = 0; i < ROOM_CODE_LENGTH; i++) {
    const idx = Math.floor(Math.random() * ROOM_CODE_ALPHABET.length);
    code += ROOM_CODE_ALPHABET.charAt(idx);
  }
  return code;
}

function normalizeRoomCode(raw: string): string {
  return raw.trim().toUpperCase();
}

function isValidRoomCode(code: string): boolean {
  if (code.length !== ROOM_CODE_LENGTH) {
    return false;
  }
  for (let i = 0; i < code.length; i++) {
    if (ROOM_CODE_ALPHABET.indexOf(code.charAt(i)) === -1) {
      return false;
    }
  }
  return true;
}

function pruneFailedLookups(nk: nkruntime.Nakama | null, userId: string, nowMs: number): number[] {
  let list: number[] = [];
  if (nk && nk.storageRead) {
    const objects = nk.storageRead([
      {
        collection: "ludo_ratelimit",
        key: userId,
        userId: SYSTEM_USER_ID,
      },
    ]);
    if (objects && objects.length > 0 && objects[0].value && Array.isArray(objects[0].value["hits"])) {
      list = objects[0].value["hits"] as number[];
    }
  } else {
    list = failedLookupsByUser[userId] || [];
  }
  const kept: number[] = [];
  for (let i = 0; i < list.length; i++) {
    if (nowMs - list[i] < RATE_WINDOW_MS) {
      kept.push(list[i]);
    }
  }
  if (!(nk && nk.storageRead)) {
    failedLookupsByUser[userId] = kept;
  }
  return kept;
}

function isLookupRateLimited(nk: nkruntime.Nakama | null, userId: string, nowMs: number): boolean {
  return pruneFailedLookups(nk, userId, nowMs).length >= MAX_FAILED_LOOKUPS_PER_MIN;
}

function recordFailedLookup(nk: nkruntime.Nakama | null, userId: string, nowMs: number): void {
  const list = pruneFailedLookups(nk, userId, nowMs);
  list.push(nowMs);
  if (nk && nk.storageWrite) {
    nk.storageWrite([
      {
        collection: "ludo_ratelimit",
        key: userId,
        userId: SYSTEM_USER_ID,
        value: { hits: list },
        permissionRead: 0,
        permissionWrite: 0,
      },
    ]);
  } else {
    failedLookupsByUser[userId] = list;
  }
}

function readRoomCode(nk: nkruntime.Nakama | null, code: string): RoomRecord | null {
  if (nk && nk.storageRead) {
    const objects = nk.storageRead([
      {
        collection: ROOM_STORAGE_COLLECTION,
        key: code,
        userId: SYSTEM_USER_ID,
      },
    ]);
    if (objects && objects.length > 0 && objects[0].value) {
      return objects[0].value as RoomRecord;
    }
    return null;
  }
  return roomsByCode[code] || null;
}

function writeRoomCode(nk: nkruntime.Nakama | null, rec: RoomRecord): void {
  if (nk && nk.storageWrite) {
    nk.storageWrite([
      {
        collection: ROOM_STORAGE_COLLECTION,
        key: rec.code,
        userId: SYSTEM_USER_ID,
        value: rec,
        permissionRead: 0,
        permissionWrite: 0,
      },
    ]);
    return;
  }
  roomsByCode[rec.code] = rec;
}

function deleteRoomCode(nk: nkruntime.Nakama | null, code: string): void {
  if (nk && nk.storageDelete) {
    nk.storageDelete([
      {
        collection: ROOM_STORAGE_COLLECTION,
        key: code,
        userId: SYSTEM_USER_ID,
      },
    ]);
    return;
  }
  delete roomsByCode[code];
}

function normalizeGameType(raw: unknown): string {
  return raw === "snakes" ? "snakes" : "ludo";
}

function createRoomRecord(
  nk: nkruntime.Nakama | null,
  blocks: boolean,
  matchId: string,
  nowMs: number,
  game?: string,
): RoomRecord {
  let code = generateRoomCode();
  for (let tries = 0; tries < 20 && readRoomCode(nk, code); tries++) {
    code = generateRoomCode();
  }
  const rec: RoomRecord = {
    matchId: matchId,
    code: code,
    blocks: blocks,
    game: normalizeGameType(game),
    createdAtMs: nowMs,
  };
  writeRoomCode(nk, rec);
  return rec;
}

function rpcCreateRoom(
  ctx: nkruntime.Context,
  _logger: nkruntime.Logger,
  nk: nkruntime.Nakama,
  payload: string,
): string {
  let req: { protocol?: number; blocks?: boolean; game?: string };
  try {
    req = payload ? JSON.parse(payload) : {};
  } catch (_e) {
    return JSON.stringify({ error: "bad_request" });
  }
  if (req.protocol !== PROTOCOL_VERSION) {
    return JSON.stringify({ error: "update_required" });
  }
  const blocks = req.blocks === true;
  const game = normalizeGameType(req.game);
  let code = generateRoomCode();
  for (let tries = 0; tries < 20 && readRoomCode(nk, code); tries++) {
    code = generateRoomCode();
  }
  const userTag = ctx && ctx.userId ? ctx.userId : "anon";
  const matchId =
    nk && nk.matchCreate
      ? nk.matchCreate(MATCH_MODULE_NAME, { code: code, blocks: blocks, game: game })
      : "room_" + userTag + "_" + String(Date.now());
  const rec: RoomRecord = {
    matchId: matchId,
    code: code,
    blocks: blocks,
    game: game,
    createdAtMs: Date.now(),
  };
  writeRoomCode(nk, rec);
  return JSON.stringify({ matchId: rec.matchId, code: rec.code });
}

function rpcResolveRoom(
  ctx: nkruntime.Context,
  _logger: nkruntime.Logger,
  nk: nkruntime.Nakama,
  payload: string,
): string {
  const userId = ctx && ctx.userId ? ctx.userId : "anon";
  const nowMs = Date.now();
  if (isLookupRateLimited(nk, userId, nowMs)) {
    return JSON.stringify({ error: "rate_limited" });
  }
  let req: { protocol?: number; code?: string };
  try {
    req = payload ? JSON.parse(payload) : {};
  } catch (_e) {
    recordFailedLookup(nk, userId, nowMs);
    return JSON.stringify({ error: "bad_request" });
  }
  if (req.protocol !== PROTOCOL_VERSION) {
    return JSON.stringify({ error: "update_required" });
  }
  if (typeof req.code !== "string") {
    recordFailedLookup(nk, userId, nowMs);
    return JSON.stringify({ error: "bad_request" });
  }
  const code = normalizeRoomCode(req.code);
  if (!isValidRoomCode(code)) {
    recordFailedLookup(nk, userId, nowMs);
    return JSON.stringify({ error: "room_not_found" });
  }
  const rec = readRoomCode(nk, code);
  if (!rec) {
    recordFailedLookup(nk, userId, nowMs);
    return JSON.stringify({ error: "room_not_found" });
  }
  return JSON.stringify({ matchId: rec.matchId });
}
