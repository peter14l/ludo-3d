class_name OnlineSession
extends Node
## Online Nakama session using built-in HTTPRequest + WebSocketPeer.
## Zero external SDK dependencies (works on desktop, mobile, and web).
## Implements the session interface from docs/BLUEPRINT.md + docs/PROTOCOL.md.

signal state_changed(state: Dictionary)
signal rolled(seat: int, value: int, legal: Array[int])
signal moved(seat: int, token: int, path: Array[int], captured: Array[Dictionary])
signal ended(order: Array[int])
signal failed(code: String)
signal room_ready(code: String, match_id: String, invite_url: String)
signal lobby_updated(seats: Array, host_id: String, my_user_id: String, phase: String)
signal emoted(emote_id: String, seat: int)
signal voice_received(seat: int, pcm_b64: String)
signal rtc_signal_received(from_seat: int, kind: String, data: String)
signal game_changed(game_type: String)
signal video_received(seat: int, jpg_b64: String)
signal reconnecting()
signal reconnected()

const PROTOCOL_VERSION := 2
const DEVICE_ID_PATH := "user://device_id.txt"
const SESSION_CACHE_PATH := "user://online_session.cfg"
const MAX_RECONNECT_ATTEMPTS := 10
const ROOM_CODE_ALPHABET := "23456789ABCDEFGHJKLMNPQRSTUVWXYZ"

const OP_SNAPSHOT := 1
const OP_START := 2
const OP_ROLL := 3
const OP_ROLLED := 4
const OP_MOVE := 5
const OP_MOVED := 6
const OP_EMOTE := 7
const OP_ERROR := 8
const OP_REMATCH := 9
const OP_VOICE := 10
const OP_RTC_SIGNAL := 11
const OP_VIDEO := 12
const OP_SWITCH_GAME := 13

var _my_name: String = "You"
var server_url: String = "http://127.0.0.1:7350"
var server_key: String = "defaultkey"

var _http: HTTPRequest
var _ws: WebSocketPeer
var _token: String = ""
var _my_user_id: String = ""
var _match_id: String = ""
var _room_code: String = ""
var _seq: int = 0
var _phase: String = "lobby"
var _state: Dictionary = {}
var _seats: Array = []
var _host_id: String = ""
var _last_roll: int = 0
var _last_legal: Array[int] = []
var _my_seat: int = -1
var _ws_joined: bool = false
var _pending_action: String = "" # "create" | "join"
var _pending_blocks: bool = false
var _pending_game: String = "ludo"
var _game_type: String = "ludo"
var _pending_code: String = ""
var _req_stage: String = "" # "auth" | "create" | "resolve" | "account"
var _ended_emitted: bool = false
var _pending_roll: bool = false
var _pending_move: int = -1
var _pending_retry_seq: int = -1
var _reconnect_attempts: int = 0
var _reconnect_elapsed: float = 0.0
var _reconnect_delay: float = 1.0
var _intentional_close: bool = false


func _ready() -> void:
	_http = HTTPRequest.new()
	_http.timeout = 12.0
	add_child(_http)
	_http.request_completed.connect(_on_http_completed)


func get_state() -> Dictionary:
	return _state


func get_phase() -> String:
	return _phase


func get_last_roll() -> int:
	return _last_roll


func get_legal_moves() -> Array[int]:
	return _last_legal.duplicate()


func get_my_seat() -> int:
	return _my_seat


func get_game_type() -> String:
	return _game_type


func get_room_code() -> String:
	return _room_code


func get_invite_url() -> String:
	var base := server_url.trim_suffix("/")
	return "%s/?j=%s" % [base, _room_code]


func is_host() -> bool:
	return not _my_user_id.is_empty() and _my_user_id == _host_id


func _get_or_create_device_id() -> String:
	if FileAccess.file_exists(DEVICE_ID_PATH):
		var saved := FileAccess.get_file_as_string(DEVICE_ID_PATH).strip_edges()
		if saved.length() >= 10:
			return saved
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	var id := "ludo-%d-%d" % [Time.get_unix_time_from_system(), rng.randi()]
	var f := FileAccess.open(DEVICE_ID_PATH, FileAccess.WRITE)
	if f != null:
		f.store_string(id)
	return id


