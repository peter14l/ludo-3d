const PROTOCOL_VERSION = 1;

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
  logger.info("ludo module loaded, protocol %d", PROTOCOL_VERSION);
}
