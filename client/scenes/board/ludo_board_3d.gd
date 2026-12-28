extends Node3D
## Moody heirloom 3D tabletop Ludo board with live-previewed Home Screen,
## 3 board themes, 3 pawn styles, capture knockback, auto-move, and result podium.

const HOP_DURATION := 0.14
const SEAT_NAMES: Array[String] = ["Red", "Green", "Yellow", "Blue", "Purple", "Teal"]
const SEAT_SHAPES: Array[String] = ["●", "▲", "■", "◆", "⬟", "⬢"]
const REACTIONS: Array[Dictionary] = [
	{"id": "gg", "label": "👍 GG"},
	{"id": "haha", "label": "😂 Haha"},
	{"id": "nice", "label": "🔥 Nice!"},
	{"id": "lucky", "label": "😱 Lucky!"},
	{"id": "hurry", "label": "⏳ Hurry!"},
	{"id": "clap", "label": "👏 Clap"},
]

const DEFAULT_SERVER_URL := "http://127.0.0.1:7350"

var _prefs: Dictionary = {}
var _profile: Dictionary = {}
var _confetti: ConfettiOverlay
var _home_progress_card: ProgressionCard
var _home_rules_btn: Button
var _home_motion_btn: Button
var _home_resume_btn: Button
var _rules_legend: RulesLegend
var _reset_armed: bool = false
var _result_reward_label: Label
var _result_xp_bar: ProgressBar
var _result_level_label: Label
var _player_name: String = "You"
var _squircle_size_tier: int = 1
var _graphics_tier: int = -1
var _bench_active: bool = false
var _bench_elapsed: float = 0.0
var _bench_frames: int = 0
var _dust_particles: GPUParticles3D
var _home_quality_btn: Button
var _mic_on: bool = false
var _board_theme_idx: int = 0
var _pawn_style_idx: int = 0
var _player_count: int = 4
var _vs_bots: bool = true
var _blocks: bool = false
var _auto_move: bool = true
var _game_type: String = "ludo"

var _session: LocalSession
var _online_session: OnlineSession
var _voice: VoiceChat
var _video: VideoChat
var _cam_on: bool = false
var _is_online: bool = false
var _server_url: String = DEFAULT_SERVER_URL
var _in_menu: bool = true
var _bot_gen: int = 0
var _tokens: Dictionary = {} # "seat:idx" -> TokenMesh
var _active_players: Array[int] = [0, 1, 2, 3]
var _is_hex_board: bool = false
var _classic_board_root: Node3D
var _hex_board_root: Node3D
var _snakes_board_root: Node3D
var _stats_captures: Dictionary = {}
var _stats_sixes: Dictionary = {}

var _die: Die3D
var _die_tray: Node3D
var _camera: Camera3D
var _camera_top_down: bool = false
var _camera_tween: Tween
var _orbit_yaw: float = -0.05
var _orbit_pitch: float = 0.86
var _orbit_dist: float = 19.5
var _orbit_target: Vector3 = Vector3(1.1, 0.0, 0.15)
var _orbit_dragging: bool = false
var _orbit_last_pos: Vector2 = Vector2.ZERO
var _reduce_motion: bool = false
var _audio: TabletopAudio

var _env: Environment
var _spot_light: SpotLight3D
var _turn_yard_ring: MeshInstance3D

var _brass_mat: StandardMaterial3D
var _bronze_mat: StandardMaterial3D
var _maple_mat: StandardMaterial3D
var _walnut_mat: StandardMaterial3D
var _table_mat: StandardMaterial3D
var _tile_cream_mat: StandardMaterial3D
var _seat_lacquer_mats: Array[StandardMaterial3D] = []
var _seat_crown_mats: Array[StandardMaterial3D] = []
var _seat_felt_mats: Array[StandardMaterial3D] = []

var _table_meshes: Array[MeshInstance3D] = []
var _frame_meshes: Array[MeshInstance3D] = []
var _rail_meshes: Array[MeshInstance3D] = []
var _cream_tile_meshes: Array[MeshInstance3D] = []
var _metal_meshes: Array[MeshInstance3D] = []

var _hud_root: Control
var _home_overlay: Control
var _result_overlay: Control
var _result_list: VBoxContainer
var _turn_label: Label
var _seat_dot: Panel
var _die_badge: PanelContainer
var _die_badge_label: Label
var _roll_button: Button
var _mute_button: Button
var _mode_button: Button
var _camera_button: Button
var _home_button: Button
var _switch_game_btn: Button
var _switch_confirm: ConfirmationDialog
var _status_panel: PanelContainer
var _status_label: Label
var _turn_timer_bar: ProgressBar
var _turn_timer_left: float = Tokens.TURN_TIMEOUT_SEC

var _home_title_label: Label
var _home_game_ludo_btn: Button
var _home_game_snakes_btn: Button
var _home_count_label: Label
var _home_toggles_row: HBoxContainer
var _home_mode_btn: Button
var _home_count_btns: Array[Button] = []
var _home_blocks_btn: Button
var _home_board_btns: Array[Button] = []
var _home_pawn_btns: Array[Button] = []
var _home_auto_btn: Button
var _online_code_input: LineEdit
var _online_url_input: LineEdit
var _home_name_input: LineEdit
var _home_error_label: Label
var _squircles_layer: CanvasLayer
var _squircles: Array[PlayerSquircle] = []
var _squircle_names: Dictionary = {}
var _size_button: Button
var _mic_button: Button
var _cam_button: Button
var _lobby_overlay: Control
var _lobby_code_label: Label
var _lobby_game_label: Label
var _lobby_switch_btn: Button
var _lobby_players_list: VBoxContainer
var _lobby_start_btn: Button
var _lobby_status_label: Label

var _legal_now: Array[int] = []
var _active_seat: int = 0
var _animating: bool = false
var _event_queue := BoardEventQueue.new()


func _ready() -> void:
	_prefs = GameThemes.load_prefs()
	_profile = Progression.load_profile()
	_player_name = str(_prefs["player_name"])
	_squircle_size_tier = int(_prefs["squircle_size"])
	_graphics_tier = int(_prefs["graphics_tier"])
	_board_theme_idx = int(_prefs["board_theme"])
	_pawn_style_idx = int(_prefs["pawn_style"])
	_player_count = int(_prefs["player_count"])
	_vs_bots = bool(_prefs["vs_bots"])
	_blocks = bool(_prefs["blocks"])
	_auto_move = bool(_prefs["auto_move"])
	_game_type = str(_prefs.get("game_type", "ludo"))
	_server_url = str(_prefs.get("server_url", DEFAULT_SERVER_URL))
	_reduce_motion = bool(_prefs.get("reduce_motion", false))

	_audio = TabletopAudio.new()
	add_child(_audio)
	_confetti = ConfettiOverlay.new()
	add_child(_confetti)
	_voice = VoiceChat.new()
	add_child(_voice)
	_voice.chunk_ready.connect(func(pcm_b64: String) -> void:
		if _is_online:
			_online_session.send_voice(pcm_b64)
	)
	_voice.speaking_changed.connect(func(seat: int, active: bool) -> void:
		var target_seat := seat
		if target_seat == -1:
			target_seat = _online_session.get_my_seat() if _is_online else 0
		if target_seat >= 0 and target_seat < _squircles.size():
			_squircles[target_seat].set_speaking(active)
	)
	_video = VideoChat.new()
	add_child(_video)
	_video.local_texture_changed.connect(func(tex: Texture2D) -> void:
		var my_s := _online_session.get_my_seat() if _is_online else 0
		if my_s >= 0 and my_s < _squircles.size():
			_squircles[my_s].set_video_texture(tex, true)
	)
	_video.remote_texture_changed.connect(func(seat: int, tex: Texture2D) -> void:
		if seat >= 0 and seat < _squircles.size():
			_squircles[seat].set_video_texture(tex, false)
	)
	_video.frame_ready.connect(func(jpg_b64: String) -> void:
		if _is_online:
			_online_session.send_video(jpg_b64)
	)
	_video.signal_out.connect(func(target_seat: int, kind: String, data: String) -> void:
		if _is_online:
			_online_session.send_rtc_signal(target_seat, kind, data)
	)
	_video.status_note.connect(func(note: String) -> void:
		_set_status(note)
	)
	_init_materials()
	_build_environment_and_lights()
	_build_dust_motes()
	_build_table_and_board()
	_build_hex_board()
	_snakes_board_root = SnakesBoardBuilder.build_board(self, _tile_cream_mat, _walnut_mat, _maple_mat, _brass_mat, _walnut_mat)
	_build_props()
	_build_die()
	_build_turn_yard_ring()
	_build_tokens()
	_build_camera()
	_build_hud()
	_build_squircles()
	_build_home_overlay()
	_rules_legend = RulesLegend.create()
	add_child(_rules_legend)
	_rules_legend.closed.connect(func() -> void:
		_prefs["rules_seen"] = true
		_save_prefs()
	)
	_build_lobby_overlay()
	_build_result_overlay()
	_build_online_session()
	_online_session.server_url = _server_url
	_online_session.server_key = str(_prefs.get("server_key", ""))
	_home_resume_btn = MenuWidgets.make_icon_button(null, "Resume room", 0)
	_home_resume_btn.custom_minimum_size = Vector2(0, Tokens.TOUCH_MIN)
	MenuWidgets.attach_hover_pulse(_home_resume_btn, _reduce_motion)
	_home_resume_btn.visible = _online_session.has_saved_session()
	_home_resume_btn.pressed.connect(func() -> void:
		_home_error_label.text = "Resuming room..."
		if not _online_session.resume_saved_session():
			_home_error_label.text = "No saved room to resume."
	)
	var online_host := _home_error_label.get_parent() as VBoxContainer
	if online_host != null:
		var idx: int = online_host.get_child_index(_home_error_label)
		online_host.add_child(_home_resume_btn)
		online_host.move_child(_home_resume_btn, idx)
	_apply_board_theme(_board_theme_idx, false)
	_apply_pawn_style(_pawn_style_idx, false)
	_set_hex_mode(_player_count > 4)
	_refresh_home_buttons()
	if _graphics_tier >= 0:
		GraphicsTuner.apply_to_scene(_graphics_tier, get_viewport(), _env, _spot_light, _camera, _dust_particles)
	else:
		# First launch: apply initial static hardware guess, then refine via 0.5s frame-time probe.
		var initial := GraphicsTuner.classify_tier(GraphicsTuner.detect_hardware())
		GraphicsTuner.apply_to_scene(initial, get_viewport(), _env, _spot_light, _camera, _dust_particles)
		_bench_active = true
		_bench_elapsed = 0.0
		_bench_frames = 0
		if _home_quality_btn != null:
			_home_quality_btn.text = "Quality: Benchmarking..."

	get_viewport().size_changed.connect(func() -> void: _update_camera(false))
	_update_camera(false)
	_set_menu_mode(true)
	if not bool(_prefs.get("rules_seen", false)):
		_rules_legend.show_legend(_game_type)
	_check_invite_link()


func _check_invite_link() -> void:
	var code := ""
	if OS.has_feature("web"):
		var search: Variant = JavaScriptBridge.eval("window.location.search")
		if search != null:
			var q := str(search)
			var idx := q.find("j=")
			if idx != -1:
				code = q.substr(idx + 2, 6).strip_edges().to_upper()
	else:
		for arg: String in OS.get_cmdline_args():
			if arg.contains("j="):
				var idx := arg.find("j=")
				code = arg.substr(idx + 2, 6).strip_edges().to_upper()
				break
	if code.length() == 6 and _online_code_input != null:
		_online_code_input.text = code
		_home_error_label.text = "Joining invited room %s..." % code
		_online_session.connect_and_join(_server_url, code, _player_name)


func _process(delta: float) -> void:
	if _bench_active and not _reduce_motion and not OS.has_feature("web"):
		_bench_elapsed += delta
		_bench_frames += 1
		if _bench_elapsed >= 0.55 and _bench_frames >= 3:
			_bench_active = false
			var avg_ms := (_bench_elapsed / float(_bench_frames)) * 1000.0
			_graphics_tier = GraphicsTuner.classify_tier(GraphicsTuner.detect_hardware(), avg_ms)
			GraphicsTuner.apply_to_scene(_graphics_tier, get_viewport(), _env, _spot_light, _camera, _dust_particles)
			_save_prefs()
			_refresh_home_buttons()
	if _in_menu and not _reduce_motion and not _orbit_dragging and not OS.has_feature("web"):
		_orbit_yaw += delta * 0.14
		_apply_orbit_camera()
	_drain_online_events()
	_update_turn_timer(delta)


func _update_turn_timer(delta: float) -> void:
	if _turn_timer_bar == null:
		return
	var active := _is_online and not _in_menu and not _animating \
		and (_current_phase() == "await_roll" or _current_phase() == "await_move")
	_turn_timer_bar.visible = active
	if not active:
		return
	_turn_timer_left = maxf(0.0, _turn_timer_left - delta)
	_turn_timer_bar.value = _turn_timer_left


func _players_for_count(count: int) -> Array[int]:
	if count == 2:
		return [0, 2]
	if count == 3:
		return [0, 1, 2]
	if count == 4:
		return [0, 1, 2, 3]
	if count == 5:
		return [0, 1, 2, 3, 4]
	return [0, 1, 2, 3, 4, 5]


func _token_pos(seat: int, token_index: int, progress: int) -> Vector3:
	if _game_type == "snakes":
		return SnakesBoardLayout.token_world_position(seat, progress)
	if _is_hex_board:
		return HexBoardLayout.token_world_position(seat, token_index, progress)
	return BoardLayout.token_world_position(seat, token_index, progress)


func _yard_pos(seat: int, token_index: int) -> Vector3:
	if _game_type == "snakes":
		return SnakesBoardLayout.off_board_position(seat)
	if _is_hex_board:
		return HexBoardLayout.yard_position(seat, token_index)
	return BoardLayout.yard_position(seat, token_index)


func _apply_board_visibility() -> void:
	var is_snakes := _game_type == "snakes"
	if _classic_board_root != null:
		_classic_board_root.visible = (not is_snakes) and (not _is_hex_board)
	if _hex_board_root != null:
		_hex_board_root.visible = (not is_snakes) and _is_hex_board
	if _snakes_board_root != null:
		_snakes_board_root.visible = is_snakes
	var preview_players := _players_for_count(_player_count) if _in_menu else _active_players
	for key: String in _tokens.keys():
		var tok: TokenMesh = _tokens[key]
		if is_snakes:
			tok.visible = preview_players.has(tok.seat) and tok.token_index == 0
		else:
			tok.visible = preview_players.has(tok.seat)
		if tok.visible:
			tok.position = _yard_pos(tok.seat, tok.token_index)
			tok.scale = Vector3.ONE
	if _turn_yard_ring != null and is_snakes:
		_turn_yard_ring.visible = false
	if _switch_game_btn != null:
		_switch_game_btn.text = "⇄ Ludo" if is_snakes else "⇄ Snakes"