func _decode_uid_from_jwt(jwt: String) -> String:
	var parts := jwt.split(".")
	if parts.size() < 2:
		return ""
	var b64 := parts[1].replace("-", "+").replace("_", "/")
	while b64.length() % 4 != 0:
		b64 += "="
	var parsed: Variant = JSON.parse_string(Marshalls.base64_to_utf8(b64))
	if parsed is Dictionary:
		return str(parsed.get("uid", ""))
	return ""


static func normalise_url(raw: String) -> String:
	var url := raw.strip_edges().trim_suffix("/")
	if url.begins_with("http://") or url.begins_with("https://"):
		return url
	return ""


static func is_valid_room_code(raw: String) -> bool:
	var code := raw.strip_edges().to_upper()
	if code.length() != 6:
		return false
	for i in range(code.length()):
		if not ROOM_CODE_ALPHABET.contains(code[i]):
			return false
	return true


func get_event_seq() -> int:
	return _seq


func has_saved_session() -> bool:
	var cfg := ConfigFile.new()
	if cfg.load(SESSION_CACHE_PATH) != OK:
		return false
	return not str(cfg.get_value("session", "matchId", "")).is_empty() \
		and not str(cfg.get_value("session", "token", "")).is_empty()


func resume_saved_session() -> bool:
	var cfg := ConfigFile.new()
	if cfg.load(SESSION_CACHE_PATH) != OK:
		return false
	_token = str(cfg.get_value("session", "token", ""))
	_my_user_id = str(cfg.get_value("session", "userId", ""))
	_match_id = str(cfg.get_value("session", "matchId", ""))
	_room_code = str(cfg.get_value("session", "code", ""))
	server_url = str(cfg.get_value("session", "serverUrl", server_url))
	server_key = str(cfg.get_value("session", "serverKey", server_key))
	_my_name = str(cfg.get_value("session", "name", _my_name))
	if _token.is_empty() or _match_id.is_empty():
		return false
	_intentional_close = false
	_reconnect_attempts = 0
	_reconnect_delay = 1.0
	_reconnect_elapsed = 0.0
	_pending_action = "resume"
	_phase = "lobby"
	_state = {}
	_seq = 0
	_ended_emitted = false
	room_ready.emit(_room_code, _match_id, get_invite_url())
	_open_ws()
	return true


func clear_saved_session() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SESSION_CACHE_PATH))


func _save_session() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("session", "token", _token)
	cfg.set_value("session", "userId", _my_user_id)
	cfg.set_value("session", "matchId", _match_id)
	cfg.set_value("session", "code", _room_code)
	cfg.set_value("session", "serverUrl", server_url)
	cfg.set_value("session", "serverKey", server_key)
	cfg.set_value("session", "name", _my_name)
	cfg.save(SESSION_CACHE_PATH)


func connect_and_create(url: String, blocks: bool = false, player_name: String = "", game_type: String = "ludo") -> void:
	server_url = url.strip_edges().trim_suffix("/")
	_pending_action = "create"
	_pending_blocks = blocks
	_pending_game = "snakes" if game_type == "snakes" else "ludo"
	_game_type = _pending_game
	if not player_name.strip_edges().is_empty():
		_my_name = player_name.strip_edges().left(18)
	_start_auth()


func connect_and_join(url: String, code: String, player_name: String = "") -> void:
	server_url = url.strip_edges().trim_suffix("/")
	_pending_action = "join"
	_pending_code = code.strip_edges().to_upper()
	if not player_name.strip_edges().is_empty():
		_my_name = player_name.strip_edges().left(18)
	_start_auth()


func _start_auth() -> void:
	_intentional_close = false
	_cancel_reconnect()
	_close_ws()
	_ended_emitted = false
	_pending_roll = false
	_pending_move = -1
	_req_stage = "auth"
	var basic := Marshalls.utf8_to_base64("%s:" % server_key)
	var headers := ["Content-Type: application/json", "Authorization: Basic %s" % basic]
	var body := JSON.stringify({"id": _get_or_create_device_id()})
	var safe_user := _my_name.to_lower().replace(" ", "_")
	var url := "%s/v2/account/authenticate/device?create=true&username=%s" % [server_url, safe_user.uri_encode()]
	var err := _http.request(url, headers, HTTPClient.METHOD_POST, body)
	if err != OK:
		failed.emit("connection_failed")


