class_name VoiceChat
extends Node
## Live microphone capture & remote playback using built-in Godot audio
## (AudioStreamMicrophone + AudioEffectCapture + AudioStreamGenerator).
## Encodes 8-bit signed PCM chunks at ~16 kHz mono for low-latency relay over Nakama OP_VOICE.

signal chunk_ready(pcm_b64: String)
signal speaking_changed(seat: int, active: bool)

const BUS_NAME := "LudoMicCapture"
const TARGET_RATE := 16000
const SEND_FRAMES := 1024 # ~64 ms per packet at 16 kHz
const SPEAK_THRESHOLD := 0.025

var enabled: bool = false
var _mic_player: AudioStreamPlayer
var _capture: AudioEffectCapture
var _remote_players: Dictionary = {} # seat -> AudioStreamPlayer
var _remote_playbacks: Dictionary = {} # seat -> AudioStreamGeneratorPlayback
var _pending_samples := PackedByteArray()
var _local_speaking: bool = false
var _local_hold: float = 0.0
var _remote_holds: Dictionary = {} # seat -> float


func _ready() -> void:
	set_process(true)


func set_mic_enabled(on: bool) -> void:
	enabled = on
	if not on:
		_stop_capture()
		if _local_speaking:
			_local_speaking = false
			speaking_changed.emit(-1, false)
		return
	if DisplayServer.get_name() == "headless":
		return
	_ensure_capture()


func _ensure_capture() -> void:
	if _capture != null:
		if _mic_player != null and not _mic_player.playing:
			_mic_player.play()
		return
	var bus_idx := AudioServer.get_bus_index(BUS_NAME)
	if bus_idx == -1:
		AudioServer.add_bus()
		bus_idx = AudioServer.bus_count - 1
		AudioServer.set_bus_name(bus_idx, BUS_NAME)
		AudioServer.set_bus_mute(bus_idx, true) # Never monitor own mic locally.
	_capture = AudioEffectCapture.new()
	_capture.buffer_length = 0.35
	AudioServer.add_bus_effect(bus_idx, _capture)

	_mic_player = AudioStreamPlayer.new()
	_mic_player.stream = AudioStreamMicrophone.new()
	_mic_player.bus = BUS_NAME
	add_child(_mic_player)
	_mic_player.play()


func _stop_capture() -> void:
	if _mic_player != null:
		_mic_player.stop()
	_pending_samples.clear()


func _process(delta: float) -> void:
	# Decay remote speaking indicators.
	for seat_key: Variant in _remote_holds.keys():
		var left := float(_remote_holds[seat_key]) - delta
		if left <= 0.0:
			_remote_holds.erase(seat_key)
			speaking_changed.emit(int(seat_key), false)
		else:
			_remote_holds[seat_key] = left

	if _local_speaking:
		_local_hold -= delta
		if _local_hold <= 0.0:
			_local_speaking = false
			speaking_changed.emit(-1, false)

	if not enabled or _capture == null:
		return
	var available := _capture.get_frames_available()
	if available <= 0:
		return
	var frames := _capture.get_buffer(available)
	var mix_rate := maxf(AudioServer.get_mix_rate(), 1.0)
	var stride := maxi(1, int(round(mix_rate / float(TARGET_RATE))))
	var peak := 0.0
	var i := 0
	while i < frames.size():
		var mono := clampf((frames[i].x + frames[i].y) * 0.5, -1.0, 1.0)
		var abs_m := absf(mono)
		if abs_m > peak:
			peak = abs_m
		var quantized := clampi(int(round(mono * 127.0)), -127, 127)
		_pending_samples.append(quantized & 0xFF)
		i += stride

	if peak >= SPEAK_THRESHOLD:
		_local_hold = 0.30
		if not _local_speaking:
			_local_speaking = true
			speaking_changed.emit(-1, true)

	while _pending_samples.size() >= SEND_FRAMES:
		var chunk := _pending_samples.slice(0, SEND_FRAMES)
		_pending_samples = _pending_samples.slice(SEND_FRAMES)
		if peak >= SPEAK_THRESHOLD * 0.5 or _local_speaking:
			chunk_ready.emit(Marshalls.raw_to_base64(chunk))


func play_remote(seat: int, pcm_b64: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	var raw := Marshalls.base64_to_raw(pcm_b64)
	if raw.is_empty():
		return
	var playback := _ensure_remote_player(seat)
	if playback == null:
		return
	var out := PackedVector2Array()
	out.resize(raw.size())
	var peak := 0.0
	for i in range(raw.size()):
		var b := int(raw[i])
		if b >= 128:
			b -= 256
		var s := float(b) / 127.0
		if absf(s) > peak:
			peak = absf(s)
		out[i] = Vector2(s, s)
	if playback.can_push_buffer(out.size()):
		playback.push_buffer(out)
	if peak >= SPEAK_THRESHOLD:
		var was_speaking := _remote_holds.has(seat)
		_remote_holds[seat] = 0.35
		if not was_speaking:
			speaking_changed.emit(seat, true)


func _ensure_remote_player(seat: int) -> AudioStreamGeneratorPlayback:
	if _remote_playbacks.has(seat):
		return _remote_playbacks[seat] as AudioStreamGeneratorPlayback
	var player := AudioStreamPlayer.new()
	var gen := AudioStreamGenerator.new()
	gen.mix_rate = float(TARGET_RATE)
	gen.buffer_length = 0.25
	player.stream = gen
	player.volume_db = 0.0
	add_child(player)
	player.play()
	var pb := player.get_stream_playback() as AudioStreamGeneratorPlayback
	_remote_players[seat] = player
	_remote_playbacks[seat] = pb
	return pb