func _set_hex_mode(use_hex: bool) -> void:
	_is_hex_board = use_hex
	_apply_board_visibility()


func _set_game_type(next_game: String, save: bool = true) -> void:
	_game_type = "snakes" if next_game == "snakes" else "ludo"
	_is_hex_board = (_game_type == "ludo") and (_player_count > 4)
	_apply_board_visibility()
	if save:
		_save_prefs()
	_refresh_home_buttons()


func _init_materials() -> void:
	_brass_mat = BoardTextures.make_brass_material()
	_bronze_mat = BoardTextures.make_tarnished_bronze_material()
	_table_mat = BoardTextures.make_pbr_wood_material("walnut", Color("4e3c32"), Vector3(0.18, 0.18, 0.18), 0.32, 0.72)
	_walnut_mat = BoardTextures.make_pbr_wood_material("walnut", Color("735847"), Vector3(0.32, 0.32, 0.32), 0.45, 0.78)
	_maple_mat = BoardTextures.make_pbr_wood_material("oak", Color("a8906e"), Vector3(0.34, 0.34, 0.34), 0.34, 0.62)
	_tile_cream_mat = BoardTextures.make_lacquer_material(Color("c9bea8"), 404, 0.36)

	for seat in range(6):
		var c: Color = Tokens.SEAT_COLORS[seat]
		_seat_lacquer_mats.append(BoardTextures.make_lacquer_material(c.darkened(0.08), 500 + seat, 0.34))
		_seat_crown_mats.append(BoardTextures.make_crystal_crown_material(c))
		_seat_felt_mats.append(BoardTextures.make_felt_material(c.darkened(0.34), 600 + seat))


func _build_environment_and_lights() -> void:
	_env = Environment.new()
	var hdri := load("res://assets/hdri/study_1k.hdr") as Texture2D if ResourceLoader.exists("res://assets/hdri/study_1k.hdr") else null
	if hdri != null:
		var sky := Sky.new()
		var pano := PanoramaSkyMaterial.new()
		pano.panorama = hdri
		sky.sky_material = pano
		_env.sky = sky
		_env.background_mode = Environment.BG_COLOR
		_env.background_color = Color("0a0c10")
		_env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
		_env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
		_env.ambient_light_energy = 0.14
		_env.sky_rotation = Vector3(0.0, deg_to_rad(35.0), 0.0)
	else:
		_env.background_mode = Environment.BG_COLOR
		_env.background_color = Color("0a0c10")
		_env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		_env.ambient_light_color = Color("8aa0c4")
		_env.ambient_light_energy = 0.16

	_env.tonemap_mode = Environment.TONE_MAPPER_ACES
	_env.tonemap_exposure = 0.88

	if RenderingServer.get_current_rendering_method() == "forward_plus":
		_env.ssao_enabled = true
		_env.ssao_radius = 0.50
		_env.ssao_intensity = 2.60
		_env.ssao_power = 1.45
		_env.ssil_enabled = true
		_env.ssil_radius = 1.8
		_env.ssil_intensity = 0.45
		_env.ssr_enabled = true
		_env.ssr_max_steps = 64
		_env.ssr_depth_tolerance = 0.15
		_env.volumetric_fog_enabled = true
		_env.volumetric_fog_density = 0.018
		_env.volumetric_fog_albedo = Color("cbb9a4")
		_env.volumetric_fog_anisotropy = 0.58
		_env.volumetric_fog_length = 42.0
		_env.glow_enabled = true
		_env.glow_intensity = 0.34
		_env.glow_bloom = 0.14
		_env.glow_hdr_threshold = 1.05
		_env.adjustment_enabled = true
		_env.adjustment_contrast = 1.10
		_env.adjustment_saturation = 1.06

	var world_env := WorldEnvironment.new()
	world_env.environment = _env
	add_child(world_env)

	_spot_light = SpotLight3D.new()
	_spot_light.light_color = Color("ffdca8")
	_spot_light.light_energy = 90.0
	_spot_light.light_volumetric_fog_energy = 2.4
	_spot_light.position = Vector3(-0.6, 12.0, 2.2)
	_spot_light.spot_range = 34.0
	_spot_light.spot_angle = 48.0
	_spot_light.spot_attenuation = 1.45
	_spot_light.spot_angle_attenuation = 1.55
	_spot_light.shadow_enabled = true
	_spot_light.shadow_bias = 0.04
	_spot_light.shadow_normal_bias = 0.07
	_spot_light.shadow_blur = 2.0
	_spot_light.shadow_opacity = 0.88
	add_child(_spot_light)
	_spot_light.look_at_from_position(_spot_light.position, Vector3(0.9, 0.0, 0.0), Vector3.UP)

	var rim := DirectionalLight3D.new()
	rim.light_color = Color("7b9fd4")
	rim.light_energy = 0.24
	rim.rotation_degrees = Vector3(-28.0, 148.0, 0.0)
	rim.shadow_enabled = false
	add_child(rim)


func _build_dust_motes() -> void:
	if _reduce_motion:
		return
	var particles := GPUParticles3D.new()
	particles.name = "DustMotes"
	particles.amount = 64
	particles.lifetime = 8.0
	particles.preprocess = 4.0
	particles.position = Vector3(0.8, 3.2, 0.0)

	var pmat := ParticleProcessMaterial.new()
	pmat.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pmat.emission_box_extents = Vector3(9.5, 2.8, 7.5)
	pmat.direction = Vector3(0.15, 0.25, 0.08)
	pmat.spread = 45.0
	pmat.gravity = Vector3(0.0, 0.02, 0.0)
	pmat.initial_velocity_min = 0.04
	pmat.initial_velocity_max = 0.14
	pmat.scale_min = 0.6
	pmat.scale_max = 1.5
	particles.process_material = pmat

	var speck := QuadMesh.new()
	speck.size = Vector2(0.045, 0.045)
	var smat := StandardMaterial3D.new()
	smat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	smat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	smat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	smat.albedo_color = Color(1.0, 0.88, 0.68, 0.34)
	speck.material = smat
	particles.draw_pass_1 = speck
	add_child(particles)
	_dust_particles = particles


func _add_box(
	parent: Node3D,
	size: Vector3,
	pos: Vector3,
	mat: Material,
	rot_deg: Vector3 = Vector3.ZERO,
	bucket: Array[MeshInstance3D] = []
) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	mi.rotation_degrees = rot_deg
	parent.add_child(mi)
	bucket.append(mi)
	return mi


func _build_table_and_board() -> void:
	var span := BoardLayout.board_span()

	_add_box(self, Vector3(48.0, 0.6, 48.0), Vector3(0.0, -0.35, 0.0), _table_mat, Vector3.ZERO, _table_meshes)

	var board_root := Node3D.new()
	board_root.name = "Board"
	add_child(board_root)
	_classic_board_root = board_root

	# Heavy walnut base slab (top y = 0.12) and inner deck (top y = 0.14 — strictly below tiles at 0.18).
	_add_box(board_root, Vector3(span + 1.4, 0.24, span + 1.4), Vector3(0.0, 0.0, 0.0), _walnut_mat, Vector3.ZERO, _frame_meshes)
	_add_box(board_root, Vector3(span + 0.16, 0.04, span + 0.16), Vector3(0.0, 0.12, 0.0), _walnut_mat, Vector3.ZERO, _frame_meshes)

	# Raised perimeter rails.
	var rail_w := 0.56
	var rail_h := 0.34
	var rail_off := span * 0.5 + rail_w * 0.5 + 0.08
	_add_box(board_root, Vector3(span + 0.16 + rail_w * 2.0, rail_h, rail_w), Vector3(0.0, 0.08, -rail_off), _maple_mat, Vector3.ZERO, _rail_meshes)
	_add_box(board_root, Vector3(span + 0.16 + rail_w * 2.0, rail_h, rail_w), Vector3(0.0, 0.08, rail_off), _maple_mat, Vector3.ZERO, _rail_meshes)
	_add_box(board_root, Vector3(rail_w, rail_h, span + 0.16), Vector3(-rail_off, 0.08, 0.0), _maple_mat, Vector3.ZERO, _rail_meshes)
	_add_box(board_root, Vector3(rail_w, rail_h, span + 0.16), Vector3(rail_off, 0.08, 0.0), _maple_mat, Vector3.ZERO, _rail_meshes)

	# Hairline brass inlay bordering the playfield.
	var inlay_off := span * 0.5 + 0.06
	var inlay_h := 0.025
	var inlay_w := 0.06
	_add_box(board_root, Vector3(span + 0.18, inlay_h, inlay_w), Vector3(0.0, 0.19, -inlay_off), _brass_mat, Vector3.ZERO, _metal_meshes)
	_add_box(board_root, Vector3(span + 0.18, inlay_h, inlay_w), Vector3(0.0, 0.19, inlay_off), _brass_mat, Vector3.ZERO, _metal_meshes)
	_add_box(board_root, Vector3(inlay_w, inlay_h, span + 0.18), Vector3(-inlay_off, 0.19, 0.0), _brass_mat, Vector3.ZERO, _metal_meshes)
	_add_box(board_root, Vector3(inlay_w, inlay_h, span + 0.18), Vector3(inlay_off, 0.19, 0.0), _brass_mat, Vector3.ZERO, _metal_meshes)

	# Corner brackets with dome rivets.
	var corner_off := span * 0.5 + rail_w * 0.5 + 0.08
	var rivet_mesh := SphereMesh.new()
	rivet_mesh.radius = 0.055
	rivet_mesh.height = 0.06
	rivet_mesh.radial_segments = 10
	rivet_mesh.rings = 5
	for sx: int in [-1, 1]:
		for sz: int in [-1, 1]:
			var cx := sx * corner_off
			var cz := sz * corner_off
			_add_box(board_root, Vector3(0.68, 0.06, 0.68), Vector3(cx, 0.25, cz), _brass_mat, Vector3.ZERO, _metal_meshes)
			var rivet := MeshInstance3D.new()
			rivet.mesh = rivet_mesh
			rivet.material_override = _brass_mat
			rivet.position = Vector3(cx, 0.28, cz)
			board_root.add_child(rivet)
			_metal_meshes.append(rivet)

	# 52 main-track tiles (bottom y = 0.14, top y = 0.18).
	var tile_size := BoardLayout.CELL * 0.93
	var tile_h := 0.040
	var tile_y := BoardLayout.BOARD_TOP_Y - tile_h * 0.5
	for sq in range(BoardLayout.TRACK_GRID.size()):
		var pos := BoardLayout.track_position(sq, tile_y)
		var mat: Material = _tile_cream_mat
		var is_cream := true
		if sq == 0:
			mat = _seat_lacquer_mats[0]
			is_cream = false
		elif sq == 13:
			mat = _seat_lacquer_mats[1]
			is_cream = false
		elif sq == 26:
			mat = _seat_lacquer_mats[2]
			is_cream = false
		elif sq == 39:
			mat = _seat_lacquer_mats[3]
			is_cream = false
		var mi := _add_box(board_root, Vector3(tile_size, tile_h, tile_size), pos, mat)
		if is_cream:
			_cream_tile_meshes.append(mi)
		if LudoRules.is_safe_square(sq):
			_add_star_medallion(board_root, Vector3(pos.x, BoardLayout.BOARD_TOP_Y + 0.008, pos.z))

	# 20 home-column tiles (top y = 0.18).
	for seat in range(4):
		for step in range(5):
			var hpos := BoardLayout.home_column_position(seat, step, tile_y)
			_add_box(board_root, Vector3(tile_size, tile_h, tile_size), hpos, _seat_lacquer_mats[seat])

	# 4 corner felt yards (top y = 0.165), cream plinths (top y = 0.182), brass nests (y = 0.192).
	var yard_span := BoardLayout.CELL * 5.75
	for seat in range(4):
		var ycenter := BoardLayout.grid_to_world(BoardLayout.YARD_CENTERS[seat], 0.1525)
		_add_box(board_root, Vector3(yard_span, 0.025, yard_span), ycenter, _seat_felt_mats[seat])
		var inner_span := BoardLayout.CELL * 3.7
		_add_box(board_root, Vector3(inner_span, 0.017, inner_span), BoardLayout.grid_to_world(BoardLayout.YARD_CENTERS[seat], 0.1735), _tile_cream_mat, Vector3.ZERO, _cream_tile_meshes)
		for ti in range(4):
			var npos := BoardLayout.yard_position(seat, ti, 0.192)
			var nest := MeshInstance3D.new()
			var ring := TorusMesh.new()
			ring.inner_radius = 0.23
			ring.outer_radius = 0.285
			ring.rings = 20
			ring.ring_segments = 8
			nest.mesh = ring
			nest.material_override = _brass_mat
			nest.position = npos
			board_root.add_child(nest)
			_metal_meshes.append(nest)

			var pad := MeshInstance3D.new()
			var disc := CylinderMesh.new()
			disc.top_radius = 0.235
			disc.bottom_radius = 0.235
			disc.height = 0.012
			disc.radial_segments = 20
			pad.mesh = disc
			pad.material_override = _seat_felt_mats[seat]
			pad.position = BoardLayout.yard_position(seat, ti, 0.188)
			board_root.add_child(pad)

	# Central home crown: 4 exact non-overlapping inlaid triangular wedges + brass cross divider.
	var center_span := BoardLayout.CELL * 2.90
	var half_c := center_span * 0.5
	var top_y := BoardLayout.BOARD_TOP_Y + 0.004
	_add_box(board_root, Vector3(center_span, 0.036, center_span), Vector3(0.0, 0.158, 0.0), _walnut_mat, Vector3.ZERO, _frame_meshes)
	_add_triangle_wedge(board_root, Vector3(-half_c, top_y, half_c), Vector3(half_c, top_y, half_c), Vector3(0.0, top_y, 0.0), _seat_lacquer_mats[0])
	_add_triangle_wedge(board_root, Vector3(-half_c, top_y, -half_c), Vector3(-half_c, top_y, half_c), Vector3(0.0, top_y, 0.0), _seat_lacquer_mats[1])
	_add_triangle_wedge(board_root, Vector3(half_c, top_y, -half_c), Vector3(-half_c, top_y, -half_c), Vector3(0.0, top_y, 0.0), _seat_lacquer_mats[2])
	_add_triangle_wedge(board_root, Vector3(half_c, top_y, half_c), Vector3(half_c, top_y, -half_c), Vector3(0.0, top_y, 0.0), _seat_lacquer_mats[3])

	var diag_len := center_span * sqrt(2.0)
	_add_box(board_root, Vector3(diag_len, 0.018, 0.045), Vector3(0.0, top_y + 0.008, 0.0), _brass_mat, Vector3(0.0, 45.0, 0.0), _metal_meshes)
	_add_box(board_root, Vector3(diag_len, 0.018, 0.045), Vector3(0.0, top_y + 0.008, 0.0), _brass_mat, Vector3(0.0, -45.0, 0.0), _metal_meshes)

	var cap := MeshInstance3D.new()
	var cap_mesh := CylinderMesh.new()
	cap_mesh.top_radius = 0.16
	cap_mesh.bottom_radius = 0.22
	cap_mesh.height = 0.06
	cap_mesh.radial_segments = 24
	cap.mesh = cap_mesh
	cap.material_override = _brass_mat
	cap.position = Vector3(0.0, top_y + 0.032, 0.0)
	board_root.add_child(cap)
	_metal_meshes.append(cap)