func _proceed_after_auth() -> void:
	if _pending_action == "create":
		_call_rpc("create_room", {"protocol": PROTOCOL_VERSION, "blocks": _pending_blocks, "game": _pending_game}, "create")
	else:
		_call_rpc("resolve_room", {"protocol": PROTOCOL_VERSION, "code": _pending_code}, "resolve")


func _call_rpc(rpc_id: String, payload_dict: Dictionary, stage: String) -> void:
	_req_stage = stage
	var headers := ["Content-Type: application/json", "Authorization: Bearer %s" % _token]
	# Nakama REST RPC expects the JSON body itself to be a JSON-encoded string.
	var body := JSON.stringify(JSON.stringify(payload_dict))
	var err := _http.request("%s/v2/rpc/%s" % [server_url, rpc_id], headers, HTTPClient.METHOD_POST, body)
	if err != OK:
		failed.emit("connection_failed")


func _on_http_completed(result: int, response_code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	if _req_stage == "account":
		_proceed_after_auth()
		return
	if result != HTTPRequest.RESULT_SUCCESS or response_code < 200 or response_code >= 300:
		failed.emit("connection_failed")
		return
	var text := body.get_string_from_utf8()
	var json: Variant = JSON.parse_string(text)
	if not (json is Dictionary):
		failed.emit("bad_request")
		return

	if _req_stage == "auth":
		_token = str(json.get("token", ""))
		_my_user_id = _decode_uid_from_jwt(_token)
		if _token.is_empty():
			failed.emit("connection_failed")
			return
		_req_stage = "account"
		var acc_headers := ["Content-Type: application/json", "Authorization: Bearer %s" % _token]
		var safe_user := _my_name.to_lower().replace(" ", "_")
		var acc_body := JSON.stringify({"display_name": _my_name, "username": safe_user})
		var acc_err := _http.request("%s/v2/account" % server_url, acc_headers, HTTPClient.METHOD_PUT, acc_body)
		if acc_err != OK:
			_proceed_after_auth()
		return

	if _req_stage == "account":
		_proceed_after_auth()
		return

	var payload_str := str(json.get("payload", ""))
	var payload: Variant = JSON.parse_string(payload_str)
	if not (payload is Dictionary):
		failed.emit("bad_request")
		return
	if payload.has("error"):
		var err_code := str(payload["error"])
		if err_code == "update_required":
			clear_saved_session()
		failed.emit(err_code)
		return

	if _req_stage == "create":
		_match_id = str(payload.get("matchId", ""))
		_room_code = str(payload.get("code", ""))
		_save_session()
		room_ready.emit(_room_code, _match_id, get_invite_url())
		_open_ws()
	elif _req_stage == "resolve":
		_match_id = str(payload.get("matchId", ""))
		_room_code = _pending_code
		_save_session()
		room_ready.emit(_room_code, _match_id, get_invite_url())
		_open_ws()


func _cancel_reconnect() -> void:
	_reconnect_attempts = 0
	_reconnect_delay = 0.0
	_reconnect_elapsed = 0.0


func _schedule_reconnect() -> void:
	_reconnect_attempts += 1
	if _reconnect_attempts > MAX_RECONNECT_ATTEMPTS:
		clear_saved_session()
		failed.emit("connection_lost")
		return
	_reconnect_delay = minf(8.0, pow(2.0, float(_reconnect_attempts - 1)))
	_reconnect_elapsed = 0.0
	reconnecting.emit()


func _open_ws() -> void:
	_close_ws()
	var ws_base := server_url
	if ws_base.begins_with("https://"):
		ws_base = "wss://" + ws_base.substr(8)
	elif ws_base.begins_with("http://"):
		ws_base = "ws://" + ws_base.substr(7)
	var ws_url := "%s/ws?token=%s&status=false" % [ws_base, _token.uri_encode()]
	_ws = WebSocketPeer.new()
	_ws_joined = false
	var err := _ws.connect_to_url(ws_url)
	if err != OK:
		failed.emit("connection_failed")


func _close_ws() -> void:
	if _ws != null:
		_ws.close()
		_ws = null
	_ws_joined = false


func _process(delta: float) -> void:
	if _reconnect_delay > 0.0 and not _intentional_close:
		_reconnect_elapsed += delta
		if _reconnect_elapsed >= _reconnect_delay:
			_reconnect_elapsed = 0.0
			_open_ws()
	if _ws == null:
		return
	_ws.poll()
	var ws_state := _ws.get_ready_state()
	if ws_state == WebSocketPeer.STATE_OPEN:
		if not _ws_joined and not _match_id.is_empty():
			_ws_joined = true
			_send_envelope({"match_join": {"match_id": _match_id}})
		while _ws.get_available_packet_count() > 0:
			var pkt := _ws.get_packet().get_string_from_utf8()
			_handle_ws_packet(pkt)
	elif ws_state == WebSocketPeer.STATE_CLOSED:
		var code := _ws.get_close_code()
		_ws = null
		_ws_joined = false
		if code != 1000 and not _intentional_close and not _match_id.is_empty():
			_schedule_reconnect()
		elif not _intentional_close:
			failed.emit("connection_lost")


func _send_envelope(env: Dictionary) -> void:
	if _ws == null or _ws.get_ready_state() != WebSocketPeer.STATE_OPEN:
		return
	_ws.send_text(JSON.stringify(env))


func _send_match_op(op_code: int, payload: Dictionary) -> void:
	if _match_id.is_empty() or not _ws_joined:
		return
	var b64 := Marshalls.utf8_to_base64(JSON.stringify(payload))
	_send_envelope({
		"match_data_send": {
			"match_id": _match_id,
			"op_code": str(op_code),
			"data": b64,
		}
	})


func _handle_ws_packet(text: String) -> void:
	var env: Variant = JSON.parse_string(text)
	if not (env is Dictionary):
		return
	if env.has("error"):
		var err_dict: Dictionary = env["error"]
		failed.emit(str(err_dict.get("message", "bad_request")))
		return
	if not env.has("match_data"):
		return
	var md: Dictionary = env["match_data"]
	var op := int(md.get("op_code", 0))
	var raw_b64 := str(md.get("data", ""))
	if raw_b64.is_empty():
		return
	var decoded: Variant = JSON.parse_string(Marshalls.base64_to_utf8(raw_b64))
	if not (decoded is Dictionary):
		return

	match op:
		OP_SNAPSHOT:
			_seq = int(decoded.get("seq", _seq))
			_pending_retry_seq = -1
			_phase = str(decoded.get("phase", "lobby"))
			var snap_game := "snakes" if str(decoded.get("game", "ludo")) == "snakes" else "ludo"
			var game_switched := snap_game != _game_type
			_game_type = snap_game
			_host_id = str(decoded.get("host", ""))
			_seats = decoded.get("seats", []) as Array
			_my_seat = -1
			for s_var: Variant in _seats:
				if s_var is Dictionary and str(s_var.get("userId", "")) == _my_user_id:
					_my_seat = int(s_var.get("seat", -1))
			if decoded.has("state") and decoded["state"] is Dictionary:
				_state = decoded["state"]
			else:
				_state = {}
			if _reconnect_attempts > 0:
				_cancel_reconnect()
				reconnected.emit()
			_flush_pending_action()
			if game_switched:
				game_changed.emit(_game_type)
			lobby_updated.emit(_seats, _host_id, _my_user_id, _phase)
			if not _state.is_empty():
				state_changed.emit(_state)
				if _phase == "ended" and not _ended_emitted:
					_ended_emitted = true
					var order: Array[int] = []
					for f: Variant in _state.get("finished", []):
						order.append(int(f))
					ended.emit(order)
				elif _phase != "ended":
					_ended_emitted = false
		OP_ROLLED:
			_seq = int(decoded.get("seq", _seq))
			var seat := int(decoded.get("seat", 0))
			var value := int(decoded.get("value", 1))
			var legal: Array[int] = []
			for lv: Variant in decoded.get("legal", []):
				legal.append(int(lv))
			_last_roll = value
			_last_legal = legal.duplicate()
			if seat == _my_seat:
				_pending_roll = false
				_pending_retry_seq = -1
			_phase = "await_move" if (_game_type != "snakes" and not legal.is_empty()) else "await_roll"
			rolled.emit(seat, value, legal)
		OP_MOVED:
			_seq = int(decoded.get("seq", _seq))
			var m_seat := int(decoded.get("seat", 0))
			var tok := int(decoded.get("token", 0))
			var path: Array[int] = []
			for pv: Variant in decoded.get("path", []):
				path.append(int(pv))
			var captured: Array[Dictionary] = []
			for cv: Variant in decoded.get("captured", []):
				if cv is Dictionary:
					captured.append({"seat": int(cv["seat"]), "token": int(cv["token"])})
			_last_legal = []
			_pending_move = -1
			_pending_roll = false
			_pending_retry_seq = -1
			moved.emit(m_seat, tok, path, captured)
		OP_EMOTE:
			emoted.emit(str(decoded.get("id", "")), int(decoded.get("seat", -1)))
		OP_VOICE:
			var v_seat := int(decoded.get("seat", -1))
			var pcm := str(decoded.get("pcm", ""))
			if v_seat >= 0 and not pcm.is_empty():
				voice_received.emit(v_seat, pcm)
		OP_RTC_SIGNAL:
			var from_seat := int(decoded.get("fromSeat", -1))
			var sig_kind := str(decoded.get("kind", ""))
			var sig_data := str(decoded.get("data", ""))
			if from_seat >= 0 and not sig_kind.is_empty() and not sig_data.is_empty():
				rtc_signal_received.emit(from_seat, sig_kind, sig_data)
		OP_VIDEO:
			var vid_seat := int(decoded.get("seat", -1))
			var jpg := str(decoded.get("jpg", ""))
			if vid_seat >= 0 and not jpg.is_empty():
				video_received.emit(vid_seat, jpg)
		OP_ERROR:
			_pending_roll = false
			_pending_move = -1
			_pending_retry_seq = -1
			failed.emit(str(decoded.get("code", "bad_request")))


func _flush_pending_action() -> void:
	var is_my_turn := _my_seat >= 0 and int(_state.get("turn", -1)) == _my_seat
	if not is_my_turn or _pending_retry_seq == _seq:
		return
	if _pending_roll and _phase == "await_roll":
		_pending_retry_seq = _seq
		_send_match_op(OP_ROLL, {"seq": _seq})
	elif _pending_move >= 0 and _phase == "await_move":
		_pending_retry_seq = _seq
		_send_match_op(OP_MOVE, {"seq": _seq, "token": _pending_move})


func start() -> void:
	_send_match_op(OP_START, {})


func roll() -> void:
	_pending_roll = true
	_pending_retry_seq = _seq
	_send_match_op(OP_ROLL, {"seq": _seq})


func move(token: int) -> void:
	_pending_move = token
	_pending_retry_seq = _seq
	_send_match_op(OP_MOVE, {"seq": _seq, "token": token})


func request_rematch() -> void:
	_send_match_op(OP_REMATCH, {})


func switch_game(game_type: String) -> void:
	var target := "snakes" if game_type == "snakes" else "ludo"
	_send_match_op(OP_SWITCH_GAME, {"game": target})


func send_emote(emote_id: String) -> void:
	_send_match_op(OP_EMOTE, {"id": emote_id})


func send_voice(pcm_b64: String) -> void:
	_send_match_op(OP_VOICE, {"pcm": pcm_b64})


func send_rtc_signal(target_seat: int, kind: String, data: String) -> void:
	_send_match_op(OP_RTC_SIGNAL, {"targetSeat": target_seat, "kind": kind, "data": data})


func send_video(jpg_b64: String) -> void:
	_send_match_op(OP_VIDEO, {"jpg": jpg_b64})


func leave() -> void:
	_intentional_close = true
	_cancel_reconnect()
	_pending_action = ""
	_pending_roll = false
	_pending_move = -1
	clear_saved_session()
	_close_ws()
	_match_id = ""
	_room_code = ""
	_token = ""
	_my_user_id = ""
	_state = {}
	_room_code = ""
	_phase = "lobby"
	_state = {}
	_seats = []
	_my_seat = -1
	_last_legal = []
