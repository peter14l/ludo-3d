class_name TabletopAudio
extends Node
## Procedural tabletop foley (dice rattle/thud, wooden pawn clack, brass capture/win chime).
## Zero external assets; generated at runtime as lightweight PCM AudioStreamWAV.

var muted: bool = false
var _clack_player: AudioStreamPlayer
var _dice_player: AudioStreamPlayer
var _chime_player: AudioStreamPlayer


func _ready() -> void:
	_clack_player = _make_player(_gen_wood_clack(), -6.0)
	_dice_player = _make_player(_gen_dice_roll(), -4.0)
	_chime_player = _make_player(_gen_brass_chime(), -7.0)


func _make_player(stream: AudioStreamWAV, volume_db: float) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.stream = stream
	p.volume_db = volume_db
	add_child(p)
	return p


func play_clack() -> void:
	if not muted and _clack_player != null:
		_clack_player.pitch_scale = randf_range(0.92, 1.08)
		_clack_player.play()


func play_dice() -> void:
	if not muted and _dice_player != null:
		_dice_player.pitch_scale = randf_range(0.94, 1.06)
		_dice_player.play()


func play_chime() -> void:
	if not muted and _chime_player != null:
		_chime_player.play()


func _pack_pcm(samples: PackedFloat32Array, mix_rate: int = 22050) -> AudioStreamWAV:
	var bytes := PackedByteArray()
	bytes.resize(samples.size() * 2)
	for i in range(samples.size()):
		var v := clampi(int(samples[i] * 32767.0), -32768, 32767)
		bytes.encode_s16(i * 2, v)
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = mix_rate
	wav.stereo = false
	wav.data = bytes
	return wav


func _gen_wood_clack() -> AudioStreamWAV:
	var rate := 22050
	var dur := 0.09
	var count := int(rate * dur)
	var buf := PackedFloat32Array()
	buf.resize(count)
	for i in range(count):
		var t := float(i) / float(rate)
		var env := exp(-t * 58.0)
		var body := sin(TAU * 430.0 * t) * 0.6 + sin(TAU * 920.0 * t) * 0.3
		var click := (randf() * 2.0 - 1.0) * exp(-t * 210.0) * 0.45
		buf[i] = (body * env + click) * 0.85
	return _pack_pcm(buf, rate)


func _gen_dice_roll() -> AudioStreamWAV:
	var rate := 22050
	var dur := 0.52
	var count := int(rate * dur)
	var buf := PackedFloat32Array()
	buf.resize(count)
	var hits := [0.02, 0.14, 0.25, 0.34, 0.42]
	for i in range(count):
		var t := float(i) / float(rate)
		var sample := 0.0
		for h_idx in range(hits.size()):
			var dt := t - float(hits[h_idx])
			if dt >= 0.0 and dt < 0.07:
				var amp := 1.0 - float(h_idx) * 0.14
				var env := exp(-dt * 85.0)
				sample += amp * env * (sin(TAU * (310.0 + h_idx * 45.0) * dt) * 0.55 + (randf() * 2.0 - 1.0) * 0.45)
		buf[i] = clampf(sample * 0.8, -1.0, 1.0)
	return _pack_pcm(buf, rate)


func _gen_brass_chime() -> AudioStreamWAV:
	var rate := 22050
	var dur := 0.48
	var count := int(rate * dur)
	var buf := PackedFloat32Array()
	buf.resize(count)
	for i in range(count):
		var t := float(i) / float(rate)
		var env := exp(-t * 6.5)
		var s := sin(TAU * 587.33 * t) * 0.45 + sin(TAU * 880.0 * t) * 0.30 + sin(TAU * 1174.66 * t) * 0.18
		buf[i] = s * env * 0.72
	return _pack_pcm(buf, rate)