func _add_triangle_wedge(parent: Node3D, a: Vector3, b: Vector3, c: Vector3, mat: Material) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_normal(Vector3.UP)
	st.add_vertex(a)
	st.set_normal(Vector3.UP)
	st.add_vertex(b)
	st.set_normal(Vector3.UP)
	st.add_vertex(c)
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = mat
	parent.add_child(mi)


func _add_star_medallion(parent: Node3D, pos: Vector3) -> void:
	var holder := Node3D.new()
	holder.position = pos
	parent.add_child(holder)
	for angle in [0.0, 45.0]:
		var sq := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = Vector3(0.24, 0.014, 0.24)
		sq.mesh = box
		sq.material_override = _brass_mat
		sq.rotation_degrees = Vector3(0.0, angle, 0.0)
		holder.add_child(sq)
		_metal_meshes.append(sq)


func _build_hex_board() -> void:
	var root := Node3D.new()
	root.name = "HexBoard"
	root.visible = false
	add_child(root)
	_hex_board_root = root

	# Hexagonal walnut base slab (top y = 0.12) and inner deck (top y = 0.14).
	var base := MeshInstance3D.new()
	var base_mesh := CylinderMesh.new()
	base_mesh.top_radius = HexBoardLayout.BOARD_RADIUS + 0.55
	base_mesh.bottom_radius = HexBoardLayout.BOARD_RADIUS + 0.72
	base_mesh.height = 0.24
	base_mesh.radial_segments = 6
	base.mesh = base_mesh
	base.material_override = _walnut_mat
	base.rotation_degrees = Vector3(0.0, 30.0, 0.0)
	base.position = Vector3(0.0, 0.0, 0.0)
	root.add_child(base)
	_frame_meshes.append(base)

	var deck := MeshInstance3D.new()
	var deck_mesh := CylinderMesh.new()
	deck_mesh.top_radius = HexBoardLayout.BOARD_RADIUS + 0.10
	deck_mesh.bottom_radius = HexBoardLayout.BOARD_RADIUS + 0.10
	deck_mesh.height = 0.04
	deck_mesh.radial_segments = 6
	deck.mesh = deck_mesh
	deck.material_override = _walnut_mat
	deck.rotation_degrees = Vector3(0.0, 30.0, 0.0)
	deck.position = Vector3(0.0, 0.12, 0.0)
	root.add_child(deck)
	_frame_meshes.append(deck)

	# 78 main-track tiles (bottom y = 0.14, top y = 0.18).
	var tile_h := 0.040
	var tile_y := HexBoardLayout.BOARD_TOP_Y - tile_h * 0.5
	var tsize := HexBoardLayout.TILE_SIZE
	for sq in range(LudoRules.HEX_TRACK_LENGTH):
		var pos := HexBoardLayout.track_position(sq, tile_y)
		var rot_y := rad_to_deg(HexBoardLayout.track_rotation_y(sq))
		var mat: Material = _tile_cream_mat
		var is_cream := true
		if sq % 13 == 0:
			var seat_start := int(sq / 13)
			mat = _seat_lacquer_mats[seat_start]
			is_cream = false
		var mi := _add_box(root, Vector3(tsize, tile_h, tsize), pos, mat, Vector3(0.0, rot_y, 0.0))
		if is_cream:
			_cream_tile_meshes.append(mi)
		if LudoRules.is_safe_square(sq, true):
			_add_star_medallion(root, Vector3(pos.x, HexBoardLayout.BOARD_TOP_Y + 0.008, pos.z))

	# 30 home-column tiles (6 seats x 5 steps).
	for seat in range(6):
		var rot_y := rad_to_deg(HexBoardLayout.arm_rotation_y(seat))
		for step in range(5):
			var hpos := HexBoardLayout.home_column_position(seat, step, tile_y)
			_add_box(root, Vector3(tsize, tile_h, tsize), hpos, _seat_lacquer_mats[seat], Vector3(0.0, rot_y, 0.0))

	# 6 corner felt yards with 4 brass pawn nests each.
	for seat in range(6):
		var yc := HexBoardLayout.yard_center(seat, 0.1525)
		var yard := MeshInstance3D.new()
		var ymesh := CylinderMesh.new()
		ymesh.top_radius = 1.28
		ymesh.bottom_radius = 1.32
		ymesh.height = 0.025
		ymesh.radial_segments = 6
		yard.mesh = ymesh
		yard.material_override = _seat_felt_mats[seat]
		yard.position = yc
		root.add_child(yard)
		for ti in range(4):
			var npos := HexBoardLayout.yard_position(seat, ti, 0.172)
			var nest := MeshInstance3D.new()
			var ring := TorusMesh.new()
			ring.inner_radius = 0.21
			ring.outer_radius = 0.265
			ring.rings = 18
			ring.ring_segments = 8
			nest.mesh = ring
			nest.material_override = _brass_mat
			nest.position = npos
			root.add_child(nest)
			_metal_meshes.append(nest)

	# Center hexagonal home crown with 6 exact triangular wedges + brass cap.
	var hex_r := 1.48
	var top_y := HexBoardLayout.BOARD_TOP_Y + 0.004
	var bed := MeshInstance3D.new()
	var bed_mesh := CylinderMesh.new()
	bed_mesh.top_radius = hex_r + 0.06
	bed_mesh.bottom_radius = hex_r + 0.06
	bed_mesh.height = 0.036
	bed_mesh.radial_segments = 6
	bed.mesh = bed_mesh
	bed.material_override = _walnut_mat
	bed.position = Vector3(0.0, 0.158, 0.0)
	root.add_child(bed)
	_frame_meshes.append(bed)

	for seat in range(6):
		var a0 := HexBoardLayout.arm_angle(seat) - deg_to_rad(30.0)
		var a1 := HexBoardLayout.arm_angle(seat) + deg_to_rad(30.0)
		var p0 := Vector3(cos(a0) * hex_r, top_y, sin(a0) * hex_r)
		var p1 := Vector3(cos(a1) * hex_r, top_y, sin(a1) * hex_r)
		_add_triangle_wedge(root, p1, p0, Vector3(0.0, top_y, 0.0), _seat_lacquer_mats[seat])

	var cap := MeshInstance3D.new()
	var cap_mesh := CylinderMesh.new()
	cap_mesh.top_radius = 0.18
	cap_mesh.bottom_radius = 0.25
	cap_mesh.height = 0.06
	cap_mesh.radial_segments = 6
	cap.mesh = cap_mesh
	cap.material_override = _brass_mat
	cap.position = Vector3(0.0, top_y + 0.032, 0.0)
	root.add_child(cap)
	_metal_meshes.append(cap)


func _build_props() -> void:
	var cup_root := Node3D.new()
	cup_root.name = "DiceCup"
	cup_root.position = Vector3(7.6, 0.0, -2.8)
	add_child(cup_root)

	var leather := BoardTextures.make_leather_material(Color("4c2b21"))
	var cup := MeshInstance3D.new()
	var cup_mesh := CylinderMesh.new()
	cup_mesh.top_radius = 0.62
	cup_mesh.bottom_radius = 0.48
	cup_mesh.height = 1.38
	cup_mesh.radial_segments = 28
	cup.mesh = cup_mesh
	cup.material_override = leather
	cup.position.y = 0.64
	cup_root.add_child(cup)

	var lip := MeshInstance3D.new()
	var lip_mesh := TorusMesh.new()
	lip_mesh.inner_radius = 0.56
	lip_mesh.outer_radius = 0.65
	lip_mesh.rings = 28
	lip_mesh.ring_segments = 10
	lip.mesh = lip_mesh
	lip.material_override = _brass_mat
	lip.position.y = 1.31
	cup_root.add_child(lip)
	_metal_meshes.append(lip)

	var base_trim := MeshInstance3D.new()
	var bt_mesh := TorusMesh.new()
	bt_mesh.inner_radius = 0.44
	bt_mesh.outer_radius = 0.51
	bt_mesh.rings = 28
	bt_mesh.ring_segments = 10
	base_trim.mesh = bt_mesh
	base_trim.material_override = _brass_mat
	base_trim.position.y = 0.02
	cup_root.add_child(base_trim)
	_metal_meshes.append(base_trim)

	var coaster := Node3D.new()
	coaster.name = "Coaster"
	coaster.position = Vector3(-7.4, 0.0, 2.2)
	add_child(coaster)
	var disc := MeshInstance3D.new()
	var d_mesh := CylinderMesh.new()
	d_mesh.top_radius = 0.85
	d_mesh.bottom_radius = 0.88
	d_mesh.height = 0.10
	d_mesh.radial_segments = 28
	disc.mesh = d_mesh
	disc.material_override = _walnut_mat
	disc.position.y = 0.0
	coaster.add_child(disc)
	_frame_meshes.append(disc)
	var ring := MeshInstance3D.new()
	var r_mesh := TorusMesh.new()
	r_mesh.inner_radius = 0.80
	r_mesh.outer_radius = 0.87
	r_mesh.rings = 28
	r_mesh.ring_segments = 10
	ring.mesh = r_mesh
	ring.material_override = _brass_mat
	ring.position.y = 0.05
	coaster.add_child(ring)
	_metal_meshes.append(ring)


func _build_die() -> void:
	_die_tray = Node3D.new()
	_die_tray.name = "DiceTray"
	_die_tray.position = Vector3(7.45, 0.0, 0.0)
	add_child(_die_tray)

	var tray_felt := BoardTextures.make_felt_material(Color("1f3b31"), 777)
	_add_box(_die_tray, Vector3(2.35, 0.22, 2.35), Vector3(0.0, 0.05, 0.0), _walnut_mat, Vector3.ZERO, _frame_meshes)
	_add_box(_die_tray, Vector3(1.92, 0.04, 1.92), Vector3(0.0, 0.16, 0.0), tray_felt)
	var lip_h := 0.24
	var lip_t := 0.20
	var lip_off := 1.08
	_add_box(_die_tray, Vector3(2.35, lip_h, lip_t), Vector3(0.0, 0.20, -lip_off), _maple_mat, Vector3.ZERO, _rail_meshes)
	_add_box(_die_tray, Vector3(2.35, lip_h, lip_t), Vector3(0.0, 0.20, lip_off), _maple_mat, Vector3.ZERO, _rail_meshes)
	_add_box(_die_tray, Vector3(lip_t, lip_h, 2.0), Vector3(-lip_off, 0.20, 0.0), _maple_mat, Vector3.ZERO, _rail_meshes)
	_add_box(_die_tray, Vector3(lip_t, lip_h, 2.0), Vector3(lip_off, 0.20, 0.0), _maple_mat, Vector3.ZERO, _rail_meshes)

	_die = Die3D.new()
	_die.position = _die_tray.position + Vector3(0.0, 0.18 + Die3D.HALF, 0.0)
	add_child(_die)


func _build_turn_yard_ring() -> void:
	_turn_yard_ring = MeshInstance3D.new()
	var frame := BoxMesh.new()
	var span := BoardLayout.CELL * 5.88
	frame.size = Vector3(span, 0.025, span)
	_turn_yard_ring.mesh = frame
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Tokens.GOLD
	mat.emission_enabled = true
	mat.emission = Tokens.GOLD
	mat.emission_energy_multiplier = 0.65
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color.a = 0.35
	_turn_yard_ring.material_override = mat
	_turn_yard_ring.visible = false
	add_child(_turn_yard_ring)


func _build_tokens() -> void:
	var root := Node3D.new()
	root.name = "Tokens"
	add_child(root)
	for seat in range(6):
		for ti in range(4):
			var tok := TokenMesh.new()
			tok.setup(seat, ti, _seat_lacquer_mats[seat], _bronze_mat, _seat_crown_mats[seat])
			tok.position = BoardLayout.yard_position(seat, ti) if seat < 4 else HexBoardLayout.yard_position(seat, ti)
			tok.visible = seat < 4
			tok.clicked.connect(_on_token_clicked)
			root.add_child(tok)
			_tokens["%d:%d" % [seat, ti]] = tok


func _apply_board_theme(index: int, save: bool = true) -> void:
	_board_theme_idx = clampi(index, 0, GameThemes.BOARD_THEMES.size() - 1)
	var t: Dictionary = GameThemes.BOARD_THEMES[_board_theme_idx]
	_table_mat = BoardTextures.make_pbr_wood_material(str(t["table_prefix"]), t["table_tint"], Vector3(0.18, 0.18, 0.18), 0.34, 0.70)
	_walnut_mat = BoardTextures.make_pbr_wood_material(str(t["frame_prefix"]), t["frame_tint"], Vector3(0.32, 0.32, 0.32), 0.45, 0.76)
	_maple_mat = BoardTextures.make_pbr_wood_material(str(t["rail_prefix"]), t["rail_tint"], Vector3(0.34, 0.34, 0.34), 0.34, 0.62)
	_tile_cream_mat = BoardTextures.make_lacquer_material(t["tile_color"], 404, 0.34)
	var metal_mat: StandardMaterial3D = _bronze_mat if str(t["metal"]) == "bronze" else _brass_mat

	for mi: MeshInstance3D in _table_meshes:
		mi.material_override = _table_mat
	for mi: MeshInstance3D in _frame_meshes:
		mi.material_override = _walnut_mat
	for mi: MeshInstance3D in _rail_meshes:
		mi.material_override = _maple_mat
	for mi: MeshInstance3D in _cream_tile_meshes:
		mi.material_override = _tile_cream_mat
	for mi: MeshInstance3D in _metal_meshes:
		mi.material_override = metal_mat

	_env.background_color = t["bg"]
	_env.ambient_light_energy = float(t["ambient"])
	_env.tonemap_exposure = float(t["exposure"])
	if RenderingServer.get_current_rendering_method() == "forward_plus":
		_env.volumetric_fog_density = float(t["fog_density"])
	_spot_light.light_energy = float(t["spot_energy"])
	if save:
		_save_prefs()


