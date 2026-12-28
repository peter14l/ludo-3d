class_name VideoChat
extends Node
## Local webcam preview via CameraServer + WebRTC signaling mesh over Nakama OP_RTC_SIGNAL.
## Note: Web exports have WebRTC built in; desktop builds need the webrtc-native GDExtension
## for live peer-to-peer video streams.

signal local_texture_changed(tex: Texture2D)
signal remote_texture_changed(seat: int, tex: Texture2D)
signal signal_out(target_seat: int, kind: String, data: String)
signal status_note(message: String)

var cam_enabled: bool = false
var _camera_feed: CameraFeed
var _camera_tex: CameraTexture
var _peers: Dictionary = {} # seat -> WebRTCPeerConnection
var _ice_servers: Array = [{"urls": ["stun:stun.l.google.com:19302"]}]


func _ready() -> void:
	if DisplayServer.get_name() != "headless":
		CameraServer.set_monitoring_feeds(true)


func _process(_delta: float) -> void:
	for seat_key: Variant in _peers.keys():
		var pc := _peers[seat_key] as WebRTCPeerConnection
		if pc != null:
			pc.poll()


func has_webrtc_extension() -> bool:
	if OS.has_feature("web"):
		return true
	var probe: Variant = ClassDB.instantiate("WebRTCPeerConnection")
	return probe != null and (probe as WebRTCPeerConnection).get_connection_state() != WebRTCPeerConnection.STATE_CLOSED


func set_camera_enabled(on: bool) -> bool:
	cam_enabled = on
	if not on:
		_stop_camera()
		local_texture_changed.emit(null)
		return true
	if DisplayServer.get_name() == "headless":
		return false
	if OS.has_feature("web"):
		cam_enabled = false
		status_note.emit("Web webcam needs browser getUserMedia bridge (desktop camera works now)")
		return false
	CameraServer.set_monitoring_feeds(true)
	var feeds := CameraServer.feeds()
	if feeds.is_empty():
		cam_enabled = false
		status_note.emit("No webcam detected on this device")
		return false
	_camera_feed = feeds[0]
	var formats := _camera_feed.get_formats()
	if not formats.is_empty():
		_camera_feed.set_format(0, {})
	_camera_feed.set_active(true)
	_camera_tex = CameraTexture.new()
	_camera_tex.camera_feed_id = _camera_feed.get_id()
	_camera_tex.which_feed = CameraServer.FEED_RGBA_IMAGE
	local_texture_changed.emit(_camera_tex)
	if not OS.has_feature("web"):
		status_note.emit("Camera preview live (peer video needs webrtc-native or Web build)")
	return true


func _stop_camera() -> void:
	if _camera_feed != null:
		_camera_feed.set_active(false)
		_camera_feed = null
	_camera_tex = null


func connect_peer(remote_seat: int, create_offer: bool) -> void:
	if _peers.has(remote_seat):
		return
	var pc := WebRTCPeerConnection.new()
	var err := pc.initialize({"iceServers": _ice_servers})
	if err != OK:
		status_note.emit("WebRTC peer unavailable (install webrtc-native GDExtension)")
		return
	pc.session_description_created.connect(func(type: String, sdp: String) -> void:
		pc.set_local_description(type, sdp)
		signal_out.emit(remote_seat, type, sdp)
	)
	pc.ice_candidate_created.connect(func(media: String, index: int, sdp_name: String) -> void:
		var cand := JSON.stringify({"media": media, "index": index, "name": sdp_name})
		signal_out.emit(remote_seat, "candidate", cand)
	)
	_peers[remote_seat] = pc
	if create_offer:
		pc.create_offer()


func handle_signal(from_seat: int, kind: String, data: String) -> void:
	if not _peers.has(from_seat):
		connect_peer(from_seat, false)
	if not _peers.has(from_seat):
		return
	var pc := _peers[from_seat] as WebRTCPeerConnection
	if kind == "offer" or kind == "answer":
		pc.set_remote_description(kind, data)
	elif kind == "candidate":
		var parsed: Variant = JSON.parse_string(data)
		if parsed is Dictionary:
			pc.add_ice_candidate(
				str(parsed.get("media", "")),
				int(parsed.get("index", 0)),
				str(parsed.get("name", "")),
			)


func close_all() -> void:
	for seat_key: Variant in _peers.keys():
		var pc := _peers[seat_key] as WebRTCPeerConnection
		if pc != null:
			pc.close()
	_peers.clear()
	_stop_camera()
	local_texture_changed.emit(null)
