const PROTOCOL_VERSION = 2;

function rpcHealth(
  _ctx: nkruntime.Context,
  _logger: nkruntime.Logger,
  _nk: nkruntime.Nakama,
  _payload: string,
): string {
  return JSON.stringify({ ok: true, protocol: PROTOCOL_VERSION });
}

function InitModule(
  _ctx: nkruntime.Context,
  logger: nkruntime.Logger,
  _nk: nkruntime.Nakama,
  initializer: nkruntime.Initializer,
) {
  initializer.registerRpc("health", rpcHealth);
  initializer.registerRpc("create_room", rpcCreateRoom);
  initializer.registerRpc("resolve_room", rpcResolveRoom);
  initializer.registerMatch(MATCH_MODULE_NAME, {
    matchInit: matchInit,
    matchJoinAttempt: matchJoinAttempt,
    matchJoin: matchJoin,
    matchLeave: matchLeave,
    matchLoop: matchLoop,
    matchTerminate: matchTerminate,
    matchSignal: matchSignal,
  });
  logger.info("ludo module loaded, protocol %d", PROTOCOL_VERSION);
}