func _apply_pawn_style(index: int, save: bool = true) -> void:
	_pawn_style_idx = clampi(index, 0, GameThemes.PAWN_STYLES.size() - 1)
	var style_id := str(GameThemes.PAWN_STYLES[_pawn_style_idx]["id"])
	for seat in range(6):
		var c: Color = Tokens.SEAT_COLORS[seat]
		var body_mat: StandardMaterial3D
		var metal_mat: StandardMaterial3D
		var crown_mat: StandardMaterial3D
		if style_id == "wood":
			body_mat = BoardTextures.make_pbr_wood_material("oak", c.lerp(Color.WHITE, 0.12), Vector3(0.9, 0.9, 0.9), 0.30, 0.35)
			metal_mat = _brass_mat
			crown_mat = body_mat
		elif style_id == "metal":
			body_mat = StandardMaterial3D.new()
			body_mat.albedo_color = c.darkened(0.15)
			body_mat.metallic = 0.88
			body_mat.roughness = 0.24
			metal_mat = _brass_mat
			crown_mat = _bronze_mat
		else:
			body_mat = BoardTextures.make_lacquer_material(c.darkened(0.08), 500 + seat, 0.34)
			metal_mat = _bronze_mat
			crown_mat = BoardTextures.make_crystal_crown_material(c)
		for ti in range(4):
			var tok: TokenMesh = _tokens["%d:%d" % [seat, ti]]
			tok.apply_style(body_mat, metal_mat, crown_mat)
	if save:
		_save_prefs()


func _save_prefs() -> void:
	_prefs["player_name"] = _player_name
	_prefs["squircle_size"] = _squircle_size_tier
	_prefs["graphics_tier"] = _graphics_tier
	_prefs["board_theme"] = _board_theme_idx
	_prefs["pawn_style"] = _pawn_style_idx
	_prefs["player_count"] = _player_count
	_prefs["vs_bots"] = _vs_bots
	_prefs["blocks"] = _blocks
	_prefs["auto_move"] = _auto_move
	_prefs["game_type"] = _game_type
	_prefs["server_url"] = _server_url
	_prefs["server_key"] = str(_prefs.get("server_key", ""))
	_prefs["reduce_motion"] = _reduce_motion
	GameThemes.save_prefs(_prefs)


func _build_camera() -> void:
	_camera = Camera3D.new()
	_camera.current = true
	_camera.fov = 36.0
	_camera.near = 0.2
	_camera.far = 80.0
	if RenderingServer.get_current_rendering_method() == "forward_plus":
		var attrs := CameraAttributesPractical.new()
		attrs.dof_blur_far_enabled = true
		attrs.dof_blur_far_distance = 34.0
		attrs.dof_blur_far_transition = 10.0
		attrs.dof_blur_amount = 0.035
		_camera.attributes = attrs
	add_child(_camera)


func _shake_camera(amount: float = 0.08, duration: float = 0.14) -> void:
	if _reduce_motion or _camera == null:
		return
	var base := _camera.position
	var tw := create_tween()
	tw.tween_property(_camera, "position", base + Vector3(randf_range(-amount, amount), -amount * 0.6, randf_range(-amount, amount)), duration * 0.35)
	tw.tween_property(_camera, "position", base, duration * 0.65).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


func _apply_orbit_camera() -> void:
	if _camera == null:
		return
	var cp := cos(_orbit_pitch)
	var sp := sin(_orbit_pitch)
	var offset := Vector3(sin(_orbit_yaw) * cp, sp, cos(_orbit_yaw) * cp) * _orbit_dist
	_camera.position = _orbit_target + offset
	_camera.look_at(_orbit_target, Vector3.UP)


func _unhandled_input(event: InputEvent) -> void:
	if _in_menu or (_lobby_overlay != null and _lobby_overlay.visible) or (_result_overlay != null and _result_overlay.visible):
		_orbit_dragging = false
		return
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_WHEEL_UP and mb.pressed:
			_orbit_dist = clampf(_orbit_dist - 1.2, 6.5, 34.0)
			_apply_orbit_camera()
		elif mb.button_index == MOUSE_BUTTON_WHEEL_DOWN and mb.pressed:
			_orbit_dist = clampf(_orbit_dist + 1.2, 6.5, 34.0)
			_apply_orbit_camera()
		elif mb.button_index in [MOUSE_BUTTON_RIGHT, MOUSE_BUTTON_MIDDLE, MOUSE_BUTTON_LEFT]:
			_orbit_dragging = mb.pressed
			_orbit_last_pos = mb.position
			if mb.pressed and _camera_tween != null and _camera_tween.is_valid():
				_camera_tween.kill()
	elif event is InputEventMouseMotion and _orbit_dragging:
		var mm := event as InputEventMouseMotion
		var delta := mm.position - _orbit_last_pos
		_orbit_last_pos = mm.position
		_orbit_yaw -= delta.x * 0.0065
		_orbit_pitch = clampf(_orbit_pitch + delta.y * 0.0060, 0.24, 1.50)
		_apply_orbit_camera()


func _update_camera(animate: bool = true) -> void:
	if _camera == null:
		return
	var vp := get_viewport().get_visible_rect().size
	var aspect := vp.x / maxf(vp.y, 1.0)
	var half_vfov := deg_to_rad(_camera.fov * 0.5)
	var half_hfov := atan(tan(half_vfov) * aspect)
	var fit_radius := 7.6
	var min_half_fov := minf(half_vfov, half_hfov)
	var dist := fit_radius / maxf(sin(min_half_fov), 0.25)

	var center_x := 1.25 if (aspect >= 1.1 and not _in_menu) else 0.0
	var target_yaw := 0.0 if _camera_top_down else -0.05
	var target_pitch := 1.50 if _camera_top_down else (0.72 if _in_menu else 0.86)
	var target_dist := dist * (0.96 if _camera_top_down else (0.92 if _in_menu else 0.95))
	var target_look := Vector3(center_x, 0.0, 0.0 if _camera_top_down else 0.20)

	if _camera_tween != null and _camera_tween.is_valid():
		_camera_tween.kill()

	if not animate or _reduce_motion:
		_orbit_yaw = target_yaw
		_orbit_pitch = target_pitch
		_orbit_dist = target_dist
		_orbit_target = target_look
		_apply_orbit_camera()
		return

	var start_yaw := _orbit_yaw
	var start_pitch := _orbit_pitch
	var start_dist := _orbit_dist
	var start_target := _orbit_target
	_camera_tween = create_tween()
	_camera_tween.tween_method(func(t: float) -> void:
		_orbit_yaw = lerpf(start_yaw, target_yaw, t)
		_orbit_pitch = lerpf(start_pitch, target_pitch, t)
		_orbit_dist = lerpf(start_dist, target_dist, t)
		_orbit_target = start_target.lerp(target_look, t)
		_apply_orbit_camera()
	, 0.0, 1.0, 0.48).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)


func _make_panel_style(bg: Color, border: Color, radius: int = 12, pad_x: int = 16, pad_y: int = 10) -> StyleBoxFlat:
	var style := MenuWidgets.make_panel_style(bg, border, radius, pad_x, pad_y, 1)
	if not OS.has_feature("web"):
		style.shadow_color = Color(0.0, 0.0, 0.0, 0.34)
		style.shadow_size = 10
		style.shadow_offset = Vector2(0, 4)
	return style


func _pulse_control(ctrl: Control, target_scale: float) -> void:
	if _reduce_motion:
		return
	var tw := create_tween()
	tw.tween_property(ctrl, "scale", Vector2(target_scale, target_scale), Tokens.PULSE_DURATION * 0.6)\
		.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


func _style_button(btn: Button, bg: Color, fg: Color, accent: Color, pad_x: int = 18, pad_y: int = 10) -> void:
	btn.add_theme_color_override("font_color", fg)
	btn.add_theme_color_override("font_hover_color", fg)
	btn.add_theme_color_override("font_pressed_color", fg)
	btn.add_theme_color_override("font_disabled_color", fg.lerp(bg, 0.52))
	btn.add_theme_font_size_override("font_size", 15)
	btn.add_theme_stylebox_override("normal", _make_panel_style(bg, accent, 12, pad_x, pad_y))
	btn.add_theme_stylebox_override("hover", _make_panel_style(bg.lightened(0.09), accent.lightened(0.16), 12, pad_x, pad_y))
	btn.add_theme_stylebox_override("pressed", _make_panel_style(bg.darkened(0.08), accent, 12, pad_x, pad_y))
	btn.add_theme_stylebox_override("focus", _make_panel_style(bg.lightened(0.05), Tokens.GOLD, 12, pad_x, pad_y))
	btn.add_theme_stylebox_override("disabled", _make_panel_style(bg.darkened(0.18), Color(1, 1, 1, 0.08), 12, pad_x, pad_y))
	if not btn.mouse_entered.is_connected(_on_button_hover):
		btn.mouse_entered.connect(_on_button_hover.bind(btn))
		btn.mouse_exited.connect(_on_button_unhover.bind(btn))
		btn.resized.connect(func() -> void: btn.pivot_offset = btn.size * 0.5)


func _on_button_hover(btn: Button) -> void:
	if not btn.disabled:
		btn.pivot_offset = btn.size * 0.5
		_pulse_control(btn, 1.035)


func _on_button_unhover(btn: Button) -> void:
	_pulse_control(btn, 1.0)


func _build_hud() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)

	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for side: String in ["margin_left", "margin_right", "margin_top", "margin_bottom"]:
		margin.add_theme_constant_override(side, Tokens.SPACE * 2)
	layer.add_child(margin)
	_hud_root = margin

	var root := VBoxContainer.new()
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_theme_constant_override("separation", Tokens.SPACE)
	margin.add_child(root)

	var top_bar := HFlowContainer.new()
	top_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_bar.add_theme_constant_override("h_separation", 6)
	top_bar.add_theme_constant_override("v_separation", 6)
	root.add_child(top_bar)

	_home_button = Button.new()
	_home_button.text = "Home"
	_home_button.custom_minimum_size = Vector2(78, Tokens.TOUCH_MIN)
	_style_button(_home_button, Color(0.10, 0.12, 0.18, 0.90), Tokens.BOARD, Color(1, 1, 1, 0.16), 14, 8)
	_home_button.pressed.connect(func() -> void: _set_menu_mode(true))
	top_bar.add_child(_home_button)

	_switch_game_btn = Button.new()
	_switch_game_btn.text = "⇄ Ludo" if _game_type == "snakes" else "⇄ Snakes"
	_switch_game_btn.custom_minimum_size = Vector2(96, Tokens.TOUCH_MIN)
	_style_button(_switch_game_btn, Tokens.BUTTON_BG, Tokens.GOLD, Tokens.GOLD, 12, 8)
	_switch_game_btn.pressed.connect(_on_switch_game_pressed)
	top_bar.add_child(_switch_game_btn)

	_switch_confirm = ConfirmationDialog.new()
	_switch_confirm.title = "Switch game?"
	_switch_confirm.ok_button_text = "Switch now"
	_switch_confirm.confirmed.connect(_perform_game_switch)
	add_child(_switch_confirm)

	var turn_panel := PanelContainer.new()
	turn_panel.add_theme_stylebox_override("panel", _make_panel_style(Color(0.957, 0.945, 0.918, 0.94), Color(0.09, 0.11, 0.16, 0.14), 14, 14, 9))
	top_bar.add_child(turn_panel)

	var turn_row := HBoxContainer.new()
	turn_row.add_theme_constant_override("separation", 10)
	turn_panel.add_child(turn_row)

	_seat_dot = Panel.new()
	_seat_dot.custom_minimum_size = Vector2(14, 14)
	_seat_dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var dot_style := StyleBoxFlat.new()
	dot_style.bg_color = Tokens.SEAT_COLORS[0]
	dot_style.corner_radius_top_left = 7
	dot_style.corner_radius_top_right = 7
	dot_style.corner_radius_bottom_left = 7
	dot_style.corner_radius_bottom_right = 7
	_seat_dot.add_theme_stylebox_override("panel", dot_style)
	turn_row.add_child(_seat_dot)

	_turn_label = Label.new()
	_turn_label.add_theme_color_override("font_color", Tokens.INK)
	_turn_label.add_theme_font_size_override("font_size", 15)
	_turn_label.text = "Ludo"
	turn_row.add_child(_turn_label)

	_die_badge = PanelContainer.new()
	_die_badge.visible = false
	_die_badge.add_theme_stylebox_override("panel", _make_panel_style(Tokens.GOLD, Color("b58c3e"), 10, 12, 6))
	top_bar.add_child(_die_badge)
	_die_badge_label = Label.new()
	_die_badge_label.add_theme_color_override("font_color", Tokens.INK)
	_die_badge_label.add_theme_font_size_override("font_size", 18)
	_die_badge.add_child(_die_badge_label)

	var top_spacer := Control.new()
	top_spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_bar.add_child(top_spacer)

	_mic_button = Button.new()
	_mic_button.text = "Mic off"
	_mic_button.custom_minimum_size = Vector2(84, Tokens.TOUCH_MIN)
	_style_button(_mic_button, Color(0.10, 0.12, 0.18, 0.90), Tokens.BOARD, Color(1, 1, 1, 0.16), 12, 8)
	_mic_button.pressed.connect(func() -> void:
		if not _mic_on and (OS.get_name() == "Android" or OS.get_name() == "iOS"):
			OS.request_permissions()
		_mic_on = not _mic_on
		_mic_button.text = "Mic on" if _mic_on else "Mic off"
		_voice.set_mic_enabled(_mic_on)
		var my_s := _online_session.get_my_seat() if _is_online else 0
		if my_s >= 0 and my_s < _squircles.size():
			_squircles[my_s].set_mic_active(_mic_on)
		_set_status("Microphone live" if _mic_on else "")
	)
	top_bar.add_child(_mic_button)

	_cam_button = Button.new()
	_cam_button.text = "Cam off"
	_cam_button.custom_minimum_size = Vector2(84, Tokens.TOUCH_MIN)
	_style_button(_cam_button, Color(0.10, 0.12, 0.18, 0.90), Tokens.BOARD, Color(1, 1, 1, 0.16), 12, 8)
	_cam_button.pressed.connect(func() -> void:
		if not _cam_on and (OS.get_name() == "Android" or OS.get_name() == "iOS"):
			OS.request_permissions()
		_cam_on = not _cam_on
		var ok := _video.set_camera_enabled(_cam_on)
		if _cam_on and not ok:
			_cam_on = false
		_cam_button.text = "Cam on" if _cam_on else "Cam off"
	)
	top_bar.add_child(_cam_button)

	_size_button = Button.new()
	_size_button.text = "Size: M"
	_size_button.custom_minimum_size = Vector2(84, Tokens.TOUCH_MIN)
	_style_button(_size_button, Color(0.10, 0.12, 0.18, 0.90), Tokens.BOARD, Color(1, 1, 1, 0.16), 12, 8)
	_size_button.pressed.connect(_cycle_squircle_size)
	top_bar.add_child(_size_button)

	_mute_button = Button.new()
	_mute_button.text = "Sound"
	_mute_button.custom_minimum_size = Vector2(82, Tokens.TOUCH_MIN)
	_style_button(_mute_button, Color(0.10, 0.12, 0.18, 0.90), Tokens.BOARD, Color(1, 1, 1, 0.16), 14, 8)
	_mute_button.pressed.connect(func() -> void:
		_audio.muted = not _audio.muted
		_mute_button.text = "Muted" if _audio.muted else "Sound"
	)
	top_bar.add_child(_mute_button)

	_mode_button = Button.new()
	_mode_button.text = "vs Bots"
	_mode_button.custom_minimum_size = Vector2(96, Tokens.TOUCH_MIN)
	_style_button(_mode_button, Color(0.10, 0.12, 0.18, 0.90), Tokens.BOARD, Color(1, 1, 1, 0.16), 14, 8)
	_mode_button.pressed.connect(_toggle_mode)
	top_bar.add_child(_mode_button)

	_camera_button = Button.new()
	_camera_button.text = "Top-down"
	_camera_button.custom_minimum_size = Vector2(108, Tokens.TOUCH_MIN)
	_style_button(_camera_button, Color(0.10, 0.12, 0.18, 0.90), Tokens.BOARD, Color(1, 1, 1, 0.16), 14, 8)
	_camera_button.pressed.connect(func() -> void:
		_camera_top_down = not _camera_top_down
		_camera_button.text = "Angled" if _camera_top_down else "Top-down"
		_update_camera(true)
	)
	top_bar.add_child(_camera_button)

	var middle_spacer := Control.new()
	middle_spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	middle_spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(middle_spacer)

	var bottom_col := VBoxContainer.new()
	bottom_col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bottom_col.add_theme_constant_override("separation", Tokens.SPACE)
	bottom_col.alignment = BoxContainer.ALIGNMENT_END
	root.add_child(bottom_col)

	var status_center := HBoxContainer.new()
	status_center.alignment = BoxContainer.ALIGNMENT_CENTER
	status_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bottom_col.add_child(status_center)

	_status_panel = PanelContainer.new()
	_status_panel.visible = false
	_status_panel.add_theme_stylebox_override("panel", _make_panel_style(Color(0.08, 0.09, 0.14, 0.88), Tokens.BUTTON_BORDER, 12, 16, 8))
	status_center.add_child(_status_panel)

	_status_label = Label.new()
	_status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_status_label.add_theme_color_override("font_color", Tokens.BOARD)
	_status_label.add_theme_font_size_override("font_size", 15)
	_status_panel.add_child(_status_label)

	_turn_timer_bar = MenuWidgets.make_xp_bar(Tokens.TURN_TIMER_HEIGHT)
	_turn_timer_bar.max_value = Tokens.TURN_TIMEOUT_SEC
	_turn_timer_bar.value = Tokens.TURN_TIMEOUT_SEC
	_turn_timer_bar.visible = false
	_turn_timer_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_turn_timer_bar.add_theme_stylebox_override("fill", MenuWidgets.make_button_style(Tokens.GOLD, Tokens.GOLD, 3))
	status_center.add_child(_turn_timer_bar)

	var btn_row := HBoxContainer.new()
	btn_row.alignment = BoxContainer.ALIGNMENT_CENTER
	btn_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	btn_row.add_theme_constant_override("separation", Tokens.SPACE)
	bottom_col.add_child(btn_row)

	_roll_button = Button.new()
	_roll_button.text = "Roll the die"
	_roll_button.custom_minimum_size = Vector2(210, Tokens.TOUCH_MIN + 4)
	_style_button(_roll_button, Color("efe8da"), Tokens.INK, Color("c4b18c"), 24, 12)
	_roll_button.pressed.connect(_on_roll_pressed)
	btn_row.add_child(_roll_button)

	# Quick reaction bar synced over Nakama OP_EMOTE.
	var emote_row := HBoxContainer.new()
	emote_row.alignment = BoxContainer.ALIGNMENT_CENTER
	emote_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	emote_row.add_theme_constant_override("separation", 6)
	bottom_col.add_child(emote_row)
	for r: Dictionary in REACTIONS:
		var ebtn := Button.new()
		var raw_label := str(r["label"])
		ebtn.text = raw_label.split(" ", false)[-1] if OS.has_feature("web") else raw_label
		ebtn.custom_minimum_size = Vector2(0, 34)
		_style_button(ebtn, Color(0.10, 0.12, 0.18, 0.92), Tokens.TEXT_PRIMARY, Color(1, 1, 1, 0.18), 14, 6)
		var eid := str(r["id"])
		ebtn.pressed.connect(func() -> void: _send_reaction(eid))
		emote_row.add_child(ebtn)


