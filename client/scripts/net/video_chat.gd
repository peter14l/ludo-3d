class_name VideoChat
extends Node
## Live webcam preview + compact JPEG frame relay over Nakama OP_VIDEO (zero GDExtensions needed)
## plus optional WebRTC signaling hooks.
## IMPORTANT: CameraServer monitoring is enabled lazily on demand (never in _ready())
## to avoid Android SecurityException crashes before runtime camera permission is granted.

signal local_texture_changed(tex: Texture2D)
signal remote_texture_changed(seat: int, tex: Texture2D)
signal frame_ready(jpg_b64: String)
signal signal_out(target_seat: int, kind: String, data: String)
signal status_note(message: String)

const SEND_INTERVAL := 0.14 # ~7 fps
const FRAME_SIZE := 120
const JPEG_QUALITY := 0.55

var cam_enabled: bool = false
var _camera_feed: CameraFeed
var _camera_tex: CameraTexture
var _send_timer: float = 0.0
var _remote_textures: Dictionary = {} # seat -> ImageTexture
var _peers: Dictionary = {} # seat -> WebRTCPeerConnection
var _ice_servers: Array = [{"urls": ["stun:stun.l.google.com:19302"]}]


func _process(delta: float) -> void:
	for seat_key: Variant in _peers.keys():
		var pc := _peers[seat_key] as WebRTCPeerConnection
		if pc != null:
			pc.poll()

	if not cam_enabled or _camera_tex == null or DisplayServer.get_name() == "headless":
		return
	_send_timer += delta
	if _send_timer < SEND_INTERVAL:
		return
	_send_timer = 0.0
	var img := _camera_tex.get_image()
	if img == null or img.is_empty():
		return
	var w := img.get_width()
	var h := img.get_height()
	if w < 16 or h < 16:
		return
	var side := mini(w, h)
	var crop := img.get_region(Rect2i(int((w - side) / 2), int((h - side) / 2), side, side))
	crop.resize(FRAME_SIZE, FRAME_SIZE, Image.INTERPOLATE_BILINEAR)
	if crop.get_format() != Image.FORMAT_RGB8:
		crop.convert(Image.FORMAT_RGB8)
	var jpg := crop.save_jpg_to_buffer(JPEG_QUALITY)
	if jpg.size() > 0 and jpg.size() <= 17000:
		frame_ready.emit(Marshalls.raw_to_base64(jpg))


func handle_remote_frame(seat: int, jpg_b64: String) -> void:
	var raw := Marshalls.base64_to_raw(jpg_b64)
	if raw.is_empty():
		return
	var img := Image.new()
	if img.load_jpg_from_buffer(raw) != OK or img.is_empty():
		return
	if _remote_textures.has(seat):
		var tex := _remote_textures[seat] as ImageTexture
		if tex.get_width() == img.get_width() and tex.get_height() == img.get_height():
			tex.update(img)
		else:
			tex.set_image(img)
		remote_texture_changed.emit(seat, tex)
	else:
		var new_tex := ImageTexture.create_from_image(img)
		_remote_textures[seat] = new_tex
		remote_texture_changed.emit(seat, new_tex)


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
		status_note.emit("Web webcam needs browser getUserMedia bridge (desktop/Android works now)")
		return false
	CameraServer.set_monitoring_feeds(true)
	var feeds := CameraServer.feeds()
	if feeds.is_empty():
		cam_enabled = false
		status_note.emit("Camera initializing — tap Cam on again in a moment")
		return false
	_camera_feed = feeds[0]
	var formats := _camera_feed.get_formats()
	if not formats.is_empty():
		_camera_feed.set_format(0, {})
	_camera_feed.set_active(true)
	_camera_tex = CameraTexture.new()
	_camera_tex.camera_feed_id = _camera_feed.get_id()
	_camera_tex.which_feed = CameraServer.FEED_RGBA_IMAGE
	_send_timer = 0.0
	local_texture_changed.emit(_camera_tex)
	status_note.emit("Camera live — streaming to room")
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
	_remote_textures.clear()
	_stop_camera()
	local_texture_changed.emit(null)