func _build_squircles() -> void:
	_squircles_layer = CanvasLayer.new()
	_squircles_layer.layer = 3
	add_child(_squircles_layer)
	for seat in range(6):
		var sq := PlayerSquircle.new()
		sq.setup(seat, SEAT_SHAPES[seat], Tokens.SEAT_COLORS[seat])
		sq.set_size_tier(_squircle_size_tier)
		sq.visible = false
		_squircles_layer.add_child(sq)
		_squircles.append(sq)
	_update_squircle_size_label()
	get_viewport().size_changed.connect(_layout_squircles)


func _cycle_squircle_size() -> void:
	_squircle_size_tier = (_squircle_size_tier + 1) % 3
	for sq: PlayerSquircle in _squircles:
		sq.set_size_tier(_squircle_size_tier)
	_update_squircle_size_label()
	_layout_squircles()
	_save_prefs()


func _update_squircle_size_label() -> void:
	var labels: Array[String] = ["Size: S", "Size: M", "Size: L"]
	if _size_button != null:
		_size_button.text = labels[_squircle_size_tier]


func _layout_squircles() -> void:
	if _squircles.is_empty():
		return
	var vp := get_viewport().get_visible_rect().size
	var pad_x := 14.0
	var top_y := 88.0 if vp.x >= 960.0 else 132.0
	# Use integer size tier clamping instead of fractional Control.scale so UI never shimmers.
	var effective_tier := _squircle_size_tier
	if vp.x < 900.0 or vp.y < 620.0:
		effective_tier = mini(effective_tier, 0)
	elif vp.x < 1200.0 or vp.y < 760.0:
		effective_tier = mini(effective_tier, 1)
	for s_sq: PlayerSquircle in _squircles:
		s_sq.set_size_tier(effective_tier)
	var card_h := _squircles[0].total_height_estimate()
	var card_w := _squircles[0].total_width_estimate()
	var bot_y := maxf(top_y + 100.0, vp.y - card_h - 116.0)
	var mid_y := (top_y + bot_y) * 0.5
	var right_x := maxf(pad_x, vp.x - card_w - pad_x)

	# 4-player corners (matches classic cross board yards).
	var classic_slots: Array[Vector2] = [
		Vector2(pad_x, bot_y),  # 0 Red bottom-left
		Vector2(pad_x, top_y),  # 1 Green top-left
		Vector2(right_x, top_y), # 2 Yellow top-right
		Vector2(right_x, bot_y), # 3 Blue bottom-right
	]
	# 6-player edges (keeps entire hexagonal board clear).
	var hex_slots: Array[Vector2] = [
		Vector2(pad_x, bot_y),   # 0 Red bottom-left
		Vector2(pad_x, mid_y),   # 1 Green mid-left
		Vector2(pad_x, top_y),   # 2 Yellow top-left
		Vector2(right_x, top_y), # 3 Blue top-right
		Vector2(right_x, mid_y), # 4 Purple mid-right
		Vector2(right_x, bot_y), # 5 Teal bottom-right
	]

	for seat in range(_squircles.size()):
		var sq := _squircles[seat]
		sq.visible = (not _in_menu) and _active_players.has(seat)
		if not sq.visible:
			continue
		sq.position = hex_slots[seat] if _is_hex_board else classic_slots[clampi(seat, 0, 3)]
		sq.scale = Vector2.ONE
		sq.set_player_name(_seat_title(seat))
		sq.set_active(seat == _active_seat)


func _send_reaction(emote_id: String) -> void:
	if _is_online:
		_online_session.send_emote(emote_id)
	else:
		_on_emoted(emote_id, 0)


func _on_emoted(emote_id: String, seat: int) -> void:
	if seat < 0 or seat >= _squircles.size():
		return
	var text := emote_id
	for r: Dictionary in REACTIONS:
		if str(r["id"]) == emote_id:
			var raw_label := str(r["label"])
			text = raw_label.split(" ", false)[-1] if OS.has_feature("web") else raw_label
			break
	_squircles[seat].show_reaction(text)


func _build_home_overlay() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 5
	add_child(layer)

	var root := MarginContainer.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for side: String in ["margin_left", "margin_right", "margin_top", "margin_bottom"]:
		root.add_theme_constant_override(side, Tokens.SPACE * 4)
	layer.add_child(root)
	_home_overlay = root

	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(row)

	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(336, 0)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	row.add_child(scroll)

	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(320, 0)
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.add_theme_stylebox_override("panel", _make_panel_style(Color(0.07, 0.08, 0.12, 0.90), Color(0.76, 0.62, 0.34, 0.42), 16, 18, 16))
	scroll.add_child(card)

	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)
	card.add_child(col)

	var title := Label.new()
	title.text = "Snake & Ladder" if _game_type == "snakes" else "Ludo 3D"
	title.add_theme_color_override("font_color", Tokens.TEXT_PRIMARY)
	title.add_theme_font_size_override("font_size", 32)
	col.add_child(title)
	_home_title_label = title

	var game_row := HBoxContainer.new()
	game_row.add_theme_constant_override("separation", 6)
	col.add_child(game_row)
	_home_game_ludo_btn = Button.new()
	_home_game_ludo_btn.text = "Ludo"
	_home_game_ludo_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_home_game_ludo_btn.custom_minimum_size = Vector2(0, 42)
	_home_game_ludo_btn.pressed.connect(func() -> void: _set_game_type("ludo"))
	game_row.add_child(_home_game_ludo_btn)
	_home_game_snakes_btn = Button.new()
	_home_game_snakes_btn.text = "Snake & Ladder"
	_home_game_snakes_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_home_game_snakes_btn.custom_minimum_size = Vector2(0, 42)
	_home_game_snakes_btn.pressed.connect(func() -> void: _set_game_type("snakes"))
	game_row.add_child(_home_game_snakes_btn)

	var subtitle := Label.new()
	subtitle.text = "Choose your match and table style"
	subtitle.add_theme_color_override("font_color", Tokens.TEXT_SECONDARY)
	subtitle.add_theme_font_size_override("font_size", 14)
	col.add_child(subtitle)

	_home_progress_card = ProgressionCard.create(_reduce_motion)
	_home_progress_card.reset_requested.connect(_on_reset_progress_pressed)
	col.add_child(_home_progress_card)

	var options_row := HBoxContainer.new()
	options_row.add_theme_constant_override("separation", Tokens.SPACE)
	col.add_child(options_row)
	_home_rules_btn = MenuWidgets.make_icon_button(null, "? Rules", 100)
	_home_rules_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_home_rules_btn.pressed.connect(_on_rules_pressed)
	options_row.add_child(_home_rules_btn)
	_home_motion_btn = MenuWidgets.make_icon_button(null, "Motion", 100)
	_home_motion_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	MenuWidgets.attach_hover_pulse(_home_rules_btn, _reduce_motion)
	MenuWidgets.attach_hover_pulse(_home_motion_btn, _reduce_motion)
	_home_motion_btn.pressed.connect(func() -> void:
		_reduce_motion = not _reduce_motion
		_home_progress_card.set_reduce_motion(_reduce_motion)
		_save_prefs()
		_refresh_home_buttons()
	)
	options_row.add_child(_home_motion_btn)

	_home_name_input = LineEdit.new()
	_home_name_input.text = _player_name
	_home_name_input.placeholder_text = "Your display name"
	_home_name_input.max_length = 18
	_home_name_input.custom_minimum_size = Vector2(0, 38)
	_home_name_input.text_changed.connect(func(new_text: String) -> void:
		_player_name = new_text.strip_edges().left(18)
		if _player_name.is_empty():
			_player_name = "You"
		_save_prefs()
	)
	col.add_child(_home_name_input)

	# Opponent mode
	_home_mode_btn = Button.new()
	_home_mode_btn.custom_minimum_size = Vector2(0, Tokens.TOUCH_MIN)
	_home_mode_btn.pressed.connect(func() -> void:
		_vs_bots = not _vs_bots
		_save_prefs()
		_refresh_home_buttons()
	)
	col.add_child(_home_mode_btn)

	# Player count (2..6)
	var count_label := Label.new()
	count_label.text = "Players (2–6 · 5–6 uses Hex board)"
	count_label.add_theme_color_override("font_color", Tokens.SUBTLE)
	count_label.add_theme_font_size_override("font_size", 13)
	col.add_child(count_label)
	_home_count_label = count_label
	var count_row := HBoxContainer.new()
	count_row.add_theme_constant_override("separation", 6)
	col.add_child(count_row)
	for n: int in [2, 3, 4, 5, 6]:
		var btn := Button.new()
		btn.text = "%d" % n
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.custom_minimum_size = Vector2(0, 40)
		var count_val := n
		btn.pressed.connect(func() -> void:
			_player_count = count_val
			_set_hex_mode(_player_count > 4)
			_save_prefs()
			_refresh_home_buttons()
		)
		count_row.add_child(btn)
		_home_count_btns.append(btn)

	# Board themes
	var board_label := Label.new()
	board_label.text = "Board design"
	board_label.add_theme_color_override("font_color", Tokens.SUBTLE)
	board_label.add_theme_font_size_override("font_size", 13)
	col.add_child(board_label)
	var board_row := VBoxContainer.new()
	board_row.add_theme_constant_override("separation", 6)
	col.add_child(board_row)
	for i in range(GameThemes.BOARD_THEMES.size()):
		var btn := Button.new()
		btn.text = str(GameThemes.BOARD_THEMES[i]["label"])
		btn.custom_minimum_size = Vector2(0, 40)
		var idx := i
		btn.pressed.connect(func() -> void:
			var bid := str(GameThemes.BOARD_THEMES[idx]["id"])
			if not Progression.is_unlocked(_profile, "board", bid):
				if Progression.try_unlock(_profile, "board", bid):
					Progression.save_profile(_profile)
					_audio.play_fanfare()
					_confetti.burst(_reduce_motion)
					_home_progress_card.pulse_coins()
					_home_error_label.text = "Unlocked %s!" % str(GameThemes.BOARD_THEMES[idx]["label"])
				else:
					var need := Progression.cost_for("board", bid) - int(_profile.get("coins", 0))
					_home_error_label.text = "Need %d more coins to unlock." % need
					return
			_apply_board_theme(idx)
			_refresh_home_buttons()
		)
		board_row.add_child(btn)
		_home_board_btns.append(btn)

	# Pawn styles
	var pawn_label := Label.new()
	pawn_label.text = "Pawn style"
	pawn_label.add_theme_color_override("font_color", Tokens.SUBTLE)
	pawn_label.add_theme_font_size_override("font_size", 13)
	col.add_child(pawn_label)
	var pawn_row := HBoxContainer.new()
	pawn_row.add_theme_constant_override("separation", 6)
	col.add_child(pawn_row)
	for i in range(GameThemes.PAWN_STYLES.size()):
		var btn := Button.new()
		btn.text = str(GameThemes.PAWN_STYLES[i]["label"]).split(" ")[0]
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.custom_minimum_size = Vector2(0, 40)
		var idx := i
		btn.pressed.connect(func() -> void:
			var pid := str(GameThemes.PAWN_STYLES[idx]["id"])
			if not Progression.is_unlocked(_profile, "pawn", pid):
				if Progression.try_unlock(_profile, "pawn", pid):
					Progression.save_profile(_profile)
					_audio.play_fanfare()
					_confetti.burst(_reduce_motion)
					_home_progress_card.pulse_coins()
					_home_error_label.text = "Unlocked %s!" % str(GameThemes.PAWN_STYLES[idx]["label"])
				else:
					var need := Progression.cost_for("pawn", pid) - int(_profile.get("coins", 0))
					_home_error_label.text = "Need %d more coins to unlock." % need
					return
			_apply_pawn_style(idx)
			_refresh_home_buttons()
		)
		pawn_row.add_child(btn)
		_home_pawn_btns.append(btn)

	# Rules & convenience toggles
	var toggles := HBoxContainer.new()
	toggles.add_theme_constant_override("separation", 8)
	col.add_child(toggles)
	_home_toggles_row = toggles

	_home_blocks_btn = Button.new()
	_home_blocks_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_home_blocks_btn.custom_minimum_size = Vector2(0, 40)
	_home_blocks_btn.pressed.connect(func() -> void:
		_blocks = not _blocks
		_save_prefs()
		_refresh_home_buttons()
	)
	toggles.add_child(_home_blocks_btn)

	_home_auto_btn = Button.new()
	_home_auto_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_home_auto_btn.custom_minimum_size = Vector2(0, 40)
	_home_auto_btn.pressed.connect(func() -> void:
		_auto_move = not _auto_move
		_save_prefs()
		_refresh_home_buttons()
	)
	toggles.add_child(_home_auto_btn)

	_home_quality_btn = Button.new()
	_home_quality_btn.custom_minimum_size = Vector2(0, 38)
	_home_quality_btn.pressed.connect(func() -> void:
		_bench_active = false
		var cur := _graphics_tier if _graphics_tier >= 0 else GraphicsTuner.classify_tier(GraphicsTuner.detect_hardware())
		_graphics_tier = (cur + 1) % GraphicsTuner.TIER_NAMES.size()
		GraphicsTuner.apply_to_scene(_graphics_tier, get_viewport(), _env, _spot_light, _camera, _dust_particles)
		_save_prefs()
		_refresh_home_buttons()
	)
	col.add_child(_home_quality_btn)

	var play_btn := Button.new()
	play_btn.text = "Start game"
	play_btn.custom_minimum_size = Vector2(0, Tokens.TOUCH_MIN + 6)
	_style_button(play_btn, Tokens.GOLD, Tokens.INK, Color("d49a16"), 20, 12)
	play_btn.pressed.connect(_start_match)
	col.add_child(play_btn)

	# Online multiplayer divider + Create / Join controls
	var sep := HSeparator.new()
	col.add_child(sep)

	var online_label := Label.new()
	online_label.text = "Online with friends"
	online_label.add_theme_color_override("font_color", Tokens.SUBTLE)
	online_label.add_theme_font_size_override("font_size", 13)
	col.add_child(online_label)

	_online_url_input = LineEdit.new()
	_online_url_input.text = _server_url
	_online_url_input.placeholder_text = "Server URL (https://...)"
	_online_url_input.custom_minimum_size = Vector2(0, 34)
	_online_url_input.text_changed.connect(func(new_text: String) -> void: _server_url = new_text.strip_edges().trim_suffix("/"))
	var _commit_url := func() -> void:
		if OnlineSession.normalise_url(_server_url).is_empty():
			_server_url = DEFAULT_SERVER_URL
			_online_url_input.text = _server_url
		_prefs["server_url"] = _server_url
		GameThemes.save_prefs(_prefs)
	_online_url_input.text_submitted.connect(func(_text: String) -> void: _commit_url.call())
	_online_url_input.focus_exited.connect(_commit_url)
	col.add_child(_online_url_input)

	var create_btn := Button.new()
	create_btn.text = "Create online room"
	create_btn.custom_minimum_size = Vector2(0, 42)
	_style_button(create_btn, Color(0.14, 0.38, 0.30, 0.95), Tokens.BOARD, Color("3fa882"), 14, 8)
	create_btn.pressed.connect(func() -> void:
		if OnlineSession.normalise_url(_server_url).is_empty():
			_home_error_label.text = "Enter a server URL starting with https:// or http://."
			return
		_home_error_label.text = "Creating room..."
		_online_session.connect_and_create(_server_url, _blocks, _player_name, _game_type)
	)
	col.add_child(create_btn)

	var join_row := HBoxContainer.new()
	join_row.add_theme_constant_override("separation", 8)
	col.add_child(join_row)

	_online_code_input = LineEdit.new()
	_online_code_input.placeholder_text = "Room code (e.g. K7QM2X)"
	_online_code_input.max_length = 6
	_online_code_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_online_code_input.custom_minimum_size = Vector2(0, 40)
	join_row.add_child(_online_code_input)

	var join_btn := Button.new()
	join_btn.text = "Join"
	join_btn.custom_minimum_size = Vector2(76, 40)
	_style_button(join_btn, Color(0.14, 0.17, 0.24, 0.95), Tokens.BOARD, Tokens.GOLD, 12, 8)
	join_btn.pressed.connect(func() -> void:
		var code := _online_code_input.text.strip_edges().to_upper()
		if not OnlineSession.is_valid_room_code(code):
			_home_error_label.text = "Enter the 6-character room code."
			return
		_home_error_label.text = "Joining room %s..." % code
		_online_session.connect_and_join(_server_url, code, _player_name)
	)
	join_row.add_child(join_btn)

	_home_error_label = Label.new()
	_home_error_label.text = ""
	_home_error_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_home_error_label.add_theme_color_override("font_color", Tokens.GOLD)
	_home_error_label.add_theme_font_size_override("font_size", 13)
	col.add_child(_home_error_label)


func _refresh_home_buttons() -> void:
	var active_bg := Tokens.BUTTON_ACTIVE_BG
	var active_fg := Tokens.INK
	var idle_bg := Tokens.BUTTON_BG
	var idle_fg := Tokens.BOARD
	var idle_b := Tokens.BUTTON_BORDER
	var act_b := Tokens.GOLD

	_home_mode_btn.text = "Play vs computer bots" if _vs_bots else "Pass & play (same device)"
	_style_button(_home_mode_btn, idle_bg, idle_fg, act_b, 14, 8)
	_mode_button.text = "vs Bots" if _vs_bots else "Pass & play"

	var is_snakes := _game_type == "snakes"
	if _home_title_label != null:
		_home_title_label.text = "Snake & Ladder" if is_snakes else "Ludo 3D"
	if _home_game_ludo_btn != null:
		_style_button(_home_game_ludo_btn, active_bg if not is_snakes else idle_bg, active_fg if not is_snakes else idle_fg, act_b if not is_snakes else idle_b, 10, 6)
	if _home_game_snakes_btn != null:
		_style_button(_home_game_snakes_btn, active_bg if is_snakes else idle_bg, active_fg if is_snakes else idle_fg, act_b if is_snakes else idle_b, 10, 6)
	if _home_count_label != null:
		_home_count_label.text = "Players (2–6 · 10×10 board)" if is_snakes else "Players (2–6 · 5–6 uses Hex board)"
	if _home_toggles_row != null:
		_home_toggles_row.visible = not is_snakes

	for i in range(_home_count_btns.size()):
		var is_sel := (i + 2) == _player_count
		_style_button(_home_count_btns[i], active_bg if is_sel else idle_bg, active_fg if is_sel else idle_fg, act_b if is_sel else idle_b, 10, 6)
	for i in range(_home_board_btns.size()):
		var is_sel := i == _board_theme_idx
		var bid := str(GameThemes.BOARD_THEMES[i]["id"])
		var b_label := str(GameThemes.BOARD_THEMES[i]["label"])
		if not Progression.is_unlocked(_profile, "board", bid):
			b_label += " (%d)" % Progression.cost_for("board", bid)
		_home_board_btns[i].text = b_label
		_style_button(_home_board_btns[i], active_bg if is_sel else idle_bg, active_fg if is_sel else idle_fg, act_b if is_sel else idle_b, 12, 6)
	for i in range(_home_pawn_btns.size()):
		var is_sel := i == _pawn_style_idx
		var pid := str(GameThemes.PAWN_STYLES[i]["id"])
		var p_label := str(GameThemes.PAWN_STYLES[i]["label"]).split(" ")[0]
		if not Progression.is_unlocked(_profile, "pawn", pid):
			p_label += " (%d)" % Progression.cost_for("pawn", pid)
		_home_pawn_btns[i].text = p_label
		_style_button(_home_pawn_btns[i], active_bg if is_sel else idle_bg, active_fg if is_sel else idle_fg, act_b if is_sel else idle_b, 8, 6)
	if _home_progress_card != null:
		_home_progress_card.set_profile(_profile)
	if _home_motion_btn != null:
		_home_motion_btn.text = "Reduce motion: On" if _reduce_motion else "Motion: Full"

	_home_blocks_btn.text = "Blocks: On" if _blocks else "Blocks: Off"
	_style_button(_home_blocks_btn, active_bg if _blocks else idle_bg, active_fg if _blocks else idle_fg, act_b if _blocks else idle_b, 8, 6)
	_home_auto_btn.text = "Auto-move: On" if _auto_move else "Auto-move: Off"
	_style_button(_home_auto_btn, active_bg if _auto_move else idle_bg, active_fg if _auto_move else idle_fg, act_b if _auto_move else idle_b, 8, 6)
	if _home_quality_btn != null:
		var tier_val := _graphics_tier if _graphics_tier >= 0 else GraphicsTuner.classify_tier(GraphicsTuner.detect_hardware())
		_home_quality_btn.text = "Quality: %s (tap to cycle)" % GraphicsTuner.TIER_NAMES[tier_val]
		_style_button(_home_quality_btn, idle_bg, idle_fg, act_b if tier_val == GraphicsTuner.TIER_ULTRA else idle_b, 10, 6)


func _on_rules_pressed() -> void:
	if _rules_legend != null:
		_rules_legend.show_legend(_game_type)


func _on_reset_progress_pressed() -> void:
	if not _reset_armed:
		_reset_armed = true
		_home_error_label.text = "Tap Reset again to clear coins, XP and unlocks."
		return
	_reset_armed = false
	_profile = Progression.reset_profile()
	if _board_theme_idx > 0:
		_board_theme_idx = 0
	if _pawn_style_idx > 0:
		_pawn_style_idx = 0
	_apply_board_theme(_board_theme_idx, false)
	_apply_pawn_style(_pawn_style_idx, false)
	_save_prefs()
	_refresh_home_buttons()
	_home_error_label.text = "Progress reset."


func _build_lobby_overlay() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 6
	add_child(layer)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.visible = false
	layer.add_child(center)
	_lobby_overlay = center

	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(380, 0)
	card.add_theme_stylebox_override("panel", _make_panel_style(Color(0.07, 0.08, 0.12, 0.94), Tokens.GOLD, 18, 24, 22))
	center.add_child(card)

	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 12)
	card.add_child(col)

	var title := Label.new()
	title.text = "Room lobby"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_color_override("font_color", Tokens.TEXT_PRIMARY)
	title.add_theme_font_size_override("font_size", 24)
	col.add_child(title)

	_lobby_code_label = Label.new()
	_lobby_code_label.text = "------"
	_lobby_code_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lobby_code_label.add_theme_color_override("font_color", Tokens.GOLD)
	_lobby_code_label.add_theme_font_size_override("font_size", 36)
	col.add_child(_lobby_code_label)

	var lobby_game_row := HBoxContainer.new()
	lobby_game_row.add_theme_constant_override("separation", 8)
	col.add_child(lobby_game_row)

	_lobby_game_label = Label.new()
	_lobby_game_label.text = "Game: Ludo"
	_lobby_game_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_lobby_game_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_lobby_game_label.add_theme_color_override("font_color", Tokens.BUTTON_ACTIVE_BG)
	_lobby_game_label.add_theme_font_size_override("font_size", 15)
	lobby_game_row.add_child(_lobby_game_label)

	_lobby_switch_btn = Button.new()
	_lobby_switch_btn.text = "⇄ Switch game"
	_lobby_switch_btn.custom_minimum_size = Vector2(128, 38)
	_style_button(_lobby_switch_btn, Color(0.14, 0.17, 0.24, 0.95), Tokens.GOLD, Tokens.GOLD, 10, 6)
	_lobby_switch_btn.pressed.connect(func() -> void:
		var next_g := "ludo" if _online_session.get_game_type() == "snakes" else "snakes"
		_online_session.switch_game(next_g)
	)
	lobby_game_row.add_child(_lobby_switch_btn)

	var copy_row := HBoxContainer.new()
	copy_row.add_theme_constant_override("separation", 8)
	col.add_child(copy_row)

	var copy_code := Button.new()
	copy_code.text = "Copy code"
	copy_code.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	copy_code.custom_minimum_size = Vector2(0, 40)
	_style_button(copy_code, Color(0.14, 0.17, 0.24, 0.95), Tokens.BOARD, Color(1, 1, 1, 0.16), 10, 6)
	copy_code.pressed.connect(func() -> void:
		DisplayServer.clipboard_set(_online_session.get_room_code())
		_lobby_status_label.text = "Room code copied"
	)
	copy_row.add_child(copy_code)

	var copy_link := Button.new()
	copy_link.text = "Copy invite link"
	copy_link.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	copy_link.custom_minimum_size = Vector2(0, 40)
	_style_button(copy_link, Color(0.14, 0.17, 0.24, 0.95), Tokens.BOARD, Color(1, 1, 1, 0.16), 10, 6)
	copy_link.pressed.connect(func() -> void:
		DisplayServer.clipboard_set(_online_session.get_invite_url())
		_lobby_status_label.text = "Invite link copied"
	)
	copy_row.add_child(copy_link)

	_lobby_players_list = VBoxContainer.new()
	_lobby_players_list.add_theme_constant_override("separation", 6)
	col.add_child(_lobby_players_list)

	_lobby_status_label = Label.new()
	_lobby_status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lobby_status_label.add_theme_color_override("font_color", Tokens.TEXT_SECONDARY)
	_lobby_status_label.add_theme_font_size_override("font_size", 13)
	_lobby_status_label.text = "Share the code with friends to join"
	col.add_child(_lobby_status_label)

	var actions := HBoxContainer.new()
	actions.add_theme_constant_override("separation", 8)
	col.add_child(actions)

	_lobby_start_btn = Button.new()
	_lobby_start_btn.text = "Start game"
	_lobby_start_btn.disabled = true
	_lobby_start_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_lobby_start_btn.custom_minimum_size = Vector2(0, Tokens.TOUCH_MIN)
	_style_button(_lobby_start_btn, Tokens.GOLD, Tokens.INK, Color("d49a16"), 14, 8)
	_lobby_start_btn.pressed.connect(func() -> void: _online_session.start())
	actions.add_child(_lobby_start_btn)

	var leave_btn := Button.new()
	leave_btn.text = "Leave"
	leave_btn.custom_minimum_size = Vector2(96, Tokens.TOUCH_MIN)
	_style_button(leave_btn, Color(0.14, 0.17, 0.24, 0.95), Tokens.BOARD, Color(1, 1, 1, 0.16), 12, 8)
	leave_btn.pressed.connect(func() -> void:
		_online_session.leave()
		_is_online = false
		_set_menu_mode(true)
	)
	actions.add_child(leave_btn)


func _build_online_session() -> void:
	_online_session = OnlineSession.new()
	add_child(_online_session)
	_online_session.room_ready.connect(func(code: String, _mid: String, _url: String) -> void:
		_is_online = true
		_lobby_code_label.text = code
		if _home_resume_btn != null:
			_home_resume_btn.visible = true
		_home_overlay.visible = false
		_lobby_overlay.visible = true
		_home_error_label.text = ""
	)
	_online_session.lobby_updated.connect(_on_lobby_updated)
	_online_session.state_changed.connect(func(state: Dictionary) -> void:
		_enqueue_online_event("state", {"state": state, "seq": int(_online_session.get_event_seq())}))
	_online_session.rolled.connect(func(seat: int, value: int, legal: Array[int]) -> void:
		_enqueue_online_event("rolled", {"seat": seat, "value": value, "legal": legal, "seq": int(_online_session.get_event_seq())}))
	_online_session.moved.connect(func(seat: int, token_id: int, path: Array[int], captured: Array[Dictionary]) -> void:
		_enqueue_online_event("moved", {"seat": seat, "token": token_id, "path": path, "captured": captured, "seq": int(_online_session.get_event_seq())}))
	_online_session.ended.connect(func(order: Array[int]) -> void:
		_enqueue_online_event("ended", {"order": order, "seq": int(_online_session.get_event_seq())}))
	_online_session.reconnecting.connect(func() -> void:
		_set_status("Connection lost. Reconnecting..."))
	_online_session.reconnected.connect(func() -> void:
		_set_status("Reconnected"))
	_online_session.emoted.connect(_on_emoted)
	_online_session.voice_received.connect(func(seat: int, pcm_b64: String) -> void:
		_voice.play_remote(seat, pcm_b64)
	)
	_online_session.rtc_signal_received.connect(func(from_seat: int, kind: String, data: String) -> void:
		_video.handle_signal(from_seat, kind, data)
	)
	_online_session.video_received.connect(func(seat: int, jpg_b64: String) -> void:
		_video.handle_remote_frame(seat, jpg_b64)
	)
	_online_session.failed.connect(_on_online_failed)
	_online_session.game_changed.connect(_on_online_game_changed)


func _friendly_error(code: String) -> String:
	match code:
		"room_not_found": return "No room with that code. Check it with your friend."
		"room_full": return "This room already has 6 players."
		"update_required": return "Update the game to join this room."
		"rate_limited": return "Too many attempts. Wait a minute and try again."
		"not_your_turn": return "Wait for your turn."
		"connection_failed": return "Could not reach the server. Check the URL."
		"connection_lost": return "Connection lost. Reconnecting..."
		_: return code


func _on_online_failed(code: String) -> void:
	if _home_resume_btn != null:
		_home_resume_btn.visible = _online_session.has_saved_session()
	var msg := _friendly_error(code)
	if _home_overlay.visible:
		_home_error_label.text = msg
	elif _lobby_overlay.visible:
		_lobby_status_label.text = msg
	else:
		_set_status(msg)


func _on_online_game_changed(next_game: String) -> void:
	_bot_gen += 1
	_animating = false
	_event_queue.clear()
	_set_game_type(next_game, false)
	if _lobby_game_label != null:
		_lobby_game_label.text = "Game: Snake & Ladder" if next_game == "snakes" else "Game: Ludo"
	if not _in_menu and _online_session.get_phase() != "lobby":
		_result_overlay.visible = false
		_die_badge.visible = false
		_set_status("Switched to %s" % ("Snake & Ladder" if next_game == "snakes" else "Ludo"))
		_on_state_changed(_current_state())


func _on_switch_game_pressed() -> void:
	var target_name := "Ludo" if _game_type == "snakes" else "Snake & Ladder"
	if _is_online and not _online_session.is_host():
		_set_status("Only the room host can switch games.")
		return
	if _current_phase() == "ended" or _current_phase() == "lobby":
		_perform_game_switch()
		return
	_switch_confirm.dialog_text = "Start a fresh %s match now?" % target_name
	_switch_confirm.popup_centered()


func _perform_game_switch() -> void:
	var next_game := "ludo" if _game_type == "snakes" else "snakes"
	if _is_online:
		_online_session.switch_game(next_game)
	else:
		_set_game_type(next_game, true)
		_start_match()


func _on_lobby_updated(seats: Array, host_id: String, my_user_id: String, phase: String) -> void:
	if not _is_online:
		return
	if _lobby_game_label != null:
		_lobby_game_label.text = "Game: Snake & Ladder" if _online_session.get_game_type() == "snakes" else "Game: Ludo"
	if _lobby_switch_btn != null:
		_lobby_switch_btn.disabled = (my_user_id != host_id)
	if phase != "lobby":
		_lobby_overlay.visible = false
		if _in_menu:
			_in_menu = false
			_home_overlay.visible = false
			_hud_root.visible = true
			_result_overlay.visible = false
			_update_camera(true)
			_stats_captures = {}
			_stats_sixes = {}
			var active: Array[int] = []
			_squircle_names = {}
			for s_var: Variant in seats:
				if s_var is Dictionary:
					var s_num := int(s_var.get("seat", 0))
					active.append(s_num)
					_squircle_names[s_num] = str(s_var.get("username", SEAT_NAMES[clampi(s_num, 0, 5)]))
					_stats_captures[s_num] = 0
					_stats_sixes[s_num] = 0
			_active_players = active
			_set_hex_mode(_game_type == "ludo" and active.size() > 4)
			_apply_board_visibility()
			_layout_squircles()
		return

	_lobby_overlay.visible = true
	for child: Node in _lobby_players_list.get_children():
		child.queue_free()
	for s_var: Variant in seats:
		if not (s_var is Dictionary):
			continue
		var seat_idx := int(s_var.get("seat", 0))
		var uname := str(s_var.get("username", "Player"))
		var uid := str(s_var.get("userId", ""))
		var tags := ""
		if uid == my_user_id:
			tags += " (You)"
		if uid == host_id:
			tags += " · host"
		var row_p := PanelContainer.new()
		row_p.add_theme_stylebox_override("panel", _make_panel_style(Color(0.12, 0.14, 0.20, 0.92), Tokens.SEAT_COLORS[clampi(seat_idx, 0, 5)], 10, 12, 8))
		var lbl := Label.new()
		lbl.text = "%s %s%s" % [SEAT_SHAPES[clampi(seat_idx, 0, 5)], uname, tags]
		lbl.add_theme_color_override("font_color", Tokens.BOARD)
		row_p.add_child(lbl)
		_lobby_players_list.add_child(row_p)

	var am_host := (my_user_id == host_id)
	_lobby_start_btn.disabled = not (am_host and seats.size() >= 2)
	if seats.size() < 2:
		_lobby_status_label.text = "Waiting for at least 1 friend to join..."
	elif am_host:
		_lobby_status_label.text = "Ready to start!"
	else:
		_lobby_status_label.text = "Waiting for host to start..."


func _build_result_overlay() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 6
	add_child(layer)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.visible = false
	layer.add_child(center)
	_result_overlay = center

	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(360, 0)
	card.add_theme_stylebox_override("panel", _make_panel_style(Color(0.07, 0.08, 0.12, 0.94), Tokens.GOLD, 18, 26, 22))
	center.add_child(card)

	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 12)
	card.add_child(col)

	var title := Label.new()
	title.text = "Match results"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_color_override("font_color", Tokens.TEXT_PRIMARY)
	title.add_theme_font_size_override("font_size", 28)
	col.add_child(title)

	_result_list = VBoxContainer.new()
	_result_list.add_theme_constant_override("separation", 8)
	col.add_child(_result_list)

	_result_reward_label = Label.new()
	_result_reward_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_result_reward_label.add_theme_color_override("font_color", Tokens.GOLD)
	_result_reward_label.add_theme_font_size_override("font_size", Tokens.FONT_MEDIUM)
	col.add_child(_result_reward_label)

	_result_level_label = Label.new()
	_result_level_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_result_level_label.add_theme_color_override("font_color", Tokens.SUBTLE)
	_result_level_label.add_theme_font_size_override("font_size", Tokens.FONT_SMALL)
	col.add_child(_result_level_label)

	_result_xp_bar = ProgressBar.new()
	_result_xp_bar.max_value = Progression.XP_PER_LEVEL
	_result_xp_bar.show_percentage = false
	_result_xp_bar.custom_minimum_size = Vector2(0, Tokens.XP_BAR_HEIGHT)
	col.add_child(_result_xp_bar)

	var btn_row := HBoxContainer.new()
	btn_row.add_theme_constant_override("separation", 10)
	col.add_child(btn_row)

	var rematch := Button.new()
	rematch.text = "Rematch"
	rematch.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rematch.custom_minimum_size = Vector2(0, Tokens.TOUCH_MIN)
	_style_button(rematch, Tokens.GOLD, Tokens.INK, Color("d49a16"), 16, 10)
	rematch.pressed.connect(func() -> void:
		if _is_online:
			_online_session.request_rematch()
		else:
			_start_match()
	)
	btn_row.add_child(rematch)

	var back := Button.new()
	back.text = "Home"
	back.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	back.custom_minimum_size = Vector2(0, Tokens.TOUCH_MIN)
	_style_button(back, Color(0.14, 0.17, 0.24, 0.95), Tokens.BOARD, Color(1, 1, 1, 0.16), 16, 10)
	back.pressed.connect(func() -> void: _set_menu_mode(true))
	btn_row.add_child(back)


func _set_menu_mode(menu: bool) -> void:
	_bot_gen += 1
	_animating = false
	_event_queue.clear()
	if menu and _is_online and _online_session != null:
		_online_session.leave()
		_is_online = false
	_in_menu = menu
	_home_overlay.visible = menu
	_lobby_overlay.visible = false
	_hud_root.visible = not menu
	_result_overlay.visible = false
	_turn_yard_ring.visible = not menu
	_die_badge.visible = false
	_home_error_label.text = ""
	_set_legal_highlights(-1, [])
	_layout_squircles()
	_update_camera(true)


func _start_match() -> void:
	_bot_gen += 1
	_animating = false
	_active_players = _players_for_count(_player_count)
	_is_hex_board = (_game_type == "ludo") and (_active_players.size() > 4)
	_apply_board_visibility()
	_stats_captures = {}
	_stats_sixes = {}
	for seat: int in _active_players:
		_stats_captures[seat] = 0
		_stats_sixes[seat] = 0

	_session = LocalSession.new(_active_players, _blocks, _game_type)
	_session.state_changed.connect(_on_state_changed)
	_session.rolled.connect(_on_rolled)
	_session.moved.connect(_on_moved)
	_session.ended.connect(_on_ended)
	_session.failed.connect(_on_failed)

	_in_menu = false
	_home_overlay.visible = false
	_hud_root.visible = true
	_result_overlay.visible = false
	_die_badge.visible = false
	_set_status("")
	_layout_squircles()
	_update_camera(true)
	_session.start()


func _current_phase() -> String:
	if _is_online:
		return _online_session.get_phase()
	return _session.get_phase() if _session != null else "lobby"


func _current_state() -> Dictionary:
	if _is_online:
		return _online_session.get_state()
	return _session.get_state() if _session != null else {}


func _is_bot(seat: int) -> bool:
	return not _is_online and _vs_bots and seat != 0


func _is_my_turn(seat: int) -> bool:
	if _is_online:
		return seat == _online_session.get_my_seat()
	return not _is_bot(seat)


func _seat_title(seat: int) -> String:
	if _is_online:
		if seat == _online_session.get_my_seat():
			return _player_name
		return str(_squircle_names.get(seat, SEAT_NAMES[clampi(seat, 0, 5)]))
	if seat == 0 and _vs_bots:
		return _player_name
	if _is_bot(seat):
		return "%s (Bot)" % SEAT_NAMES[seat]
	return SEAT_NAMES[seat]


func _toggle_mode() -> void:
	_vs_bots = not _vs_bots
	_save_prefs()
	_refresh_home_buttons()
	_start_match()


## Serialise online events by server seq so a pawn hop never races the next die roll.
func _enqueue_online_event(kind: String, data: Dictionary) -> void:
	_event_queue.push(kind, data)


func _drain_online_events() -> void:
	_event_queue.set_animating(_animating)
	_event_queue.set_paused(_in_menu)
	var ev := _event_queue.pop()
	if ev.is_empty():
		return
	var kind := str(ev["kind"])
	var data: Dictionary = ev["data"]
	match kind:
		"state":
			_on_state_changed(data["state"])
		"rolled":
			_on_rolled(int(data["seat"]), int(data["value"]), data["legal"])
		"moved":
			_on_moved(int(data["seat"]), int(data["token"]), data["path"], data["captured"])
		"ended":
			_on_ended(data["order"])


func _schedule(delay: float, action: Callable) -> void:
	var gen := _bot_gen
	var tw := create_tween()
	tw.tween_interval(delay)
	tw.tween_callback(func() -> void:
		if gen != _bot_gen:
			return
		action.call()
	)


func _set_status(text: String) -> void:
	_status_label.text = text
	_status_panel.visible = not text.is_empty()


func _on_roll_pressed() -> void:
	if _in_menu or _animating or not _is_my_turn(_active_seat):
		return
	_roll_button.disabled = true
	if _is_online:
		_online_session.roll()
	elif _session != null:
		_session.roll()


func _on_token_clicked(seat: int, token_index: int) -> void:
	if _in_menu or _animating or not _is_my_turn(seat):
		return
	if seat != _active_seat or not _legal_now.has(token_index):
		return
	_set_legal_highlights(-1, [])
	if _is_online:
		_online_session.move(token_index)
	elif _session != null:
		_session.move(token_index)


func _set_legal_highlights(seat: int, legal: Array[int]) -> void:
	for key: String in _tokens.keys():
		var tok: TokenMesh = _tokens[key]
		tok.set_legal(tok.visible and tok.seat == seat and legal.has(tok.token_index))


func _sync_all_tokens(state: Dictionary) -> void:
	if state.is_empty():
		return
	var tokens_dict: Dictionary = state["tokens"]
	for p: Variant in state["players"]:
		var seat := int(p)
		var arr: Array = tokens_dict[str(seat)]
		for ti in range(arr.size()):
			var tok: TokenMesh = _tokens["%d:%d" % [seat, ti]]
			tok.position = _token_pos(seat, ti, int(arr[ti]))
			tok.scale = Vector3.ONE


func _update_turn_yard_ring(seat: int) -> void:
	if _turn_yard_ring == null or _in_menu:
		return
	var show_ring := (_game_type == "ludo") and (not _is_hex_board)
	_turn_yard_ring.visible = show_ring
	if not show_ring:
		return
	_turn_yard_ring.position = BoardLayout.grid_to_world(BoardLayout.YARD_CENTERS[seat], 0.146)
	var mat := _turn_yard_ring.material_override as StandardMaterial3D
	if mat != null:
		var c: Color = Tokens.SEAT_COLORS[seat]
		mat.albedo_color = Color(c.r, c.g, c.b, 0.36)
		mat.emission = c


func _on_state_changed(state: Dictionary) -> void:
	if _in_menu or state.is_empty() or _animating:
		return
	_turn_timer_left = Tokens.TURN_TIMEOUT_SEC
	if _turn_timer_bar != null:
		_turn_timer_bar.value = _turn_timer_left
	_active_seat = int(state["turn"])
	_sync_all_tokens(state)
	_set_legal_highlights(-1, [])
	_update_turn_yard_ring(_active_seat)
	_layout_squircles()
	if _current_phase() == "ended":
		_roll_button.disabled = true
		return

	var dot_style := _seat_dot.get_theme_stylebox("panel") as StyleBoxFlat
	if dot_style != null:
		dot_style.bg_color = Tokens.SEAT_COLORS[_active_seat]
	_turn_label.text = "%s %s's turn" % [SEAT_SHAPES[_active_seat], _seat_title(_active_seat)]

	var can_roll := _current_phase() == "await_roll" and _is_my_turn(_active_seat)
	_roll_button.disabled = not can_roll
	if _is_bot(_active_seat) and _current_phase() == "await_roll":
		_schedule(0.55, func() -> void:
			if not _in_menu and _current_phase() == "await_roll" and _is_bot(int(_current_state().get("turn", -1))):
				_session.roll()
		)


func _on_rolled(seat: int, value: int, legal: Array[int]) -> void:
	_active_seat = seat
	_legal_now = legal.duplicate()
	if value == 6:
		_stats_sixes[seat] = int(_stats_sixes.get(seat, 0)) + 1
	_die_badge.visible = true
	_die_badge_label.text = " %d " % value
	_audio.play_dice()
	_die.roll_to(value, _reduce_motion, func() -> void: _shake_camera(0.06, 0.12))

	if _game_type == "snakes":
		if legal.is_empty():
			var st_tokens: Dictionary = _current_state().get("tokens", {})
			var s_arr: Array = st_tokens.get(str(seat), [0])
			var cur_pos := int(s_arr[0]) if not s_arr.is_empty() else 0
			if cur_pos == 0:
				_set_status("%s rolled %d — need a 6 to enter!" % [_seat_title(seat), value])
			else:
				_set_status("%s rolled %d — exact 100 needed!" % [_seat_title(seat), value])
		else:
			_set_status("%s rolled %d!" % [_seat_title(seat), value])
		_set_legal_highlights(-1, [])
		return

	var is_bot_turn := _is_bot(seat)
	if legal.is_empty():
		_set_status("%s rolled %d — no legal move" % [_seat_title(seat), value])
		_set_legal_highlights(-1, [])
		_animating = true
		_roll_button.disabled = true
		_schedule(Die3D.ROLL_DURATION if not _reduce_motion else 0.0, func() -> void:
			_animating = false
			_on_state_changed(_current_state())
		)
	elif is_bot_turn:
		_set_status("%s rolled %d" % [_seat_title(seat), value])
		_set_legal_highlights(seat, legal)
		_schedule(0.82 if not _reduce_motion else 0.12, func() -> void:
			if _in_menu or _current_phase() != "await_move":
				return
			var choice := LudoBot.choose_move(_current_state(), value, legal)
			_set_legal_highlights(-1, [])
			if choice >= 0:
				_session.move(choice)
		)
	elif _auto_move and legal.size() == 1 and _is_my_turn(seat):
		_set_status("You rolled %d — auto-moving" % value if (_vs_bots and seat == 0) or _is_online else "%s rolled %d — auto-moving" % [SEAT_NAMES[seat], value])
		_set_legal_highlights(seat, legal)
		_schedule(0.76 if not _reduce_motion else 0.10, func() -> void:
			if _in_menu or _current_phase() != "await_move":
				return
			_set_legal_highlights(-1, [])
			if _is_online:
				_online_session.move(legal[0])
			else:
				_session.move(legal[0])
		)
	elif _is_my_turn(seat):
		_set_status("You rolled %d — tap a highlighted token" % value if (_vs_bots and seat == 0) or _is_online else "%s rolled %d — tap a highlighted token" % [SEAT_NAMES[seat], value])
		_set_legal_highlights(seat, legal)
	else:
		_set_status("%s rolled %d — waiting..." % [_seat_title(seat), value])
		_set_legal_highlights(-1, [])


func _on_moved(seat: int, token_index: int, path: Array[int], captured: Array[Dictionary]) -> void:
	var tok: TokenMesh = _tokens["%d:%d" % [seat, token_index]]
	if not captured.is_empty():
		_stats_captures[seat] = int(_stats_captures.get(seat, 0)) + captured.size()

	if _reduce_motion or path.is_empty():
		_sync_all_tokens(_current_state())
		if _game_type == "snakes" and _current_phase() == "ended":
			var end_order: Array[int] = []
			for f_v: Variant in _current_state().get("finished", []):
				end_order.append(int(f_v))
			if not end_order.is_empty():
				_on_ended(end_order)
		return

	if _game_type == "snakes" and not path.is_empty():
		_animate_snakes_move(seat, token_index, path)
		return

	_animating = true
	_roll_button.disabled = true
	var tween := create_tween()
	for progress: int in path:
		var dest := _token_pos(seat, token_index, progress)
		var peak := dest + Vector3(0.0, 0.46, 0.0)
		tween.tween_property(tok, "position", peak, HOP_DURATION * 0.48)\
			.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tween.parallel().tween_property(tok, "scale", Vector3(0.94, 1.09, 0.94), HOP_DURATION * 0.48)\
			.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tween.tween_property(tok, "position", dest, HOP_DURATION * 0.52)\
			.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tween.parallel().tween_property(tok, "scale", Vector3(1.06, 0.91, 1.06), HOP_DURATION * 0.32)\
			.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tween.tween_callback(func() -> void: _audio.play_clack())
		tween.tween_property(tok, "scale", Vector3.ONE, 0.06)\
			.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

	# Captured-piece knockback parabola back to its yard nest.
	for cap_rec: Dictionary in captured:
		var cap_seat := int(cap_rec["seat"])
		var cap_idx := int(cap_rec["token"])
		var cap_tok: TokenMesh = _tokens["%d:%d" % [cap_seat, cap_idx]]
		var yard_dest := _yard_pos(cap_seat, cap_idx)
		tween.tween_callback(func() -> void:
			_audio.play_chime()
			_shake_camera(0.11, 0.18)
			var mid := (cap_tok.position + yard_dest) * 0.5 + Vector3(0.0, 2.2, 0.0)
			var kb := create_tween()
			kb.tween_property(cap_tok, "position", mid, 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			kb.tween_property(cap_tok, "position", yard_dest, 0.26).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
		)
		tween.tween_interval(0.50)

	tween.tween_callback(func() -> void:
		_animating = false
		if not captured.is_empty():
			_set_status("%s captured a piece" % _seat_title(seat))
		else:
			_set_status("")
		_on_state_changed(_current_state())
	)


## Slides the pawn along the drawn snake curve or ladder rails instead of teleporting.
func _animate_snakes_move(seat: int, token_index: int, path: Array[int]) -> void:
	_animating = true
	_roll_button.disabled = true
	var tok: TokenMesh = _tokens["%d:%d" % [seat, token_index]]
	var offset := SnakesBoardLayout.token_world_position(seat, path[0]) - SnakesBoardLayout.square_world_position(path[0])
	var jump_from := -1
	var jump_to := -1
	var jump_kind := ""
	if path.size() >= 2:
		var last := path[path.size() - 1]
		var prev := path[path.size() - 2]
		if SnakesRules.LADDERS.has(prev) and int(SnakesRules.LADDERS[prev]) == last:
			jump_from = prev
			jump_to = last
			jump_kind = "ladder"
		elif SnakesRules.SNAKES.has(prev) and int(SnakesRules.SNAKES[prev]) == last:
			jump_from = prev
			jump_to = last
			jump_kind = "snake"

	var tween := create_tween()
	var walk_end := path.size() - 1 if jump_from != -1 else path.size()
	for i in range(walk_end):
		var dest := _token_pos(seat, token_index, path[i])
		var peak := dest + Vector3(0.0, 0.38, 0.0)
		tween.tween_property(tok, "position", peak, HOP_DURATION * 0.40)\
			.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tween.tween_property(tok, "position", dest, HOP_DURATION * 0.44)\
			.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tween.tween_callback(func() -> void: _audio.play_clack())

	if jump_kind == "ladder":
		var from_pos := SnakesBoardLayout.square_world_position(jump_from, SnakesBoardLayout.BOARD_TOP_Y + SnakesBoardLayout.TILE_HEIGHT) + offset
		var to_pos := SnakesBoardLayout.square_world_position(jump_to, SnakesBoardLayout.BOARD_TOP_Y + SnakesBoardLayout.TILE_HEIGHT) + offset
		tween.tween_callback(func() -> void: _audio.play_chime(); _set_status("Ladder — climbing up"))
		tween.tween_property(tok, "position", from_pos, 0.02)
		tween.tween_property(tok, "position", to_pos, 0.65)\
			.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	elif jump_kind == "snake":
		var keys := SnakesRules.SNAKES.keys()
		var curve := Curve3D.new()
		var seed_idx := maxi(0, keys.find(jump_from))
		var points := SnakesBoardBuilder.snake_centerline(jump_from, jump_to, seed_idx, 48)
		for pt: Vector3 in points:
			curve.add_point(pt + offset + Vector3(0.0, SnakesBoardLayout.TILE_HEIGHT, 0.0))
		tween.tween_callback(func() -> void: _audio.play_chime(); _set_status("Snake — sliding down"))
		tween.tween_method(func(t: float) -> void: tok.position = curve.sample_baked(t), 0.0, 1.0, 0.72)\
			.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)

	tween.tween_callback(func() -> void:
		tok.position = _token_pos(seat, token_index, path[path.size() - 1])
		_animating = false
		_set_status("")
		_on_state_changed(_current_state())
	)


func _on_ended(order: Array[int]) -> void:
	_turn_yard_ring.visible = false
	for child: Node in _result_list.get_children():
		child.queue_free()
	var ranks: Array[String] = ["1st", "2nd", "3rd", "4th", "5th", "6th"]
	var my_seat := _online_session.get_my_seat() if _is_online else 0
	var my_rank := order.find(my_seat)
	if my_rank == -1:
		my_rank = order.size() - 1
	var my_reward := Progression.calculate_match_reward(
		my_rank,
		int(_stats_captures.get(my_seat, 0)),
		int(_stats_sixes.get(my_seat, 0)),
	)
	my_reward["won"] = my_rank == 0
	var old_xp_in_lvl := Progression.xp_into_level(int(_profile.get("xp", 0)))
	var progress_res := Progression.apply_reward(_profile, my_reward)
	Progression.save_profile(_profile)
	_refresh_home_buttons()

	for i in range(order.size()):
		var seat := order[i]
		var r_info := Progression.calculate_match_reward(i, int(_stats_captures.get(seat, 0)), int(_stats_sixes.get(seat, 0)))
		var row_panel := PanelContainer.new()
		row_panel.add_theme_stylebox_override("panel", _make_panel_style(Color(0.12, 0.14, 0.20, 0.92), Tokens.SEAT_COLORS[seat], 10, 14, 8))
		var lbl := Label.new()
		var rank: String = ranks[i] if i < ranks.size() else "%dth" % (i + 1)
		lbl.text = "%s  %s %s  ·  +%d coins  (%d cap, %d sixes)" % [
			rank,
			SEAT_SHAPES[seat],
			_seat_title(seat),
			int(r_info["coins"]),
			int(_stats_captures.get(seat, 0)),
			int(_stats_sixes.get(seat, 0)),
		]
		lbl.add_theme_color_override("font_color", Tokens.BOARD)
		lbl.add_theme_font_size_override("font_size", 14)
		row_panel.add_child(lbl)
		_result_list.add_child(row_panel)

	var leveled_up := bool(progress_res["leveled_up"])
	var new_lvl := int(progress_res["new_level"])
	_result_reward_label.text = "+%d coins  ·  +%d XP" % [int(my_reward["coins"]), int(my_reward["xp"])]
	if leveled_up:
		_result_level_label.text = "LEVEL UP! Now Level %d" % new_lvl
		_audio.play_fanfare()
		_confetti.burst(_reduce_motion)
	else:
		_result_level_label.text = "Level %d  (%d / %d XP)" % [new_lvl, int(progress_res["xp_in_level"]), Progression.XP_PER_LEVEL]
		if my_rank == 0:
			_audio.play_fanfare()
			_confetti.burst(_reduce_motion)
		else:
			_audio.play_chime()

	_result_xp_bar.value = 0 if leveled_up else old_xp_in_lvl
	var target_xp := float(progress_res["xp_in_level"])
	if _reduce_motion:
		_result_xp_bar.value = target_xp
	else:
		var xp_tw := create_tween()
		xp_tw.tween_property(_result_xp_bar, "value", target_xp, Tokens.XP_TWEEN_DURATION)\
			.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

	_result_overlay.visible = true
	_roll_button.disabled = true
	_set_status("")


func _on_failed(code: String) -> void:
	_set_status(code)
